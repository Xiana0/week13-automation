# Week 15 - Testing and Hardening

**Project:** Appointment Automation System  
**Branch:** week15-testing-hardening  
**Date:** December 1, 2026

## 1. Overview

Week 15 focused on testing the appointment automation system, checking application reliability, and verifying secure message delivery between the main server and the secure receiver.

## 2. Test Results

| Test Area | Result |
|---|---|
| Backend API tests | 12/12 passed |
| Secure messaging tests | 14/14 passed |
| Flutter widget tests | 4/4 passed |
| End-to-end secure delivery | Passed |
| Scheduler simulation | 4/4 scenarios passed |

## 3. Scheduler Simulation

Four scenarios were tested:

- Successful reminder delivery.
- Temporary delivery failure followed by successful retry.
- Permanent delivery failure routed to manual review.
- Appointment expiration.

All four scenarios produced the expected results.

## 4. End-to-End Secure Delivery

A test appointment was created through the HTTPS API.

The scheduler triggered the reminder, and the sender encrypted and transmitted the minimized message to the secure receiver.

The main server recorded:

- `appointment_created`
- `reminder_sent`
- `secure_publish_ok` (HTTP 200)

The secure receiver recorded:

- `secure_message_accepted`

The matching correlation IDs confirmed that the message was successfully delivered and accepted.

## 5. Security and Reliability Checks

The secure messaging tests covered:

- Missing and incorrect API tokens.
- Altered ciphertext.
- Invalid timestamps.
- Duplicate message replay.
- Expired messages.
- Incorrect encryption keys.
- Oversized request bodies.
- Malformed JSON.
- Untrusted TLS certificates.
- Log privacy checks.

All 14 secure messaging tests passed.

## 6. Flutter Widget Tests

The Flutter tests checked:

- Required appointment form fields.
- Student name length validation.
- Student navigation visibility.
- Staff review queue navigation visibility.

All four widget tests passed.

## 7. Evidence Files

- `evidence/week15-api-test.log`
- `evidence/week15-secure-test.log`
- `evidence/week15-scheduler-demo.log`
- `evidence/week15-e2e-test.txt`
- `flutter_web/week15-flutter-test-output.txt`

## 8. Known Limitations

- The application currently uses an in-memory appointment store.
- The role selection using the `x-role` header is for demonstration and is not production authentication.
- The secure receiver's inbox and replay tracking are stored in memory.
- The current delivery process uses simulated reminder outcomes.

## 9. Conclusion

Week 15 testing and hardening activities were completed successfully. Backend API tests, secure messaging tests, Flutter widget tests, scheduler simulations, and the end-to-end secure delivery test all produced the expected results.

The project demonstrated successful HTTPS communication, encrypted message delivery, input validation, retry handling, and manual review routing.