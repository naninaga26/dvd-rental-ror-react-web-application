FactoryBot.define do
  factory :film_category do
    association :film
    association :category
  end
end
