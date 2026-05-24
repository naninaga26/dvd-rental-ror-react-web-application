FactoryBot.define do
  factory :inventory do
    association :film
    association :store
  end
end
