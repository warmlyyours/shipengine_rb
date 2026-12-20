# frozen_string_literal: true

module ShipEngineRb
  module Domain
    # Legacy Shipsurance endpoints.
    class Insurance
      def initialize(internal_client)
        @internal_client = internal_client
      end

      # @param config [Hash?]
      # @return [Hash]
      # @deprecated ShipEngine deprecated this Shipsurance operation.
      def get_balance(config: {})
        @internal_client.get('/v1/insurance/shipsurance/balance', {}, config)
      end

      # @param params [Hash] - { currency:, amount: }
      # @param config [Hash?]
      # @return [Hash]
      # @deprecated ShipEngine deprecated this Shipsurance operation.
      def add_funds(params, config: {})
        @internal_client.patch('/v1/insurance/shipsurance/add_funds', params, config)
      end

      # Connects Shipsurance insurance to your ShipEngine account.
      #
      # @param config [Hash] optional request configuration (e.g., idempotency_key)
      # @return [Hash] connection result with status
      # @example
      #   result = client.insurance.connect
      # @deprecated ShipEngine deprecated this Shipsurance operation.
      def connect(config: {})
        @internal_client.post('/v1/connections/insurance/shipsurance', {}, config)
      end

      # Disconnects Shipsurance insurance from your ShipEngine account.
      #
      # @param config [Hash] optional request configuration (e.g., idempotency_key)
      # @return [Hash] empty response or confirmation of disconnection
      # @example
      #   client.insurance.disconnect
      # @deprecated ShipEngine deprecated this Shipsurance operation.
      def disconnect(config: {})
        @internal_client.delete('/v1/connections/insurance/shipsurance', {}, config)
      end
    end
  end
end
