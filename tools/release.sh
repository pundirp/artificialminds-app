#!/bin/sh
# The release, on the owner's Mac (technical design, section 18). Run from the repository root.
#   1. refresh Starter/ from the live site; 2. make the project; 3. run every test on an iPhone and
#   an iPad simulator; 4. archive with the build number set to the UTC time; 5. export and upload
#   to App Store Connect with automatic signing, using the Apple ID signed in to Xcode.
# Nothing secret is read from a file: Xcode's own account holds the signing identity.
set -eu
python3 tools/bundle.py
BIN="$(sh tools/install-xcodegen.sh)"
BUILD="$(date -u +%y%m%d%H%M)"
"$BIN/xcodegen" generate --spec project.yml
IPHONE="$(python3 tools/pick-simulator.py iPhone 'iPhone 17 Pro')"
IPAD="$(python3 tools/pick-simulator.py iPad 'iPad Air 11-inch (M4)')"
xcodebuild test -project ArtificialMinds.xcodeproj -scheme ArtificialMinds \
  -destination "id=$IPHONE" -destination "id=$IPAD" CODE_SIGNING_ALLOWED=NO
xcodebuild archive -project ArtificialMinds.xcodeproj -scheme ArtificialMinds \
  -destination 'generic/platform=iOS' -archivePath "build/ArtificialMinds-$BUILD.xcarchive" \
  CURRENT_PROJECT_VERSION="$BUILD" -allowProvisioningUpdates
xcodebuild -exportArchive -archivePath "build/ArtificialMinds-$BUILD.xcarchive" \
  -exportOptionsPlist ExportOptions.plist -exportPath "build/export-$BUILD" -allowProvisioningUpdates
echo "Uploaded build $BUILD. It appears in TestFlight after Apple's processing."
