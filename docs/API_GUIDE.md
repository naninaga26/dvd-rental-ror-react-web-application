# API Guide

Consumer-facing handbook for the DVD Rental HTTP API. The canonical, machine-readable contract lives at [`swagger/v1/swagger.yaml`](../swagger/v1/swagger.yaml) and is served at runtime — keep this guide in sync when that file changes. Companion docs: [Architecture](./ARCHITECTURE.md), [Developer Guide](./DEVELOPER_GUIDE.md), [TDD Guide](./TDD_GUIDE.md).

## Base URL

| Environment | URL |
| --- | --- |
| Local | `http://localhost:3000` |
| Staging | _set per deploy_ |
| Production | _set per deploy_ |

## Versioning

Versioning is **header-based**. Every request must send:

```
Accept: application/vnd.dvdrental.v1+json
```

The URL prefix `/api/v1/...` exists for routing only — the version contract is the `Accept` header. A request without it is rejected with `406 Not Acceptable`. When a future `v2` ships, both versions will be served from the same path prefix and dispatched by the header.

## Tenant header

Every request resolves a tenant on the server side. While token-based auth is being introduced, the tenant is supplied via a request header:

```
X-Tenant-Id: <tenant_id>
```

The server scopes all queries through `Current.tenant` so cross-tenant access is impossible by construction (see [Architecture / Multi-Tenancy](./ARCHITECTURE.md#multi-tenancy)).

## Authentication (placeholder)

Token auth is on the roadmap. Once enabled, clients will send a bearer token in the standard `Authorization` header:

```
Authorization: Bearer <token>
```

The token will be validated in `ApplicationController` and used to resolve both the user and the tenant; the `X-Tenant-Id` header will become a fallback for service-to-service traffic only.

## Error envelope

Errors are returned as a single-key JSON object:

```json
{ "error": "inventory_unavailable" }
```

The value is a short, machine-readable code (snake_case). For 422 responses the `error` field carries the validation failure key; for 4xx domain failures it carries the service result `error_code` (e.g. `customer_blocked`, `invalid_amount`). HTTP status codes follow REST conventions:

| Status | When |
| --- | --- |
| 200 | OK — read or non-creating mutation succeeded |
| 201 | Created — new resource persisted |
| 204 | No Content — delete succeeded |
| 400 | Bad request — malformed JSON or missing required headers |
| 401 | Unauthorised — missing or invalid auth (when enabled) |
| 404 | Not found — resource does not exist for this tenant |
| 406 | Not acceptable — `Accept` header missing or wrong |
| 409 | Conflict — domain rule blocks the request (e.g. inventory in use) |
| 422 | Unprocessable entity — body validation failed |

## Pagination

Collection endpoints support `page` and `per_page` query parameters:

```
GET /api/v1/films?page=2&per_page=50
```

Defaults: `page=1`, `per_page=25`. Maximum: `per_page=100`. Responses wrap collections in a `data` array:

```json
{
  "data": [
    { "id": 1, "title": "ACADEMY DINOSAUR" },
    { "id": 2, "title": "ACE GOLDFINGER" }
  ]
}
```

## Filtering

Simple filters are exposed as additional query parameters on the index action. Supported filters per resource live in the OpenAPI spec; the common ones are:

```
GET /api/v1/films?rating=PG
GET /api/v1/films?title=blade            # case-insensitive substring
GET /api/v1/rentals?customer_id=42
GET /api/v1/rentals?returned=false       # open rentals only
```

Unknown filters are ignored (not an error) so clients can probe safely.

## Sample requests

### List films

```bash
curl -sS http://localhost:3000/api/v1/films \
  -H 'Accept: application/vnd.dvdrental.v1+json' \
  -H 'X-Tenant-Id: 1'
```

Response:

```json
{
  "data": [
    {
      "id": 1,
      "title": "ACADEMY DINOSAUR",
      "rental_duration": 3,
      "rental_rate": "4.99",
      "replacement_cost": "19.99",
      "rating": "PG"
    }
  ]
}
```

### Check out a rental

```bash
curl -sS -X POST http://localhost:3000/api/v1/rentals \
  -H 'Accept: application/vnd.dvdrental.v1+json' \
  -H 'X-Tenant-Id: 1' \
  -H 'Content-Type: application/json' \
  -d '{
        "rental": {
          "customer_id": 7,
          "inventory_id": 12,
          "staff_id": 1
        }
      }'
```

Success response (`201 Created`):

```json
{
  "id": 42,
  "rental_date": "2026-05-24T12:34:56Z",
  "return_date": null,
  "customer_id": 7,
  "inventory_id": 12,
  "staff_id": 1
}
```

Conflict response (`422 Unprocessable Entity` — inventory already rented out):

```json
{ "error": "inventory_unavailable" }
```

## OpenAPI document

The full machine-readable contract is OpenAPI 3.0.1 and lives at `swagger/v1/swagger.yaml`. Its top-level shape:

```yaml
openapi: 3.0.1
info:
  title: DVD Rental API
  version: v1
servers:
  - url: http://localhost:3000
paths:
  /api/v1/films:    { get: ..., post: ... }
  /api/v1/rentals:  { post: ... }
  /api/v1/payments: { post: ... }
components:
  securitySchemes:
    TenantId:
      type: apiKey
      in: header
      name: X-Tenant-Id
  schemas:
    Film:    { ... }
    Rental:  { ... }
    Payment: { ... }
    Error:   { ... }
```

The interactive Swagger UI is mounted at:

```
http://localhost:3000/api-docs
```

The raw YAML is served at `http://localhost:3000/api-docs/v1/swagger.yaml`. Regenerate it from the request specs with `bundle exec rake rswag:specs:swaggerize` (see [Developer Guide](./DEVELOPER_GUIDE.md#working-with-the-api-documentation)).
