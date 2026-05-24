FactoryBot.define do
  factory :rental do
    rental_date { Time.current }
    return_date { nil }
    association :inventory
    association :customer
    association :staff

    trait :returned do
      return_date { Time.current + 2.days }
    end
  end
end
