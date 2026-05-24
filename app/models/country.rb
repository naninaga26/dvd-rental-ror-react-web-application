class Country < ApplicationRecord
  self.table_name = "country"
  self.primary_key = "country_id"

  alias_attribute :name, :country

  has_many :cities, dependent: :restrict_with_error

  validates :country, presence: true, uniqueness: true
end
