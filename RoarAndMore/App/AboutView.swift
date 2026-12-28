import SwiftUI

/// For grown-ups: how the app works, with the credits one step further in.
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Press a place, then press an animal to hear it. Animals without a sound say their name.")
                    Text("Quiet animals, like fish and starfish, have a gentle sound from where they live. Nobody knows how dinosaurs sounded, so their calls are made up.")
                    Text("There are no ads and nothing is tracked. The app never connects to the internet.")
                    Text("Copyright © 2026 Dhananjay Suresh. The music, artwork and app are open source under the MIT License. The lettering is Andika by SIL International, under the SIL Open Font License.")
                }
                Section {
                    NavigationLink("Privacy policy") { PrivacyView() }.accessibilityIdentifier("about-privacy")
                    NavigationLink("Credits") { CreditsView() }.accessibilityIdentifier("about-credits")
                }
            }
            .navigationTitle("For grown-ups")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.accessibilityIdentifier("about-done")
                }
            }
        }
        .frame(minWidth: 320, idealWidth: 520, minHeight: 400, idealHeight: 640)
    }
}

/// `verbatim` keeps the address in it from turning into a link.
private struct PrivacyView: View {
    var body: some View {
        List {
            Section {
                Text(verbatim: PrivacyText.summary).font(.headline)
                ForEach(PrivacyText.points, id: \.self) { Text(verbatim: $0) }
            } footer: {
                Text(verbatim: PrivacyText.effective)
            }
            Section {
                Text(verbatim: PrivacyText.changes)
                Text(verbatim: PrivacyText.contact)
            }
        }
        .navigationTitle("Privacy policy")
    }
}

/// Who made each photo, drawing and recording.
/// Addresses are plain text on purpose, so a child can't leave the app.
private struct CreditsView: View {
    var body: some View {
        List {
            Section("Licences") {
                ForEach(Credits.licenses, id: \.0) { name, address in
                    Text(verbatim: "\(name): \(address)").font(.footnote).foregroundStyle(.secondary)
                }
            }
            ForEach(Catalog.shared.habitats) { habitat in
                Section(habitat.name) {
                    ForEach(habitat.animals) { CreditRow(animal: $0) }
                }
            }
        }
        .navigationTitle("Credits")
    }
}

private struct CreditRow: View {
    let animal: Animal

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(animal.name).font(.headline)
            if let photo = Credits.shared.photos[animal.id] { line("Photo", photo) }
            if let made = Credits.shared.made[animal.id] {
                small("Sound: \(made.words). \(made.guess ? "A guess, made for this app." : "Made for this app, not the animal's voice.")")
            }
            if let sound = Credits.shared.sounds[animal.id] { line(Credits.shared.made[animal.id] == nil ? "Sound" : "Includes", sound) }
        }
        .accessibilityElement(children: .combine)
    }

    private func line(_ kind: String, _ credit: Credit) -> some View {
        small("\(kind): \(credit.title) by \(credit.author), \(credit.license), edited. \(credit.source)")
    }

    private func small(_ words: String) -> some View {
        Text(words)
            .font(.footnote)
            .foregroundStyle(.secondary)
    }
}
