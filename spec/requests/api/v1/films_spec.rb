require "swagger_helper"

RSpec.describe "Films API", type: :request do
  path "/api/v1/films" do
    get "Lists films" do
      tags "Films"
      produces "application/vnd.dvdrental.v1+json"
      header "Accept", "application/vnd.dvdrental.v1+json", required: true
      parameter name: :page, in: :query, type: :integer, required: false,
                description: "1-based page index"
      parameter name: :per_page, in: :query, type: :integer, required: false,
                description: "Page size; default 25, max 100"

      response "200", "films returned" do
        schema type: :object,
               properties: {
                 data: { type: :array, items: { "$ref" => "#/components/schemas/Film" } }
               },
               required: %w[data]

        let(:page)     { 1 }
        let(:per_page) { 25 }

        before { create_list(:film, 3) }

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body["data"]).to be_an(Array)
          expect(body["data"].length).to be >= 3
        end
      end
    end

    post "Creates a film" do
      tags "Films"
      consumes "application/json"
      produces "application/vnd.dvdrental.v1+json"
      header "Accept", "application/vnd.dvdrental.v1+json", required: true
      parameter name: :film, in: :body, schema: {
        type: :object,
        properties: {
          film: {
            type: :object,
            properties: {
              title: { type: :string, example: "BLADE RUNNER" },
              language_id: { type: :integer, example: 1 },
              rental_duration: { type: :integer, example: 3 },
              rental_rate: { type: :string, example: "4.99" },
              replacement_cost: { type: :string, example: "19.99" },
              rating: { type: :string, example: "PG" }
            },
            required: %w[title language_id]
          }
        }
      }

      response "201", "film created" do
        schema "$ref" => "#/components/schemas/Film"
        let(:language) { create(:language) }
        let(:film) do
          {
            film: {
              title: "BLADE RUNNER",
              language_id: language.id,
              rental_duration: 3,
              rental_rate: "4.99",
              replacement_cost: "19.99",
              rating: "PG"
            }
          }
        end

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body["title"]).to eq("BLADE RUNNER")
        end
      end

      response "422", "unprocessable entity" do
        schema "$ref" => "#/components/schemas/Error"
        let(:film) { { film: { title: "" } } }
        run_test!
      end
    end
  end

  path "/api/v1/films/{id}" do
    parameter name: :id, in: :path, type: :integer

    get "Retrieves a film" do
      tags "Films"
      produces "application/vnd.dvdrental.v1+json"
      header "Accept", "application/vnd.dvdrental.v1+json", required: true

      response "200", "film returned" do
        schema "$ref" => "#/components/schemas/Film"
        let(:id) { create(:film).id }

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body["id"]).to eq(id)
        end
      end

      response "404", "film not found" do
        schema "$ref" => "#/components/schemas/Error"
        let(:id) { 0 }
        run_test!
      end
    end

    patch "Updates a film" do
      tags "Films"
      consumes "application/json"
      produces "application/vnd.dvdrental.v1+json"
      header "Accept", "application/vnd.dvdrental.v1+json", required: true
      parameter name: :film, in: :body, schema: {
        type: :object,
        properties: {
          film: {
            type: :object,
            properties: {
              title: { type: :string },
              rental_rate: { type: :string }
            }
          }
        }
      }

      response "200", "film updated" do
        schema "$ref" => "#/components/schemas/Film"
        let(:id)   { create(:film).id }
        let(:film) { { film: { rental_rate: "5.99" } } }

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body["rental_rate"].to_s).to eq("5.99")
        end
      end
    end

    delete "Deletes a film" do
      tags "Films"
      header "Accept", "application/vnd.dvdrental.v1+json", required: true

      response "204", "film deleted" do
        let(:id) { create(:film).id }
        run_test!
      end
    end
  end
end
