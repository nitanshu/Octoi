# frozen_string_literal: true

require "rails_helper"
require_relative "../support/capybara_frontend"

RSpec.describe "Events & Voting Browser E2E", type: :system do
  self.use_transactional_tests = false

  before do
    skip "octoi-frontend not found at #{CapybaraFrontendHelper::FRONTEND_ROOT}" unless Dir.exist?(CapybaraFrontendHelper::FRONTEND_ROOT)

    server = Capybara.current_session.server
    @frontend_url = CapybaraFrontendHelper.ensure_vite_server!(
      api_url: "http://#{server.host}:#{server.port}"
    )

    allow_any_instance_of(ApplicationController).to receive(:clerk) do |controller|
      auth = controller.request.headers["Authorization"].to_s
      uid = auth.start_with?("Bearer test-token:") ? auth.delete_prefix("Bearer test-token:") : nil
      instance_double(Clerk::Proxy, user_id: uid)
    end
  end

  after do
    Capybara.reset_sessions!
  ensure
    EventUserVote.delete_all
    EventVoteCount.delete_all
    Event.delete_all
    ActiveRecord::Base.connection.execute(
      "TRUNCATE event_store_events_in_streams, event_store_events RESTART IDENTITY CASCADE"
    )
  end

  let!(:indie_event) do
    Event.create!(
      source: "billetto",
      external_id: "browser_evt_1",
      title: "Indie Folk Night",
      starts_at: Time.utc(2026, 12, 10, 19, 0, 0)
    )
  end

  let!(:tech_event) do
    Event.create!(
      source: "billetto",
      external_id: "browser_evt_2",
      title: "Tech Meetup",
      starts_at: Time.utc(2026, 12, 12, 18, 30, 0)
    )
  end

  def sign_in_as(user_id)
    visit @frontend_url
    expect(page).to have_content("Welcome back")

    fill_in "Test user ID", with: user_id
    click_button "Continue with test account"

    expect(page).to have_content("Indie Folk Night")
    expect(page).to have_content("Tech Meetup")
  end

  def card_for(title)
    find("article.octoi-card", text: title)
  end

  it "supports sign-up view toggle, sign-in, and sign-out" do
    visit @frontend_url

    expect(page).to have_content("Welcome back")
    expect(page).to have_selector('[data-testid="clerk-sign-in"]')

    click_button "Need an account? Sign up"
    expect(page).to have_content("Create your account")
    expect(page).to have_selector('[data-testid="clerk-sign-up"]')

    click_button "Already have an account? Sign in"
    expect(page).to have_content("Welcome back")

    fill_in "Test user ID", with: "user_auth_flow"
    click_button "Continue with test account"

    expect(page).to have_content("Events")
    expect(page).to have_content("Your votes: 0 / 2")
    expect(page).to have_content("user_auth_flow")

    click_button "Sign out"
    expect(page).to have_content("Welcome back")
  end

  it "casts an upvote, switches to downvote, persists across reload, and toggles off" do
    sign_in_as("user_voter_1")

    expect(page).to have_content("Your votes: 0 / 2")

    within(card_for("Indie Folk Night")) do
      click_button "Upvote"
      expect(page).to have_content("Total votes: 1")
      expect(page).to have_content("👍 1 · 👎 0")
      expect(page).to have_content("+1 net")
    end
    expect(page).to have_content("Your votes: 1 / 2")

    within(card_for("Indie Folk Night")) do
      click_button "Downvote"
      expect(page).to have_content("Total votes: 1")
      expect(page).to have_content("👍 0 · 👎 1")
      expect(page).to have_content("-1 net")
    end

    visit @frontend_url
    expect(page).to have_content("Your votes: 1 / 2")

    within(card_for("Indie Folk Night")) do
      expect(page).to have_content("-1 net")
      click_button "Downvote"
      expect(page).to have_content("Total votes: 0")
      expect(page).to have_content("👍 0 · 👎 0")
      expect(page).to have_content("0 net")
    end

    expect(page).to have_content("Your votes: 0 / 2")
  end

  it "filters events by search query, voted tab, and top rated order" do
    sign_in_as("user_filter_1")

    within(card_for("Tech Meetup")) do
      click_button "Upvote"
      expect(page).to have_content("+1 net")
    end

    fill_in "Search events", with: "Tech"
    expect(page).to have_content("Tech Meetup")
    expect(page).not_to have_content("Indie Folk Night")

    fill_in "Search events", with: "NoSuchEvent"
    expect(page).to have_content("No matching events found")

    fill_in "Search events", with: ""
    click_button "Voted"
    expect(page).to have_content("Tech Meetup")
    expect(page).not_to have_content("Indie Folk Night")

    click_button "Top Rated"
    titles = all("article.octoi-card .octoi-card__title").map(&:text)
    expect(titles).to eq([ "Tech Meetup", "Indie Folk Night" ])
  end

  it "accumulates votes across multiple signed-in users" do
    sign_in_as("user_multi_1")

    within(card_for("Indie Folk Night")) do
      click_button "Upvote"
      expect(page).to have_content("Total votes: 1")
    end

    click_button "Sign out"

    sign_in_as("user_multi_2")
    expect(page).to have_content("Your votes: 0 / 2")

    within(card_for("Indie Folk Night")) do
      expect(page).to have_content("Total votes: 1")
      click_button "Upvote"
      expect(page).to have_content("Total votes: 2")
      expect(page).to have_content("👍 2 · 👎 0")
      expect(page).to have_content("+2 net")
    end

    expect(page).to have_content("Your votes: 1 / 2")
  end
end
