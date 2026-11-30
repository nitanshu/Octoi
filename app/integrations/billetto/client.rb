# frozen_string_literal: true

require "faraday"
require "json"
require "uri"

module Billetto
  class Client
    DEFAULT_BASE_URL = "https://billetto.com/api/v3"
    DEFAULT_TIMEOUT = 10
    DEFAULT_OPEN_TIMEOUT = 5

    attr_reader :base_url

    def initialize(
      public_key: ENV["BILLETTO_PUBLIC_KEY"],
      secret_key: ENV["BILLETTO_SECRET_KEY"],
      base_url: ENV.fetch("BILLETTO_API_BASE_URL", DEFAULT_BASE_URL),
      timeout: DEFAULT_TIMEOUT,
      open_timeout: DEFAULT_OPEN_TIMEOUT,
      connection: nil
    )
      @public_key = validate_credential!(public_key, "BILLETTO_PUBLIC_KEY")
      @secret_key = validate_credential!(secret_key, "BILLETTO_SECRET_KEY")
      @base_url = validate_base_url!(base_url)
      @timeout = timeout
      @open_timeout = open_timeout
      @connection = connection || build_connection
    end

    def get(path, params = {})
      normalized_path = path.to_s.delete_prefix("/")
      query_params = params.is_a?(Hash) ? params.compact : {}

      response = @connection.get(normalized_path, query_params) do |req|
        req.headers["Api-Keypair"] = "#{@public_key}:#{@secret_key}"
        req.headers["Accept"] = "application/json"
        req.headers["Content-Type"] = "application/json"
      end

      handle_response(response)
    rescue Faraday::Error => e
      raise NetworkError.new(
        "Billetto API network error: #{e.message}",
        original_error: e
      )
    end

    private

    def build_connection
      Faraday.new(url: @base_url) do |faraday|
        faraday.options.timeout = @timeout
        faraday.options.open_timeout = @open_timeout
      end
    end

    def validate_credential!(value, name)
      stripped = value.to_s.strip
      raise ConfigurationError, "#{name} is missing or blank" if stripped.empty?

      stripped
    end

    def validate_base_url!(url)
      raw = url.to_s.strip
      raise ConfigurationError, "Billetto base_url is missing or blank" if raw.empty?

      uri = URI.parse(raw)
      unless uri.is_a?(URI::HTTP) && uri.host.present?
        raise ConfigurationError, "Invalid Billetto base_url: #{raw}"
      end

      "#{raw.chomp('/')}/"
    rescue URI::InvalidURIError => e
      raise ConfigurationError, "Invalid Billetto base_url: #{e.message}"
    end

    def handle_response(response)
      raise_error_for_status(response) unless response.success?

      parse_required_json(response.body)
    end

    def parse_required_json(body)
      if body.nil? || body.to_s.strip.empty?
        raise InvalidResponseError.new("Billetto API returned an empty response body", response_body: body)
      end

      JSON.parse(body)
    rescue JSON::ParserError => e
      raise InvalidResponseError.new("Billetto API returned invalid JSON: #{e.message}", response_body: body)
    end

    def safe_parse_json(body)
      return nil if body.nil? || body.to_s.strip.empty?

      JSON.parse(body)
    rescue JSON::ParserError
      nil
    end

    def raise_error_for_status(response)
      parsed_body = safe_parse_json(response.body)
      message = extract_error_message(response.status, parsed_body)
      error_attrs = { status: response.status, response_body: parsed_body || response.body }

      case response.status
      when 401, 403
        raise AuthenticationError.new(message, **error_attrs)
      when 404
        raise NotFoundError.new(message, **error_attrs)
      when 429
        retry_after = parse_retry_after(response.headers["Retry-After"])
        raise RateLimitError.new(message, retry_after: retry_after, **error_attrs)
      else
        raise ApiError.new(message, **error_attrs)
      end
    end

    def extract_error_message(status, parsed_body)
      detail = case parsed_body
      when Hash
        extract_hash_error_detail(parsed_body)
      when String
        parsed_body
      end

      detail.present? ? "Billetto API error (HTTP #{status}): #{detail}" : "Billetto API error (HTTP #{status})"
    end

    def extract_hash_error_detail(body)
      return body["message"] if body["message"].is_a?(String) && body["message"].present?

      if body["error"].is_a?(String) && body["error"].present?
        return body["error"]
      elsif body["error"].is_a?(Hash) && body["error"]["message"].is_a?(String)
        return body["error"]["message"]
      end

      return unless body["errors"].is_a?(Array) && body["errors"].any?

      body["errors"].filter_map do |err|
        err.is_a?(Hash) ? (err["message"] || err["detail"]) : err.to_s
      end.join(", ")
    end

    def parse_retry_after(value)
      return nil if value.nil? || value.to_s.strip.empty?

      Integer(value.to_s.strip, 10)
    rescue ArgumentError
      nil
    end
  end
end
