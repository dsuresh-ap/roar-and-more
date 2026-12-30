# App Store listing

Copy each field into App Store Connect. `python3 Tools/check_listing.py` checks the length limits, and that the privacy
policy in the app matches `PRIVACY.md`.

## Name
Roar and More: Animal Sounds

## Subtitle
Calm wildlife for toddlers

## Promotional text
Over 200 animals to see and hear, from polar bears to dinosaurs, in one calm, quiet world.

## Description
Press an animal and hear it. Roar and More is a calm world of over 200 animals for young children. More than 120 of them can be heard in a real recording.

Scroll from the icy peaks down through mountains, forest, jungle, a land of dinosaurs, grassland, desert, farm, city and river to the ocean. Press a place to meet the animals that live there.

MADE FOR SMALL HANDS
• Big pictures and big buttons, with no reading needed
• Many animals at once, or one large animal at a time
• Hear the animal, or hear its name

GENTLE BY DESIGN
• Muted colours and slow movement
• Soft music that steps back when an animal is heard, and is easy to switch off
• No scores, timers, rewards or reminders to come back

HONEST ABOUT SOUNDS
Quiet animals have a gentle sound from the place they live, and a few animals say their name instead. Nobody knows how dinosaurs sounded, so they are drawings with made-up calls. The page for grown-ups says which is which, and credits every photo and recording.

FOR PARENTS
• No ads, no purchases and no accounts
• No links out of the app
• Collects no data
• Works without the internet
• Works with VoiceOver, Reduce Motion and a keyboard

Animal names are in English. Photo and sound credits: github.com/dsuresh-ap/roar-and-more/blob/main/CREDITS.md

## Keywords
toddler,baby,preschool,zoo,farm,dinosaur,lion,cow,dog,cat,jungle,ocean,safari,learn,names,offline

## Support URL
https://github.com/dsuresh-ap/roar-and-more/blob/main/SUPPORT.md

## Privacy policy URL
https://github.com/dsuresh-ap/roar-and-more/blob/main/PRIVACY.md

## Copyright
2026 Dhananjay Suresh

## Notes for review
Roar and More is a free, offline animal sounds app for the Kids category, ages 5 and under. No sign-in is needed.

How to use it: the first screen is one tall landscape. Scroll down and press any place, such as the farm. Press an animal to hear it. The switches inside a place choose between sounds and spoken names, and between many animals and one large animal. The arrow at the top left goes back. The music note on the first screen turns the music off.

For grown-ups: at the bottom of the first screen. It holds the full privacy policy and the credits. There is no parental gate because the app has no links, purchases or settings to protect. Web and email addresses are plain text and cannot be pressed.

Third-party content: every photo and recording is public domain, CC0 or Creative Commons Attribution. Each is credited in the app under "For grown-ups", "Credits", with its author, licence and source.

Age range: the app calls the Declared Age Range API at launch only when requiredRegulatoryFeatures contains declaredAgeRangeRequired. The result is discarded. It is not used, stored or sent, and the app is the same for every age.

The app makes no network requests and contains no third-party code.

## Screenshots
Real screens, taken by `Tools/make_screenshots.sh`. Upload in number order.

| Folder | Size | App Store Connect slot |
|---|---|---|
| `screenshots/iphone-large` | 1320 x 2868 | iPhone, large display |
| `screenshots/iphone-medium` | 1206 x 2622 | iPhone, medium display (the large set, scaled down) |
| `screenshots/ipad-13` | 2752 x 2064 | iPad 13-inch |
| `screenshots/iphone-duo-outer` | 1398 x 2034 | iPhone Duo, outer display |
| `screenshots/iphone-duo-inner` | 2853 x 2007 | iPhone Duo, inner display |

Both iPhone Duo sizes share one slot, which takes 10: upload all six inner ones, then `1-world`, `2-farm`, `3-dinosaurs` and `6-lion`
from outer. The script can't scroll on the open Duo, so the inner ones were taken by hand in the simulator.

## Header and search pictures
Made by `python3 Tools/make_store_art.py store/creative` from the app's own artwork, without photos. Add `--guides` to outline
Apple's safe area while checking, but never upload those. Shown on iOS and iPadOS 27 or later.

| File | Size | App Store Connect slot |
|---|---|---|
| `creative/header.png` | 3840 x 1646 | Header |
| `creative/search.png` | 3840 x 2560 | Search Results |

## App previews
28 seconds of one scripted session, filmed in the iOS Simulator. The app's own music, recordings and voice were laid under the picture
afterwards, and a pale dot marks the finger. The cover picture is the lion, at 21.5 seconds. The files are in App Store Connect and too large for git, so
`store/previews/` is ignored.

| File | Size | App Store Connect slots |
|---|---|---|
| `previews/iphone.mp4` | 886 x 1920 | iPhone large, iPhone medium, iPhone Duo |
| `previews/ipad-13.mp4` | 1600 x 1200 | iPad 13-inch |
