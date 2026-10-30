# Week 13 - Automation Foundation (SA7)

## 1. Workflow boundary
**In scope:** automatic reminder before an appointment, bounded retries on delivery failure, closing expired appointments, a manual-review queue for permanent failures, structured logs.
**Out of scope:** real SMS/email providers (delivery is mocked), authentication (Week 14), user accounts, payments.

## 2. Trigger decision
A **time-based scheduler** (`server/scheduler.js`) runs every `TICK_MS` (5 s) and checks every active appointment.
*Why:* it also handles retries and expiry, which are time-driven. A one-off timer per appointment would be lost if the server restarted. The tick approach is simple and easy to test with a simulated clock.

## 3. Status flow
```
scheduled -> reminded
scheduled -> retrying -> reminded
scheduled/retrying -> needs_review -> resolved     (permanent error, or retries exhausted)
scheduled/retrying -> expired                      (start time passed)
scheduled/retrying -> cancelled                    (user cancels)
```

## 4. Retry and recovery policy
| Error kind | Example | Action |
|---|---|---|
| TRANSIENT | network timeout | retry, max 3 attempts total, wait 30 s then 2 min |
| PERMANENT | invalid contact | no retry, go straight to `needs_review` |
| Retries exhausted | 3rd attempt fails | `needs_review` |

Staff clear the queue with `POST /appointments/:id/resolve` plus a note. Values are in `server/config.js`.

## 5. API contract
Base URL `http://localhost:3000`. Errors use `{ "error": { "code", "message" } }`.

| Method & path | Purpose | Success | Errors |
|---|---|---|---|
| `POST /appointments` | create | 201 + appointment | 400 INVALID_JSON, 422 VALIDATION |
| `GET /appointments` | list all | 200 | - |
| `GET /review-queue` | items needing staff | 200 | - |
| `POST /appointments/:id/cancel` | cancel | 200 | 404, 409 INVALID_STATE |
| `POST /appointments/:id/resolve` | staff closes review item | 200 | 404, 409 INVALID_STATE |

Create request: `{ "studentName": "Ana", "service": "Advising", "startsAt": "2026-11-05T09:00:00Z" }`
(`failMode`: `none` / `transient` / `permanent` is for demo only.)

## 6. Structured logs
One JSON object per line in `evidence/app.log`: `ts`, `event`, `appointmentId`, `attempt`, `errorKind`, `error`.
Events: `appointment_created`, `reminder_sent`, `delivery_failed_will_retry`, `routed_to_manual_review`, `appointment_expired`, `appointment_cancelled`, `manual_review_resolved`. No personal data is logged, only IDs.

## 7. Flutter Web screen flow
1. **Appointments list** - shows status chips; calls `GET /appointments`.
2. **New appointment** - form with client-side validation; calls `POST /appointments`.
3. **Review queue (staff)** - calls `GET /review-queue`; "Resolve" button with a note field.

## 8. Evidence (run `node server/demo.js`, `node server/api-test.js`)
| Case | Expected | Actual |
|---|---|---|
| Normal | reminded, 1 attempt | reminded, 1 attempt |
| Transient failure | fails once, then reminded on attempt 2 | matches (see `evidence/demo-output.txt`) |
| Permanent failure | needs_review, 1 attempt | matches |
| Start time passed | expired, 0 attempts | matches |
| API validation tests | 7 PASS | 7 PASS (`evidence/api-test-output.txt`) |

**Limitations:** in-memory storage (data is lost on restart); mock delivery; not production-ready.

## 9. Maintainability note
- `config.js` holds every tunable number; no magic values elsewhere.
- `sender.js` is the only file that knows about delivery. To use real email/SMS, replace `sendReminder` and keep throwing `DeliveryError('TRANSIENT'|'PERMANENT', ...)`.
- `store.js` is the only file that knows about storage. Swap it for a database without touching the scheduler.
- `scheduler.processOne` is a pure function of (appointment, time), so it is easy to test with a fake clock (see `demo.js`).
