# frozen_string_literal: true

require "erb"
require "set"

module Billetto
  class EventsService
    VALID_SCOPES = %i[organiser public].freeze
    DEFAULT_MAX_PAGES = 100

    Page = Data.define(:events, :has_more, :total, :next_cursor)

    attr_reader :scope, :max_pages

    def initialize(client: nil, scope: :organiser, max_pages: DEFAULT_MAX_PAGES, logger: default_logger)
      @scope = validate_scope!(scope)
      @max_pages = validate_max_pages!(max_pages)
      @logger = logger
      @client = client || Client.new
    end

    def fetch_event(event_id)
      normalized_id = validate_event_id!(event_id)
      response = @client.get("#{events_path}/#{ERB::Util.url_encode(normalized_id)}")
      payload = unwrap_event_payload(response)

      EventData.from_api(payload)
    rescue Error => e
      log_error("fetch_event(#{normalized_id})", e)
      raise
    end

    def fetch_events_page(params = {})
      validate_params!(params)
      response = @client.get(events_path, params)
      build_page(response)
    rescue Error => e
      log_error("fetch_events_page", e)
      raise
    end

    def fetch_events(params = {}, paginate: false)
      validate_params!(params)
      return fetch_events_page(params).events unless paginate

      collect_paginated_events(params)
    end

    private

    def default_logger
      defined?(Rails) ? Rails.logger : nil
    end

    def events_path
      "#{@scope}/events"
    end

    def validate_scope!(scope)
      normalized = scope.respond_to?(:to_sym) ? scope.to_sym : nil
      return normalized if VALID_SCOPES.include?(normalized)

      raise ConfigurationError, "Invalid Billetto scope #{scope.inspect}; expected one of #{VALID_SCOPES.join(', ')}"
    end

    def validate_max_pages!(max_pages)
      return max_pages if max_pages.is_a?(Integer) && max_pages.positive?

      raise ConfigurationError, "max_pages must be a positive integer, got #{max_pages.inspect}"
    end

    def validate_event_id!(event_id)
      case event_id
      when String
        stripped = event_id.strip
        return stripped unless stripped.empty?
      when Integer
        return event_id.to_s
      end

      raise ValidationError.new("event_id must be a non-blank string or integer", errors: [ "event_id is required" ])
    end

    def validate_params!(params)
      return if params.is_a?(Hash)

      raise ValidationError.new("Query params must be a Hash", errors: [ "params must be a Hash" ], payload: params)
    end

    def unwrap_event_payload(response)
      unless response.is_a?(Hash)
        raise InvalidResponseError.new(
          "Expected Billetto event response to be a JSON object, got #{response.class}",
          response_body: response
        )
      end

      if !response.key?("id") && response["data"].is_a?(Hash)
        response["data"]
      else
        response
      end
    end

    def build_page(response)
      validate_list_envelope!(response)

      events = response["data"].map { |item| EventData.from_api(item) }
      has_more = response["has_more"] == true
      total = response["total"]
      next_cursor = has_more && events.any? ? events.last.id : nil

      Page.new(events: events, has_more: has_more, total: total, next_cursor: next_cursor)
    end

    def validate_list_envelope!(response)
      unless response.is_a?(Hash) && response["data"].is_a?(Array)
        raise InvalidResponseError.new(
          "Expected Billetto events list response to be a JSON object with a 'data' array",
          response_body: response
        )
      end

      if response.key?("has_more") && !response["has_more"].nil? &&
         ![ true, false ].include?(response["has_more"])
        raise InvalidResponseError.new(
          "Expected Billetto 'has_more' field to be a boolean",
          response_body: response
        )
      end

      if response.key?("total") && !response["total"].nil? && !response["total"].is_a?(Integer)
        raise InvalidResponseError.new(
          "Expected Billetto 'total' field to be an integer",
          response_body: response
        )
      end
    end

    def collect_paginated_events(params)
      events = []
      seen_cursors = Set.new
      current_params = params.dup
      page_count = 0

      loop do
        page_count += 1
        page = fetch_events_page(current_params)
        events.concat(page.events)

        break unless page.has_more

        if page.next_cursor.nil?
          raise InvalidResponseError.new(
            "Billetto pagination indicated more results without any events for cursor"
          )
        end

        if seen_cursors.include?(page.next_cursor)
          raise InvalidResponseError.new(
            "Billetto pagination cursor repeated: #{page.next_cursor}"
          )
        end

        if page_count >= @max_pages
          raise InvalidResponseError.new(
            "Billetto pagination exceeded max_pages limit (#{@max_pages})"
          )
        end

        seen_cursors.add(page.next_cursor)
        current_params = current_params.merge(starting_after: page.next_cursor)
      end

      events
    end

    def log_error(operation, error)
      return unless @logger

      status_info = error.respond_to?(:status) && error.status ? " status=#{error.status}" : ""
      @logger.error("[Billetto::EventsService] #{operation} failed (#{error.class}#{status_info}): #{error.message}")
    end
  end
end
