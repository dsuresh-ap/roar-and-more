#!/usr/bin/env python3
"""Checks store/listing.md and store/listing-mac.md against App Store Connect's length limits, and the app's privacy policy against PRIVACY.md."""
import re, sys
from pathlib import Path

LIMITS = {"Name": 30, "Subtitle": 30, "Promotional text": 170, "Description": 4000, "Keywords": 100, "Notes for review": 4000}
IN_BYTES = {"Keywords", "Notes for review"}

# These belong to the whole app, so the Mac listing leaves them out.
SHARED = {"Name", "Subtitle"}

root = Path(__file__).parent.parent
def read(file):
    text = (root / "store" / file).read_text()
    return {name: body.strip() for name, body in re.findall(r"^## (.+)\n((?:(?!^## ).*\n?)*)", text, re.M)}

ok = True
main = read("listing.md")
name_words = set(re.findall(r"\w+", (main["Name"] + " " + main["Subtitle"]).lower()))
for file, fields, names in [("listing.md", main, LIMITS), ("listing-mac.md", read("listing-mac.md"), LIMITS.keys() - SHARED)]:
    print(file)
    for name in sorted(names, key=list(LIMITS).index):
        limit = LIMITS[name]
        size = len(fields[name].encode()) if name in IN_BYTES else len(fields[name])
        ok &= 0 < size <= limit
        print(f"{'ok ' if 0 < size <= limit else 'BAD'} {name}: {size} of {limit}")
    words = fields["Keywords"].split(",")
    for word in words:
        if len(word) <= 2 or word in name_words or words.count(word) > 1:
            ok = False
            print(f"BAD keyword: {word}")

def one_line(text): return " ".join(text.split())
policy = one_line((root / "PRIVACY.md").read_text())
in_app = re.findall(r'"(.+)"', (root / "RoarAndMore/Model/PrivacyText.swift").read_text())
for line in in_app:
    if line not in policy:
        ok = False
        print(f"BAD privacy text missing from PRIVACY.md: {line}")
if len(in_app) != 9 or len(re.findall(r"^- ", (root / "PRIVACY.md").read_text(), re.M)) != 5:
    ok = False
    print("BAD PRIVACY.md and PrivacyText.swift have a different number of lines")
sys.exit(not ok)
