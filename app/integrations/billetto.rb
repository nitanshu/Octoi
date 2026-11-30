# frozen_string_literal: true

module Billetto
  class Error < StandardError; end

  class ConfigurationError < Error; end

  class RequestError < Error
    attr_reader :status, :response_body, :original_error

    def initialize(message = nil, status: nil, response_body: nil, original_error: nil)
      @status = status
      @response_body = response_body
      @original_error = original_error
      super(message)
    end
  end

  class NetworkError < RequestError; end

  class AuthenticationError < RequestError; end

  class NotFoundError < RequestError; end

  class RateLimitError < RequestError
    attr_reader :retry_after

    def initialize(message = nil, retry_after: nil, **kwargs)
      @retry_after = retry_after
      super(message, **kwargs)
    end
  end

  class ApiError < RequestError; end

  class InvalidResponseError < Error
    attr_reader :response_body

    def initialize(message = nil, response_body: nil)
      @response_body = response_body
      super(message)
    end
  end

  class ValidationError < Error
    attr_reader :errors, :payload

    def initialize(message = nil, errors: [], payload: nil)
      @errors = errors
      @payload = payload
      super(message)
    end
  end
end
