# Octoi — Full-Stack Event Listing & Voting Application

Octoi combines a **Ruby on Rails JSON API backend** with a **React + TypeScript (Vite) frontend**, using **Clerk** for authentication, **Rails Event Store (`rails_event_store`)** and **Arkency Command Bus** for event-sourced voting (`1 vote per user per event`), and **Billetto API v3** for importing and syncing events.

---

## Contents

* [Platform Architecture](#platform-architecture)
* [System Requirements](#system-requirements)
* [Codebase Layout](#codebase-layout)
* [Environment Variables (Synchronized Setup)](#environment-variables-synchronized-setup)
* [Backend Setup (Ruby on Rails)](#backend-setup-ruby-on-rails)
* [Frontend Setup (React + Vite + TypeScript)](#frontend-setup-react--vite--typescript)
* [Clerk Authentication Integration](#clerk-authentication-integration)
* [Billetto API Integration](#billetto-api-integration)
* [Running Both Services Together](#running-both-services-together)
* [API Reference & Verification (`curl`)](#api-reference--verification-curl)

---

## Platform Architecture

* **Frontend (`http://localhost:5173`)**: React + TypeScript SPA built with `@clerk/react`. Displays Clerk `<SignIn />` and `<SignUp />` to signed-out visitors, and renders the events feed with upvote and downvote controls after login. Every request passes through `src/lib/apiClient.ts` with a fresh `Authorization: Bearer <token>` header.
* **Backend (`http://localhost:3000`)**: Rails API (`namespace :api`) verifying Clerk Bearer JWTs via `clerk-sdk-ruby` inside `ApplicationController`.
* **Event Sourcing & Read Models**:
  * Commands (`Commands::UpvoteEvent`, `Commands::DownvoteEvent`) dispatch through `AppCommandBus` (`Arkency::CommandBus`).
  * `Handlers::VoteEventHandler` publishes `Events::EventUpvoted` and `Events::EventDownvoted` (carrying `event_id` and `clerk_user_id`) into `RailsEventStore` on stream `Event$<event_id>`.
  * `EventVotesProjector` enforces **one active vote per user per event** via `EventUserVote` (unique index on `[event_id, clerk_user_id]`) and maintains aggregate totals (`upvotes_count`, `downvotes_count`, `total_votes_count`) in `EventVoteCount`.
* **External Events (`Billetto`)**: Server-side `Integrations::BillettoClient` and `billetto:sync_events` Rake task fetch organiser or public events from Billetto API v3 and upsert them into `Event`.

---

## System Requirements

* **Ruby** `3.3+` and **Bundler**
* **Rails** `8.x`
* **Database** (PostgreSQL / SQLite3 configured in `config/database.yml`)
* **Node.js** `20+` and **npm**
* **Clerk** Publishable Key (`pk_test_...`) and Secret Key (`sk_test_...`) from the same Clerk application
* **Billetto** API Key ID and API Secret (for syncing live events from Billetto API v3)

---

## Codebase Layout

```text
octoi/
├── README.md                               # Single unified guide for backend & frontend
├── .env                                    # Backend environment variables
├── app/
│   ├── controllers/
│   │   ├── application_controller.rb       # Clerk JWT verification & current_clerk_user_id
│   │   └── api/
│   │       ├── events_controller.rb        # GET /api/events
│   │       └── event_votes_controller.rb   # POST /api/events/:id/(upvote|downvote)
│   ├── domain/
│   │   ├── app_command_bus.rb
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
│       ├── event_user_vote.rb              # Per-user vote state (unique on [event_id, clerk_user_id])
│       ├── event_vote_count.rb             # Aggregate counts per event
│       └── event_votes_projector.rb        # Projects domain events into read models
├── config/
│   ├── initializers/
│   │   ├── clerk.rb
│   │   ├── cors.rb
│   │   └── rails_event_store.rb
│   └── routes.rb
├── db/
│   ├── migrate/
│   └── seeds.rb                            # Seeds 20 initial events
├── lib/
│   └── tasks/
│       └── billetto.rake                   # rake billetto:sync_events
└── frontend/                               # React + Vite + TypeScript app
    ├── .env                                # Frontend environment variables
    ├── package.json
    └── src/
        ├── lib/
        │   └── apiClient.ts                # Bearer token GET & POST wrapper
        ├── App.tsx                         # Auth gate + Events feed & voting UI
        └── main.tsx                        # React root + <ClerkProvider>

## Environment Variables (Synchronized Setup)

### Backend(.env)

RAILS_ENV=development
PORT=3000
FRONTEND_ORIGIN=http://localhost:5173

# Clerk (must belong to the same Clerk instance as VITE_CLERK_PUBLISHABLE_KEY)
CLERK_SECRET_KEY=sk_test_your_clerk_secret_key_here
  
# Billetto API v3 (backend only)
BILLETTO_API_BASE_URL=[https://billetto.dk/api/v3](https://billetto.dk/api/v3)
BILLETTO_API_KEY_ID=your_billetto_key_id
BILLETTO_API_SECRET=your_billetto_api_secret

### Frontend

VITE_API_BASE_URL=http://localhost:3000
VITE_CLERK_PUBLISHABLE_KEY=pk_test_your_clerk_publishable_key_here1

# Verification

Sign in at http://localhost:5173 and copy a fresh token from browser DevTools console:

JavaScript


copy(await window.Clerk.session.getToken())
Run curl against http://localhost:3000:

Bash


export TOKEN="paste_fresh_token_here"

# Missing token -> 401
curl -i http://localhost:3000/api/events

# Valid token -> 200
curl -i -H "Authorization: Bearer $TOKEN" http://localhost:3000/api/events

# Upvote event #1 -> 200
curl -i -X POST -H "Authorization: Bearer $TOKEN" http://localhost:3000/api/events/1/upvote

# Switch to downvote on event #1 -> 200
curl -i -X POST -H "Authorization: Bearer $TOKEN" http://localhost:3000/api/events/1/downvote