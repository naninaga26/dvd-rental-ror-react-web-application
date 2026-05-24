FactoryBot.define do
  factory :address do
    address { generate(:street_address) }
    district { "District" }
    postal_code { "12345" }
    phone { "555-555-5555" }
    association :city
  end
end
