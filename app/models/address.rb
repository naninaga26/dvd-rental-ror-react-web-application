class Address < ApplicationRecord
  self.table_name = "address"
  self.primary_key = "address_id"

  belongs_to :city

  has_many :customers, dependent: :restrict_with_error
  has_many :staff, dependent: :restrict_with_error
  has_many :stores, dependent: :restrict_with_error

  validates :address, presence: true
end
