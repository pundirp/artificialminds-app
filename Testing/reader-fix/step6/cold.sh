#!/bin/sh
# Step 6 fixer (D2-08): a turn right after a cold start. WebKit on Linux builds its GL shader cache on its first
# launch (~/.cache/mesa_shader_cache); until that is done it runs almost no rendering updates, so the page gets no
# scroll event for the reader's scroll before the turn. That is what made the tester's first case (2a at 42 percent)
# land on the title. Usage: REPO=<checkout> OUT=<folder> sh cold.sh [fractions]  (default 0.42,0.2,0.6, one cold
# launch each, 2a, phone turn). The cache is removed before each launch; it is a cache and is rebuilt.
here=$(dirname "$0")
for f in $(echo "${1:-0.42,0.2,0.6}" | tr ',' ' '); do
  rm -rf "${XDG_CACHE_HOME:-$HOME/.cache}/mesa_shader_cache"
  ONLY=2a CASESONLY=phone-turn FRACS=$f SUFFIX=-cold-$f node "$here/turns.mjs"
done
