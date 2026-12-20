# LTL Freight

Less-Than-Truckload (LTL) freight shipping. List LTL carriers, get quotes, schedule and manage pickups, and track LTL shipments. API base: `/v-beta/ltl/`.

## list_carriers

List all LTL carriers connected to the account. Carrier data includes embedded services, options, and package types.

**Method:** `client.ltl.list_carriers(config: {})`

**API Endpoint:** `GET /v-beta/ltl/carriers`

### Parameters

| Name | Type | Required | Description |
|------|------|----------|-------------|
| config | Hash | No | Per-request config overrides (e.g. idempotency_key) |

### Example

```ruby
response = client.ltl.list_carriers
```

### Response

```json
{
  "carriers": [
    {
      "carrier_id": "ltl-1",
      "name": "R+L Carriers"
    }
  ]
}
```

---

## get_quote

Request an LTL freight quote from a specific carrier. Provide origin, destination, and package details.

**Method:** `client.ltl.get_quote(carrier_id, params, config: {})`

**API Endpoint:** `POST /v-beta/ltl/quotes/:carrier_id`

### Parameters

| Name | Type | Required | Description |
|------|------|----------|-------------|
| carrier_id | String | Yes | The LTL carrier ID (e.g. "ltl-1") |
| params | Hash | Yes | Quote request body with `origin`, `destination`, `packages` |
| config | Hash | No | Per-request config overrides |

### params structure

| Name | Type | Required | Description |
|------|------|----------|-------------|
| origin | Hash | Yes | Origin address/location |
| destination | Hash | Yes | Destination address/location |
| packages | Array | Yes | Array of package details |

### Example

```ruby
params = {
  origin: {},
  destination: {},
  packages: []
}
response = client.ltl.get_quote('ltl-1', params)
```

### Response

```json
{
  "quote_id": "q-1",
  "total": {
    "amount": 250.00
  }
}
```

---

## Create a bill of lading without booking

Use `POST /v-beta/ltl/quotes/{quote_id}/bill_of_lading` for a carrier whose pickup is arranged separately. The response includes the document type, format and base64 image.

```ruby
require 'base64'
document = client.ltl.create_bill_of_lading(quote_id, { carrier_instructions: 'Call ahead' })
pdf = Base64.strict_decode64(document.fetch(:image))
```

To book a pickup from a quote and receive its BOL in one call, use `client.ltl.book_pickup(quote_id, pickup_options)`.

## schedule_pickup

Schedule an LTL freight pickup. Provide quote ID and desired pickup date.

**Method:** `client.ltl.schedule_pickup(params, config: {})`

**API Endpoint:** `POST /v-beta/ltl/pickups`

### Parameters

| Name | Type | Required | Description |
|------|------|----------|-------------|
| params | Hash | Yes | Pickup scheduling details |
| config | Hash | No | Per-request config overrides |

### params structure

| Name | Type | Required | Description |
|------|------|----------|-------------|
| quote_id | String | Yes | The quote ID to schedule pickup for |
| pickup_date | String | Yes | Desired pickup date (e.g. "2026-02-20") |

### Example

```ruby
params = {
  quote_id: 'q-1',
  pickup_date: '2026-02-20'
}
response = client.ltl.schedule_pickup(params)
```

### Response

```json
{
  "pickup_id": "p-1"
}
```

---

## update_pickup

Update an existing LTL pickup. Modify pickup date or other scheduling details.

**Method:** `client.ltl.update_pickup(pickup_id, params, config: {})`

**API Endpoint:** `PUT /v-beta/ltl/pickups/:pickup_id`

### Parameters

| Name | Type | Required | Description |
|------|------|----------|-------------|
| pickup_id | String | Yes | The unique identifier of the pickup to update |
| params | Hash | Yes | Updated pickup details |
| config | Hash | No | Per-request config overrides |

### params structure

| Name | Type | Required | Description |
|------|------|----------|-------------|
| pickup_date | String | No | New pickup date (e.g. "2026-02-21") |

### Example

```ruby
params = { pickup_date: '2026-02-21' }
response = client.ltl.update_pickup('p-1', params)
```

### Response

```json
{
  "pickup_id": "p-1"
}
```

---

## cancel_pickup

Cancel an LTL pickup.

**Method:** `client.ltl.cancel_pickup(pickup_id, config: {})`

**API Endpoint:** `DELETE /v-beta/ltl/pickups/:pickup_id`

### Parameters

| Name | Type | Required | Description |
|------|------|----------|-------------|
| pickup_id | String | Yes | The unique identifier of the pickup to cancel |
| config | Hash | No | Per-request config overrides |

### Example

```ruby
client.ltl.cancel_pickup('p-1')
```

### Response

Returns HTTP 204 No Content with an empty body.

---

## track

Use the carrier SCAC and PRO number for `GET /v-beta/ltl/tracking`.

```ruby
response = client.ltl.track({ carrier_code: 'SAIA', pro_number: '12345678901' })
puts response[:status_description]
```
