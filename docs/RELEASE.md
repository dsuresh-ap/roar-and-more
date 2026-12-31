# App Store release

Checked December 27, 2026. This is research, not legal advice.
The listing text is in [store/listing.md](../store/listing.md), the pictures in `store`.
The first release is for iPhone and iPad. The Mac version follows it: see [the end](#the-mac-version).

## Legal and policy

| Topic | State |
|---|---|
| Kids category ([guideline 1.3](https://developer.apple.com/app-store/review/guidelines/)) | No purchases, ads, analytics, links or third-party code, so no parental gate is needed. Add one before adding any link. |
| Privacy policy (5.1.1, 5.1.4) | In the app under "For grown-ups", and in `PRIVACY.md`. Change both together. |
| Children's privacy laws (such as COPPA and GDPR) | The app sends nothing anywhere, so nobody receives a child's data. Look again before adding networking or any SDK. |
| Privacy manifest | `PrivacyInfo.xcprivacy`: no tracking, no data, `UserDefaults` for the app's own choices. |
| Encryption | None. Answered in the build settings, so no question at upload. |
| Photos and recordings (5.2) | See below. |
| Lettering | Andika, SIL Open Font License. The licence ships inside the app. |
| Music, artwork, icon and made-up sounds | Original, made by the scripts in `Tools`. |
| Contact (1.5) | apps@dhananjaysuresh.com, in the app and in `SUPPORT.md`. |
| Age-signal laws | See below. Worth a lawyer's time. |
| The name | See below. Your decision. |

**Photos and recordings.** Creative Commons Attribution allows use in an app if each work has its author, source, licence, the
licence's address and a note that it was changed. The credits page has all five. On December 27, 2026 we compared the
licences in `credits.json` with the sources: 344 of 351 match.
The website refused to show our script the other seven photos. Open each and check that the licence still matches:
[donkey](https://www.inaturalist.org/photos/266668199), [gray squirrel](https://www.inaturalist.org/photos/452280117),
[javelina](https://www.inaturalist.org/photos/352605671), [pig](https://www.inaturalist.org/photos/267631414),
[rat](https://www.inaturalist.org/photos/1937464), [robin](https://www.inaturalist.org/photos/111891996) and
[salamander](https://www.inaturalist.org/photos/159805189).

**Age-signal laws.** From January 1, 2027, California's Digital Age Assurance Act has app developers ask for an age signal when
an app is downloaded or launched. Texas (SB 2420) has a similar duty. `AgeSignal.swift` asks at launch only where the system says the
law requires it, and throws the answer away. While it asks, iOS covers the app for about a second, a couple of seconds after launch, and
presses are lost. In the simulator the request ended with "not available", so the question itself has never been seen. This is the same approach as in Chop It, whose
[release notes](https://github.com/dsuresh-ap/chop-it/blob/main/docs/RELEASE.md) have the sources and the questions for a lawyer.

**The name.** *Roar and More* is also a picture book by Karla Kuskin, first published in 1956 and reissued since, about animals and
the sounds they make. Titles are generally not protected by copyright, but the subject is very close, and we have not searched for
a trademark. Search [USPTO](https://tmsearch.uspto.gov) yourself, and ask a lawyer if the name matters to you. A search of the US App
Store found no app with this name. App Store Connect only confirms that a name is free when the app is created.

## 1. Before uploading

1. Merge to `main`, then open the support and privacy links from the listing while signed out of GitHub.
2. In Xcode, open the target's Signing & Capabilities once. Xcode registers `com.dhananjaysuresh.Roar-and-More` and its
   Declared Age Range capability.
3. The free apps agreement and EU trader answer belong to the account, so they carry over from Chop It.

## 2. Create the app

My Apps, +, New App. This cannot be done with the API key.

| Field | Value |
|---|---|
| Platform | iOS |
| Name | from the listing |
| Language | English (U.S.) |
| Bundle ID | `com.dhananjaysuresh.Roar-and-More` |
| SKU | `roar-and-more-ios` |

## 3. Upload the build

The issuer ID is above the key list in App Store Connect, under Users and Access, Integrations.

```bash
ASC_KEY_ID=... ASC_ISSUER_ID=... Tools/upload.sh
```

It archives, signs and uploads, and does not submit anything. The build appears under TestFlight after processing.
For a later upload raise `MARKETING_VERSION`; Xcode raises the build number itself.

## 4. Fill in App Store Connect

1. **App information:** subtitle, privacy policy URL. Category Education. Leave the second category empty: choosing Games
   brings licence rules in some countries.
2. **Content rights:** Yes, it contains third-party content, and you have the rights to it. (Chop It answered No.)
3. **Age rating:** answer No or None to everything. The result should be 4+.
   Then choose **Made for Kids, 5 and under. This cannot be undone after approval**, and every later update must follow the Kids rules.
4. **App privacy:** "No, we do not collect data from this app". Publish it.
5. **Pricing and availability:** price 0. Leave out **China mainland**, which asks every app for a local filing.
   Turn off Apple Vision Pro and Mac.
6. **Version page:** screenshots, promotional text, description, keywords, support URL, copyright, review notes and your contact
   details. Turn off "Sign-in required".

## 5. Test, then submit

- [ ] Install from TestFlight on a real iPad and iPhone. Open a few places and check the sounds, names and music.
- [ ] Set the device to silent. Animals should still be heard.
- [ ] Turn on airplane mode and use the app.
- [ ] Turn on VoiceOver and open one place.
- [ ] Choose the build, choose "Automatically release this version", then Add for Review. It goes on sale as soon as Apple approves it.

## Before every release

- Run the tests in `README.md` on an iPhone and an iPad, and `python3 Tools/check_listing.py`.
- If the privacy text changes, change `PRIVACY.md` and `PrivacyText.swift` together, with a new date.
- If the screens change, run `Tools/make_screenshots.sh` again.
- Apps built with the iOS 27.1 SDK or later need iPhone Duo screenshots from April 2027. They are in `store/screenshots/iphone-duo-*`.
  Layout checked in the iPhone Duo simulator (iOS 27.1) on December 27, 2026, closed and open. Not yet on a real one.

## The Mac version

Checked December 31, 2026. It builds from the same project and target. Wait until the iPhone and iPad version is approved: App information is
shared, so do not change it during that review.

**What is different on the Mac**

| Topic | State |
|---|---|
| Category | Apple's [Kids category](https://developer.apple.com/app-store/categories/) is only on iPhone and iPad. The Mac shows Education, which is already the app's category. |
| Words for children | [Guideline 2.3.8](https://developer.apple.com/app-store/review/guidelines/) does not let an app outside the Kids category say that it is mainly for children. [listing-mac.md](../store/listing-mac.md) leaves that out. The subtitle, "Calm wildlife for toddlers", is shared with iPhone and iPad, so it is a risk. Your decision: see step 3. |
| Age signal | Asked at launch, as on iPhone and iPad, on macOS 26.4 or later. Apple's [overview](https://developer.apple.com/support/age-assurance) says that California needs macOS 27.3 or later, and that Texas and Brazil are only on iOS and iPadOS. Apple's page for `isEligibleForAgeFeatures` still says that the Mac never requires it, so the app uses `requiredRegulatoryFeatures`, which it also uses on iPhone. |
| One app for both | Adding the Mac makes a [universal purchase](https://developer.apple.com/help/app-store-connect/create-an-app-record/add-platforms/). **After both are approved, you cannot remove one of them from the app.** |

**Steps**

1. Run the tests on the Mac, with the screen unlocked. The end-to-end tests take over the pointer for a few minutes.

   ```bash
   xcodebuild test -project "Roar and More.xcodeproj" -scheme "Roar and More" -destination "platform=macOS" -allowProvisioningUpdates
   ```

   The Declared Age Range capability needs a provisioning profile on the Mac too. `-allowProvisioningUpdates` lets Xcode make it.
2. In App Store Connect, open the app, choose Add Platform, then macOS. This makes a macOS version 1.0 and does not change the iOS version.
3. Decide about the subtitle. To be safe, change it to one without "toddlers", such as "Calm wildlife to see and hear". It changes on iPhone
   and iPad too, with the next version. Change `store/listing.md` at the same time.
4. Upload the build. The Mac has its own version and build numbers, so 1.0 is free.

   ```bash
   ASC_KEY_ID=... ASC_ISSUER_ID=... Tools/upload.sh mac
   ```

5. On the macOS version page, fill in the text from [store/listing-mac.md](../store/listing-mac.md) and the pictures from
   `store/screenshots/mac`. Turn off "Sign-in required".
6. Under Pricing and Availability, leave the iPad app on Apple silicon Macs turned off. The Mac version replaces it.
7. Install from TestFlight on a Mac. Open a few places, check sounds, names and music, scroll with a mouse and with a trackpad, and use the
   arrow keys, the space bar and Escape. Turn on VoiceOver and open one place.
8. Choose the build, then Add for Review.
