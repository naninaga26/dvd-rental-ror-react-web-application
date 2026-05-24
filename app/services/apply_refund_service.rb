class ApplyRefundService < ApplicationService
  def initialize(payment_id:, staff_id:, amount:)
    @payment_id = payment_id
    @staff_id   = staff_id
    @amount     = amount
  end

  def call
    payment = Payment.find_by(id: @payment_id)
    staff   = Staff.find_by(id: @staff_id)
    return failure(:not_found)       unless payment && staff
    return failure(:invalid_amount)  unless valid_amount?(payment)

    refund = create_refund!(payment, staff)
    RefundConfirmationJob.perform_later(refund.id)
    success(refund)
  end

  private

  def valid_amount?(payment)
    @amount.to_f.positive? && @amount.to_f <= payment.amount.to_f
  end

  def create_refund!(payment, staff)
    ActiveRecord::Base.transaction do
      Payment.create!(
        customer: payment.customer,
        staff:,
        rental: payment.rental,
        amount: -@amount.to_f,
        payment_date: Time.current
      )
    end
  end
end
