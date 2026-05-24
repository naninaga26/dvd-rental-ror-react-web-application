class FilmCategory < ApplicationRecord
  self.table_name = "film_category"
  self.primary_key = [:film_id, :category_id]

  belongs_to :film
  belongs_to :category

  validates :film_id, uniqueness: { scope: :category_id }
end
