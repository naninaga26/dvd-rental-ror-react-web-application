# Architecture

This document describes the runtime topology, domain layout, and the conventions every contributor must follow when extending the DVD Rental API. It expands on [CLAUDE.md](../CLAUDE.md) and must remain consistent with it. Companion docs: [Developer Guide](./DEVELOPER_GUIDE.md), [TDD Guide](./TDD_GUIDE.md).

## System Overview

- Rails 8.1.3 running in **API-only** mode (no view layer, no asset pipeline).
- Ruby 4.0.5.
- **Multi-tenant** by design: every request resolves a tenant and all data access is scoped through `Current.tenant`.
- **SQLite** is the primary datastore for application data.
- The **Solid trio** handles infrastructure concerns without a separate Redis/RabbitMQ dependency:
  - `solid_queue` - background jobs (ActiveJob backend).
  - `solid_cache` - Rails.cache backend.
  - `solid_cable` - ActionCable backend.
- Tests use RSpec, FactoryBot, and DatabaseCleaner (planned per [TDD Guide](./TDD_GUIDE.md)).

The deployment unit is a single Rails process plus a `solid_queue` worker. Both speak to the same SQLite database, partitioned by Rails' built-in multi-db config (primary, cache, queue, cable).

## Domain Map

The 15 entities of the classic PostgreSQL DVD-rental ER schema are organised into four bounded contexts. Treat each context as the natural unit for service objects, serializers, and request specs.

- **Catalog** - what a store *could* rent.
  - `Film`, `Actor`, `Category`, `Language`
  - `FilmActor` (join), `FilmCategory` (join)
- **Inventory** - what a store *physically has*.
  - `Store`, `Inventory`
- **People** - customers, employees, and their location data.
  - `Customer`, `Staff`
  - `Address`, `City`, `Country`
- **Transactions** - the money- and stock-moving events.
  - `Rental`, `Payment`

New domains (e.g. Loyalty, Returns, Pricing) are added as **new service objects + serializers + controllers**. The 15-entity schema is considered stable; new business capabilities should compose existing models rather than reshape them.

## Layered Architecture

```
            HTTP request (Accept: application/vnd.dvdrental.v1+json)
                                    |
                                    v
                          +-------------------+
                          |    Controllers    |   thin: params + dispatch
                          +-------------------+
                                    |
                                    v
                          +-------------------+
                          |    Serializers    |   Alba; shapes the response
                          +-------------------+
                                    ^
                                    |
                          +-------------------+
                          |     Services      |---> ActiveJob (solid_queue)
                          | (.call -> Result) |       emails, webhooks, reports
                          +-------------------+
                                    |
                                    v
                          +-------------------+
                          |      Models       |   skinny: associations,
                          |                   |   DB validations, scopes
                          +-------------------+
                                    |
                                    v
                          +-------------------+
                          |      SQLite       |   FK constraints enforced
                          +-------------------+
```

Controllers never call models for business operations. Services never render JSON. Models never make HTTP calls. Crossing a layer is a review-blocker.

## Service Object Pattern

Every business transaction lives in `app/services/` as a verb-named class (e.g. `CheckoutRentalService`, `ApplyRefundService`, `ReturnRentalService`).

### Contract

- Class-level entry point: `.call(**kwargs)`.
- Returns a **result object** with this shape:

```ruby
result.success?   # => true | false
result.failure?   # => !success?
result.data       # => Hash or domain object on success
result.error_code # => Symbol on failure (e.g. :insufficient_inventory)
```

- Multi-record DB writes are wrapped in `ActiveRecord::Base.transaction`.
- Bang methods (`save!`, `create!`, `update!`) inside the transaction trigger rollback on failure.
- Side effects (mail, webhooks, third-party syncs) are enqueued with ActiveJob, never executed inline.

### Example: `CheckoutRentalService`

```ruby
# app/services/checkout_rental_service.rb
class CheckoutRentalService
  Result = Data.define(:success?, :data, :error_code) do
    def failure? = !success?
  end

  def self.call(**) = new(**).call

  def initialize(customer_id:, inventory_id:, staff_id:)
    @customer_id  = customer_id
    @inventory_id = inventory_id
    @staff_id     = staff_id
  end

  def call
    ActiveRecord::Base.transaction do
      customer  = Current.tenant.customers.find(@customer_id)
      inventory = Current.tenant.inventories.lock.find(@inventory_id)

      return failure(:inventory_unavailable) unless inventory.available?
      return failure(:customer_blocked)       if customer.blocked?

      rental = Current.tenant.rentals.create!(
        customer:, inventory:, staff_id: @staff_id, rental_date: Time.current
      )

      RentalConfirmationJob.perform_later(rental.id)
      success(rental:)
    end
  end

  private

  def success(data) = Result.new(success?: true, data:, error_code: nil)
  def failure(code) = Result.new(success?: false, data: nil, error_code: code)
end
```

The controller then becomes a four-liner that calls `.call`, branches on `success?`, and renders via a serializer.

## Multi-Tenancy

- Tenant resolution happens in an `ApplicationController` before-action and is stored on `Current.tenant` (a `CurrentAttributes` subclass). `Current` is reset between requests.
- **Explicit scoping wins.** Every query starts at `Current.tenant.<association>` rather than `Model.where(tenant: Current.tenant)` or a `default_scope`.
  - Default scopes leak through `unscoped`, joins, and `find_or_create_by`. Explicit scoping makes the tenant boundary auditable in code review.
- Cross-tenant access is impossible by construction: there is no path from a controller to a model that does not pass through `Current.tenant`.
- Background jobs receive the `tenant_id` as an argument and re-establish `Current.tenant` in `around_perform`.

## Background Jobs

Enqueue work to `solid_queue` whenever any of the following are true:

- The work performs network I/O (email, SMS, webhook delivery, third-party sync).
- The work is longer than a single HTTP timeout budget (~5s).
- The work is a report, export, or batch.
- The work can tolerate at-least-once delivery.

Jobs inherit from `ApplicationJob`, are named with the `Job` suffix (`RentalConfirmationJob`, `LateFeeSweepJob`), and accept primitive arguments only (IDs, not AR objects).

## API Surface

- **REST** - resource-oriented URLs, standard verbs (`GET/POST/PATCH/DELETE`).
- **Versioning** - header-based:
  ```
  Accept: application/vnd.dvdrental.v1+json
  ```
  Routing constraints branch on the `Accept` header; no `/v1/` URL segments.
- **Serialization** - dedicated **Alba** serializers under `app/serializers/`. Never `render json: model`. Serializers own the response shape, including embedded associations.
- Errors are serialised through a single `ErrorSerializer` and follow the `{ error_code, message, details }` envelope.

## Data Integrity

- All foreign keys are declared at the DB level via `add_foreign_key` migrations; SQLite enforces them when `PRAGMA foreign_keys = ON` (set in `config/database.yml`).
- Inside a `transaction` block, **use bang methods** (`save!`, `create!`, `update!`, `destroy!`). Silent failures are not allowed inside transactions because non-bang methods return `false` instead of rolling back.
- DB-level validations (NOT NULL, UNIQUE, CHECK) are the source of truth. Model validations duplicate them for friendly errors only.
- Money is stored as `integer` cents; never `float`.

## Extension Points

When adding a new business capability:

1. **No schema change required (the common case)** - add a new service object + a new serializer + a new controller. Models are not touched.
2. **New read view** - add a scope on the existing model *only* if it is a pure WHERE clause; otherwise build a query object in `app/queries/`.
3. **New schema** - extend the existing bounded context. A new entity outside the 15 must come with an ADR explaining why it cannot live in an existing context.
4. **New external integration** - wrap the client in `app/clients/`, mock it in tests via VCR/WebMock per [TDD Guide](./TDD_GUIDE.md#mocking-external-services), and call it only from a service object.

See the [Service Object pattern](#service-object-pattern) above for the canonical shape of the new service.

## API Documentation (Swagger / OpenAPI)

The HTTP surface is documented with **OpenAPI 3.0.1** and the **rswag** gem family. Documentation and tests are the same artefact: each request spec under `spec/requests/api/v1/` uses the rswag DSL (`path`, `get`, `response`, `run_test!`), which both asserts behaviour and emits OpenAPI fragments.

- **Generation**: `bundle exec rake rswag:specs:swaggerize` reads `spec/swagger_helper.rb` plus the request specs and writes the merged spec to `swagger/v1/swagger.yaml`. A hand-authored skeleton lives at the same path so the UI works before the first generation.
- **Runtime serving**:
  - `Rswag::Api::Engine` is mounted at `/api-docs` and serves the YAML file (`/api-docs/v1/swagger.yaml`).
  - `Rswag::Ui::Engine` is mounted at the same prefix and renders the interactive Swagger UI in the browser.
  - Mounts live in `config/routes.rb`; see also the reference at `config/routes/rswag.rb`.
- **Versioning** is preserved end to end: every documented operation requires the `Accept: application/vnd.dvdrental.v1+json` header. The path prefix `/api/v1/...` is for routing only; the version contract is the header.
- **Security**: a single `X-Tenant-Id` `apiKey` security scheme is declared in components. When token auth lands it will be added as a sibling `bearerAuth` scheme; see [docs/API_GUIDE.md](./API_GUIDE.md).

The OpenAPI surface is a first-class deliverable. A change to a controller or serializer that alters the response shape must be accompanied by an updated request spec and a regenerated `swagger/v1/swagger.yaml`.
