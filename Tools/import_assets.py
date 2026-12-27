"""Copies chosen photos and sounds into the app and writes catalog.json and
credits.json from what was found.

Usage: python3 import_assets.py CATALOG PHOTOS_DIR SOUNDS_DIR CREDITS... APP_RESOURCES
CATALOG lists habitats and animals. Each credits file is keyed by animal id;
those named credits_* next to photos or sounds are told apart by their folder.
"""
import json
import pathlib
import shutil
import sys

COVERS = json.loads((pathlib.Path(__file__).parent / "covers.json").read_text())
# Recordings that aren't good enough to ship. Better to say the name.
LEFT_OUT = {
    "bat": "a different kind of bat from the photo",
    "beluga": "the source page doesn't state a licence",
    "black_bear": "too noisy",
    "cougar": "too noisy",
}


def tidy(entry):
    return {
        "title": " ".join(str(entry["title"]).split()),
        "author": " ".join(str(entry["author"]).split()),
        "license": entry["license"],
        "source": entry["source_url"],
    }


catalog, photos, sounds, *credit_files, out = map(pathlib.Path, sys.argv[1:])
credits = {"photos": {}, "sounds": {}}
for file in credit_files:
    kind = "photos" if file.parent == photos.parent else "sounds"
    credits[kind].update(json.loads(file.read_text()))

habitats, shipped = [], {"photos": {}, "sounds": {}}
for habitat in json.loads(catalog.read_text()):
    animals = []
    for animal in habitat["animals"]:
        id = animal["id"]
        photo, sound = photos / f"{id}.jpg", sounds / f"{id}.m4a"
        if not photo.exists():
            print("left out, no photo:", id)
            continue
        animals.append({"id": id, "name": animal["name"]})
        shutil.copyfile(photo, out / "Photos" / photo.name)
        shipped["photos"][id] = tidy(credits["photos"][id])
        if id in LEFT_OUT:
            print(f"sound left out, {LEFT_OUT[id]}: {id}")
        elif sound.exists() and id not in credits["sounds"]:
            print("sound left out, no credit:", id)
        elif sound.exists():
            shutil.copyfile(sound, out / "Sounds" / sound.name)
            shipped["sounds"][id] = tidy(credits["sounds"][id])
    habitats.append({"id": habitat["id"], "name": habitat["name"], "cover": COVERS[habitat["id"]], "animals": animals})

# Anything from an earlier import that no longer ships.
for folder, kind in (("Photos", "photos"), ("Sounds", "sounds")):
    for file in (out / folder).iterdir():
        if file.stem not in shipped[kind]:
            file.unlink()

(out / "catalog.json").write_text(json.dumps({"habitats": habitats}, indent=1, ensure_ascii=False) + "\n")
(out / "credits.json").write_text(json.dumps(shipped, indent=1, ensure_ascii=False, sort_keys=True) + "\n")
print(sum(len(h["animals"]) for h in habitats), "animals,", len(shipped["sounds"]), "with sounds")


def table(kind):
    names = {a["id"]: a["name"] for h in habitats for a in h["animals"]}
    rows = [f"| {names[id]} | [{c['title'].replace('|', '/').replace('[', '(').replace(']', ')')}]({c['source'].replace('(', '%28').replace(')', '%29')}) | {c['author'].replace('|', '/')} | {c['license']} |" for id, c in sorted(shipped[kind].items(), key=lambda x: names[x[0]])]
    return "\n".join(["| Animal | Original | Author | Licence |", "| --- | --- | --- | --- |", *rows])


root = out.resolve().parents[1]
(root / "CREDITS.md").write_text(f"""# Credits

Thank you to everyone who shared these photos and recordings.

## Photos

Cropped to a square and resized.

{table("photos")}

## Recordings

Trimmed, filtered and evened out in volume. A few join short excerpts from the same recording. The blue whale is sped up ten times, because its real voice is too deep for people to hear.

{table("sounds")}
""")
