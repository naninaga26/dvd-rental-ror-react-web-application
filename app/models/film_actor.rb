class FilmActor < ApplicationRecord
  self.table_name = "film_actor"
  self.primary_key = [:actor_id, :film_id]

  belongs_to :actor
  belongs_to :film

  validates :actor_id, uniqueness: { scope: :film_id }
end
