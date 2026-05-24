# CLAUDE.md — DVD-Rental API

## Project Overview
- **Purpose**: Multi-tenant DVD-rental commerce API (catalog, inventory, rentals, payments).
- **Tech Stack**: Ruby 4.0.5, Rails 8.1.3 (API mode), SQLite, Solid Queue / Solid Cache / Solid Cable, RSpec.
- **Architecture**: Skinny Models + Skinny Controllers + Service Objects. Header-versioned REST. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Core Commands
- Install: `bundle install`
- DB setup: `bin/rails db:prepare`
- Run app: `bin/dev`
- Test suite: `bundle exec rspec`
- Test single file: `bundle exec rspec spec/services/checkout_rental_service_spec.rb`
- Lint: `bundle exec rubocop -A`
- Security audit: `bundle exec brakeman` and `bundle exec bundler-audit`

## Architecture & Service Object Standards
- **Skinny Models**: associations, DB validations, simple scopes, enums only. No business logic, no external calls, no multi-model orchestration.
- **Skinny Controllers**: routing, param sanitization, HTTP serialization. Actions rarely exceed 5 lines.
- **Service Objects (The Rule)**: every business transaction, multi-model update, or external API interaction lives under `app/services/`.
- **Service Blueprint**:
  - Verb-named class: `CheckoutRentalService`, `ApplyRefundService`.
  - Uniform class-level `.call` entry point.
  - Return a result object: `success?`, `failure?`, `data`, `error_code`.
  - Wrap multi-record DB writes in `ActiveRecord::Base.transaction`.
  - Use bang methods (`save!`, `create!`, `update!`) inside transactions to trigger rollback.

## Modern Ruby Idioms (Ruby 3.x / 4.x — use these)
Prefer the newer form unless legibility suffers.

```ruby
# Endless method for single-expression logic
def full_name = "#{first_name} #{last_name}"
def total     = line_items.sum(&:amount)

# Shorthand hash literal — when key and local name match
user = { name:, email:, role: }                   # not { name: name, email: email, role: role }

# Pattern matching on service result shapes
case CheckoutRentalService.call(params)
in { success?: true, data: }       then render json: data, status: :created
in { error_code: :out_of_stock }   then render json: { error: "Unavailable" }, status: :conflict
in { error_code: }                 then render json: { error: error_code }, status: :unprocessable_entity
end

# Data.define for immutable value objects (replaces Struct in most cases)
Money = Data.define(:amount, :currency) do
  def to_s = "#{amount} #{currency}"
end

# `it` implicit block parameter (Ruby 3.4+) — use only when block body is one short expression
inventories.map { it.film_id }

# Safe navigation and Hash#dig — never chain `&&` checks
customer&.address&.city&.name
params.dig(:rental, :inventory_id)

# Rightward assignment for type-asserting destructuring
service_result => { data: { rental: } }

# Useful additions
[1,2,3].intersect?([3,4,5])                       # => true
params.except(:utm_source, :utm_medium)
params.slice(:title, :description)
```

## Code Quality Gates (SonarQube-aligned — enforced via RuboCop)
| Rule | Threshold | Rationale |
|---|---|---|
| Method length | ≤ 15 lines | Forces extraction; aids readability |
| Class length | ≤ 200 lines | Pressure toward single-responsibility |
| Cognitive complexity | ≤ 15 / method | Limits nested branches and conditionals |
| Cyclomatic complexity | ≤ 10 / method | Caps branch count |
| Parameter count | ≤ 4 | Beyond 4: use keyword args or a Params object |
| Magic numbers/strings | banned in logic | Extract to `CONSTANT` |
| Duplicated literal | banned at 3+ uses | DRY threshold |
| Commented-out code | banned | Delete; git remembers |
| Empty rescue | banned | Always specify the error class and handle it |
| Bare `raise` | banned | Always raise a specific error class |
| N+1 queries | banned | Use `includes`/`preload`/`eager_load`; Bullet in dev |

## Multi-Tenancy
- Always scope through `Current.tenant` (e.g., `Current.tenant.rentals`) to prevent cross-tenant leaks.
- Set `Current.tenant` in an `ApplicationController` `before_action` from the verified auth context — never from a request param directly.
- Background jobs receive the tenant id explicitly and re-establish `Current.tenant` in `perform`.

## Coding Guidelines
- **Syntax**: modern Ruby per the idioms above. Endless methods for one-liners. Shorthand hash keys. Pattern matching where it removes branching.
- **Side effects**: enqueue resource-heavy work (emails, webhooks, third-party syncing) to ActiveJob (Solid Queue). Never block the request thread.
- **Formatting**: indent private methods one level under `private`. RuboCop must pass with zero warnings (`rubocop-rails-omakase` is the base).

## API & Serialization Standards
- **REST**: strict RESTful URLs and verbs.
- **Versioning**: header-based — `Accept: application/vnd.dvdrental.v1+json`.
- **Serialization**: dedicated serializer classes (Alba). Never render models directly.

## Testing Requirements
- **Framework**: RSpec + FactoryBot + DatabaseCleaner. VCR/WebMock for HTTP.
- **Service Object Testing**: heavy unit-test coverage. Explicitly test the success branch, each failure branch, transaction rollback, and job enqueuing.
- **Coverage**: 90% line on services, 100% on payments + rentals critical paths.
- See [docs/TDD_GUIDE.md](docs/TDD_GUIDE.md) for templates.

## Reference Docs
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — system overview, domain map, service pattern, multi-tenancy, jobs.
- [docs/DEVELOPER_GUIDE.md](docs/DEVELOPER_GUIDE.md) — setup, modern Ruby idioms with examples, SonarQube quality table, security checklist, git workflow.
- [docs/TDD_GUIDE.md](docs/TDD_GUIDE.md) — RSpec templates, factories, mocking, coverage rules.
- [docs/printable-postgresql-sample-database-diagram.pdf](docs/printable-postgresql-sample-database-diagram.pdf) — source ER diagram.
