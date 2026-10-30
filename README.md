# Appointment Reminder Automation (Week 13)

Backend: Node.js 18+, no packages to install. Frontend: Flutter Web.

## Run
```
copy .env.example .env        (Windows)   |   cp .env.example .env
node server/server.js         # API + scheduler on http://localhost:3000
node server/demo.js           # evidence: success, transient retry, permanent failure, expiry
node server/api-test.js       # evidence: 12 API checks (8+ adverse)
```
Flutter Web: see `flutter_web/README_FLUTTER.md`.

## Notes
- `.env.example` has no secrets; `.env` is git-ignored.
- Roles are a simple `x-role` header for the demo only. Real authentication is Week 14.
- Delivery is mocked; storage is in memory. Not production-ready.
