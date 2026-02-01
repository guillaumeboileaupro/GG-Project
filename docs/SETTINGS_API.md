# Settings API (v1)

All endpoints require JWT (Authorization: Bearer ...).

Base URL (dev):
- http://localhost:3000 (Docker default)
- http://api.localhost (via Traefik, if enabled)

## Account / Profile

GET `/me`
- Returns basic profile fields.

Response:
```json
{
  "id": "66f1...",
  "email": "user@example.com",
  "displayName": "Guillaume",
  "username": "guigui",
  "bio": "Short bio",
  "avatarAssetId": "66f2...",
  "createdAt": "2026-01-29T10:20:30.000Z",
  "lastLoginAt": "2026-01-29T11:00:00.000Z"
}
```

PATCH `/me`
- Update profile fields (partial).

Request:
```json
{
  "displayName": "Guillaume B.",
  "username": "guigui",
  "bio": "Bio courte"
}
```

POST `/me/avatar`
- Set avatar via an existing Drive asset.
  - 403 if asset does not belong to the user.

Request:
```json
{ "avatarAssetId": "66f2..." }
```

Response:
```json
{ "id": "...", "email": "...", "displayName": "...", "avatarAssetId": "66f2..." }
```

## Settings

GET `/settings`
- Returns settings, creates defaults if missing.

PATCH `/settings`
- Partial update.

Request:
```json
{
  "appearance": { "theme": "dark", "denseMode": true },
  "locale": { "timezone": "Europe/Paris" },
  "notifications": { "emailEnabled": false },
  "privacy": { "accountVisibility": "private" },
  "advanced": { "telemetryEnabled": false }
}
```

Response:
```json
{
  "userId": "66f1...",
  "appearance": { "theme": "dark", "denseMode": true, "reduceMotion": false },
  "locale": { "language": "fr", "timezone": "Europe/Paris", "dateFormat": "auto", "timeFormat": "24h" },
  "notifications": { "emailEnabled": false, "systemEnabled": true, "calendarReminders": true, "shareAlerts": true },
  "privacy": { "accountVisibility": "private", "allowLinkSharing": true, "allowPublicIndexing": false },
  "security": { "twoFactorEnabled": false },
  "advanced": { "telemetryEnabled": false },
  "createdAt": "...",
  "updatedAt": "..."
}
```

## Security

POST `/security/change-password`
- Validates current password, updates hash, revokes sessions.

Request:
```json
{ "currentPassword": "OldPass123!", "newPassword": "NewPass123!" }
```

GET `/security/sessions`
- Lists active sessions.

Response:
```json
[
  {
    "id": "66f3...",
    "userAgent": "Mozilla/5.0...",
    "ip": "127.0.0.1",
    "createdAt": "...",
    "lastSeenAt": "...",
    "isCurrent": true
  }
]
```

POST `/security/sessions/revoke`
```json
{ "sessionId": "66f3..." }
```

POST `/security/sessions/revoke-all`
```json
{ "keepCurrent": true }
```

## Export / Delete

POST `/account/export`
- Returns a JSON bundle (v1).

Response:
```json
{
  "user": { "id": "...", "email": "...", "displayName": "..." },
  "settings": { "appearance": { "theme": "system" } },
  "notes": [],
  "calendarEvents": [],
  "shares": [],
  "assetsMeta": []
}
```

DELETE `/account`
- Requires confirmation.
  - 400 if confirm is not `DELETE`.

Request:
```json
{ "confirm": "DELETE" }
```

Response:
```json
{ "ok": true }
```

## Error codes
- 400 validation
- 401 unauthenticated
- 403 forbidden (ex: avatar asset not owned)
- 409 username already used
