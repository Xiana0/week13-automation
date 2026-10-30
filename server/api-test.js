// Repeatable checks:  node server/api-test.js
process.env.LOG_FILE = require('path').join(__dirname, '..', 'evidence', 'api-test.log');
require('fs').writeFileSync(process.env.LOG_FILE, '');
const http = require('http');
const server = require('./server');
require('./logger').setSilent(true);

const call = (port, method, path, role, body) => new Promise((ok) => {
  const headers = { 'Content-Type': 'application/json' }; if (role) headers['x-role'] = role;
  const r = http.request({ port, method, path, headers }, (res) => {
    let d = ''; res.on('data', (c) => (d += c));
    res.on('end', () => ok({ status: res.statusCode, body: d ? JSON.parse(d) : {} }));
  });
  if (body !== undefined) r.write(typeof body === 'string' ? body : JSON.stringify(body)); r.end();
});

server.listen(0, async () => {
  const port = server.address().port, future = new Date(Date.now() + 86400000).toISOString();
  const good = { studentName: 'Ana', service: 'Advising', startsAt: future };
  const T = [ // [name, expectedStatus, actualPromise]
    ['HAPPY: create valid appointment', 201, () => call(port, 'POST', '/appointments', 'student', good)],
    ['ADVERSE 1: missing name', 422, () => call(port, 'POST', '/appointments', 'student', { ...good, studentName: ' ' })],
    ['ADVERSE 2: start time in the past', 422, () => call(port, 'POST', '/appointments', 'student', { ...good, startsAt: '2020-01-01T00:00:00Z' })],
    ['ADVERSE 3: service not in list', 422, () => call(port, 'POST', '/appointments', 'student', { ...good, service: 'Hacking' })],
    ['ADVERSE 4: malformed JSON', 400, () => call(port, 'POST', '/appointments', 'student', '{bad json')],
    ['ADVERSE 5: no role (unauthenticated)', 401, () => call(port, 'GET', '/appointments', null)],
    ['ADVERSE 6: student opens review queue (unauthorized)', 403, () => call(port, 'GET', '/review-queue', 'student')],
    ['ADVERSE 7: unknown appointment', 404, () => call(port, 'POST', '/appointments/99/cancel', 'student')],
    ['HAPPY: cancel appointment', 200, () => call(port, 'POST', '/appointments/1/cancel', 'student')],
    ['ADVERSE 8: cancel twice', 409, () => call(port, 'POST', '/appointments/1/cancel', 'student')],
    ['ADVERSE 9: student resolves a review item', 403, () => call(port, 'POST', '/appointments/1/resolve', 'student', {})],
    ['ADVERSE 10: students cannot see lastError field', 200, async () => { const r = await call(port, 'GET', '/appointments', 'student'); return { status: 'lastError' in r.body[0] ? 500 : 200 }; }],
  ];
  let pass = 0;
  for (const [name, expected, run] of T) {
    const actual = (await run()).status;
    if (actual === expected) pass += 1;
    console.log(`${actual === expected ? 'PASS' : 'FAIL'}  ${name}  (expected ${expected}, actual ${actual})`);
  }
  console.log(`\n${pass}/${T.length} passed  -  ${new Date().toISOString()}`);
  server.close(); process.exit(pass === T.length ? 0 : 1);
});
