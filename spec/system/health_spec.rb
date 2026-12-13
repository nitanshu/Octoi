# frozen_string_literal: true

require "rails_helper"
require_relative "../support/capybara_frontend"

RSpec.describe "Rails Health Check in Browser", type: :system do
  before do
    allow_any_instance_of(Clerk::Rack::Middleware).to receive(:call) do |middleware, env|
      middleware.instance_variable_get(:@app).call(env)
    end
  end

  it "renders /up cleanly in headless Chrome" do
    visit "/up"

    expect(page.html).to include("background-color: green")
  end
end
