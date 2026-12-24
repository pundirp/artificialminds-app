#!/bin/bash
# Waits until a new simulator is up and lets it settle, while the app is still being built. Called by gate.yml alone:
#   settle.sh se|ipad SIMULATOR
# On a busy Mac the test tool once could not reach a fresh simulator at all, so the first app it opens is the system's own.
# .gate/<device>.up stands there when it is ready. gate.yml waits for that file and fails without it. Prints nothing.
exec > /dev/null 2>&1
short="$1"; id="$2"
perl -e 'alarm shift; exec @ARGV' 160 xcrun simctl bootstatus "$id" -b || exit 1
xcrun simctl spawn "$id" defaults write com.apple.Preferences DidShowContinuousPathIntroduction -bool true
xcrun simctl spawn "$id" defaults write com.apple.keyboard.preferences DidShowContinuousPathIntroduction -bool true
xcrun simctl launch "$id" com.apple.Preferences; sleep 12
xcrun simctl terminate "$id" com.apple.Preferences; sleep 2
date +%s > ".gate/$short.up"
