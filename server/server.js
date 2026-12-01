const http = require('http');
const https = require('https');
const fs = require('fs');
const path = require('path');
const cfg = require('./config');
const store = require('./store');
const scheduler = require('./scheduler');
const { log } = require('./logger');

// ---- helpers ----------------------------------------------------------------
const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'Content-Type, x-role',
  'Access-Control-Allow-Methods': 'GET,POST,OPTIONS',
};
const send = (res, code, body) => { res.writeHead(code, { 'Content-Type': 'application/json', ...CORS }); res.end(JSON.stringify(body)); };
const fail = (res, code, errCode, message) => send(res, code, { error: { code: errCode, message } });
const readBody = (req) => new Promise((ok) => {
  let d = ''; req.on('data', (c) => (d += c));
  req.on('end', () => { try { ok(JSON.parse(d || '{}')); } catch { ok(null); } });
});
// Students never see internal diagnostics or demo fields.
const view = (a, role) => {
  const { failMode, nextAttemptAt, ...safe } = a;
  if (role !== 'staff') delete safe.lastError;
  return safe;
};

// Role check from the x-role header. NOT real security (anyone can set a header);
// proper authentication is Week 14. It exists so the UI can show 401/403 states.
function roleOf(req, res, requiredRole) {
  const role = req.headers['x-role'];
  if (!['student', 'staff'].includes(role)) { fail(res, 401, 'AUTH_REQUIRED', 'Please choose a role to continue.'); return null; }
  if (requiredRole && role !== requiredRole) { fail(res, 403, 'FORBIDDEN', 'Staff access is required.'); return null; }
  return role;
}

// ---- routes -----------------------------------------------------------------
const server = http.createServer(async (req, res) => {
  try {
    if (req.method === 'OPTIONS') return send(res, 204, {});
    const p = new URL(req.url, 'http://x').pathname.split('/').filter(Boolean);

    if (req.method === 'GET' && p[0] === 'appointments' && !p[1]) {
      const role = roleOf(req, res); if (!role) return;
      return send(res, 200, store.all().map((a) => view(a, role)));
    }
    if (req.method === 'GET' && p[0] === 'review-queue') {
      const role = roleOf(req, res, 'staff'); if (!role) return;
      return send(res, 200, store.all().filter((a) => a.status === 'needs_review').map((a) => view(a, role)));
    }

    if (req.method === 'POST' && p[0] === 'appointments' && !p[1]) {
      const role = roleOf(req, res); if (!role) return;
      const b = await readBody(req);
      if (!b) return fail(res, 400, 'INVALID_JSON', 'Request body must be valid JSON.');
      const name = String(b.studentName || '').trim();
      const startsAt = Date.parse(b.startsAt);
      if (!name) return fail(res, 422, 'VALIDATION', 'Student name is required.');
      if (name.length > 80) return fail(res, 422, 'VALIDATION', 'Student name must be 80 characters or fewer.');
      if (!cfg.SERVICES.includes(b.service)) return fail(res, 422, 'VALIDATION', 'Please choose a listed service.');
      if (Number.isNaN(startsAt)) return fail(res, 422, 'VALIDATION', 'Start time must be a valid date.');
      if (startsAt <= Date.now()) return fail(res, 422, 'VALIDATION', 'Start time must be in the future.');
      const failMode = cfg.DEMO_MODE && ['transient', 'permanent'].includes(b.failMode) ? b.failMode : 'none';
      const a = store.create({ studentName: name, service: b.service, startsAt, failMode });
      log('appointment_created', { correlationId: a.correlationId, appointmentId: a.id });
      return send(res, 201, view(a, role));
    }

    if (req.method === 'POST' && p[0] === 'appointments' && p[1] && p[2]) {
      const needStaff = p[2] === 'resolve' ? 'staff' : undefined;
      const role = roleOf(req, res, needStaff); if (!role) return;
      const a = store.get(p[1]);
      if (!a) return fail(res, 404, 'NOT_FOUND', 'Appointment not found.');
      if (p[2] === 'cancel') {
        if (!['scheduled', 'retrying'].includes(a.status)) return fail(res, 409, 'INVALID_STATE', `Cannot cancel an appointment that is ${a.status}.`);
        a.status = 'cancelled';
        log('appointment_cancelled', { correlationId: a.correlationId, appointmentId: a.id });
        return send(res, 200, view(a, role));
      }
      if (p[2] === 'resolve') {
        if (a.status !== 'needs_review') return fail(res, 409, 'INVALID_STATE', 'Only items in the review queue can be resolved.');
        const b = (await readBody(req)) || {};
        a.status = 'resolved';
        log('manual_review_resolved', { correlationId: a.correlationId, appointmentId: a.id, noteLength: String(b.note || '').length });
        return send(res, 200, view(a, role));
      }
    }
    fail(res, 404, 'NOT_FOUND', 'Route not found.');
  } catch (err) {
    log('server_error', { error: err.message }); // detail stays in the protected log
    fail(res, 500, 'SERVER_ERROR', 'Something went wrong. Please try again later.');
  }
});

if (require.main === module) {
  const keyPath = process.env.TLS_KEY_FILE || 'certs/key.pem';
  const certPath = process.env.TLS_CERT_FILE || 'certs/cert.pem';

  const key = fs.readFileSync(path.resolve(keyPath));
  const cert = fs.readFileSync(path.resolve(certPath));

  const secureServer = https.createServer({ key, cert }, async (req, res) => {
  server.emit('request', req, res);
});
  secureServer.listen(cfg.PORT, () => {
    log('server_started', {
      port: cfg.PORT,
      https: true,
      demoMode: cfg.DEMO_MODE
    });
  });

  scheduler.start();
}

module.exports = server;