#!/usr/bin/env bash
# The short test before a publish, from nothing: brings the browsers and the published site, then runs test.py prepublish.
#   bash Tests/site/before-publish.sh CHANGED [DELETED.txt]      CHANGED holds the changed files alone, each at its path in the site
# The last lines are the answer: PASS, READ, FAIL or STOP (README.md), and the exit status is the same answer.
set -euo pipefail
[ -d "${1:-}" ] || { echo "STOP: no folder of changed files: ${1:-}"; exit 2; }
[ -z "${2:-}" ] || [ -f "$2" ] || { echo "STOP: no file of deleted names: $2"; exit 2; }
here="$(cd "$(dirname "$0")/../.." && pwd)" changed="$(cd "$1" && pwd)" deleted="${2:+$(realpath "$2")}"
# A Claude session switches the download of browsers off and has Chrome's engine alone.
export PLAYWRIGHT_BROWSERS_PATH="$HOME/.cache/am-browsers" PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=0
log="$(mktemp)"
if ! (cd "$here/Tests/pages" && npm ci --ignore-scripts --no-audit --no-fund && npx playwright install --with-deps webkit chromium) > "$log" 2>&1; then
  tail -5 "$log"; echo "STOP: the browsers could not be installed"; exit 2
fi
live="$(mktemp -d)"
git clone -q --depth 1 https://github.com/pundirp/artificialminds.git "$live/site" || { echo "STOP: the published site could not be cloned"; exit 2; }
status=0
python3 "$here/Tests/site/test.py" prepublish --base "$live/site" --overlay "$changed" ${deleted:+--deleted "$deleted"} || status=$?
rm -rf "$live"
exit $status
