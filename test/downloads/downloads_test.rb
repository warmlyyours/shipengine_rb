# frozen_string_literal: true

require 'test_helper'
require 'json'

describe 'Downloads' do
  after do
    WebMock.reset!
  end

  client = ShipEngineRb::Client.new('TEST_ycvJAgX6tLB1Awm9WGJmD8mpZ8wXiQ20WhqFowCk32s')

  { 'application/pdf' => "%PDF-1.7\n%\xFF".b, 'image/png' => "\x89PNG\r\n".b, 'application/zpl' => '^XA^XZ' }.each do |type, bytes|
    it "preserves #{type} bytes" do
      stub_request(:get, 'https://api.shipengine.com/v1/downloads/1/abc/file')
        .with(headers: { 'Accept' => '*/*' })
        .to_return(body: bytes, headers: { 'Content-Type' => type })
      assert_equal bytes, client.downloads.download('1/abc/file').b
    end
  end
end
