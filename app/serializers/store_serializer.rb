class StoreSerializer < ApplicationSerializer
  attributes :id, :manager_staff_id, :address_id, :created_at, :updated_at

  one :address, resource: AddressSerializer
end
