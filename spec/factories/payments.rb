FactoryBot.define do
  factory :payment do
    amount { "4.99" }
    payment_date { Time.current }
    association :customer
    association :staff
    association :rental
  end
end
