FactoryBot.define do
  sequence(:email) { |n| "user#{n}@example.com" }
  sequence(:username) { |n| "user#{n}" }
  sequence(:country_name) { |n| "Country #{n}" }
  sequence(:city_name) { |n| "City #{n}" }
  sequence(:language_name) { |n| "Language #{n}" }
  sequence(:category_name) { |n| "Category #{n}" }
  sequence(:first_name) { |n| "First#{n}" }
  sequence(:last_name) { |n| "Last#{n}" }
  sequence(:film_title) { |n| "Film Title #{n}" }
  sequence(:street_address) { |n| "#{n} Main Street" }
end
