class Store < ApplicationRecord
  self.table_name = "store"
  self.primary_key = "store_id"

  belongs_to :address
  belongs_to :manager, class_name: "Staff", foreign_key: :manager_staff_id, optional: true

  has_many :staff_members, class_name: "Staff", dependent: :restrict_with_error
  has_many :customers, dependent: :restrict_with_error
  has_many :inventories, dependent: :restrict_with_error
end
