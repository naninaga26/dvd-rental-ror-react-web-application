FactoryBot.define do
  factory :store do
    association :address
    manager_staff_id { nil }
  end
end
