class CheckoutRentalService < ApplicationService
  class PaymentFailed < StandardError
    attr_reader :error_code

    def initialize(error_code)
      @error_code = error_code
      super("payment failed: #{error_code}")
    end
  end

  def initialize(customer_id:, inventory_id:, staff_id:)
    @customer_id  = customer_id
    @inventory_id = inventory_id
    @staff_id     = staff_id
  end

  def call
    customer, inventory, staff = lookup_records
    return failure(:not_found)             unless customer && inventory && staff
    return failure(:customer_inactive)     if customer.activebool == false
    return failure(:inventory_unavailable) if inventory_rented?(inventory)

    rental = create_rental_with_payment!(customer, inventory, staff)
    RentalConfirmationJob.perform_later(rental.id)
    success(rental)
  rescue PaymentFailed
    failure(:payment_failed)
  end

  private

  def lookup_records
    [
      Customer.find_by(id: @customer_id),
      Inventory.find_by(id: @inventory_id),
      Staff.find_by(id: @staff_id)
    ]
  end

  def inventory_rented?(inventory)
    inventory.rentals.where(return_date: nil).exists?
  end

  def create_rental_with_payment!(customer, inventory, staff)
    ActiveRecord::Base.transaction do
      rental = Rental.create!(customer:, inventory:, staff:, rental_date: Time.current)
      payment_result = ProcessPaymentService.call(
        customer_id: customer.id,
        staff_id: staff.id,
        rental_id: rental.id,
        amount: inventory.film.rental_rate
      )
      raise PaymentFailed.new(payment_result.error_code) if payment_result.failure?
      rental
    end
  end
end
