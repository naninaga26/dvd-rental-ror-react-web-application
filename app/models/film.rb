class Film < ApplicationRecord
  self.table_name = "film"
  self.primary_key = "film_id"

  belongs_to :language

  has_many :film_categories, dependent: :restrict_with_error
  has_many :categories, through: :film_categories
  has_many :film_actors, dependent: :restrict_with_error
  has_many :actors, through: :film_actors
  has_many :inventories, dependent: :restrict_with_error

  enum :rating, { G: "G", PG: "PG", PG_13: "PG-13", R: "R", NC_17: "NC-17" }, prefix: true

  validates :title, presence: true
  validates :rental_duration, presence: true
  validates :rental_rate, presence: true
  validates :replacement_cost, presence: true
end
