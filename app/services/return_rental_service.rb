class ReturnRentalService < ApplicationService
  class LateFeeFailed < StandardError; end

  def initialize(rental_id:, staff_id:)
    @rental_id = rental_id
    @staff_id  = staff_id
  end

  def call
    rental = Rental.find_by(id: @rental_id)
    staff  = Staff.find_by(id: @staff_id)
    return failure(:not_found)        unless rental && staff
    return failure(:already_returned) if rental.return_date.present?

    late_fee_amount = process_return!(rental, staff)
    LateFeeNotificationJob.perform_later(rental.id) if late_fee_amount.positive?
    success({ rental:, late_fee_amount: })
  rescue LateFeeFailed
    failure(:payment_failed)
  end

  private

  def process_return!(rental, staff)
    ActiveRecord::Base.transaction do
      now = Time.current
      rental.update!(return_date: now)
      late_fee = late_fee_for(rental, now)
      charge_late_fee!(rental, staff, late_fee) if late_fee.positive?
      late_fee
    end
  end

  def late_fee_for(rental, now)
    film = rental.inventory.film
    due_at = rental.rental_date + film.rental_duration.days
    return 0 if now <= due_at

    days_overdue = ((now - due_at) / 1.day).ceil
    (days_overdue * film.rental_rate.to_f).round(2)
  end

  def charge_late_fee!(rental, staff, amount)
    result = ProcessPaymentService.call(
      customer_id: rental.customer_id, staff_id: staff.id, rental_id: rental.id, amount:
    )
    raise LateFeeFailed if result.failure?
  end
end
