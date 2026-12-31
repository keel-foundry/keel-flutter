#!/usr/bin/env node
'use strict';
/**
 * Usage: node cli.js <branch|title|source-target|size> [--config <file>]
 *
 * PR data comes from environment variables, never from shell-interpolated
 * arguments: HEAD_REF, BASE_REF, PR_TITLE, and for `size` a numstat on stdin
 * (`git diff --numstat origin/$BASE_REF...HEAD | node cli.js size`).
 *
 * Exit codes: 0 valid, 1 policy violation, 2 usage error.
 */
const fs = require('fs');
const path = require('path');
const policy = require('./policy');

function loadConfig(file) {
  const resolved = file ?? path.join(__dirname, '..', 'policy.config.json');
  return JSON.parse(fs.readFileSync(resolved, 'utf8'));
}

function report(result) {
  const prefix = result.ok ? (result.level === 'warn' ? '::warning::' : '') : '::error::';
  process.stderr.write(`${prefix}${result.message}\n`);
  process.stdout.write(`${JSON.stringify(result)}\n`);
  return result.ok ? 0 : 1;
}

function main(argv, env) {
  const [command, ...rest] = argv;
  const configIndex = rest.indexOf('--config');
  const config = loadConfig(configIndex >= 0 ? rest[configIndex + 1] : undefined);

  switch (command) {
    case 'branch':
      return report(policy.validateBranchName(env.HEAD_REF, config.branch));
    case 'title':
      return report(policy.validateTitle(env.PR_TITLE, env.HEAD_REF, config.title));
    case 'source-target':
      return report(policy.validateSourceTarget(env.HEAD_REF, env.BASE_REF, config.sourceTarget));
    case 'size':
      return report(policy.validateSize(fs.readFileSync(0, 'utf8'), config.size));
    default:
      process.stderr.write('usage: cli.js <branch|title|source-target|size> [--config file]\n');
      return 2;
  }
}

if (require.main === module) {
  process.exitCode = main(process.argv.slice(2), process.env);
}

module.exports = { main };
