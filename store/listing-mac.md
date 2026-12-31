# Mac App Store listing

Copy each field into the macOS version in App Store Connect. The name, subtitle, category and privacy policy URL belong to the whole app, so
they are the ones in [listing.md](listing.md). `python3 Tools/check_listing.py` checks the length limits of both.

The Mac has no Kids category. [Guideline 2.3.8](https://developer.apple.com/app-store/review/guidelines/) does not let an app outside it
say that it is mainly for children, so this text leaves that out. Keep it that way.

## Promotional text
Over 200 animals to see and hear, from polar bears to dinosaurs, in one calm, quiet world.

## Description
Press an animal and hear it. Roar and More is a calm world of over 200 animals. More than 120 of them can be heard in a real recording.

Scroll from the icy peaks down through mountains, forest, jungle, a land of dinosaurs, grassland, desert, farm, city and river to the ocean. Press a place to meet the animals that live there.

SIMPLE TO USE
• Big pictures and big buttons, with no reading needed
• Many animals at once, or one large animal at a time
• Hear the animal, or hear its name

AT HOME ON THE MAC
• Scroll with a mouse or trackpad, or with the arrow keys
• With one large animal, the left and right arrows change the animal and the space bar plays it
• Make the window any size that suits you
• Works with VoiceOver and Reduce Motion

GENTLE BY DESIGN
• Muted colours and slow movement
• Soft music that steps back when an animal is heard, and is easy to switch off
• No scores, timers, rewards or reminders to come back

HONEST ABOUT SOUNDS
Quiet animals have a gentle sound from the place they live, and a few animals say their name instead. Nobody knows how dinosaurs sounded, so they are drawings with made-up calls. The page at the bottom of the world says which is which, and credits every photo and recording.

## Keywords
zoo,farm,dinosaur,lion,cow,dog,cat,jungle,ocean,safari,nature,birds,learn,education,names,offline

## Support URL
https://github.com/dsuresh-ap/roar-and-more/blob/main/SUPPORT.md

## Copyright
2026 Dhananjay Suresh

## Notes for review
Roar and More is a free, offline animal sounds app. This is the Mac version of the iPhone and iPad app with the same name. On iPhone and iPad it is in the Kids category. That category is not on the Mac, so here it is listed under Education. No sign-in is needed.

How to use it: the first screen is one tall landscape. Scroll down with a mouse, a trackpad or the arrow keys, and press any place, such as the farm. Press an animal to hear it. The switches inside a place choose between sounds and spoken names, and between many animals and one large animal. The arrow at the top left, or Escape, goes back. The music note on the first screen turns the music off.

For grown-ups: at the bottom of the first screen. It holds the full privacy policy and the credits. The app has no links, purchases or accounts. Web and email addresses are plain text and cannot be pressed.

Third-party content: every photo and recording is public domain, CC0 or Creative Commons Attribution. Each is credited in the app under "For grown-ups", "Credits", with its author, licence and source.

Age range: the app calls the Declared Age Range API at launch only when requiredRegulatoryFeatures contains declaredAgeRangeRequired. The result is discarded. It is not used, stored or sent, and the app is the same for every age.

The app makes no network requests and contains no third-party code.

## Screenshots
Real screens, drawn by the app at 1280 x 800 points, without the window's frame. Take them on a Mac with
`Tools/make_screenshots.sh mac store/screenshots/mac`, and upload in number order. A Retina screen makes them 2560 x 1600 and any other
screen 1280 x 800. The App Store takes both.
