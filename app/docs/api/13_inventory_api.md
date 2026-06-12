# API Slice 15 — Inventory Management

Base URL: `{BASE_URL}/api/inventory/`  
Auth: `Authorization: Bearer <token>`  
Tenant: `x-school-id: <school_id>`

---

## Asset Categories

```
GET    /api/inventory/categories
POST   /api/inventory/categories        Body: {name, icon, color_hex, description}
PUT    /api/inventory/categories/{id}
DELETE /api/inventory/categories/{id}
```

---

## Assets

### List
```
GET /api/inventory/assets?category_id=&condition=&status=&search=&page=
```
Response `200`:
```json
{
  "success": true,
  "data": {
    "assets": [
      {
        "id": "1", "asset_code": "AST-001",
        "name": "Ordinateur Dell OptiPlex",
        "brand": "Dell", "model": "OptiPlex 7090",
        "category_name": "Informatique",
        "condition": "good", "status": "in_use",
        "location_room": "Salle 12",
        "assigned_to_name": "Ahmed Benali",
        "photo_url": null
      }
    ],
    "meta": { "current_page": 1, "last_page": 8, "total": 148 }
  }
}
```

### Get by ID
```
GET /api/inventory/assets/{id}
```
Returns full detail + maintenance history.

### Get by QR
```
GET /api/inventory/assets/qr/{qr_code}
```

### Create / Update / Delete
```
POST   /api/inventory/assets
PUT    /api/inventory/assets/{id}
DELETE /api/inventory/assets/{id}
```
Body fields: name, category_id, brand, model, serial_number, purchase_date, purchase_price, current_value, supplier, location_room, location_building, condition, status, warranty_expires_at, photo_url.

### Assign
```
PUT /api/inventory/assets/{id}/assign
```
```json
{ "user_id": "42", "room": "Salle 12" }
```

### Update condition
```
PUT /api/inventory/assets/{id}/condition
```
```json
{ "condition": "needs_repair", "notes": "Écran fissuré" }
```

---

## Stock Items

### List
```
GET /api/inventory/stock?category_id=&low_stock=true&search=&page=
```

### Get / Create / Update / Delete
```
GET    /api/inventory/stock/{id}
POST   /api/inventory/stock
PUT    /api/inventory/stock/{id}
DELETE /api/inventory/stock/{id}
```

### Low stock
```
GET /api/inventory/stock/low-stock
```
Returns items where `current_quantity <= minimum_quantity`.

---

## Stock Transactions

### Record
```
POST /api/inventory/stock/{id}/transaction
```
```json
{
  "type": "out",
  "quantity": 5,
  "reason": "Distribution classe 6A",
  "reference_number": "REQ-2024-42",
  "notes": "",
  "transaction_date": "2024-11-01"
}
```
Auto-calculates `quantity_after`. Sends FCM alert if result < `minimum_quantity`.

Response `201`:
```json
{
  "success": true,
  "data": {
    "transaction": { "id": "12", "quantity_after": 28, ... },
    "stock_item": { "current_quantity": 28, ... }
  }
}
```

### History
```
GET /api/inventory/stock/{id}/history?page=
```

---

## Maintenance

### List
```
GET /api/maintenance?status=&priority=&page=
```

### Create / Update / Delete
```
POST   /api/maintenance
PUT    /api/maintenance/{id}
DELETE /api/maintenance/{id}
```
Body: asset_id, issue_description, priority, assigned_to, estimated_cost.

### Resolve
```
PUT /api/maintenance/{id}/resolve
```
```json
{
  "resolution_notes": "Remplacement du disque dur",
  "actual_cost": 350.00,
  "final_condition": "good"
}
```
Sets `status = completed`, `resolved_at = now()`, updates asset condition.

---

## Reports

```
GET /api/inventory/report
```
Response `200`:
```json
{
  "success": true,
  "data": {
    "report": {
      "total_assets": 148,
      "assets_in_use": 112,
      "assets_under_maintenance": 8,
      "assets_disposed": 5,
      "condition_breakdown": {
        "excellent": 42, "good": 65, "fair": 28,
        "needs_repair": 8, "damaged": 3, "disposed": 2
      },
      "total_stock_value": 12450.00,
      "low_stock_count": 7,
      "maintenance_pending_count": 6,
      "recently_added_assets": [ ... ]
    }
  }
}
```
