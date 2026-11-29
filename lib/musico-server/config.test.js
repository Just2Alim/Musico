const assert = require('node:assert/strict');
const test = require('node:test');
const { requireJwtSecret } = require('./config');

test('requires an environment secret with at least 32 characters', () => {
  assert.throws(() => requireJwtSecret(undefined), /JWT_SECRET/);
  assert.throws(() => requireJwtSecret('too-short'), /JWT_SECRET/);
});

test('accepts a sufficiently long configured JWT secret', () => {
  const secret = 'a'.repeat(32);
  assert.equal(requireJwtSecret(secret), secret);
});
