class Rental < ApplicationRecord
  self.table_name = "rental"
  self.primary_key = "rental_id"

  belongs_to :inventory
  belongs_to :customer
  belongs_to :staff

  has_many :payments, dependent: :restrict_with_error

  validates :rental_date, presence: true
end
