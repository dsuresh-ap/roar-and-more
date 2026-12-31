#!/bin/zsh
# Archives a release build and uploads it to App Store Connect. It does not submit it for review.
# Tools/upload.sh        iPhone and iPad
# Tools/upload.sh mac    Mac
# Needs ASC_KEY_ID and ASC_ISSUER_ID, and the key at ~/.appstoreconnect/private_keys/AuthKey_<id>.p8
set -euo pipefail
cd "${0:A:h}/.."
case ${1:-ios} in
    ios) platform=iOS archive=build/RoarAndMore.xcarchive out=build/export ;;
    mac) platform=macOS archive=build/RoarAndMore-mac.xcarchive out=build/export-mac ;;
    *) echo "Use: Tools/upload.sh [mac]"; exit 1 ;;
esac
: "${ASC_KEY_ID:?Set ASC_KEY_ID}" "${ASC_ISSUER_ID:?Set ASC_ISSUER_ID}"
key=~/.appstoreconnect/private_keys/AuthKey_$ASC_KEY_ID.p8
[[ -r $key ]] || { echo "No key at $key"; exit 1; }
auth=(-allowProvisioningUpdates -authenticationKeyPath "$key" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")

python3 Tools/check_listing.py
xcodebuild archive -quiet -project "Roar and More.xcodeproj" -scheme "Roar and More" -destination "generic/platform=$platform" -archivePath "$archive" "${auth[@]}"
xcodebuild -exportArchive -archivePath "$archive" -exportOptionsPlist store/ExportOptions.plist -exportPath "$out" "${auth[@]}"
