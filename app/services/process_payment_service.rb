class ProcessPaymentService < ApplicationService
  def initialize(customer_id:, staff_id:, rental_id:, amount:)
    @customer_id = customer_id
    @staff_id    = staff_id
    @rental_id   = rental_id
    @amount      = amount
  end

  def call
    return failure(:invalid_amount) unless @amount.to_f.positive?

    customer, staff, rental = lookup_records
    return failure(:not_found) unless customer && staff && rental
    return failure(:charge_declined) unless charge_external!(@amount)

    payment = create_payment!(customer, staff, rental)
    success(payment)
  end

  private

  def lookup_records
    [
      Customer.find_by(id: @customer_id),
      Staff.find_by(id: @staff_id),
      Rental.find_by(id: @rental_id)
    ]
  end

  def create_payment!(customer, staff, rental)
    ActiveRecord::Base.transaction do
      Payment.create!(customer:, staff:, rental:, amount: @amount, payment_date: Time.current)
    end
  end

  def charge_external!(amount) = true
end
