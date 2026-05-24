FactoryBot.define do
  factory :staff do
    first_name { generate(:first_name) }
    last_name { generate(:last_name) }
    email { generate(:email) }
    username { generate(:username) }
    password { "password123" }
    password_confirmation { "password123" }
    active { true }
    association :address
    association :store
  end
end
