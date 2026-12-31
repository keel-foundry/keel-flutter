#!/bin/bash
# End-to-end check: creates a workspace with every generator, then analyzes
# and tests it. Requires Flutter and network access (pub get). On Windows, run
# it from Git Bash.
#
# Usage: tool/e2e.sh [flutter-command]
set -euo pipefail

KEEL_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FLUTTER="${1:-flutter}"
WORK="$(mktemp -d)"
trap 'echo "workspace kept at $WORK"' EXIT

cd "$KEEL_ROOT"
dart pub get >/dev/null
KEEL="$WORK/keel"
KEEL_HOME="$KEEL_ROOT"
case "$(uname -s)" in
  MINGW* | MSYS* | CYGWIN*)
    KEEL="$WORK/keel.exe"
    KEEL_HOME="$(cygpath -w "$KEEL_ROOT")"
    ;;
esac
export KEEL_HOME
dart compile exe bin/keel.dart -o "$KEEL" >/dev/null

cd "$WORK"
"$KEEL" init demo_shop --org com.acme --flutter "$FLUTTER" --ai all --ci
cd demo_shop
"$KEEL" feature orders --context sales --with-tests
"$KEEL" feature profile --local-source --with-tests
"$KEEL" core storage
"$KEEL" component SearchField --layer molecules
$FLUTTER pub get
find . -name '*.dart' -path '*/lib/*' -o -name '*.dart' -path '*/test/*' |
  xargs dart format --output=none --set-exit-if-changed
dart run melos generate
dart run melos analyze
dart run melos test
"$KEEL" doctor
echo "E2E OK"
