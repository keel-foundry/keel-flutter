'use strict';
/**
 * PR policy checks. Pure functions: each takes the PR data and the config
 * section and returns { ok, message }. They never touch the filesystem or the
 * network, so they are safe to run on untrusted PR metadata.
 */

/** Strips characters that could forge workflow commands or log lines. */
function sanitize(value, maxLength = 200) {
  return String(value ?? '')
    .replace(/[\r\n%`]/g, ' ')
    .slice(0, maxLength);
}

/** Converts a glob with `*` (any characters, including `/`) to a RegExp. */
function globToRegExp(glob) {
  const escaped = glob.replace(/[.+?^${}()|[\]\\]/g, '\\$&').replace(/\*/g, '.*');
  return new RegExp(`^${escaped}$`);
}

function validateBranchName(headRef, config) {
  const ref = sanitize(headRef);
  if (config.longLived.includes(ref)) {
    return { ok: true, message: `Long-lived branch '${ref}': name not validated.` };
  }
  if (config.patterns.some((pattern) => new RegExp(pattern).test(ref))) {
    return { ok: true, message: 'Branch name is valid.' };
  }
  return { ok: false, message: `Invalid branch name '${ref}'. ${config.hint}` };
}

function validateTitle(title, headRef, config) {
  const text = sanitize(title);
  const head = sanitize(headRef);
  for (const exception of config.exceptions ?? []) {
    if (new RegExp(exception.head).test(head)) {
      return new RegExp(exception.pattern).test(text)
        ? { ok: true, message: 'PR title is valid.' }
        : {
            ok: false,
            message: `Invalid title '${text}' for a '${head}' branch. Expected to match ${exception.pattern}.`,
          };
    }
  }
  return new RegExp(config.pattern).test(text)
    ? { ok: true, message: 'PR title is valid.' }
    : { ok: false, message: `Invalid PR title '${text}'. ${config.hint}` };
}

function validateSourceTarget(headRef, baseRef, rules) {
  const head = sanitize(headRef);
  const base = sanitize(baseRef);
  const matching = rules.filter((rule) => globToRegExp(rule.target).test(base));
  if (matching.length === 0) {
    return { ok: true, message: `No source rule applies to target '${base}'.` };
  }
  const allowed = matching.flatMap((rule) => rule.allowedSources);
  if (allowed.some((glob) => globToRegExp(glob).test(head))) {
    return { ok: true, message: `'${head}' may target '${base}'.` };
  }
  return {
    ok: false,
    message: `'${head}' cannot target '${base}'. Allowed sources: ${allowed.join(', ')}.`,
  };
}

/**
 * @param {string} numstat output of `git diff --numstat` (added<TAB>removed<TAB>path)
 * @returns {{ ok: boolean, level: 'ok'|'warn'|'fail', lines: number, message: string }}
 */
function validateSize(numstat, config) {
  const ignored = (config.ignore ?? []).map(globToRegExp);
  let lines = 0;
  for (const row of numstat.split('\n')) {
    const [added, removed, path] = row.split('\t');
    if (!path) continue;
    const name = path.split('/').pop();
    if (ignored.some((re) => re.test(name) || re.test(path))) continue;
    // Binary files report '-'.
    lines += (Number(added) || 0) + (Number(removed) || 0);
  }
  if (lines > config.failLines) {
    return {
      ok: false,
      level: 'fail',
      lines,
      message: `PR changes ${lines} lines (limit ${config.failLines}). Split it into smaller PRs.`,
    };
  }
  if (lines > config.warnLines) {
    return {
      ok: true,
      level: 'warn',
      lines,
      message: `PR changes ${lines} lines (recommended maximum ${config.warnLines}).`,
    };
  }
  return { ok: true, level: 'ok', lines, message: `PR changes ${lines} lines.` };
}

module.exports = {
  sanitize,
  globToRegExp,
  validateBranchName,
  validateTitle,
  validateSourceTarget,
  validateSize,
};
