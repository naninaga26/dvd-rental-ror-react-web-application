class CustomerSerializer < ApplicationSerializer
  attributes :id, :store_id, :first_name, :last_name, :email, :address_id, :activebool,
             :create_date, :active, :created_at, :updated_at

  one :address, resource: AddressSerializer
end
