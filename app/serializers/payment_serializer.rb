class PaymentSerializer < ApplicationSerializer
  attributes :id, :customer_id, :staff_id, :rental_id, :amount, :payment_date,
             :created_at, :updated_at

  one :customer, resource: CustomerSerializer
  one :rental, resource: RentalSerializer
end
