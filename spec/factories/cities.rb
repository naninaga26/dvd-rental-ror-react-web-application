FactoryBot.define do
  factory :city do
    name { generate(:city_name) }
    association :country
  end
end
