FactoryBot.define do
  factory :language do
    name { generate(:language_name) }
  end
end
