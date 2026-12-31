# CLAUDE.md

Roar and More is a calm SpriteKit game for toddlers on iPhone, iPad and Mac. Press an animal, hear its sound or its name. See README.md for the folder layout.

## Rules that shape every change

- Calm first: muted colours, slow easing, nothing that flashes, shakes, scores or rewards. Nothing moves on its own except the ring around the animal being heard.
- No ads, analytics, network calls, or links out of the app. Source addresses in the credits are plain text on purpose.
- Children can't read yet: every action needs a picture, and press targets are at least 52 points.
- Every photo and recording must be public domain, CC0 or CC BY, with an entry in `credits.json`. Tests enforce it.
- A sound that isn't the animal's real voice goes under `made` in `credits.json`, so grown-ups are told. Dinosaur calls are marked as guesses.
- Text contrast is at least 4.5:1 in every habitat. Tests enforce it.

## Commands

```bash
xcodebuild test -project "Roar and More.xcodeproj" -scheme "Roar and More" -destination "platform=iOS Simulator,name=iPhone 17"
python3 Tools/make_landscape.py RoarAndMore/Resources/landscape.json   # redraw the landscape
python Tools/make_music.py out.wav                                     # needs numpy
python Tools/make_gentle_sounds.py waves.wav out/                      # needs numpy, see the script for waves.wav
python3 Tools/check_listing.py                                         # App Store text limits, and the two copies of the privacy policy
Tools/make_screenshots.sh SIMULATOR_ID store/screenshots/FOLDER        # App Store pictures; add "landscape" for iPad
Tools/make_screenshots.sh mac store/screenshots/mac                    # App Store pictures for the Mac
```

## How it works

- `Stage` owns the view, audio and saved choices, and switches scenes. `StageScene` handles scrolling, pressing, mouse and keyboard for both screens. Scenes rebuild themselves in `layout()` whenever the size, safe area or a choice changes.
- The scene origin is the top left, so content runs into negative y.
- Anything pressable is a `PressTarget`. `StageView` exposes the visible ones to VoiceOver, and the UI tests drive the app through the same elements, so ids and statuses ("Playing sound", "Saying name") are part of the test contract.
- Landscape art repeats every 420 points, so wave cycles in `make_landscape.py` must be whole numbers.
- The app and unit tests default to main actor isolation. Plain data types are `nonisolated`.
- `PRIVACY.md` and `PrivacyText.swift` are the same policy. Change both. `docs/RELEASE.md` has the App Store steps.
- iPhone and iPad allow one window (`Support/Info.plist`), because `Stage` has a single view.
- The project uses synchronized folders: new files on disk join the target without editing the project file. Resource file names must be unique across folders.
