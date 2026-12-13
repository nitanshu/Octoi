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
  * Loads `Aggregates::EventVote` from stream `EventVote$<event_id>$<clerk_user_id>` to enforce toggle/switch rules and publishes strict schema-validated facts (`Events::EventUpvoted`, `Events::EventDownvoted`, `Events::EventVoteRemoved`) with `stream_names`.
  * Wired per module via `Voting.subscriptions(event_store, command_bus)` and `EventVotes.subscriptions(event_store)`.
* **One Vote Per User Per Event (`EventVotesProjector`):**
  * Projects `EventUpvoted`, `EventDownvoted`, and `EventVoteRemoved` into `EventUserVote` (with a foreign key to `events` and a unique index on `[event_id, clerk_user_id]`).
  * Maintains aggregate counts (`upvotes_count`, `downvotes_count`) in `EventVoteCount` (with a foreign key to `events` and `total_votes_count` computed dynamically as `upvotes_count + downvotes_count`).
  * Includes `EventVotes::Rebuild` (`bin/rails event_votes:rebuild`) to replay RES history into the read models.
* **Billetto API v3 Integration (`Integrations::BillettoClient` & Rake Task):** Fetches organiser or public events from Billetto API v3 and upserts them into local `Event` records.

## Prerequisites

* **Ruby** `3.3+` and **Bundler**
* **Rails** `8.x`
* **Database:** PostgreSQL or SQLite3 configured in `config/database.yml`
* **Clerk Account:** A Secret Key (`sk_test_...` or `sk_live_...`) from the **same** Clerk application instance used by `octoi-frontend`
* **Billetto Account (Optional):** API Key ID and API Secret from Billetto API v3 if syncing external events

## Environment Variables

Create a `.env` file in the root of `Octoi`:

```dotenv
RAILS_ENV=development
PORT=3000
FRONTEND_ORIGIN=http://localhost:5173

# Clerk Secret Key (must belong to the same Clerk instance as VITE_CLERK_PUBLISHABLE_KEY)
CLERK_SECRET_KEY=sk_test_your_clerk_secret_key_here

# Optional: Billetto API v3 credentials for syncing events
BILLETTO_API_BASE_URL=https://billetto.dk/api/v3
BILLETTO_API_KEY_ID=your_billetto_key_id
BILLETTO_API_SECRET=your_billetto_api_secret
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
├── Gemfile
├── config/
│   ├── initializers/
│   │   ├── clerk.rb                        # Clerk SDK configuration
│   │   ├── cors.rb                         # Rack::Cors rules for /api/*
│   │   └── rails_event_store.rb            # Event store & command bus subscriptions
│   └── routes.rb                           # /api/events and vote member routes
├── app/
│   ├── controllers/
│   │   ├── application_controller.rb       # Clerk JWT verification & current_clerk_user_id
│   │   └── api/
│   │       ├── events_controller.rb        # GET /api/events
│   │       └── event_votes_controller.rb   # POST /api/events/:id/(upvote|downvote)
│   ├── domain/
│   │   ├── app_command_bus.rb              # Arkency::CommandBus setup
│   │   ├── command.rb
│   │   ├── event_stream_publisher.rb
│   │   ├── fact.rb
│   │   ├── commands/
│   │   │   ├── downvote_event.rb
│   │   │   └── upvote_event.rb
│   │   ├── events/
│   │   │   ├── event_downvoted.rb
│   │   │   ├── event_upvoted.rb
│   │   │   └── event_vote_fact.rb
│   │   └── handlers/
│   │       └── vote_event_handler.rb
│   ├── integrations/
│   │   └── billetto_client.rb              # Billetto API v3 client
│   ├── models/
│   │   └── event.rb
│   └── read_models/
│       ├── event_user_vote.rb              # Per-user vote state (unique per event + user)
│       ├── event_vote_count.rb             # Aggregate vote counts per event
│       └── event_votes_projector.rb        # Projects events into read models
├── db/
│   ├── migrate/
│   └── seeds.rb                            # Seeds sample events
└── lib/
    └── tasks/
        └── billetto.rake                   # rake billetto:sync_events
```

## Installation & Running Locally

1. **Install gems:**

   ```bash
   bundle install
   ```

2. **Create, migrate, and seed the database:**

   ```bash
   bin/rails db:create
   bin/rails db:migrate
   bin/rails db:seed
   ```

3. **Verify read models and domain classes:**

   ```bash
   bin/rails runner "puts [Event.count, EventVoteCount.table_exists?, EventUserVote.table_exists?, Events::EventUpvoted, Events::EventDownvoted].inspect"
   ```

4. **Start the Rails server:**

   ```bash
   bin/rails server -p 3000
   ```

5. **Optional — Sync events from Billetto API v3:**

   ```bash
   bin/rails billetto:sync_events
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
