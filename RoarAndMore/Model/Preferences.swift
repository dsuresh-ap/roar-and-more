import Foundation

/// What pressing an animal does.
enum PressMode: String {
    case sound, name

    var next: PressMode { self == .sound ? .name : .sound }
}

/// How animals are laid out inside a habitat.
enum AnimalLayout: String {
    case grid, single

    var next: AnimalLayout { self == .grid ? .single : .grid }
}

/// The three choices the app remembers. They stay on the device.
final class Preferences {
    private let store: UserDefaults

    init(store: UserDefaults = .standard) {
        self.store = store
    }

    var pressMode: PressMode {
        get { store.string(forKey: "pressMode").flatMap(PressMode.init) ?? .sound }
        set { store.set(newValue.rawValue, forKey: "pressMode") }
    }

    var layout: AnimalLayout {
        get { store.string(forKey: "layout").flatMap(AnimalLayout.init) ?? .grid }
        set { store.set(newValue.rawValue, forKey: "layout") }
    }

    var musicOn: Bool {
        get { store.object(forKey: "musicOn") as? Bool ?? true }
        set { store.set(newValue, forKey: "musicOn") }
    }

    func reset() {
        ["pressMode", "layout", "musicOn"].forEach(store.removeObject)
    }
}
