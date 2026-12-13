# Octoi Backend

The Ruby on Rails JSON API backend for the **Octoi** event discovery and voting platform. It uses **Clerk** (`clerk-sdk-ruby`) for session JWT authentication, **Rails Event Store (`rails_event_store`)** and **Arkency Command Bus** (`Arkency::CommandBus`) for event-sourced voting (`1 vote per user per event`), and **Billetto API v3** for importing and syncing events.

## DEMO

[Screencast from 2026-12-04 15-45-37.webm](https://github.com/user-attachments/assets/8a2a68fe-c6c8-458d-8bc6-de46495a6d73)

## Repository

```bash
git clone git@github.com:nitanshu/Octoi.git
cd Octoi
```

## Features

* **Clerk Authentication (`ApplicationController`):** Verifies incoming `Authorization: Bearer <token>` headers, resolves `current_clerk_user_id` from verified session claims, and returns `401 Unauthorized` for unauthenticated requests.
* **Event Sourcing & CQRS (`AppCommandBus` & `RailsEventStore`):**
  * Dispatches `Commands::UpvoteEvent` and `Commands::DownvoteEvent` through `Arkency::CommandBus` to `Handlers::VoteEventHandler` (`#handles`) → `Services::VoteEvent`.
  * Loads `Aggregates::EventVote` from stream `EventVote$<event_id>$<clerk_user_id>` under a pessimistic `Event` row lock and optimistic `expected_version` retries to enforce toggle/switch rules, then publishes strict schema-validated facts (`Events::EventUpvoted`, `Events::EventDownvoted`, `Events::EventVoteRemoved`) with `stream_names`.
  * Wired per module via `Voting.subscriptions(event_store, command_bus)` and `EventVotes.subscriptions(event_store)`.
* **One Vote Per User Per Event (`EventVotesProjector`):**
  * Projects `EventUpvoted`, `EventDownvoted`, and `EventVoteRemoved` into `EventUserVote` (with a foreign key to `events` and a unique index on `[event_id, clerk_user_id]`).
  * Maintains aggregate counts (`upvotes_count`, `downvotes_count`) in `EventVoteCount` (with a foreign key to `events` and `total_votes_count` computed dynamically as `upvotes_count + downvotes_count`).
  * Includes `EventVotes::Rebuild` (`bin/rails event_votes:rebuild`) to replay RES history into the read models.
* **Billetto API v3 Integration (`Billetto::Client`, `Billetto::EventsService`, `Billetto::EventIngestor`):** Fetches organiser or public events from Billetto API v3, validates payloads via `Billetto::EventData`, and upserts them into local `Event` records.

## Prerequisites

* **Ruby** `3.4.13` (see `.ruby-version`) and **Bundler**
* **Rails** `8.1.x`
* **PostgreSQL** (`14+`, running locally — `config/database.yml` uses `octoi_development` and `octoi_test`)
* **Clerk Account:** A Secret Key (`sk_test_...` or `sk_live_...`) from the **same** Clerk application instance used by `octoi-frontend`
* **Billetto Account (Optional):** Public Key and Secret Key from Billetto API v3 if syncing external events
* **Node.js & Chrome (Optional):** Needed only if running the Capybara browser E2E specs against a sibling `../octoi-frontend` checkout

## Environment Variables

Create a `.env` file in the root of `Octoi` **before** running any `bin/rails` commands (Rails boot requires `CLERK_SECRET_KEY` in `config/initializers/clerk.rb`):

```dotenv
RAILS_ENV=development
PORT=3000
FRONTEND_ORIGIN=http://localhost:5173

# Required: Clerk Secret Key (must belong to the same Clerk instance as VITE_CLERK_PUBLISHABLE_KEY)
CLERK_SECRET_KEY=sk_test_your_clerk_secret_key_here

# Optional: Billetto API v3 credentials for syncing events
BILLETTO_API_BASE_URL=https://billetto.com/api/v3
BILLETTO_PUBLIC_KEY=your_billetto_public_key
BILLETTO_SECRET_KEY=your_billetto_secret_key
```

### Alignment With Frontend

| Variable | Backend (`.env`) | Frontend Counterpart | Notes |
| :--- | :--- | :--- | :--- |
| **API Port & Host** | `PORT=3000` | `VITE_API_BASE_URL=http://localhost:3000` | React client sends requests here |
| **Clerk App** | `CLERK_SECRET_KEY` | `VITE_CLERK_PUBLISHABLE_KEY` | Must belong to the same Clerk project |
| **CORS Origin** | `FRONTEND_ORIGIN=http://localhost:5173` | Frontend dev server URL | Permits cross-origin requests and `Authorization` header |

## Project Structure

```text
Octoi/
├── .env                                    # Local environment variables (gitignored)
├── .env.example                            # Example environment variable keys
├── Gemfile
├── config/
│   ├── initializers/
│   │   ├── clerk.rb                        # Clerk SDK configuration
│   │   ├── cors.rb                         # Rack::Cors rules for /api/*
│   │   └── rails_event_store.rb            # Event store & module subscriptions
│   └── routes.rb                           # /up, /res (dev), /api/events & vote routes
├── app/
│   ├── controllers/
│   │   ├── application_controller.rb       # Clerk JWT verification & current_clerk_user_id
│   │   ├── concerns/api/event_voting.rb    # Shared vote command execution & serialization
│   │   └── api/
│   │       ├── events_controller.rb        # GET /api/events
│   │       └── event_votes_controller.rb   # POST /api/events/:id/(upvote|downvote)
│   ├── domain/
│   │   ├── aggregates/event_vote.rb        # Event-sourced vote toggle/switch rules
│   │   ├── app_command_bus.rb              # Arkency::CommandBus wrapper with transaction
│   │   ├── command.rb
│   │   ├── commands/                       # UpvoteEvent, DownvoteEvent
│   │   ├── events/                         # EventVoteFact, EventUpvoted, EventDownvoted, EventVoteRemoved
│   │   ├── fact.rb                         # Fact base class (.strict schema validation & stream_names)
│   │   ├── handlers/vote_event_handler.rb  # Dispatches commands via #handles
│   │   ├── services/vote_event.rb          # Locking, AggregateRoot repository, conflict retries
│   │   └── voting.rb                       # Voting.subscriptions
│   ├── integrations/
│   │   ├── billetto.rb                     # Billetto error hierarchy
│   │   └── billetto/                       # Client, EventData, EventsService
│   ├── integrators/
│   │   └── billetto/event_ingestor.rb      # Idempotent Event upsert service
│   ├── models/
│   │   └── event.rb
│   └── read_models/
│       ├── event_user_vote.rb              # Per-user vote state (unique per event + user)
│       ├── event_vote_count.rb             # Aggregate vote counts per event
│       ├── event_votes.rb                  # EventVotes.subscriptions
│       ├── event_votes/rebuild.rb          # Replays RES history into read models
│       └── event_votes_projector.rb        # Projects events into read models
├── db/
│   ├── migrate/
│   ├── schema.rb
│   └── seeds.rb                            # Seeds 20 sample events
├── lib/
│   └── tasks/
│       ├── billetto.rake                   # billetto:check, billetto:sync_events, billetto:event
│       └── event_votes.rake                # event_votes:rebuild
└── spec/                                   # RSpec unit, request, integration, rake & browser specs
```

## Installation & Running Locally

1. **Install gems:**

   ```bash
   bundle install
   ```

2. **Configure `.env`:**

   Ensure PostgreSQL is running and `.env` includes `CLERK_SECRET_KEY` (a placeholder like `sk_test_local` works if you only want to run DB migrations/specs without verifying real Clerk JWTs).

3. **Create, migrate, and seed the database:**

   ```bash
   bin/rails db:create
   bin/rails db:migrate
   bin/rails db:seed
   ```

4. **Verify read models and domain classes:**

   ```bash
   bin/rails runner "puts [Event.count, EventVoteCount.table_exists?, EventUserVote.table_exists?, Events::EventUpvoted, Events::EventDownvoted, Events::EventVoteRemoved].inspect"
   ```

5. **Start the Rails server:**

   ```bash
   bin/rails server -p 3000
   ```

6. **Optional — Sync events from Billetto API v3:**

   ```bash
   bin/rails billetto:check
   bin/rails billetto:sync_events
   ```

   Other available Billetto/read-model Rake tasks:

   ```bash
   bin/rails billetto:sync_events SCOPE=public LIMIT=25 PAGE_LIMIT=5
   bin/rails billetto:event EVENT_ID=123456
   bin/rails event_votes:rebuild
   ```

## Testing & Code Quality

Set up the test database schema (use `db:schema:load` rather than `db:prepare` so `db/seeds.rb` does not pre-populate `octoi_test`):

```bash
RAILS_ENV=test bin/rails db:create db:schema:load
bundle exec rspec
```

> [!NOTE]
> Browser E2E specs in `spec/system/events_voting_spec.rb` look for the sibling `../octoi-frontend` directory and skip automatically if it is not checked out locally.

Run linters and security scans:

```bash
bin/rubocop
bin/bundler-audit check
bin/brakeman --no-pager
bin/importmap audit
```

## API Endpoints & Verification

All endpoints require a valid `Authorization: Bearer <clerk_jwt>` header:

* `GET /api/events` — Returns events with `upvotes_count`, `downvotes_count`, `total_votes_count`, and `current_user_vote`.
* `POST /api/events/:id/upvote` — Casts, toggles off, or switches the authenticated user's vote to an upvote.
* `POST /api/events/:id/downvote` — Casts, toggles off, or switches the authenticated user's vote to a downvote.

```bash
export TOKEN="paste_fresh_clerk_jwt_here"

# Unauthenticated request returns 401
curl -i http://localhost:3000/api/events

# Authenticated request returns 200
curl -i -H "Authorization: Bearer $TOKEN" http://localhost:3000/api/events

# Upvote event #1
curl -i -X POST -H "Authorization: Bearer $TOKEN" http://localhost:3000/api/events/1/upvote
```
