require "rails_helper"

RSpec.configure do |config|
  # Output location for the generated OpenAPI document.
  config.openapi_root = Rails.root.join("swagger").to_s

  # `rake rswag:specs:swaggerize` reads this hash and writes the merged spec
  # to swagger/v1/swagger.yaml. Each top-level key is a relative file path.
  config.openapi_specs = {
    "v1/swagger.yaml" => {
      openapi: "3.0.1",
      info: {
        title: "DVD Rental API",
        version: "v1",
        description: <<~DESC
          Multi-tenant DVD-rental commerce API: catalog, inventory, rentals, and
          payments. Versioning is header-based — every request must send
          `Accept: application/vnd.dvdrental.v1+json`.
        DESC
      },
      servers: [
        {
          url: "http://localhost:3000",
          description: "Local development"
        }
      ],
      components: {
        securitySchemes: {
          TenantId: {
            type: "apiKey",
            in: "header",
            name: "X-Tenant-Id",
            description: "Tenant identifier injected by the gateway."
          }
        },
        schemas: {
          Film: {
            type: "object",
            properties: {
              id: { type: "integer", example: 1 },
              title: { type: "string", example: "ACADEMY DINOSAUR" },
              rental_duration: { type: "integer", example: 3 },
              rental_rate: { type: "string", example: "4.99" },
              replacement_cost: { type: "string", example: "19.99" },
              rating: { type: "string", example: "PG" }
            },
            required: %w[id title]
          },
          Rental: {
            type: "object",
            properties: {
              id: { type: "integer", example: 42 },
              rental_date: { type: "string", format: "date-time" },
              return_date: { type: "string", format: "date-time", nullable: true },
              customer_id: { type: "integer", example: 7 },
              inventory_id: { type: "integer", example: 12 },
              staff_id: { type: "integer", example: 1 }
            },
            required: %w[id rental_date customer_id inventory_id staff_id]
          },
          Payment: {
            type: "object",
            properties: {
              id: { type: "integer", example: 99 },
              amount: { type: "string", example: "4.99" },
              payment_date: { type: "string", format: "date-time" },
              customer_id: { type: "integer", example: 7 },
              rental_id: { type: "integer", example: 42 },
              staff_id: { type: "integer", example: 1 }
            },
            required: %w[id amount payment_date]
          },
          Error: {
            type: "object",
            properties: {
              error: { type: "string", example: "inventory_unavailable" }
            },
            required: %w[error]
          }
        }
      },
      security: [{ TenantId: [] }]
    }
  }

  # Emit YAML rather than the rswag default JSON; matches docs/API_GUIDE.md.
  config.openapi_format = :yaml
end
