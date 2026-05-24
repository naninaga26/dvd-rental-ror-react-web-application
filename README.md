# DVD-Rental API

A multi-tenant Rails 8 API for a DVD-rental catalog, inventory, and rental/payment flow. Modeled on the classic PostgreSQL `dvdrental` sample schema (15 entities across Catalog, Inventory, People, and Transactions contexts).

## Stack
- **Ruby** 4.0.5
- **Rails** 8.1.3 (API mode)
- **Database** SQLite (development & production)
- **Background jobs** Solid Queue
- **Cache** Solid Cache
- **WebSockets** Solid Cable
- **Tests** RSpec + FactoryBot + DatabaseCleaner

## Prerequisites
- Ruby 4.0.5 — install via [rbenv](https://github.com/rbenv/rbenv) or [asdf](https://asdf-vm.com/) (avoid Homebrew's system Ruby to escape `sudo gem install` permission errors).
- Bundler — `gem install bundler`
- SQLite 3.8+ — usually preinstalled on macOS; `brew install sqlite` if missing.

## Setup
```bash
git clone <repo-url>
cd dvd_rental
bundle install
bin/rails db:prepare
bin/rails db:seed       # optional — loads sample data if seeds.rb is populated
```

## Run the Application
```bash
bin/dev                          # full dev stack (Rails server + Solid Queue worker via Procfile.dev)
bin/rails server                 # just the Rails server (alias: bin/rails s)
bin/rails server -p 4000         # custom port
bin/rails server -e production   # custom environment
```

Server starts at `http://localhost:3000`. All endpoints require the version header:
```
Accept: application/vnd.dvdrental.v1+json
```

Interactive API docs: `http://localhost:3000/api-docs`

## Database & Migrations
```bash
# First-time setup
bin/rails db:prepare                 # create + load schema + seed (idempotent)
bin/rails db:seed                    # run db/seeds.rb only

# Day-to-day
bin/rails db:migrate                 # apply pending migrations
bin/rails db:migrate:status          # list each migration with up/down state
bin/rails db:rollback                # undo the most recent migration
bin/rails db:rollback STEP=3         # undo the last 3
bin/rails db:reset                   # drop, recreate, schema:load, seed (destructive)

# Generate a new migration
bin/rails g migration AddRatingToFilms rating:string
bin/rails g migration CreateReviews customer:references film:references body:text
bin/rails g model Review customer:references film:references body:text   # model + migration + factory + spec
```

## Inspect API Endpoints
```bash
bin/rails routes                          # list every route
bin/rails routes | grep rentals           # filter by resource
bin/rails routes -c Api::V1::FilmsController   # only routes mapped to one controller
bin/rails routes -g "api/v1"              # only matching path pattern

# In the browser (better UX)
http://localhost:3000/rails/info/routes   # development-only route browser
http://localhost:3000/api-docs            # Swagger UI for the public v1 API
```

## Rails Console
```bash
bin/rails console                # interactive REPL with the app loaded (alias: bin/rails c)
bin/rails c --sandbox            # auto-rolls back any DB changes on exit (safe poking)
bin/rails c -e production        # production env (CAREFUL — uses real prod DB if local)
bin/rails dbconsole              # SQLite shell against the dev database
```

In console:
```ruby
Film.count                       # explore data
Film.includes(:language).first   # avoid N+1
CheckoutRentalService.call(customer_id: 1, inventory_id: 1, staff_id: 1)
reload!                          # reload changed Ruby files without restarting
```

## Testing
| Task | Command |
|---|---|
| Run all specs | `bundle exec rspec` |
| Run one file | `bundle exec rspec spec/services/checkout_rental_service_spec.rb` |
| Run one example | `bundle exec rspec spec/services/checkout_rental_service_spec.rb:42` |
| Generate Swagger from request specs | `bundle exec rake rswag:specs:swaggerize` |

## Code Quality & Security
| Task | Command |
|---|---|
| Lint + autofix | `bundle exec rubocop -A` |
| Static security scan | `bundle exec brakeman` |
| Gem vulnerability scan | `bundle exec bundler-audit check --update` |

## Other Useful Commands
| Task | Command |
|---|---|
| Install gems | `bundle install` |
| List Rake tasks | `bin/rails -T` |
| Boot a Rails task | `bin/rails about` |
| Tail dev log | `tail -f log/development.log` |
| Stop Solid Queue worker | `Ctrl-C` in the `bin/dev` terminal |

See [docs/COMMANDS.md](docs/COMMANDS.md) for the full command reference with flags, examples, and recipes.

## Project Layout
```
app/
  controllers/      # skinny — params + serialize + dispatch to service
  models/           # skinny — associations, validations, scopes, enums
  services/         # business transactions (verb-named, .call entry point)
  serializers/      # Alba serializers — never render models directly
  jobs/             # ActiveJob workers for async work
config/             # routes, environments, credentials
db/migrate/         # 16 migrations covering the 15-entity schema
docs/               # architecture, developer, TDD guides + ER diagram
spec/               # rspec tests
```

## Documentation
- **[CLAUDE.md](CLAUDE.md)** — coding standards, quality gates, modern Ruby idioms (source of truth for the AI assistant and humans alike).
- **[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)** — system overview, domain map (Catalog / Inventory / People / Transactions), service-object contract, multi-tenancy, background jobs.
- **[docs/DEVELOPER_GUIDE.md](docs/DEVELOPER_GUIDE.md)** — onboarding, modern Ruby idioms with examples, SonarQube-aligned quality table, security checklist, git workflow, troubleshooting.
- **[docs/TDD_GUIDE.md](docs/TDD_GUIDE.md)** — RSpec layout, service/model/request templates, factories, external-service mocking, coverage thresholds.
- **[docs/API_GUIDE.md](docs/API_GUIDE.md)** — base URL, version header, error envelope, pagination, filtering, curl samples.
- **[docs/COMMANDS.md](docs/COMMANDS.md)** — full CLI reference: server, migrations, generators, console, routes, testing, rswag, deployment.
- **[docs/printable-postgresql-sample-database-diagram.pdf](docs/printable-postgresql-sample-database-diagram.pdf)** — the ER diagram this schema is derived from.

## Troubleshooting
- **`Bundler::PermissionError` writing to `/usr/local/lib/ruby/gems/...`** — you're on Homebrew Ruby. Use rbenv/asdf, or scope bundler to the project: `bundle config set --local path 'vendor/bundle' && bundle install`. See [docs/COMMANDS.md → Bundler Configuration](docs/COMMANDS.md#bundler-configuration) for the full recipe.
- **`cannot load such file -- .../bundler-X.Y.Z/exe/bundle`** — stale bundler after a Ruby upgrade. Fix with `gem install bundler`.
- **SQLite locked errors in tests** — SQLite is single-writer; run RSpec without parallel workers, or migrate to PostgreSQL for high-concurrency testing.

## Contributing
1. Branch from `main` with a short, descriptive name (`feat/refund-flow`, `fix/rental-double-charge`).
2. Write failing tests first (see [TDD_GUIDE.md](docs/TDD_GUIDE.md)).
3. Implement until green, then `bundle exec rubocop -A && bundle exec rspec`.
4. Open a PR. CI runs RSpec, RuboCop, Brakeman, and bundler-audit on every push.
