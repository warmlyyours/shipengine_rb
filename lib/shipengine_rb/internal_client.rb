# frozen_string_literal: true

require 'faraday'
require 'faraday/retry'
require 'json'
require 'shipengine_rb/middleware/raise_http_exception'
require 'shipengine_rb/utils/request_id'
require 'shipengine_rb/utils/user_agent'

module ShipEngineRb
  class InternalClient
    attr_reader :configuration

    # @param [::ShipEngineRb::Configuration] configuration
    def initialize(configuration)
      @configuration = configuration
      @connection = build_connection(configuration)
    end

    def get(path, params = {}, config = {})
      request(:get, path, params, config)
    end

    def post(path, params = {}, config = {})
      request(:post, path, params, config)
    end

    def put(path, params = {}, config = {})
      request(:put, path, params, config)
    end

    def delete(path, params = {}, config = {})
      request(:delete, path, params, config)
    end

    def patch(path, params = {}, config = {})
      request(:patch, path, params, config)
    end

    private

    SAFE_METHODS = %i[get head options].freeze
    # Config keys interpreted by `#request` itself, not forwarded as
    # Configuration overrides to `build_connection`.
    #   :idempotency_key — sent as the `Idempotency-Key` header.
    #   :query           — Hash of query-string parameters appended to
    #                      the URL on `:post`, `:put`, `:patch` requests.
    #                      Needed for endpoints whose params live in the
    #                      query string even though the verb is POST
    #                      (ShipEngine /v1/tracking/start, /stop).
    REQUEST_KEYS = %i[idempotency_key query].freeze
    private_constant :SAFE_METHODS, :REQUEST_KEYS

    def build_connection(config)
      Faraday.new(url: config.base_url) do |conn|
        conn.headers = {
          'API-Key' => config.api_key,
          'Content-Type' => 'application/json',
          'Accept' => 'application/json',
          'User-Agent' => Utils::UserAgent.new.to_s
        }

        conn.options.timeout = config.timeout / 1000.0
        conn.options.open_timeout = config.open_timeout / 1000.0

        conn.request(:json)
        conn.request(:retry, {
                       max: config.retries,
                       # A lost response may hide a completed purchase or booking.
                       methods: SAFE_METHODS,
                       retry_if: ->(_env, error) { error.is_a?(Exceptions::RateLimitError) && error.response_status == 429 },
                       exceptions: [ShipEngineRb::Exceptions::RateLimitError, Faraday::TimeoutError, Faraday::ConnectionFailed],
                       retry_block: proc { |env:, **_kwargs|
                         env.request_headers['Retries'] = config.retries.to_s
                       }
                     })

        # Responses unwind in reverse order. Handle HTTP failures before decoding JSON.
        conn.response(:json, content_type: [/\bjson$/i, /\A\z/], parser_options: { symbolize_names: true })
        conn.use(ShipEngineRb::Middleware::RaiseHttpException)
        conn.response(:logger, config.logger, headers: false, bodies: false) if config.logger

        conn.adapter :net_http
      end
    end

    def request(method, path, params, config)
      idempotency_key = config[:idempotency_key] if config.is_a?(Hash)
      query           = config[:query]           if config.is_a?(Hash)
      config_overrides = config.is_a?(Hash) ? config.except(*REQUEST_KEYS) : config

      effective = @configuration.merge(config_overrides)
      conn = effective.equal?(@configuration) ? @connection : build_connection(effective)

      response = conn.send(method) do |req|
        req.headers['Idempotency-Key'] = idempotency_key if idempotency_key
        req.headers['Accept'] = '*/*' if path.start_with?('/v1/downloads/')

        case method
        when :get, :delete
          req.url(path, params)
        when :post, :put, :patch
          req.path = path
          # Faraday's `req.params=` builds a proper URL-encoded query
          # string from the hash. Required for endpoints like
          # /v1/tracking/start that accept POST but read params from
          # the query string, not the body.
          req.params = query if query
          req.body = params unless params.empty?
        end
      end

      response.body
    rescue Faraday::TimeoutError
      raise ShipEngineRb::Exceptions::TimeoutError.new(
        message: "Read timed out after #{effective.timeout / 1000.0} seconds"
      )
    rescue Faraday::ConnectionFailed => e
      raise ShipEngineRb::Exceptions::SystemError.new(
        message: "Connection failed: #{e.message}",
        code: ShipEngineRb::Exceptions::ErrorCode.get(:UNSPECIFIED),
        request_id: nil
      )
    end
  end
end
