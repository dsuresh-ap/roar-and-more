import SwiftUI

/// For grown-ups: how the app works and who made the photos and recordings.
/// Addresses are plain text on purpose, so a child can't leave the app.
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text("Press a place, then press an animal to hear it. Animals without a recording say their name.")
                    Text("There are no ads and nothing is tracked. The app never connects to the internet.")
                    Text("The music, artwork and app are open source under the MIT License. The lettering is Andika by SIL International, under the SIL Open Font License.")
                }
                ForEach(Catalog.shared.habitats) { habitat in
                    Section(habitat.name) {
                        ForEach(habitat.animals) { CreditRow(animal: $0) }
                    }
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

private struct CreditRow: View {
    let animal: Animal

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(animal.name).font(.headline)
            if let photo = Credits.shared.photos[animal.id] { line("Photo", photo) }
            if let sound = Credits.shared.sounds[animal.id] { line("Sound", sound) }
        }
        .accessibilityElement(children: .combine)
    }

    private func line(_ kind: String, _ credit: Credit) -> some View {
        Text("\(kind): \(credit.title) by \(credit.author), \(credit.license), edited. \(credit.source)")
            .font(.footnote)
            .foregroundStyle(.secondary)
    }
}
