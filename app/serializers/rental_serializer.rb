class RentalSerializer < ApplicationSerializer
  attributes :id, :rental_date, :inventory_id, :customer_id, :return_date, :staff_id,
             :created_at, :updated_at

  one :customer, resource: CustomerSerializer
  one :inventory, resource: InventorySerializer
end
