# Roar and More 🦁🐮🦆

A delightful educational app for young children to learn about animals through instant sound playback and colorful illustrations.

## ✨ Features
- **3 Animal Categories:** Farm Animals, Wild Animals, Birds
- **12 Interactive Animals:** 4 animals per category
- **Ultra-Low-Latency Audio:** Sounds play instantly on tap (<50ms)
- **Easy Navigation:** Swipe or use big arrow buttons to explore
- **Category Selection:** Choose a category to start exploring
- **Child-Optimized:** Large touch targets, bright colors, simple UI
- **Platform-Native:** iOS (SwiftUI) and Android (Kotlin) with platform-specific design

## 🐾 Animals by Category

### 🚜 Farm Animals
Dog, Cow, Sheep, Pig

### 🌴 Wild Animals
Lion, Elephant, Monkey, Frog

### 🪶 Birds
Duck, Chicken, Owl, Parrot

## 📱 Platforms

### iOS (SwiftUI)
**Requirements:**
- Xcode 26.2+
- iOS 26.2+ / iPadOS 26.2+
- Swift 5.0

**Build Instructions:**
1. Open `ios/Roar and More/Roar and More.xcodeproj` in Xcode
2. Select target device/simulator
3. Build and run (⌘R)

**Project Structure:**
- `Models/` - Animal and AnimalCategory models
- `Views/` - CategorySelectionView, CategoryDetailView, AnimalPageView
- `Managers/` - AudioManager (preloaded AVAudioPlayer)
- `Sounds/` - Audio files (.mp3)
- `Assets.xcassets/` - Images, category icons, colors

**Key Technologies:**
- SwiftUI NavigationStack
- TabView with PageTabViewStyle (swipeable pages)
- AVAudioPlayer (preloaded for low latency)

### Android (Kotlin)
**Requirements:**
- Android Studio
- Min SDK 28 (Android 9.0)
- Target SDK 36

**Build Instructions:**
1. Open `android/` folder in Android Studio
2. Sync Gradle (will download ViewPager2 dependency)
3. Select device/emulator
4. Run app

**Project Structure:**
- `models/` - Animal and AnimalCategory models
- `adapters/` - CategoryAdapter, AnimalPagerAdapter
- `utils/` - SoundManager (preloaded SoundPool)
- `res/layout/` - XML layouts (category selection, ViewPager2)
- `res/drawable/` - Animal images, category icons
- `res/raw/` - Audio files

**Key Technologies:**
- ViewPager2 (swipeable pages)
- Material Design 3 components
- SoundPool (preloaded for low latency)

## 🎵 Audio Performance
All animal sounds are **preloaded on app launch** for instant playback. Tapping an animal triggers the sound in under 50ms with no noticeable delay.

## 🎨 Design Philosophy
- **Large Touch Targets:** Minimum 120pt (iOS) / 80dp (Android) for small hands
- **Bright Colors:** Category-coded themes for visual learning
- **One Animal Per Page:** Focused, distraction-free experience
- **Visual Feedback:** Scale animations on tap

## 📖 Navigation Flow
1. Launch app → **Category Selection Screen**
2. Tap a category (e.g., "Farm Animals")
3. View animals in full-screen pages (one per page)
4. Swipe or tap arrows to move between animals
5. Tap animal to hear its sound instantly
6. Back button returns to category selection

## 📄 License
MIT License (see LICENSE file)

## 🛠️ Development
Created with Claude Code for educational purposes. Optimized for children ages 2-6.
