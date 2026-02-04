# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

"Roar and More" is a children's educational app available on iOS and Android. The app teaches young children about animals through interactive sound play organized by categories. When a child taps on an animal image, they hear the animal's sound with ultra-low latency.

### Platforms
- **iOS:** SwiftUI app targeting iOS 26.2+, supports iPhone, iPad, visionOS
- **Android:** Kotlin app targeting Android 9.0+ (API 28-36)

### Features
- **3 Animal Categories:** Farm Animals, Wild Animals, Birds (4 animals each)
- **12 Total Animals:** Dog, Cow, Sheep, Pig, Lion, Elephant, Monkey, Frog, Duck, Chicken, Owl, Parrot
- **Ultra-Low-Latency Audio:** Preloaded sounds play instantly on tap (<50ms)
- **Page-Based Navigation:** Swipe or use large arrow buttons to move between animals
- **Category Selection:** Choose a category to explore its animals
- **Child-Friendly UI:** Large touch targets, colorful design, simple navigation
- **Platform-Specific Design:** iOS HIG (SwiftUI), Material Design 3 (Kotlin)

### Navigation Flow
1. **Category Selection Screen** → Display 3 category cards
2. **Tap Category** → Navigate to animal pages for that category
3. **Animal Pages** → Swipe or use arrows to move between 4 animals
4. **Tap Animal** → Play sound instantly (preloaded audio)
5. **Back Button** → Return to category selection

### Project Structure
- `/ios/` - SwiftUI iOS application
  - Models: Animal, AnimalCategory
  - Views: CategorySelectionView, CategoryDetailView, AnimalPageView
  - Managers: AudioManager (AVAudioPlayer with preloading)
- `/android/` - Kotlin Android application
  - Activities: MainActivity (categories), CategoryDetailActivity (paging)
  - Models: Animal, AnimalCategory
  - Adapters: CategoryAdapter, AnimalPagerAdapter
  - Utils: SoundManager (SoundPool with preloading)

### Development Guidelines
- **iOS:** Use SwiftUI with NavigationStack, TabView for paging, AVAudioPlayer for audio
- **Android:** Use ViewPager2 for paging, SoundPool (NOT MediaPlayer) for low-latency audio
- **Audio CRITICAL:** All sounds must be preloaded on app launch for instant playback
- **Assets:** Cartoon-style images (1024x1024px), MP3 audio files (<100KB, <2s duration)
- **Testing:** Unit and UI tests for both platforms
- **Audio Behavior:** Stop current sound and restart on tap

### Performance Requirements
- **Audio Latency:** Maximum 50ms from tap to sound playback (preload all sounds)
- **UI Responsiveness:** Immediate visual feedback on tap (scale animation)
- **Page Transitions:** Smooth swipe animations between animal pages

### Getting Started
See README.md for build instructions for each platform.

## License

This project uses the MIT License (see LICENSE file).
