// In-memory store. Replace with a database later without touching scheduler.js.
const crypto = require('crypto');
const items = new Map();
let nextId = 0;

function create(data) {
  nextId += 1;
  const appt = {
    id: nextId,
    correlationId: crypto.randomUUID(), // appears in every log line for this appointment
    status: 'scheduled',
    attempts: 0,
    nextAttemptAt: 0,
    lastError: null,
    failMode: 'none',
    ...data,
  };
  items.set(nextId, appt);
  return appt;
}
const get = (id) => items.get(Number(id));
const all = () => [...items.values()];
function reset() { items.clear(); nextId = 0; }

module.exports = { create, get, all, reset };
