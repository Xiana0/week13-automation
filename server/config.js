// Settings come from environment variables or an optional .env file (never committed).
const fs = require('fs');
const path = require('path');

const envFile = path.join(__dirname, '..', '.env');
if (fs.existsSync(envFile)) {
  for (const line of fs.readFileSync(envFile, 'utf8').split(/\r?\n/)) {
    const m = line.match(/^\s*([A-Z0-9_]+)\s*=\s*(.*?)\s*$/);
    if (m && !(m[1] in process.env)) process.env[m[1]] = m[2];
  }
}
const num = (key, fallback) => {
  const v = Number(process.env[key]);
  return process.env[key] !== undefined && !Number.isNaN(v) ? v : fallback;
};

module.exports = {
  PORT: num('PORT', 3000),
  TICK_MS: num('TICK_MS', 5000),
  REMINDER_LEAD_MS: num('REMINDER_LEAD_MS', 60 * 60 * 1000), // remind 1 hour before
  MAX_ATTEMPTS: num('MAX_ATTEMPTS', 3),
  BACKOFF_MS: [num('BACKOFF_1_MS', 30 * 1000), num('BACKOFF_2_MS', 2 * 60 * 1000)],
  DEMO_MODE: process.env.DEMO_MODE === 'true',
  SERVICES: ['Registrar consultation', 'Advising', 'Scholarship inquiry'],

  // ---- Week 14: secure channel to the notification receiver (all optional) ----
  SECURE_RECEIVER_URL: process.env.SECURE_RECEIVER_URL || '', // e.g. https://localhost:3443/messages
  RECEIVER_PORT: num('RECEIVER_PORT', 3443),
  MSG_KEY: process.env.MSG_KEY || '',             // 32 random bytes, base64 (secret)
  RECEIVER_TOKEN: process.env.RECEIVER_TOKEN || '', // shared API token (secret)
  TLS_KEY_FILE: process.env.TLS_KEY_FILE || '',
  TLS_CERT_FILE: process.env.TLS_CERT_FILE || '',   // also used by the sender to trust the receiver
};
