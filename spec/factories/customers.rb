FactoryBot.define do
  factory :customer do
    first_name { generate(:first_name) }
    last_name { generate(:last_name) }
    email { generate(:email) }
    activebool { true }
    active { 1 }
    create_date { Date.current }
    association :store
    association :address

    trait :inactive do
      activebool { false }
      active { 0 }
    end
  end
end
