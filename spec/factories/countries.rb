FactoryBot.define do
  factory :country do
    name { generate(:country_name) }
  end
end
