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

nonisolated struct Credits: Decodable, Sendable {
    let photos: [String: Credit]
    let sounds: [String: Credit]

    static let shared: Credits = Bundle.main.decode("credits")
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
