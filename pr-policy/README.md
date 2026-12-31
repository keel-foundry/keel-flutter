# PR policy

Small, dependency-free checks (Node 20+) for the metadata of a pull request.
`keel ci` copies this folder to `.github/pr-policy/` and the workflows to
`.github/workflows/`.

| Check | Command | Input |
| --- | --- | --- |
| Branch name | `node src/cli.js branch` | `HEAD_REF` |
| Source and target branches | `node src/cli.js source-target` | `HEAD_REF`, `BASE_REF` |
| PR title | `node src/cli.js title` | `PR_TITLE`, `HEAD_REF` |
| PR size | `git diff --numstat origin/$BASE_REF...HEAD \| node src/cli.js size` | stdin |

Exit code `0` is valid, `1` a violation, `2` a usage error. PR data always comes
from environment variables: never interpolate it into a shell command.

Everything the team can tune lives in `policy.config.json`: branch and title
patterns, the allowed source branches per target, and the size limits.

```bash
HEAD_REF=feature/PAY-1/x BASE_REF=develop node src/cli.js source-target
node --test
```

## Security

The workflow uses the `pull_request` event, so the policy code that runs is the
one in the PR and it runs without secrets. Do not switch it to
`pull_request_target`. Limit who can merge changes to `.github/` (repository
permissions, or a `CODEOWNERS` file with required review), because a change to the
workflows or the policy changes what runs in CI.
