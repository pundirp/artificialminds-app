#!/bin/bash
# Scratch. size.sh TAG FOLDER: builds what Apple would get, unsigned, and weighs it whole and as an iPhone and an iPad would get it.
exec 2> /dev/null
tag="$1"; root="$PWD"; cd "$2" || exit 1
BIN="$(sh tools/install-xcodegen.sh)"
"$BIN/xcodegen" generate --spec project.yml > "$root/.gate/gen-$tag.log" || { echo "SIZE $tag no project"; exit 1; }
xcodebuild build -project ArtificialMinds.xcodeproj -scheme ArtificialMinds -configuration Release -destination generic/platform=iOS \
  -derivedDataPath "$root/DD-$tag" CODE_SIGNING_ALLOWED=NO > "$root/.gate/build-$tag.log" 2>&1
echo "SIZE $tag build ended with $?"
grep -E "error:|warning: .*(oster|xcassets)" "$root/.gate/build-$tag.log" | sort -u | head -20
app="$root/DD-$tag/Build/Products/Release-iphoneos/ArtificialMinds.app"
weigh() {  # NAME FOLDER-WITH-Payload
  (cd "$2" && rm -f ../p.zip && zip -qry ../p.zip Payload)
  echo "SIZE $tag $1: package $(stat -f %z "$2/../p.zip") bytes, unpacked $(find "$2" -type f -exec stat -f %z {} + | awk '{s+=$1} END {print s}')"
}
for who in whole phone pad; do
  w="$root/w-$tag-$who"; mkdir -p "$w/x/Payload"; cp -R "$app" "$w/x/Payload/"
  if [ "$who" != whole ]; then
    find "$w/x" -name Assets.car | while read -r car; do
      xcrun assetutil --idiom "$who" --output "$w/thin.car" "$car" > /dev/null && [ -s "$w/thin.car" ] && mv "$w/thin.car" "$car" || echo "SIZE $tag $who: a catalog was not thinned"
      echo "SIZE $tag $who: $(echo "$car" | sed 's#.*Payload/##') $(stat -f %z "$car") bytes, data sets $(xcrun assetutil --info "$car" | grep -c '"AssetType" : "Data"'), wide $(xcrun assetutil --info "$car" | grep '"Name"' | grep -c -- '-wide"')"
    done
  fi
  weigh "$who" "$w/x"
done
du -sk "$app"/* "$app"/PlugIns/*.appex/* | sort -rn | head -14 | sed "s#$app/##; s/^/SIZE $tag KB /"
