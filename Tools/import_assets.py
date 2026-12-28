"""Copies chosen photos and sounds into the app and writes catalog.json and
credits.json from what was found.

Usage: python3 import_assets.py CATALOG PHOTOS_DIR SOUNDS_DIR MADE_DIR CREDITS... APP_RESOURCES
MADE_DIR is what make_gentle_sounds.py wrote, for animals without a recording.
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
    "cougar": "too noisy",
}


def tidy(entry):
    return {
        "title": " ".join(str(entry["title"]).split()),
        "author": " ".join(str(entry["author"]).split()),
        "license": entry["license"],
        "source": entry["source_url"],
    }


WATER = {
    "title": "Waves",
    "author": "Dsw4",
    "license": "Public domain",
    "source": "https://commons.wikimedia.org/wiki/File:Waves.ogg",
}

catalog, photos, sounds, made_sounds, *credit_files, out = map(pathlib.Path, sys.argv[1:])
made = json.loads((made_sounds / "made.json").read_text())
credits = {"photos": {}, "sounds": {}}
for file in credit_files:
    kind = "photos" if file.parent == photos.parent else "sounds"
    credits[kind].update(json.loads(file.read_text()))

habitats, shipped = [], {"photos": {}, "sounds": {}, "made": {}}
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
        if id not in shipped["sounds"] and id in made:
            shutil.copyfile(made_sounds / f"{id}.m4a", out / "Sounds" / f"{id}.m4a")
            shipped["made"][id] = {"words": made[id]["words"], "guess": made[id]["kind"] == "dinosaur"}
            if made[id]["water"]:
                shipped["sounds"][id] = WATER
    habitats.append({"id": habitat["id"], "name": habitat["name"], "cover": COVERS[habitat["id"]], "animals": animals})

# Anything from an earlier import that no longer ships.
for folder, kind in (("Photos", "photos"), ("Sounds", "sounds")):
    for file in (out / folder).iterdir():
        if file.stem not in shipped[kind] and not (kind == "sounds" and file.stem in shipped["made"]):
            file.unlink()

(out / "catalog.json").write_text(json.dumps({"habitats": habitats}, indent=1, ensure_ascii=False) + "\n")
(out / "credits.json").write_text(json.dumps(shipped, indent=1, ensure_ascii=False, sort_keys=True) + "\n")
print(sum(len(h["animals"]) for h in habitats), "animals,", len(set(shipped["sounds"]) - set(shipped["made"])), "recordings,", len(shipped["made"]), "made sounds")


names = {a["id"]: a["name"] for h in habitats for a in h["animals"]}


def table(kind):
    rows = [f"| {names[id]} | [{c['title'].replace('|', '/').replace('[', '(').replace(']', ')')}]({c['source'].replace('(', '%28').replace(')', '%29')}) | {c['author'].replace('|', '/')} | {c['license']} |" for id, c in sorted(shipped[kind].items(), key=lambda x: names[x[0]]) if kind == "photos" or id not in shipped["made"]]
    return "\n".join(["| Animal | Original | Author | Licence |", "| --- | --- | --- | --- |", *rows])


def made_table(guess):
    rows = [f"| {names[id]} | {m['words'][0].upper() + m['words'][1:]} |" for id, m in sorted(shipped["made"].items(), key=lambda x: names[x[0]]) if m["guess"] == guess]
    return "\n".join(["| Animal | Sound |", "| --- | --- |", *rows])


root = out.resolve().parents[1]
(root / "CREDITS.md").write_text(f"""# Credits

Thank you to everyone who shared these photos, drawings and recordings.

## Licences

- [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
- [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)
- [CC BY 2.5](https://creativecommons.org/licenses/by/2.5/)
- [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/)
- [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)

## Photos

Cropped to a square and resized. The dinosaurs are drawings, set on a plain background.

{table("photos")}

## Recordings

Trimmed, filtered and evened out in volume. A few join short excerpts from the same recording. The blue whale is sped up ten times, because its real voice is too deep for people to hear. A few are a close relative of the animal in the photo: the elephant is an Asian elephant, the black bear is Asian black bear cubs, and the vulture is a Rüppell's vulture. The swan is the sound of its wings.

{table("sounds")}

## Sounds made for this app

These animals are quiet, so they have a gentle sound from the place they live. It is not their voice. The water in the sea and pond sounds is from [Waves](https://commons.wikimedia.org/wiki/File:Waves.ogg) by Dsw4, in the public domain.

{made_table(False)}

Nobody knows what dinosaurs sounded like. These calls are made up, and soft on purpose.

{made_table(True)}
""")
