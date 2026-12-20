# frozen_string_literal: true

require 'test_helper'

describe 'ShipEngine transport' do
  client = ShipEngineRb::Client.new('test', retries: 2)
  base = 'https://api.shipengine.com'
  config = { idempotency_key: 'same-attempt' }

  it 'does not replay a purchase after a dropped connection' do
    stub = stub_request(:post, "#{base}/v1/labels")
           .with(headers: { 'Idempotency-Key' => 'same-attempt' }).to_raise(Faraday::ConnectionFailed)
    assert_raises(ShipEngineRb::Exceptions::SystemError) do
      client.labels.create_from_shipment_details({ shipment: {} }, config:)
    end
    assert_requested(stub, times: 1)
  end

  it 'does not replay timed-out parcel or freight bookings' do
    parcel = stub_request(:post, "#{base}/v1/pickups").to_raise(Faraday::TimeoutError)
    freight = stub_request(:post, "#{base}/v-beta/ltl/quotes/q1/pickup").to_raise(Faraday::TimeoutError)
    error = assert_raises(ShipEngineRb::Exceptions::TimeoutError) do
      client.package_pickups.schedule({ label_ids: ['se-1'] }, config: { timeout: 250 })
    end
    assert_requested(parcel, times: 1)
    assert_includes error.message, '0.25 seconds'
    assert_raises(ShipEngineRb::Exceptions::TimeoutError) { client.ltl.book_pickup('q1', {}, config:) }
    assert_requested(freight, times: 1)
  end

  it 'retries reads after connection loss and writes after explicit rate limiting' do
    read = stub_request(:get, "#{base}/v1/labels/se-1").to_raise(Faraday::ConnectionFailed)
           .then.to_return(body: '{"label_id":"se-1"}')
    write = stub_request(:post, "#{base}/v1/labels").to_return(status: 429, headers: { 'Retry-After' => '0' })
            .then.to_return(body: '{"label_id":"se-1"}')
    assert_equal 'se-1', client.labels.get_by_id('se-1')[:label_id]
    assert_equal 'se-1', client.labels.create_from_shipment_details({ shipment: {} })[:label_id]
    assert_requested(read, times: 2)
    assert_requested(write, times: 2)
  end

  it 'does not replay a write for a rate limit code on a server error' do
    failure = { errors: [{ error_type: 'system', error_code: 'rate_limit_exceeded' }] }
    stub = stub_request(:post, "#{base}/v1/labels").to_return(status: 500, body: failure.to_json)
    assert_raises(ShipEngineRb::Exceptions::RateLimitError) { client.labels.create_from_shipment_details({ shipment: {} }) }
    assert_requested(stub, times: 1)
  end

  it 'preserves a conflict and never treats a failed cancellation as success' do
    body = { request_id: 'ref', errors: [{ error_type: 'business_rules', error_code: 'new_code', message: 'Rejected' }] }
    stub_request(:delete, "#{base}/v1/pickups/abc").to_return(status: 409, body: body.to_json)
    error = assert_raises(ShipEngineRb::Exceptions::BusinessRulesError) { client.package_pickups.delete('abc') }
    assert_equal 409, error.response_status
    assert_equal 'ref', error.request_id
    assert_equal 'new_code', error.code
    assert_equal body, error.response_body
  end

  it 'surfaces gateway errors as recoverable system errors even without an API error type' do
    stub_request(:post, "#{base}/v1/labels").to_return(
      { status: 502, body: '<html>gateway</html>', headers: { 'Content-Type' => 'text/html' } },
      { status: 599, body: '{"request_id":"ref","errors":[null]}' }
    )
    [502, 599].each do |status|
      error = assert_raises(ShipEngineRb::Exceptions::SystemError) { client.labels.create_from_shipment_details({ shipment: {} }) }
      assert_equal status, error.response_status
      assert_equal 'ref', error.request_id if status == 599
    end
  end

  it 'preserves both successful results and errors on partial success' do
    body = { carriers: [{ carrier_id: 'se-1' }], errors: [{ message: 'Partial' }] }
    stub_request(:get, "#{base}/v1/carriers").to_return(status: 207, body: body.to_json, headers: { 'Content-Type' => 'application/json' })
    assert_equal body, client.carriers.list
  end
end
