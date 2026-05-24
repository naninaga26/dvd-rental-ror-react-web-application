# Developer Guide

Operational handbook for working on the DVD Rental API. Read [CLAUDE.md](../CLAUDE.md) first; this guide expands on it. See also [Architecture](./ARCHITECTURE.md) and [TDD Guide](./TDD_GUIDE.md).

## Prerequisites

- **Ruby 4.0.5** - install via `rbenv` or `asdf`. Do not rely on system Ruby.
  ```bash
  rbenv install 4.0.5
  rbenv local 4.0.5
  ```
  or
  ```bash
  asdf install ruby 4.0.5
  asdf local ruby 4.0.5
  ```
- **Bundler** - matches the version pinned in `Gemfile.lock`:
  ```bash
  gem install bundler -v "$(tail -1 Gemfile.lock | tr -d ' ')"
  ```
- **SQLite 3** - present on macOS by default; install via `brew install sqlite` if missing.

## Initial Setup

```bash
bundle install
bin/rails db:prepare
bin/rails db:seed
```

`db:prepare` creates the DB if missing and runs migrations; safe to re-run. Seeds populate reference data (countries, languages, categories, sample films).

## Running the App

```bash
bin/dev          # preferred; starts web + solid_queue worker via Procfile.dev
# or
bin/rails s      # web only
```

Boot URL: `http://localhost:3000`. Send the version header on every request:

```bash
curl -H 'Accept: application/vnd.dvdrental.v1+json' http://localhost:3000/films
```

## Common Tasks

```bash
# Generate a service object
bin/rails g service ApplyRefund
# -> app/services/apply_refund_service.rb
# -> spec/services/apply_refund_service_spec.rb

# Run a single spec
bundle exec rspec spec/services/checkout_rental_service_spec.rb

# Run a single example by line
bundle exec rspec spec/services/checkout_rental_service_spec.rb:42

# Lint (auto-correct)
bundle exec rubocop -A

# Security scans
bundle exec brakeman --no-pager
bundle exec bundler-audit check --update
```

## Working with the API documentation

The OpenAPI document is generated from the rswag request specs in `spec/requests/api/v1/`. Tests and docs are the same source.

```bash
# Regenerate swagger/v1/swagger.yaml from the request specs.
bundle exec rake rswag:specs:swaggerize

# Or — run the rswag request specs without regenerating the doc:
bundle exec rspec spec/requests/api/v1
```

Browse the interactive UI:

```
http://localhost:3000/api-docs
```

The YAML file is served directly at `http://localhost:3000/api-docs/v1/swagger.yaml`. See [docs/API_GUIDE.md](./API_GUIDE.md) for the consumer-facing contract.

### Adding a new path

1. Create a request spec under `spec/requests/api/v1/<resource>_spec.rb` and `require "swagger_helper"`.
2. Wrap the operation in the rswag DSL — see existing files for the shape:
   ```ruby
   path "/api/v1/widgets" do
     get "Lists widgets" do
       tags "Widgets"
       produces "application/vnd.dvdrental.v1+json"
       header "Accept", "application/vnd.dvdrental.v1+json", required: true

       response "200", "widgets returned" do
         schema type: :object, properties: { data: { type: :array } }
         run_test!
       end
     end
   end
   ```
3. Add or update the resource schema in `spec/swagger_helper.rb` under `components.schemas`.
4. Run `bundle exec rake rswag:specs:swaggerize` and commit the regenerated `swagger/v1/swagger.yaml` alongside the spec.

## Modern Ruby Idioms Required in This Codebase

These are not suggestions. PRs that do not use these constructs where applicable will be sent back.

### Endless methods (single-expression methods)

```ruby
class Customer < ApplicationRecord
  def full_name = "#{first_name} #{last_name}"
  def blocked?  = activebool == false
end
```

### Shorthand hash keys

```ruby
name  = "Drama"
slug  = "drama"
Category.create!(name:, slug:)   # not { name: name, slug: slug }
```

### Pattern matching against service results

```ruby
case CheckoutRentalService.call(customer_id:, inventory_id:, staff_id:)
in { success?: true, data: { rental: } }
  render json: RentalSerializer.new(rental).serialize, status: :created
in { success?: false, error_code: :inventory_unavailable }
  render json: { error_code: :inventory_unavailable }, status: :conflict
in { success?: false, error_code: :customer_blocked }
  render json: { error_code: :customer_blocked }, status: :forbidden
end
```

### Safe navigation and `Hash#dig`

```ruby
customer&.address&.city&.country&.name
payload.dig(:rental, :inventory, :film_id)
```

### `Data.define` for value objects

```ruby
Money = Data.define(:amount, :currency) do
  def to_s = format("%.2f %s", amount / 100.0, currency)
end

Money.new(amount: 499, currency: "USD").to_s  # => "4.99 USD"
```

### The `it` implicit block parameter (Ruby 3.4+)

```ruby
[1, 2, 3].map { it * 2 }                       # => [2, 4, 6]
films.select { it.rating == "PG" }
```

Use `it` only for single-arg, short blocks. Reach for an explicit name when the block is non-trivial.

### Rightward assignment

```ruby
JSON.parse(body) => { "rental_id" => Integer => rental_id }
RentalReturnService.call(rental_id:)
```

### `Array#intersect?` and `Hash#except`/`Hash#slice`

```ruby
return failure(:role_conflict) if user.roles.intersect?(%w[staff customer])

params.except(:tenant_id, :created_at)
attributes.slice(:first_name, :last_name, :email)
```

## Code Style Rules (SonarQube-aligned)

| Rule | Threshold | Why |
| --- | --- | --- |
| Method length | <= 15 lines | Forces decomposition; long methods hide branching complexity. |
| Class length | <= 200 lines | Long classes accrete responsibilities; split by collaborator. |
| Cognitive complexity | <= 15 per method | Measures *understandability*, not just branches; the real readability ceiling. |
| Cyclomatic complexity | <= 10 | Caps independent paths; correlates with test count needed. |
| Parameter count | <= 4 | Use keyword args or a `Params`/`Data.define` object beyond 4. |
| No magic numbers | All numeric literals (except 0/1) -> named constant | Numbers without names are unsearchable and undocumented. |
| No duplicated literals | 3+ uses -> constant | Renames become safe; typos in one copy stop being silent bugs. |
| No commented-out code | 0 lines | Git remembers; comments rot. Delete it. |
| No empty rescue blocks | 0 occurrences | Swallowed exceptions are debugger-hostile; rescue specific, log, re-raise. |
| Bang methods inside transactions | Mandatory | Non-bang variants return `false` and **do not** roll back. |
| Specific exception classes | Always | `raise SomethingSpecificError` - never `raise "string"` or bare `raise`. |

## Security Checklist

- **Mass assignment** - controllers must call `params.require(:resource).permit(...)`. No `params.to_unsafe_h`.
- **Parameterized queries** - never interpolate user input into `where`:
  ```ruby
  # WRONG
  Customer.where("email = '#{params[:email]}'")
  # RIGHT
  Customer.where(email: params[:email])
  # RIGHT (raw SQL when truly needed)
  Customer.where("email = ?", params[:email])
  ```
- **Tenant scoping** - every query starts at `Current.tenant.<association>`. Code review rejects `Model.where(...)` without a tenant boundary.
- **Secrets** - `Rails.application.credentials` only. Never commit `.env` or hard-coded tokens.
- **Dependency hygiene** - `brakeman` and `bundler-audit` must pass in CI; both run on every PR.
- **Authentication tokens** - validated in `ApplicationController`; tokens never logged (filter via `Rails.application.config.filter_parameters`).

## Git Workflow

- **Trunk-based** on `main`. No long-lived feature branches.
- Branch names: `feat/<short-slug>`, `fix/<short-slug>`, `refactor/<short-slug>`.
- **Conventional Commits** for messages:
  - `feat: add late-fee sweep job`
  - `fix: reject negative rental duration`
  - `refactor: extract payment authorisation client`
  - `test:`, `docs:`, `chore:` as needed.
- PRs must include:
  - A failing-then-passing test for the change (see [TDD Guide](./TDD_GUIDE.md)).
  - Green CI: rspec, rubocop, brakeman, bundler-audit.
  - A description that names the affected service object(s) and bounded context.
- Squash-merge into `main`. The squash commit message is the PR title in conventional-commit form.

## Troubleshooting

### Bundler permission errors

Symptoms: `Errno::EACCES` when running `bundle install`, complaints about `/Library/Ruby/Gems`.

Cause: you are using the system Ruby instead of your version manager.

Fix:
```bash
which ruby            # must point inside ~/.rbenv or ~/.asdf
rbenv local 4.0.5     # or: asdf local ruby 4.0.5
gem env home          # must NOT be /Library/Ruby/...
bundle install        # no sudo, ever
```

If you absolutely cannot use a version manager, fall back to user install:
```bash
bundle config set --local path 'vendor/bundle'
bundle install
```

### SQLite locking

Symptoms: `SQLite3::BusyException: database is locked`.

- SQLite serialises writers. Long-running transactions block other writers.
- Keep `ActiveRecord::Base.transaction` blocks short; do **not** perform HTTP I/O inside them.
- Background jobs (`solid_queue`) and the web process share the DB; if a job holds a write lock during a long loop, tighten the transaction boundary or batch the work.
- For development only, you can bump `timeout` in `config/database.yml` (`timeout: 5000`), but the real fix is shorter transactions.

### Spec database drift

```bash
bin/rails db:test:prepare
```

Re-applies the schema to the test DB without dropping data in development.
