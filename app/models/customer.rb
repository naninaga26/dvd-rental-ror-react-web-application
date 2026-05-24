class Customer < ApplicationRecord
  self.table_name = "customer"
  self.primary_key = "customer_id"

  belongs_to :store
  belongs_to :address

  has_many :rentals, dependent: :restrict_with_error
  has_many :payments, dependent: :restrict_with_error

  validates :first_name, presence: true
  validates :last_name, presence: true

  scope :active, -> { where(activebool: true) }

  def full_name = "#{first_name} #{last_name}"
end
