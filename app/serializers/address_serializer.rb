class AddressSerializer < ApplicationSerializer
  attributes :id, :address, :address2, :district, :city_id, :postal_code, :phone,
             :created_at, :updated_at

  one :city, resource: CitySerializer
end
