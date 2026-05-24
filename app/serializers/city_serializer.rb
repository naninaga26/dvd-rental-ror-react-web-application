class CitySerializer < ApplicationSerializer
  attributes :id, :name, :country_id, :created_at, :updated_at

  one :country, resource: CountrySerializer
end
