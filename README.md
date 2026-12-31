# Roar and More

A calm animal game for young children. Press an animal to hear its sound or its name.

The world is one paper-cut landscape. It starts at the icy peaks and scrolls down through mountains, forest, jungle, a land of dinosaurs, grassland, desert, farm, city, river and ocean. Press a place to meet the animals that live there.

- **Many animals or one big one.** Browse a scrolling grid, or swipe through one large animal at a time.
- **Sounds or names.** A switch chooses what pressing an animal does. Quiet animals, like starfish, have a gentle sound from where they live, and the rest say their name.
- **Quiet by design.** Muted colours, slow movement, no flashing, scores or timers, and soft music that steps back when an animal is heard. The music can be turned off.
- **Private.** No ads, analytics or purchases, and the app never connects to the internet. See the [privacy policy](PRIVACY.md).
- **For everyone.** Works on iPhone, iPad and Mac, with VoiceOver, Reduce Motion, and keyboard control on iPad and Mac.

## Build it

You need Xcode 27 or later. The app runs on iOS 18, iPadOS 18 and macOS 15 or later, and uses no packages.

1. Open `Roar and More.xcodeproj`.
2. To run on your own device, choose your team and a bundle identifier of your own under Signing & Capabilities. If your team can't use Declared Age Range, remove that capability.
3. Choose a device and press Run.

Run every unit and end-to-end test from the command line:

```bash
xcodebuild test -project "Roar and More.xcodeproj" -scheme "Roar and More" -destination "platform=iOS Simulator,name=iPhone 17"
```

## How it's put together

| Folder | What's in it |
| --- | --- |
| `RoarAndMore/App` | Launch, the SpriteKit view, accessibility, the screen for grown-ups |
| `RoarAndMore/Scenes` | The world, the habitats, cards, buttons, and touch, mouse and keyboard input |
| `RoarAndMore/Art` | Draws the landscape from `landscape.json`, and loads photos |
| `RoarAndMore/Audio` | Animal recordings, spoken names, background music |
| `RoarAndMore/Model` | Animals, credits, saved choices, scrolling |
| `RoarAndMore/Resources` | Photos, sounds, music, font and data |
| `Support` | The Declared Age Range capability, and settings for the iPhone and iPad build |
| `Tools` | Scripts that make the artwork, the icon, the music and the gentle sounds, import animals, and prepare the App Store release |
| `store` | App Store text and pictures |

### Add an animal

1. Add it to `Tools/animals.json`.
2. Put a square photo of at least 800 pixels in `Resources/Photos`, named after its id, and a short recording in `Resources/Sounds` if there is one.
3. Add it to `catalog.json`, and its source and licence to `credits.json`, in `Resources`.

The tests check that every animal has a square photo, a credit and an open licence.

## Help and releases

Parents can start with [SUPPORT.md](SUPPORT.md). The steps for an App Store release are in [docs/RELEASE.md](docs/RELEASE.md).

## Licences

The code, artwork, icon, music and made-up sounds are under the [MIT License](LICENSE).

The animal photos and recordings belong to the people who made them. Each is public domain, CC0 or Creative Commons Attribution. [CREDITS.md](CREDITS.md) lists every author, source and licence, and the app shows the same list under "For grown-ups", then "Credits". Photos were cropped and resized. Recordings were trimmed, filtered and evened out in volume. Sounds made for the app are listed separately, because they aren't the animals' real voices.

The lettering is [Andika](https://software.sil.org/andika/) by SIL International, made for people learning to read, under the [SIL Open Font License](RoarAndMore/Resources/Fonts/Andika-OFL.txt).
