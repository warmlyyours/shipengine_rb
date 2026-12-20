# frozen_string_literal: true

module ShipEngineRb
  module Domain
    # Shipping rate retrieval. Get rates for shipments, estimate rates with
    # partial details, and perform bulk rate lookups.
    #
    # @example Basic usage
    #   client = ShipEngineRb::Client.new("YOUR_API_KEY")
    #   rates = client.rates.get_with_shipment_details(shipment_details)
    #   estimate = client.rates.estimate(estimate_details)
    #   rate = client.rates.get_by_id("se-123")
    #
    # @see https://shipengine.github.io/shipengine-openapi/
    class Rates
      def initialize(internal_client)
        @internal_client = internal_client
      end

      # Gets shipping rates for a shipment with full details (carrier, service, addresses, packages).
      #
      # @param shipment_details [Hash] Rate options and shipment details.
      # @param config [Hash] Optional request configuration (e.g. idempotency_key).
      # @return [Hash] Response with rates array (rate_id, carrier, service, amount, delivery_days, etc.).
      # @example
      #   rates = client.rates.get_with_shipment_details({ rate_options: { carrier_ids: ["se-123"] }, shipment: shipment })
      # @see https://shipengine.github.io/shipengine-openapi/
      def get_with_shipment_details(shipment_details, config: {})
        @internal_client.post('/v1/rates', shipment_details, config)
      end

      # Estimates shipping rates with origin, destination, date and weight.
      #
      # @param shipment_details [Hash] Origin and destination fields, ship_date and package weight.
      # @param config [Hash] Optional request configuration (e.g. idempotency_key).
      # @return [Hash] Response with rate estimates (carrier, service, amount, delivery_days).
      # @example
      #   estimate = client.rates.estimate(estimate_details)
      # @see https://shipengine.github.io/shipengine-openapi/
      def estimate(shipment_details, config: {})
        @internal_client.post('/v1/rates/estimate', shipment_details, config)
      end

      # Retrieves a single rate by ID (from a previous rate lookup).
      #
      # @param rate_id [String] The rate ID (e.g. "se-123").
      # @param config [Hash] Optional request configuration (e.g. idempotency_key).
      # @return [Hash] Rate details including carrier, service, amount, delivery_days, and shipment info.
      # @example
      #   rate = client.rates.get_by_id("se-123")
      # @see https://shipengine.github.io/shipengine-openapi/
      def get_by_id(rate_id, config: {})
        @internal_client.get("/v1/rates/#{rate_id}", {}, config)
      end

      # @param params [Hash]
      # @param config [Hash?]
      # @return [Hash]
      def bulk(params, config: {})
        @internal_client.post('/v1/rates/bulk', params, config)
      end
    end
  end
end
