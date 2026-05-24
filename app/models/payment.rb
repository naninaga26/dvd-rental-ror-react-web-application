class Payment < ApplicationRecord
  self.table_name = "payment"
  self.primary_key = "payment_id"

  belongs_to :customer
  belongs_to :staff
  belongs_to :rental

  validates :amount, presence: true
  validates :payment_date, presence: true
end
