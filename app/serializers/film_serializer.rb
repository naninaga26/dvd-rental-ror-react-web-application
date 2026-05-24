class FilmSerializer < ApplicationSerializer
  attributes :id, :title, :description, :release_year, :language_id, :rental_duration,
             :rental_rate, :length, :replacement_cost, :rating, :special_features,
             :created_at, :updated_at

  one :language, resource: LanguageSerializer
  many :categories, resource: CategorySerializer
end
