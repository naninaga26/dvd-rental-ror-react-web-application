class Staff < ApplicationRecord
  self.table_name = "staff"
  self.primary_key = "staff_id"

  belongs_to :address
  belongs_to :store

  has_many :rentals, dependent: :restrict_with_error
  has_many :payments, dependent: :restrict_with_error
  has_many :managed_stores, class_name: "Store", foreign_key: :manager_staff_id, dependent: :nullify

  validates :first_name, presence: true
  validates :last_name, presence: true

  def full_name = "#{first_name} #{last_name}"
end
