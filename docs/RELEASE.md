# App Store release

Checked December 27, 2026. This is research, not legal advice.
The listing text is in [store/listing.md](../store/listing.md), the pictures in `store`.
The first release is for iPhone and iPad. The Mac version can follow: see the end.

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
licences in `credits.json` with the sources: 344 of 351 match. The other seven are photos that iNaturalist copied from
Wikimedia Commons or Flickr. On December 31, 2026 we checked them against iNaturalist's API and the original pages. All seven
are allowed. Five credits were wrong, because iNaturalist shows only "CC BY" and we had written version 4.0. They now name
the original page:

| Photo | Original | Licence there | Result |
| --- | --- | --- | --- |
| Donkey | [Commons](https://commons.wikimedia.org/wiki/File:Donkey_%28Equus_asinus%29._Apr_8_2012,_Germany.jpg) | CC BY 2.0 | Was CC BY 4.0. Corrected. |
| Gray squirrel | [Commons](https://commons.wikimedia.org/wiki/File:Eastern_Grey_Squirrel.jpg) | CC BY 3.0 | Was CC BY 4.0, by BirdPhotos.com. Corrected, and Tom Friedel is now named. |
| Javelina | [Commons](https://commons.wikimedia.org/wiki/File:JAVELINA_%28Pecari_tajacu%29_%283-23-14%29_patagonia-sonoita_creek_preserve,_scc,_az_%2813366148453%29.jpg) | CC0 | Credit kept. iNaturalist says public domain. |
| Pig | [Commons](https://commons.wikimedia.org/wiki/File:Pig_8907.JPG) | Public domain | Matches. |
| Rat | [Flickr](https://www.flickr.com/photos/m-a-r-t-i-n/16502748592/) | CC BY 2.0 | Was CC BY 4.0. Corrected. |
| Robin | [Flickr](https://www.flickr.com/photos/52450054@N04/41357621911/) | CC BY 2.0 | Was CC BY 4.0. Corrected. |
| Salamander | [Flickr](https://www.flickr.com/photos/42244964@N03/51256920647/) | CC BY 2.0 | Was CC BY 4.0. Corrected. |

The build of version 1.0 sent to App Review has the five old credits. The photos in it are all allowed.

**Age-signal laws.** From January 1, 2027, California's Digital Age Assurance Act has app developers ask for an age signal when
an app is downloaded or launched. Texas (SB 2420) has a similar duty. `AgeSignal.swift` asks at launch only where iOS says the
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

It builds from the same project. Apple's [Kids category](https://developer.apple.com/app-store/categories/) is only on iPhone and
iPad, so on the Mac it would be listed under Education. It still needs Mac screenshots, a Mac upload and its own review.
The age signal is only asked on iPhone and iPad, so add it for the Mac first.
