import Foundation

/// One animal the child can press.
nonisolated struct Animal: Decodable, Identifiable, Hashable, Sendable {
    let id: String
    let name: String
}

/// A place in the world, holding the animals that live there.
nonisolated struct Habitat: Decodable, Identifiable, Hashable, Sendable {
    let id: String
    let name: String
    /// Animals shown peeking over the hill on the home screen.
    let cover: [String]
    let animals: [Animal]

    var coverAnimals: [Animal] {
        cover.compactMap { id in animals.first { $0.id == id } }
    }
}

nonisolated struct Catalog: Decodable, Sendable {
    let habitats: [Habitat]

    static let shared: Catalog = Bundle.main.decode("catalog")

    func habitat(_ id: String) -> Habitat? {
        habitats.first { $0.id == id }
    }
}

/// Where a photo or recording came from, and the licence it is shared under.
nonisolated struct Credit: Decodable, Sendable {
    let title: String
    let author: String
    let license: String
    let source: String
}

/// A sound made for the app, for an animal that is quiet or long gone.
nonisolated struct MadeSound: Decodable, Sendable {
    let words: String
    /// True for dinosaurs, whose real voices nobody knows.
    let guess: Bool
}

nonisolated struct Credits: Decodable, Sendable {
    let photos: [String: Credit]
    /// Recordings, including any used inside a made sound.
    let sounds: [String: Credit]
    let made: [String: MadeSound]

    static let shared: Credits = Bundle.main.decode("credits")

    /// Where to read each licence. Creative Commons asks for the address next to the credit.
    static let licenses = [
        ("CC BY 4.0", "https://creativecommons.org/licenses/by/4.0/"),
        ("CC BY 3.0", "https://creativecommons.org/licenses/by/3.0/"),
        ("CC BY 2.5", "https://creativecommons.org/licenses/by/2.5/"),
        ("CC BY 2.0", "https://creativecommons.org/licenses/by/2.0/"),
        ("CC0 1.0", "https://creativecommons.org/publicdomain/zero/1.0/"),
    ]
}

nonisolated extension Bundle {
    /// Decodes a JSON file that ships inside the app. A missing or malformed
    /// file is a build mistake, so it stops the app rather than hiding.
    func decode<T: Decodable>(_ name: String) -> T {
        guard let url = url(forResource: name, withExtension: "json") else {
            fatalError("\(name).json is missing from the app")
        }
        do {
            return try JSONDecoder().decode(T.self, from: Data(contentsOf: url))
        } catch {
            fatalError("\(name).json can't be read: \(error)")
        }
    }
}
