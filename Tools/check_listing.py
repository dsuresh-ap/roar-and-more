#!/usr/bin/env python3
"""Checks store/listing.md against App Store Connect's length limits, and the app's privacy policy against PRIVACY.md."""
import re, sys
from pathlib import Path

LIMITS = {"Name": 30, "Subtitle": 30, "Promotional text": 170, "Description": 4000, "Keywords": 100, "Notes for review": 4000}
IN_BYTES = {"Keywords", "Notes for review"}

text = (Path(__file__).parent.parent / "store/listing.md").read_text()
fields = {name: body.strip() for name, body in re.findall(r"^## (.+)\n((?:(?!^## ).*\n?)*)", text, re.M)}
ok = True
for name, limit in LIMITS.items():
    size = len(fields[name].encode()) if name in IN_BYTES else len(fields[name])
    ok &= 0 < size <= limit
    print(f"{'ok ' if 0 < size <= limit else 'BAD'} {name}: {size} of {limit}")
words = fields["Keywords"].split(",")
name_words = set(re.findall(r"\w+", (fields["Name"] + " " + fields["Subtitle"]).lower()))
for word in words:
    if len(word) <= 2 or word in name_words or words.count(word) > 1:
        ok = False
        print(f"BAD keyword: {word}")

root = Path(__file__).parent.parent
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
