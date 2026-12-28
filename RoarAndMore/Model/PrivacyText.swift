/// The same policy as PRIVACY.md. Change both together: Tools/check_listing.py compares them.
nonisolated enum PrivacyText {
    static let effective = "Effective December 27, 2026"
    static let summary = "Roar and More collects nothing."
    static let points = [
        "No personal information, device information or usage data is collected, stored elsewhere or shared.",
        "The app works fully offline. It has no ads, analytics, accounts, purchases or links.",
        "Spoken names are produced on the device. The app never uses the microphone, camera or location.",
        "Three choices (sounds or names, many animals or one, music on or off) are saved only on the device and in your own backups of it. Deleting the app deletes them from the device.",
        "Where the law requires it, the app asks the device for the user's age range when it opens. The device may ask you before it answers. The app does not use, keep or send the answer.",
    ]
    static let changes = "If this ever changes, this policy will change first, on the project's page and in the app."
    static let contact = "Questions: write to apps@dhananjaysuresh.com."
}
