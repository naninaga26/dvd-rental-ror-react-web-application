FactoryBot.define do
  factory :film do
    title { generate(:film_title) }
    association :language
    rental_duration { 3 }
    rental_rate { "4.99" }
    replacement_cost { "19.99" }
    rating { "PG" }
  end
end
