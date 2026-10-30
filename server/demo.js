// Evidence generator:  node server/demo.js   (simulated clock, runs instantly)
const fs = require('fs');
const store = require('./store');
const sched = require('./scheduler');
const cfg = require('./config');
const logger = require('./logger');
fs.writeFileSync(logger.FILE, '');
store.reset();

const H = 3600 * 1000, t0 = Date.now();
const mk = (name, failMode, startsInMs) => store.create({ studentName: name, service: 'Registrar consultation', startsAt: t0 + startsInMs, failMode });
mk('Case 1 - success', 'none', 2 * H);
mk('Case 2 - transient failure, recovered by retry', 'transient', 2 * H);
mk('Case 3 - permanent failure, routed to staff', 'permanent', 2 * H);
mk('Case 4 - start time passed, expired', 'none', H / 2);

console.log('--- Run 1: reminder window open ---');
let now = t0 + H + 1000; sched.tick(now);
console.log('--- Run 2: after first backoff ---');
now += cfg.BACKOFF_MS[0] + 1000; sched.tick(now);
console.log('--- Final states ---');
console.table(store.all().map((a) => ({ id: a.id, case: a.studentName, status: a.status, attempts: a.attempts })));
