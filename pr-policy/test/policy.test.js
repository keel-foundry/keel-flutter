'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const policy = require('../src/policy');

const config = JSON.parse(
  fs.readFileSync(path.join(__dirname, '..', 'policy.config.json'), 'utf8'),
);

test('branch: accepts the documented formats', () => {
  for (const ref of [
    'feature/PAY-123/add-card-form',
    'hotfix/APP-9/fix-crash',
    'release/2.4.0',
    'back-merge/2.4.0',
    'develop',
    'main',
  ]) {
    assert.equal(policy.validateBranchName(ref, config.branch).ok, true, ref);
  }
});

test('branch: rejects names outside the format', () => {
  for (const ref of [
    'feature/add-card-form',
    'feature/pay-123/add-card-form',
    'feature/PAY-123/Add_Card',
    'random',
    'release/2.4',
  ]) {
    assert.equal(policy.validateBranchName(ref, config.branch).ok, false, ref);
  }
});

test('title: accepts typed titles with a ticket', () => {
  const result = policy.validateTitle('Fixed: [PAY-123] Fix crash', 'fix/PAY-123/x', config.title);
  assert.equal(result.ok, true);
});

test('title: rejects a missing ticket or type', () => {
  assert.equal(policy.validateTitle('Fix crash', 'fix/PAY-1/x', config.title).ok, false);
  assert.equal(policy.validateTitle('Fixed: Fix crash', 'fix/PAY-1/x', config.title).ok, false);
});

test('title: release and back merge branches use their own titles', () => {
  assert.equal(
    policy.validateTitle('Release Candidate 2.4.0', 'release/2.4.0', config.title).ok,
    true,
  );
  assert.equal(policy.validateTitle('Back merge 2.4.0', 'back-merge/2.4.0', config.title).ok, true);
  assert.equal(
    policy.validateTitle('Fixed: [PAY-1] x', 'release/2.4.0', config.title).ok,
    false,
  );
});

test('source-target: enforces the allowed sources', () => {
  const rules = config.sourceTarget;
  assert.equal(policy.validateSourceTarget('feature/PAY-1/x', 'develop', rules).ok, true);
  assert.equal(policy.validateSourceTarget('feature/PAY-1/x', 'main', rules).ok, false);
  assert.equal(policy.validateSourceTarget('hotfix/PAY-1/x', 'main', rules).ok, true);
  assert.equal(policy.validateSourceTarget('release/2.4.0', 'main', rules).ok, true);
  assert.equal(policy.validateSourceTarget('feature/PAY-1/x', 'release/2.4.0', rules).ok, false);
  assert.equal(policy.validateSourceTarget('develop', 'release/2.4.0', rules).ok, true);
  assert.equal(policy.validateSourceTarget('back-merge/2.4.0', 'develop', rules).ok, true);
});

test('source-target: targets without a rule are unrestricted', () => {
  assert.equal(policy.validateSourceTarget('feature/PAY-1/x', 'feature/PAY-2/y', config.sourceTarget).ok, true);
});

test('size: ignores generated files and warns or fails past the limits', () => {
  const small = '10\t5\tlib/a.dart\n900\t0\tlib/a.g.dart\n';
  assert.deepEqual(
    (({ ok, level, lines }) => ({ ok, level, lines }))(policy.validateSize(small, config.size)),
    { ok: true, level: 'ok', lines: 15 },
  );
  const warn = '300\t200\tlib/a.dart\n';
  assert.equal(policy.validateSize(warn, config.size).level, 'warn');
  const fail = '900\t200\tlib/a.dart\n';
  assert.equal(policy.validateSize(fail, config.size).ok, false);
});

test('size: binary files count as zero lines', () => {
  assert.equal(policy.validateSize('-\t-\tassets/logo.png\n', config.size).lines, 0);
});

test('sanitize: removes characters that could forge log commands', () => {
  assert.equal(policy.sanitize('a\nb%c`d'), 'a b c d');
});
