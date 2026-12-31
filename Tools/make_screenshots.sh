#!/bin/zsh
# Takes the App Store pictures.
# Tools/make_screenshots.sh SIMULATOR_ID OUTPUT_FOLDER [landscape]    in the iOS Simulator, with RoarAndMoreUITests/StoreScreenshots.swift
# Tools/make_screenshots.sh mac OUTPUT_FOLDER                         on this Mac, with storePictures in RoarAndMoreTests/MacPlaythroughTests.swift
set -euo pipefail
cd "${0:A:h}/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
[[ ${3:-} == landscape ]] && turned=1 || turned=0
if [[ $1 == mac ]]; then
    # Signing on a Mac needs a profile, because of the Declared Age Range capability.
    where=(-destination "platform=macOS" -allowProvisioningUpdates "-only-testing:RoarAndMoreTests/MacPlaythroughTests/storePictures()")
else
    where=(-destination "id=$1" -only-testing:RoarAndMoreUITests/StoreScreenshots)
fi
TEST_RUNNER_STORE_SHOTS=1 TEST_RUNNER_STORE_LANDSCAPE=$turned xcodebuild test -quiet -project "Roar and More.xcodeproj" \
    -scheme "Roar and More" "${where[@]}" -derivedDataPath "${DERIVED_DATA:-build/screenshots}" -resultBundlePath "$work/run.xcresult"
xcrun xcresulttool export attachments --path "$work/run.xcresult" --output-path "$work/pictures"
mkdir -p "$2"
python3 - "$work/pictures" "$2" <<'PY'
import json, re, shutil, sys
from pathlib import Path
source, out = map(Path, sys.argv[1:])
for test in json.loads((source / "manifest.json").read_text()):
    for item in test["attachments"]:
        name = re.match(r"\d-[a-z]+", item["suggestedHumanReadableName"])
        if name: shutil.copy(source / item["exportedFileName"], out / f"{name[0]}.png")
PY
# App Store Connect refuses pictures with transparency.
for picture in "$2"/*.png; do
    sips -s format jpeg -s formatOptions 85 "$picture" --out "${picture:r}.jpg" > /dev/null
    rm "$picture"
done
ls "$2"
