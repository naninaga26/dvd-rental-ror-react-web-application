FactoryBot.define do
  factory :film_actor do
    association :actor
    association :film
  end
end
