FactoryBot.define do
  factory :actor do
    first_name { generate(:first_name) }
    last_name { generate(:last_name) }
  end
end
