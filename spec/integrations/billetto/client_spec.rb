# frozen_string_literal: true

require "rails_helper"
require "webmock/rspec"

RSpec.describe Billetto::Client do
  let(:public_key) { "pub_test_123" }
  let(:secret_key) { "sec_test_456" }
  let(:base_url) { "https://billetto.com/api/v3" }

  subject(:client) do
    described_class.new(
      public_key: public_key,
      secret_key: secret_key,
      base_url: base_url
    )
  end

  describe "#initialize" do
    it "raises ConfigurationError when public_key is missing" do
      expect do
        described_class.new(public_key: "", secret_key: secret_key)
      end.to raise_error(Billetto::ConfigurationError, /BILLETTO_PUBLIC_KEY/)
    end

    it "raises ConfigurationError when secret_key is missing" do
      expect do
        described_class.new(public_key: public_key, secret_key: nil)
      end.to raise_error(Billetto::ConfigurationError, /BILLETTO_SECRET_KEY/)
    end

    it "raises ConfigurationError when base_url is invalid" do
      expect do
        described_class.new(public_key: public_key, secret_key: secret_key, base_url: "ftp://invalid.example")
      end.to raise_error(Billetto::ConfigurationError, /base_url/)
    end
  end

  describe "#get" do
    it "sends Api-Keypair header, preserves base path, compacts params, and parses JSON" do
      stub = stub_request(:get, "#{base_url}/organiser/events")
        .with(
          query: { "limit" => "20" },
          headers: {
            "Api-Keypair" => "#{public_key}:#{secret_key}",
            "Accept" => "application/json",
            "Content-Type" => "application/json"
          }
        )
        .to_return(
          status: 200,
          body: { data: [ { id: "1", title: "Concert" } ], has_more: false }.to_json,
          headers: { "Content-Type" => "application/json" }
        )

      result = client.get("/organiser/events", limit: 20, starting_after: nil)

      expect(stub).to have_been_requested
      expect(result).to eq("data" => [ { "id" => "1", "title" => "Concert" } ], "has_more" => false)
    end

    it "raises AuthenticationError on HTTP 401" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(status: 401, body: { error: "Invalid API keypair" }.to_json)

      expect { client.get("organiser/events") }.to raise_error(Billetto::AuthenticationError) do |error|
        expect(error.status).to eq(401)
        expect(error.message).to include("Invalid API keypair")
        expect(error.response_body).to eq("error" => "Invalid API keypair")
      end
    end

    it "raises AuthenticationError on HTTP 403" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(status: 403, body: { message: "Forbidden" }.to_json)

      expect { client.get("organiser/events") }.to raise_error(Billetto::AuthenticationError) do |error|
        expect(error.status).to eq(403)
        expect(error.message).to include("Forbidden")
      end
    end

    it "raises NotFoundError on HTTP 404" do
      stub_request(:get, "#{base_url}/organiser/events/missing")
        .to_return(status: 404, body: { error: { message: "Event not found" } }.to_json)

      expect { client.get("organiser/events/missing") }.to raise_error(Billetto::NotFoundError) do |error|
        expect(error.status).to eq(404)
        expect(error.message).to include("Event not found")
      end
    end

    it "raises RateLimitError on HTTP 429 with retry_after" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(
          status: 429,
          headers: { "Retry-After" => "60" },
          body: { message: "Rate limit exceeded" }.to_json
        )

      expect { client.get("organiser/events") }.to raise_error(Billetto::RateLimitError) do |error|
        expect(error.status).to eq(429)
        expect(error.retry_after).to eq(60)
        expect(error.message).to include("Rate limit exceeded")
      end
    end

    it "raises ApiError on 5xx responses including non-JSON gateway pages" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(status: 502, body: "<html><body>Bad Gateway</body></html>")

      expect { client.get("organiser/events") }.to raise_error(Billetto::ApiError) do |error|
        expect(error.status).to eq(502)
        expect(error.message).to include("HTTP 502")
        expect(error.response_body).to include("Bad Gateway")
      end
    end

    it "raises ApiError with array errors message on HTTP 422" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(status: 422, body: { errors: [ { message: "Invalid filter" } ] }.to_json)

      expect { client.get("organiser/events") }.to raise_error(Billetto::ApiError) do |error|
        expect(error.status).to eq(422)
        expect(error.message).to include("Invalid filter")
      end
    end

    it "raises NetworkError on timeouts and connection failures" do
      stub_request(:get, "#{base_url}/organiser/events").to_timeout

      expect { client.get("organiser/events") }.to raise_error(Billetto::NetworkError) do |error|
        expect(error.original_error).to be_a(Faraday::Error)
      end
    end

    it "raises InvalidResponseError when response body is invalid JSON" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(status: 200, body: "{invalid-json")

      expect { client.get("organiser/events") }.to raise_error(Billetto::InvalidResponseError, /invalid JSON/)
    end

    it "raises InvalidResponseError when response body is empty" do
      stub_request(:get, "#{base_url}/organiser/events")
        .to_return(status: 200, body: "")

      expect { client.get("organiser/events") }.to raise_error(Billetto::InvalidResponseError, /empty response/)
    end
  end
end
