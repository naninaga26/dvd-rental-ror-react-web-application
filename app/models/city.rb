class City < ApplicationRecord
  self.table_name = "city"
  self.primary_key = "city_id"

  alias_attribute :name, :city

  belongs_to :country

  has_many :addresses, dependent: :restrict_with_error

  validates :city, presence: true
end
