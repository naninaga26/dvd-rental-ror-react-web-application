class Language < ApplicationRecord
  self.table_name = "language"
  self.primary_key = "language_id"

  has_many :films, dependent: :restrict_with_error

  validates :name, presence: true, uniqueness: true
end
