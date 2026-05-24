# TDD Guide

How we test the DVD Rental API. Read [CLAUDE.md](../CLAUDE.md) first; this guide expands its **Testing Requirements** section. Companion docs: [Architecture](./ARCHITECTURE.md), [Developer Guide](./DEVELOPER_GUIDE.md).

## TDD Philosophy Here

- **Red - Green - Refactor.** Write the failing test first, make it pass with the smallest change, then refactor with the test as a safety net.
- **Outside-in for services.** Start at the request spec or service spec describing the desired behaviour; let it pull new collaborators into existence.
- **Inside-out for models.** Drive small invariants (validations, scopes, simple methods) from the model spec.
- **Behaviour over implementation.** Tests describe what the system does for a caller, not which private methods it happens to call.
- Every PR adds at least one test that fails on `main` and passes on the branch.

## Test Stack

- **RSpec** - test runner and DSL.
- **FactoryBot** - object construction.
- **DatabaseCleaner** - per-example DB truncation/transaction strategy.
- **VCR** + **WebMock** - HTTP mocking. VCR for record-once cassettes, WebMock for surgical stubs.
- **SimpleCov** - coverage reporting.
- **Capybara is NOT used.** This is an API-only app; request specs cover the HTTP layer.

## Folder Layout

```
spec/
  models/         # one file per model: associations, validations, scopes
  services/       # one file per service object; the bulk of the suite
  requests/       # HTTP-level specs (NOT spec/controllers/)
  factories/      # one file per model, FactoryBot definitions
  support/        # shared contexts, custom matchers, test helpers
  rails_helper.rb
  spec_helper.rb
```

`spec/controllers/` is forbidden - controller specs are deprecated for API apps and bypass the routing/middleware stack we actually run in production.

## The Service Object Test Template

Service specs are the centre of gravity. A complete spec covers: happy path, every failure branch, transactional rollback, and background-job enqueuing.

```ruby
# spec/services/checkout_rental_service_spec.rb
require "rails_helper"

RSpec.describe CheckoutRentalService do
  let(:tenant)    { create(:tenant) }
  let(:customer)  { create(:active_customer, tenant:) }
  let(:inventory) { create(:available_inventory, tenant:) }
  let(:staff)     { create(:staff, tenant:) }

  around do |example|
    Current.set(tenant:) { example.run }
  end

  describe ".call" do
    subject(:result) do
      described_class.call(
        customer_id:  customer.id,
        inventory_id: inventory.id,
        staff_id:     staff.id
      )
    end

    context "happy path" do
      it "succeeds and returns the new rental" do
        expect(result).to be_success
        expect(result.data[:rental]).to be_persisted
        expect(result.data[:rental].customer).to eq(customer)
      end

      it "enqueues the confirmation job" do
        expect { result }
          .to have_enqueued_job(RentalConfirmationJob)
          .with(an_instance_of(Integer))
      end
    end

    context "when inventory is unavailable" do
      let(:inventory) { create(:rented_out_inventory, tenant:) }

      it "fails with :inventory_unavailable" do
        expect(result).to be_failure
        expect(result.error_code).to eq(:inventory_unavailable)
      end

      it "does not create a rental (rollback)" do
        expect { result }.not_to change(Rental, :count)
      end

      it "does not enqueue the confirmation job" do
        expect { result }.not_to have_enqueued_job(RentalConfirmationJob)
      end
    end

    context "when the customer is blocked" do
      let(:customer) { create(:blocked_customer, tenant:) }

      it "fails with :customer_blocked" do
        expect(result).to be_failure
        expect(result.error_code).to eq(:customer_blocked)
      end

      it "rolls back any partial writes" do
        expect { result }.not_to change(Rental, :count)
      end
    end
  end
end
```

Key points:

- Test the result *object*, not internal state.
- Each failure branch gets its own `context` with a one-sentence description.
- Rollback is asserted by checking row counts did not change.
- Job enqueuing uses `have_enqueued_job`, configured via `ActiveJob::TestHelper`.

## Model Spec Template

Models are skinny, so their specs are short. Cover associations, DB-backed validations, and scopes. Write the matchers by hand in the shoulda-matchers style; do **not** depend on the gem.

```ruby
# spec/models/film_spec.rb
require "rails_helper"

RSpec.describe Film do
  describe "associations" do
    it "has many film_categories" do
      assoc = described_class.reflect_on_association(:film_categories)
      expect(assoc.macro).to eq(:has_many)
    end

    it "has many categories through film_categories" do
      assoc = described_class.reflect_on_association(:categories)
      expect(assoc.options[:through]).to eq(:film_categories)
    end
  end

  describe "validations" do
    subject(:film) { build(:film) }

    it "requires a title" do
      film.title = nil
      expect(film).not_to be_valid
      expect(film.errors[:title]).to include("can't be blank")
    end
  end

  describe ".by_rating" do
    let!(:pg)  { create(:film, rating: "PG") }
    let!(:r)   { create(:film, rating: "R") }

    it "returns only films with the requested rating" do
      expect(described_class.by_rating("PG")).to contain_exactly(pg)
    end
  end
end
```

## Request Spec Template

Request specs hit the full Rack stack. They are the only place we assert HTTP status codes, headers, and response shape.

```ruby
# spec/requests/rentals_spec.rb
require "rails_helper"

RSpec.describe "POST /rentals" do
  let(:tenant)    { create(:tenant) }
  let(:customer)  { create(:active_customer, tenant:) }
  let(:inventory) { create(:available_inventory, tenant:) }
  let(:staff)     { create(:staff, tenant:) }

  let(:headers) do
    {
      "Accept"        => "application/vnd.dvdrental.v1+json",
      "Content-Type"  => "application/json",
      "X-Tenant-Key"  => tenant.api_key
    }
  end

  let(:payload) do
    { rental: { customer_id: customer.id, inventory_id: inventory.id, staff_id: staff.id } }
  end

  it "returns 201 with the rental payload" do
    post "/rentals", params: payload.to_json, headers: headers

    expect(response).to have_http_status(:created)
    expect(response.parsed_body).to match(
      "rental" => a_hash_including(
        "id"           => kind_of(Integer),
        "customer_id"  => customer.id,
        "inventory_id" => inventory.id,
        "rental_date"  => kind_of(String)
      )
    )
  end

  it "returns 409 when inventory is unavailable" do
    create(:rental, inventory:, return_date: nil)

    post "/rentals", params: payload.to_json, headers: headers

    expect(response).to have_http_status(:conflict)
    expect(response.parsed_body).to include("error_code" => "inventory_unavailable")
  end
end
```

## Swagger-driven request specs (rswag)

Request specs under `spec/requests/api/v1/` use the **rswag** DSL so each example serves double duty: it asserts HTTP behaviour **and** emits a fragment of the OpenAPI 3.0.1 document. The merged result is written to `swagger/v1/swagger.yaml` by `bundle exec rake rswag:specs:swaggerize`.

Anatomy of an rswag spec — the `path`/`<verb>`/`response`/`run_test!` skeleton:

```ruby
# spec/requests/api/v1/films_spec.rb
require "swagger_helper"

RSpec.describe "Films API", type: :request do
  path "/api/v1/films" do
    get "Lists films" do
      tags "Films"
      produces "application/vnd.dvdrental.v1+json"
      header "Accept", "application/vnd.dvdrental.v1+json", required: true
      parameter name: :page, in: :query, type: :integer, required: false

      response "200", "films returned" do
        schema type: :object,
               properties: {
                 data: { type: :array, items: { "$ref" => "#/components/schemas/Film" } }
               }

        let(:page) { 1 }
        before { create_list(:film, 3) }

        run_test! do |response|
          body = JSON.parse(response.body)
          expect(body["data"].length).to be >= 3
        end
      end
    end
  end
end
```

Conventions in this codebase:

- Reusable shapes (`Film`, `Rental`, `Payment`, `Error`) are defined once in `spec/swagger_helper.rb` under `components.schemas`. Reference them with `"$ref" => "#/components/schemas/Film"`.
- Every operation declares the version header (`Accept: application/vnd.dvdrental.v1+json`) as a required `header` — the API enforces it, so the docs must too.
- `let(:<param_name>)` blocks bind the request parameters declared via `parameter name: :<param_name>`. The block name **must match** the parameter name.
- Use `run_test!` for the standard "issue the request, assert the documented status" path; pass a block to it when you need additional assertions on the response body.
- Failure branches (`response "422"`, `response "404"`) get their own block — each `response` is documented in the spec as a separate example of the same operation.

Run them like any other request spec:

```bash
bundle exec rspec spec/requests/api/v1
bundle exec rake rswag:specs:swaggerize   # regenerate swagger/v1/swagger.yaml
```

## Factories

- One factory file per model under `spec/factories/`.
- Use `sequence` for any field with a `UNIQUE` constraint.
- Use **traits** for variants; do not duplicate factories.

```ruby
# spec/factories/customers.rb
FactoryBot.define do
  factory :customer do
    association :tenant
    association :store
    association :address
    sequence(:email)      { it && "customer#{it}@example.com" }
    sequence(:first_name) { it && "First#{it}" }
    sequence(:last_name)  { it && "Last#{it}" }
    activebool            { true }

    trait :active_customer do
      activebool { true }
    end

    trait :blocked_customer do
      activebool { false }
    end
  end
end
```

```ruby
# spec/factories/rentals.rb
FactoryBot.define do
  factory :rental do
    association :tenant
    association :customer
    association :inventory
    association :staff
    rental_date { Time.current }

    trait :returned_rental do
      return_date { Time.current + 3.days }
    end
  end
end
```

## Mocking External Services

- **VCR cassettes** for whole-flow integrations (Stripe charge, shipping label):
  ```ruby
  it "authorises the payment", :vcr do
    PaymentAuthorisationService.call(rental_id: rental.id)
    expect(rental.reload.payments).to be_present
  end
  ```
  Cassettes live in `spec/cassettes/` and are checked in. Re-record with `VCR_RECORD=new_episodes`.
- **WebMock stubs** for direct, surgical control:
  ```ruby
  stub_request(:post, "https://api.stripe.com/v1/charges")
    .to_return(status: 200, body: { id: "ch_test", status: "succeeded" }.to_json)
  ```
- **Never hit a real third-party API in tests.** WebMock is configured to raise on unstubbed requests. CI runs offline.

## Coverage Expectations

- **>= 90% line coverage on `app/services/`.** Tracked via SimpleCov; the CI job fails below the threshold.
- **100% on critical paths**: payments, rentals (checkout + return), tenant-resolution code. Treat these as non-negotiable.
- Coverage is a floor, not a goal. Hitting 100% with assertions that test nothing is worse than 80% with sharp assertions.

## What NOT to Test

- **The Rails framework.** Do not write a test that exercises `validates :name, presence: true` purely to confirm Rails honours it. Rails owns that. Test the *behaviour your domain depends on* - e.g. "creating a customer without an email returns a 422 with `email_required`".
- **Private methods directly.** They are an implementation detail of the public API; refactoring should not break tests. Drive coverage through the `.call` entry point.
- **Generated code, migrations, seed scripts.** Smoke-test by booting the app; do not unit-test them.
- **Constants.** A spec that asserts `MAX_RENTAL_DAYS == 14` is a tautology.

## Anti-Patterns to Avoid

- **`before(:all)`** - leaks state between examples; replaces test isolation with order-dependence. Use `before(:each)` (the default) or `let`/`let!`.
- **Shared mutable globals.** Class variables, `$globals`, memoised constants tweaked at runtime. Each example must start from a clean slate.
- **Time-dependent tests without `travel_to`/Timecop.** Use ActiveSupport's `travel_to` to freeze time:
  ```ruby
  it "computes a 3-day rental window" do
    travel_to Time.zone.local(2026, 5, 24, 10, 0, 0) do
      result = CheckoutRentalService.call(...)
      expect(result.data[:rental].due_date).to eq(Time.zone.local(2026, 5, 27, 10, 0, 0))
    end
  end
  ```
- **Asserting on instance variables.** `service.instance_variable_get(:@foo)` couples tests to internals and is a refactor blocker. Assert on the result object.
- **Excessive mocking of the system under test.** Mock collaborators at the system boundary (HTTP, mailers), not internal classes you own.
- **Test interdependence.** No example may rely on another example having run first. The suite must pass under `--order random`.
