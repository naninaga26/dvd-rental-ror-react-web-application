class InventorySerializer < ApplicationSerializer
  attributes :id, :film_id, :store_id, :created_at, :updated_at
end
