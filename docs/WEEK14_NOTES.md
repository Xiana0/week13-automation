# Week 14 - Secure Data Exchange (SA8 + IA5)

## 1. Scope (bounded workflow)
| Item | Decision |
|---|---|
| Actors | Reminder service (sender), notification receiver, staff (reads logs) |
| Trigger | A reminder is successfully sent by the Week 13 scheduler |
| Trusted inputs | The scheduler's appointment record (already validated in Week 13) |
| Validation | Receiver checks token, size, JSON shape, authenticity, freshness, replay, payload shape |
| Steps | minimize -> encrypt -> send over HTTPS -> verify -> store minimized record -> log |
| Outputs | Receiver `inbox` record; structured log lines |
| Dependencies | Node `crypto` (AES-256-GCM), Node `https`, OpenSSL (test certificate only) |
| Non-goals | Real SMS/email, key rotation service, user login (next step), production certificates |

## 2. Data classification and minimization
| Field | Sensitivity | Sent to receiver? | Why |
|---|---|---|---|
| studentName | personal | **No** | receiver does not need it (data minimization) |
| service | low | No | not needed |
| appointmentId | internal | Yes (encrypted) | needed to identify the reminder |
| startsAt | internal | Yes (encrypted) | needed to show the time |
| MSG_KEY, RECEIVER_TOKEN | secret | never | live only in `.env` |

Security goals: **confidentiality** (encryption + HTTPS), **integrity and authenticity** (GCM tag, API token), **freshness** (timestamp window), **no replay** (message id remembered), **accountability** (correlation id in logs, no secrets in logs).

## 3. Sequence diagram (trust boundary = the network)
```mermaid
sequenceDiagram
  participant S as Scheduler / Sender
  participant N as Network (untrusted)
  participant R as Receiver
  S->>S: minimize record (drop studentName)
  S->>S: encrypt with MSG_KEY (AES-256-GCM, header as AAD)
  S->>N: HTTPS POST /messages + x-api-token
  N->>R: (encrypted twice: TLS + payload)
  R->>R: check token, size, shape
  R->>R: decrypt + verify tag (reject if altered / wrong key)
  R->>R: check timestamp window, then replay cache
  R-->>S: 200 OK or safe error code
  R->>R: log id + correlation id only (never payload, key, token)
```
Failure paths: bad token 401, malformed 400, altered/wrong key 400, expired 400, replay 409, too large 413, untrusted certificate = connection refused.

## 4. Acceptance criteria (measurable)
1. A valid message returns 200 and the receiver stores only `appointmentId` and `startsAt`.
2. A missing or wrong token returns 401 and nothing is stored.
3. A message with any changed ciphertext or header field returns 400.
4. A message older than 60 seconds returns 400 EXPIRED.
5. Sending the same message id twice returns 409 on the second attempt.
6. A body over 4 KB returns 413.
7. A client that does not trust the certificate cannot connect.
8. Logs contain no key, token or student name.
9. The repository contains no real secret (only `.env.example` with empty values).

## 5. Decision record
**Chosen:** TLS (HTTPS) for transport **plus** AES-256-GCM on the payload with a pre-shared key, a shared API token, a 60-second timestamp window and a replay cache.
*Why:* GCM from Node's built-in crypto is an established, authenticated mode (no custom crypto); the AAD binds the header to the ciphertext; it needs no extra packages.

**Alternative considered: TLS only (no payload encryption).**
- Advantages: simplest, nothing extra to manage.
- Not chosen because the payload would be readable at any point that terminates TLS (proxy, logs) and the assignment asks for authenticated encryption of the sensitive payload.

**Alternative considered: HMAC signing only.**
- Advantages: detects tampering, simple.
- Not chosen because it gives no confidentiality.

**Alternative considered: public-key encryption (RSA/ECDH).**
- Advantages: no shared secret to distribute.
- Not chosen because it adds key-management complexity beyond this scope; noted as the better choice at larger scale.

## 6. Threat summary
| Threat | Control | Test |
|---|---|---|
| Eavesdropping | HTTPS + payload encryption | cert test, no plaintext in inbox |
| Tampering | GCM tag + header as AAD | adverse 3, 4 |
| Impersonation | API token (constant-time compare) | adverse 1, 2 |
| Replay | message id cache + timestamp window | adverse 5, 6 |
| Oversized / malformed input | size cap, shape checks | adverse 8, 9 |
| Secret leakage | `.env` git-ignored, logs scrubbed | log check |

## 7. Key and secret handling
- `MSG_KEY` (32 random bytes) and `RECEIVER_TOKEN` are created by `scripts/gen-secrets.js` and stored only in `.env`, which is git-ignored.
- The test certificate and private key are created by `scripts/gen-cert.js` into `certs/` (git-ignored, valid 30 days).
- To rotate: generate new values, update `.env` on both sides, restart both services.

## 8. Test evidence (`node server/secure/secure-test.js`)
Record your own **prediction before running**, then the actual result.
| # | Case | Predicted (write yours) | Actual |
|---|---|---|---|
| 1 | valid message | | 200 |
| 2 | missing token | | 401 |
| 3 | wrong token | | 401 |
| 4 | altered ciphertext | | 400 |
| 5 | altered header | | 400 |
| 6 | replay (2nd send) | | 409 |
| 7 | expired | | 400 |
| 8 | wrong key | | 400 |
| 9 | oversized | | 413 |
| 10 | malformed JSON | | 400 |
| 11 | untrusted certificate | | refused |
| 12 | log scrub | | clean |
Full output: `evidence/week14-secure-test-output.txt`; log: `evidence/week14-secure.log`. Week 13 regression: `api-test.js` 12/12 and `demo.js` unchanged.

## 9. Limitations and residual risk
- Pre-shared key: if `.env` leaks, both confidentiality and authenticity are lost until rotated.
- Replay cache is in memory: it resets when the receiver restarts (a replay inside the 60 s window after a restart would be accepted).
- Clock differences larger than 60 s will reject valid messages.
- Self-signed test certificate: real deployments need a certificate from a trusted authority.
- Demo `x-role` header is not real authentication (next step).
- Not production-ready.
