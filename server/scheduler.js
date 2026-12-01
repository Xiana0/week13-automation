const cfg = require('./config');
const store = require('./store');
const { sendReminder } = require('./sender');
const { notifyRole } = require('./notifier');
const { log } = require('./logger');
const outbox = require('./secure/outbox'); // Week 14: optional encrypted hand-off

// Status flow:
//   scheduled -> reminded
//   scheduled -> retrying -> reminded
//   scheduled/retrying -> needs_review   (permanent error OR retries used up) -> resolved (staff)
//   scheduled/retrying -> expired        (start time passed)
function processOne(a, now) {
  if (!['scheduled', 'retrying'].includes(a.status)) return;
  const base = { correlationId: a.correlationId, appointmentId: a.id };

  if (a.startsAt <= now) {
    a.status = 'expired';
    return log('appointment_expired', { ...base, attempts: a.attempts });
  }
  const windowOpen = a.startsAt - cfg.REMINDER_LEAD_MS <= now;
  if (!windowOpen || a.nextAttemptAt > now) return; // not due yet

  a.attempts += 1;
  try {
    sendReminder(a);
    a.status = 'reminded';
    a.lastError = null;
    log('reminder_sent', { ...base, attempt: a.attempts });
    outbox.publish(a); // no-op unless SECURE_RECEIVER_URL is set
  } catch (err) {
    a.lastError = err.message;
    if (err.kind === 'PERMANENT' || a.attempts >= cfg.MAX_ATTEMPTS) {
      a.status = 'needs_review';
      log('routed_to_manual_review', { ...base, attempt: a.attempts, errorKind: err.kind, error: err.message });
      notifyRole('staff', a, err.kind === 'PERMANENT' ? 'permanent delivery failure' : 'retries exhausted');
    } else {
      a.status = 'retrying';
      a.nextAttemptAt = now + cfg.BACKOFF_MS[a.attempts - 1];
      log('delivery_failed_will_retry', { ...base, attempt: a.attempts, errorKind: err.kind, error: err.message, retryAt: new Date(a.nextAttemptAt).toISOString() });
    }
  }
}

function tick(now = Date.now()) { store.all().forEach((a) => processOne(a, now)); }
function start() { return setInterval(() => tick(), cfg.TICK_MS); }
module.exports = { tick, start };
