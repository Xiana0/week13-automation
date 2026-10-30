// MOCK delivery service (no real email/SMS, so no credentials are needed).
// appt.failMode simulates problems:
//   none      -> always succeeds
//   transient -> fails on the first attempt only (network timeout)
//   permanent -> always fails (invalid contact), retrying cannot help
class DeliveryError extends Error {
  constructor(kind, message) {
    super(message);
    this.kind = kind; // 'TRANSIENT' or 'PERMANENT'
  }
}

function sendReminder(appt) {
  if (appt.failMode === 'permanent') throw new DeliveryError('PERMANENT', 'Invalid contact: address rejected');
  if (appt.failMode === 'transient' && appt.attempts === 1) throw new DeliveryError('TRANSIENT', 'Network timeout');
  return { delivered: true };
}
module.exports = { sendReminder, DeliveryError };
