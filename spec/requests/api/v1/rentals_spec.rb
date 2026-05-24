require "swagger_helper"

RSpec.describe "Rentals API", type: :request do
  path "/api/v1/rentals" do
    post "Checks out a rental" do
      tags "Rentals"
      consumes "application/json"
      produces "application/vnd.dvdrental.v1+json"
      header "Accept", "application/vnd.dvdrental.v1+json", required: true
      parameter name: :rental, in: :body, schema: {
        type: :object,
        properties: {
          rental: {
            type: :object,
            properties: {
              customer_id: { type: :integer },
              inventory_id: { type: :integer },
              staff_id: { type: :integer }
            },
            required: %w[customer_id inventory_id staff_id]
          }
        }
      }

      response "201", "rental created" do
        schema "$ref" => "#/components/schemas/Rental"

        let(:customer)  { create(:customer) }
        let(:inventory) { create(:inventory) }
        let(:staff)     { create(:staff) }
        let(:rental) do
          {
            rental: {
              customer_id: customer.id,
              inventory_id: inventory.id,
              staff_id: staff.id
            }
          }
        end

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body["customer_id"]).to eq(customer.id)
          expect(body["inventory_id"]).to eq(inventory.id)
          expect(body).to have_key("rental_date")
        end
      end

      response "422", "inventory unavailable" do
        schema "$ref" => "#/components/schemas/Error"

        let(:customer)  { create(:customer) }
        let(:inventory) { create(:inventory) }
        let(:staff)     { create(:staff) }
        # Simulate "already checked out" — an open rental on the same inventory.
        before { create(:rental, inventory: inventory, return_date: nil) }

        let(:rental) do
          {
            rental: {
              customer_id: customer.id,
              inventory_id: inventory.id,
              staff_id: staff.id
            }
          }
        end

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body["error"]).to be_present
        end
      end
    end
  end

  path "/api/v1/rentals/{id}/return" do
    parameter name: :id, in: :path, type: :integer

    patch "Returns a rented inventory item" do
      tags "Rentals"
      consumes "application/json"
      produces "application/vnd.dvdrental.v1+json"
      header "Accept", "application/vnd.dvdrental.v1+json", required: true

      response "200", "rental returned" do
        schema "$ref" => "#/components/schemas/Rental"

        let(:id) { create(:rental, return_date: nil).id }

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body["return_date"]).not_to be_nil
        end
      end
    end
  end
end
