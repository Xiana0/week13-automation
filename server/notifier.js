// Notifies the responsible role (staff). Here it is logged; a real system would send a message.
const { log } = require('./logger');
function notifyRole(role, appt, reason) {
  log('role_notified', { correlationId: appt.correlationId, appointmentId: appt.id, role, reason });
}
module.exports = { notifyRole };
