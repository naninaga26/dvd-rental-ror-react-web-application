require "swagger_helper"

RSpec.describe "Payments API", type: :request do
  path "/api/v1/payments" do
    post "Records a payment" do
      tags "Payments"
      consumes "application/json"
      produces "application/vnd.dvdrental.v1+json"
      header "Accept", "application/vnd.dvdrental.v1+json", required: true
      parameter name: :payment, in: :body, schema: {
        type: :object,
        properties: {
          payment: {
            type: :object,
            properties: {
              customer_id: { type: :integer },
              rental_id: { type: :integer },
              staff_id: { type: :integer },
              amount: { type: :string, example: "4.99" }
            },
            required: %w[customer_id rental_id staff_id amount]
          }
        }
      }

      response "200", "payment processed" do
        schema "$ref" => "#/components/schemas/Payment"

        let(:rental)   { create(:rental) }
        let(:customer) { rental.customer }
        let(:staff)    { create(:staff) }
        let(:payment) do
          {
            payment: {
              customer_id: customer.id,
              rental_id: rental.id,
              staff_id: staff.id,
              amount: "4.99"
            }
          }
        end

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body["amount"].to_s).to eq("4.99")
          expect(body["rental_id"]).to eq(rental.id)
        end
      end

      response "422", "invalid amount" do
        schema "$ref" => "#/components/schemas/Error"

        let(:rental)   { create(:rental) }
        let(:customer) { rental.customer }
        let(:staff)    { create(:staff) }
        let(:payment) do
          {
            payment: {
              customer_id: customer.id,
              rental_id: rental.id,
              staff_id: staff.id,
              amount: "-1.00"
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
end
