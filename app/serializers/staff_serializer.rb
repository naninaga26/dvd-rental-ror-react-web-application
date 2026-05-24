class StaffSerializer < ApplicationSerializer
  attributes :id, :first_name, :last_name, :address_id, :email, :store_id, :active,
             :username, :picture, :created_at, :updated_at
end
