# COMMANDS.md — Full CLI Reference

Every command you'll need day-to-day on this Rails 8.1 + SQLite + Solid Queue project. For the short-form table, see [the README](../README.md). This document is the full reference with flags, examples, and recipes.

All commands assume the working directory is the project root (`dvd_rental/`).

## Setup (one-time)

```bash
# 1. Install Ruby 4.0.5 (use rbenv or asdf — avoid Homebrew system Ruby)
rbenv install 4.0.5
rbenv local 4.0.5

# 2. Install bundler
gem install bundler

# 3. Install project gems
bundle install

# 4. Database — create + load schema + seed
bin/rails db:prepare
```

If `bundle install` fails with `PermissionError`:
```bash
bundle config set --local path 'vendor/bundle'
bundle install
```

## Bundler Configuration

By default, `bundle install` extracts gems into a system-level path (e.g. `/usr/local/lib/ruby/gems/...`), which requires write access you may not have. The fix is to scope gems to the project under `vendor/bundle/`.

### Install gems into `vendor/bundle`
```bash
# 1. Configure bundler to use the project-local path
bundle config set --local path 'vendor/bundle'

# 2. Install
bundle install

# 3. Verify it landed in the right place
ls vendor/bundle/ruby/        # should show "4.0.0/" with installed gems inside
bundle config path            # should print: path = "vendor/bundle" (local)
```

### Make sure `vendor/bundle` is gitignored
```bash
# Check first
grep -E "^/?vendor/bundle" .gitignore || echo "/vendor/bundle" >> .gitignore
```
The Rails 8 default `.gitignore` already excludes `vendor/` — verify with `cat .gitignore | grep vendor`.

### Bundler config recipes
```bash
bundle config list                                # show all current settings
bundle config get path                            # just the path setting
bundle config unset path --local                  # revert to global default
bundle config set --local without 'production'    # skip production gems in dev
bundle config set --local jobs 4                  # parallel install (faster on multi-core)
bundle config set --local retry 3                 # retry transient network failures
```

### Flag reference
| Flag | Effect |
|---|---|
| `set` | Add or change a config value |
| `unset` | Remove a config value |
| `--local` | Stored in `.bundle/config` inside the project (per-project) — preferred |
| (no `--local`) | Stored in `~/.bundle/config` (affects every project on your machine) |
| `--global` | Explicit global form — affects every project |
| `path 'vendor/bundle'` | Where `bundle install` extracts gems |

After these commands, every subsequent `bundle install`, `bundle exec rspec`, `bundle exec rubocop`, etc. uses the project-local gems and never touches the system Ruby. Confirm with:
```bash
bundle exec rails -v          # Rails 8.1.3
```

## Run the Application

```bash
bin/dev                          # full stack: Rails server + Solid Queue worker (via Procfile.dev)
bin/rails server                 # just Rails (alias: bin/rails s)
bin/rails s -p 4000              # custom port
bin/rails s -b 0.0.0.0           # bind all interfaces (useful in Docker / LAN testing)
bin/rails s -e production        # boot a different environment locally
```

Solid Queue worker can also run standalone:
```bash
bin/jobs                         # process background jobs only
bin/jobs --queues=mailers        # restrict to one queue
```

## Database

### Migrations
```bash
bin/rails db:migrate                   # apply all pending migrations
bin/rails db:migrate VERSION=20260524120000    # migrate up/down to a specific version
bin/rails db:migrate:status            # show each migration with up/down state
bin/rails db:migrate:up VERSION=...    # apply just one
bin/rails db:migrate:down VERSION=...  # revert just one
bin/rails db:rollback                  # undo the most recent migration
bin/rails db:rollback STEP=3           # undo the last 3
bin/rails db:migrate:redo              # rollback + migrate the latest one (good for editing)
```

### Schema & seeding
```bash
bin/rails db:schema:load               # load db/schema.rb into a fresh DB (no migrations)
bin/rails db:schema:dump               # write current DB structure to db/schema.rb
bin/rails db:seed                      # run db/seeds.rb
bin/rails db:setup                     # create + schema:load + seed
bin/rails db:prepare                   # idempotent setup (create+migrate if needed, then seed)
bin/rails db:reset                     # drop + setup (DESTRUCTIVE)
bin/rails db:drop                      # drop the database
bin/rails db:create                    # create the database
```

### SQLite shell
```bash
bin/rails dbconsole                    # SQLite REPL on the current env's DB
sqlite3 storage/development.sqlite3    # direct
```

## Generators

Generators scaffold files following Rails + project conventions. Use them — they reduce hand-written boilerplate.

```bash
# Migration only
bin/rails g migration AddRatingToFilms rating:string
bin/rails g migration CreateReviews customer:references film:references body:text rating:integer
bin/rails g migration AddIndexOnEmailToCustomers email:string:uniq

# Model (migration + model + factory stub + spec)
bin/rails g model Review customer:references film:references body:text rating:integer

# Controller (with optional actions)
bin/rails g controller Api::V1::Reviews index show create

# Service (this project's custom convention — author the file by hand under app/services/)
# See docs/ARCHITECTURE.md for the service-object contract.

# Job
bin/rails g job ReviewModeration

# Mailer
bin/rails g mailer RentalConfirmation rented returned

# RSpec resource (model + spec + factory)
bin/rails g rspec:model Review
bin/rails g rspec:request Api::V1::Reviews
```

### Undo a generator
```bash
bin/rails destroy model Review               # removes the files the generator created
bin/rails destroy migration AddRatingToFilms
```

## Inspect API Endpoints

```bash
bin/rails routes                              # every route, sorted by helper
bin/rails routes -c Api::V1::FilmsController  # filter by controller
bin/rails routes -g "api/v1"                  # grep route patterns
bin/rails routes --expanded                   # vertical format (easier to scan when wide)
bin/rails routes | grep -E "POST|PATCH"       # only mutating routes
```

In the browser (dev only):
- `http://localhost:3000/rails/info/routes` — searchable route browser
- `http://localhost:3000/rails/info/properties` — environment dump
- `http://localhost:3000/api-docs` — Swagger UI (the public v1 API)

To regenerate the Swagger doc from request specs:
```bash
bundle exec rake rswag:specs:swaggerize
```

## Rails Console

```bash
bin/rails console                  # alias: bin/rails c
bin/rails c --sandbox              # all DB writes roll back when you exit — safe to poke prod data
bin/rails c -e production          # production env locally (uses prod DB if configured locally)
bin/rails c -e test                # boot under test env
```

Useful inside the console:
```ruby
# Reload changed code without restarting
reload!

# Explore relations
Film.count
Film.where("title LIKE ?", "A%").pluck(:title, :rental_rate)
Film.includes(:language, :categories).first   # avoid N+1

# Exercise a service end-to-end
CheckoutRentalService.call(customer_id: 1, inventory_id: 1, staff_id: 1)

# Inspect routes from inside the console
app.api_v1_films_path
app.api_v1_film_path(1)
Rails.application.routes.url_helpers.api_v1_films_url(host: "localhost:3000")

# Run SQL directly
ActiveRecord::Base.connection.execute("SELECT COUNT(*) FROM payments").to_a

# Enqueue a job manually
RentalConfirmationJob.perform_later(1)

# Wipe a specific record without callbacks (avoid in prod)
Customer.find(42).destroy
```

## Testing

```bash
bundle exec rspec                                       # all specs
bundle exec rspec spec/services/                        # one directory
bundle exec rspec spec/services/checkout_rental_service_spec.rb        # one file
bundle exec rspec spec/services/checkout_rental_service_spec.rb:42     # one example (by line)
bundle exec rspec -e "rolls back when payment fails"    # filter by description
bundle exec rspec --fail-fast                           # stop on first failure
bundle exec rspec --tag focus                           # run only examples tagged :focus
bundle exec rspec --format documentation                # verbose output
```

### Coverage
SimpleCov writes to `coverage/index.html` after the suite finishes — open it in a browser.

### Swagger from specs
```bash
bundle exec rake rswag:specs:swaggerize     # writes swagger/v1/swagger.yaml
```

## Code Quality

```bash
bundle exec rubocop                          # lint
bundle exec rubocop -A                       # autofix safe corrections
bundle exec rubocop --only Layout            # one cop department
bundle exec rubocop app/services/            # one directory
bundle exec rubocop --auto-gen-config        # generate a TODO file for existing offenses
```

## Security

```bash
bundle exec brakeman                         # static security scan
bundle exec brakeman -A                      # include all checks
bundle exec brakeman --no-pager              # don't paginate output
bundle exec bundler-audit check --update     # check gem CVEs (refresh advisory DB first)
```

## Background Jobs (Solid Queue)

```bash
bin/jobs                                     # start the worker
bin/jobs --queues=default,mailers            # restrict to specific queues

# In the console
RentalConfirmationJob.perform_later(rental_id)
RentalConfirmationJob.perform_now(rental_id)        # synchronous, bypasses queue
SolidQueue::Job.count                                # how many jobs are persisted
SolidQueue::FailedExecution.count                    # how many have failed
```

## Logs & Diagnostics

```bash
tail -f log/development.log                  # tail dev log
tail -f log/test.log                         # test log (often clearer than RSpec output)
bin/rails about                              # versions of every component
bin/rails runner "puts Rails.env"            # run a one-liner in the app's context
bin/rails runner "puts Film.column_names"
```

## Deployment (Kamal)

```bash
bin/kamal setup                              # first-time host setup
bin/kamal deploy                             # deploy the current branch
bin/kamal rollback                           # roll back to the previous release
bin/kamal app logs -f                        # tail production logs
bin/kamal console                            # rails console against the running container
```

## Common Recipes

### Add a new resource end-to-end
```bash
# 1. Migration + model + factory + spec
bin/rails g model Review customer:references film:references body:text rating:integer

# 2. Edit the migration if needed (add indexes, defaults), then:
bin/rails db:migrate

# 3. Add controller + routes
bin/rails g controller Api::V1::Reviews index show create
# then edit config/routes.rb to add `resources :reviews, only: [:index, :show, :create]` under api/v1

# 4. Add an Alba serializer in app/serializers/review_serializer.rb

# 5. Add a service for any business logic
# Hand-author app/services/submit_review_service.rb following the contract in ARCHITECTURE.md

# 6. Write specs for model, service, and request

# 7. Confirm
bundle exec rubocop -A && bundle exec rspec
```

### Reset everything (development)
```bash
bin/rails db:drop db:create db:migrate db:seed
```

### Recover from a corrupt SQLite file
```bash
rm storage/development.sqlite3
bin/rails db:prepare
```

### Profile a slow endpoint
```bash
# In rails_helper.rb or development.rb add:
#   config.log_level = :debug
# Then in console:
ActiveRecord::Base.logger = Logger.new(STDOUT)
# All SQL prints inline. Look for repeated SELECTs (N+1) or missing indexes.
```

### Check what gem versions are actually installed
```bash
bundle info rails
bundle outdated
bundle pristine                              # rebuild gems from cache if corrupted
```

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| `Bundler::PermissionError` writing to `/usr/local/lib/ruby/gems/...` | Homebrew system Ruby + global gem install | Use rbenv/asdf, or `bundle config set --local path 'vendor/bundle'` |
| `cannot load such file -- .../bundler-X.Y.Z/exe/bundle` | Stale bundler after a Ruby upgrade | `gem install bundler` |
| `SQLite3::BusyException: database is locked` | Two writers to SQLite at once | Avoid parallel test workers; or switch to PostgreSQL |
| `ActiveRecord::PendingMigrationError` | Migrations not run after a pull | `bin/rails db:migrate` |
| Routes change not taking effect | Server cached old routes | Restart `bin/dev`; or `reload!` in console |
| `Webrick has been removed` errors | Wrong server gem | This project uses Puma — confirm `gem "puma"` is in Gemfile |

For everything else, see [DEVELOPER_GUIDE.md](DEVELOPER_GUIDE.md#troubleshooting).
