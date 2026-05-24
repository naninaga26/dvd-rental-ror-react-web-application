class Actor < ApplicationRecord
  self.table_name = "actor"
  self.primary_key = "actor_id"

  has_many :film_actors, dependent: :restrict_with_error
  has_many :films, through: :film_actors

  validates :first_name, presence: true
  validates :last_name, presence: true

  def full_name = "#{first_name} #{last_name}"
end
