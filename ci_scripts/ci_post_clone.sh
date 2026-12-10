#!/bin/sh
# Xcode Cloud runs this after cloning and before it resolves packages and builds (ci_scripts sits
# beside project.yml, where the generated project appears). It makes the Xcode project from
# project.yml with the pinned XcodeGen. Xcode Cloud sets the build number itself.
set -eu
cd "$CI_PRIMARY_REPOSITORY_PATH"
BIN="$(sh tools/install-xcodegen.sh)"
"$BIN/xcodegen" generate --spec project.yml
