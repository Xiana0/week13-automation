// Called by the scheduler after a reminder is sent. Does nothing unless SECURE_RECEIVER_URL is set.
const fs = require('fs');
const cfg = require('../config');
const { parseKey } = require('./crypto');
const { sendSecure } = require('./sender');
const { log } = require('../logger');

function publish(appt) {
  if (!cfg.SECURE_RECEIVER_URL) return;
  let key, ca;
  try {
  key = parseKey(cfg.MSG_KEY);
  ca = fs.readFileSync('certs/rootCA.pem');
}
  catch (e) { return log('secure_publish_failed', { correlationId: appt.correlationId, error: 'secure channel not configured' }); }
  sendSecure({ url: cfg.SECURE_RECEIVER_URL, ca, token: cfg.RECEIVER_TOKEN, key, appt })
    .then((r) => log(r.status === 200 ? 'secure_publish_ok' : 'secure_publish_failed', { correlationId: appt.correlationId, status: r.status }))
    .catch((e) => log('secure_publish_failed', { correlationId: appt.correlationId, error: e.code || 'network error' }));
}
module.exports = { publish };
