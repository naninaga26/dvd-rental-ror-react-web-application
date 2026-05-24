class Inventory < ApplicationRecord
  self.table_name = "inventory"
  self.primary_key = "inventory_id"

  belongs_to :film
  belongs_to :store

  has_many :rentals, dependent: :restrict_with_error
end
