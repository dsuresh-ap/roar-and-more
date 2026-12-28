import CoreGraphics
import CoreText
import Foundation
import ImageIO
import SpriteKit
import Testing
import AVFoundation
@testable import RoarAndMore

struct CatalogTests {
    private nonisolated static let animals = Catalog.shared.habitats.flatMap(\.animals)
    private nonisolated static let openLicenses = ["CC0", "CC BY ", "Public domain"]

    @Test func everyHabitatHasPlentyOfAnimals() {
        #expect(Catalog.shared.habitats.count == 11)
        for habitat in Catalog.shared.habitats {
            #expect(habitat.animals.count >= 12, "\(habitat.name) only has \(habitat.animals.count)")
            #expect(habitat.coverAnimals.count == 5, "\(habitat.name) needs five cover animals")
        }
    }

    @Test func idsAreUnique() {
        #expect(Set(Self.animals.map(\.id)).count == Self.animals.count)
    }

    @Test(arguments: animals)
    func photoIsSquareAndCredited(_ animal: Animal) throws {
        let url = try #require(Bundle.main.url(forResource: animal.id, withExtension: "jpg"), "No photo")
        let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
        let info = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any])
        let width = try #require(info[kCGImagePropertyPixelWidth] as? Int)
        #expect(width == info[kCGImagePropertyPixelHeight] as? Int)
        #expect(width >= 800)
        #expect(info[kCGImagePropertyGPSDictionary] == nil, "The photo gives away a location")
        try check(#require(Credits.shared.photos[animal.id], "No photo credit"))
    }

    @Test(arguments: animals.filter(AnimalVoice.hasSound))
    func soundIsShortAndCredited(_ animal: Animal) throws {
        let url = try #require(Bundle.main.url(forResource: animal.id, withExtension: "m4a"))
        let duration = try AVAudioPlayer(contentsOf: url).duration
        #expect((0.4...7).contains(duration), "\(duration) seconds")
        if let made = Credits.shared.made[animal.id] {
            #expect(!made.words.isEmpty)
        } else {
            try check(#require(Credits.shared.sounds[animal.id], "No sound credit"))
        }
    }

    @Test func creditsMatchWhatShips() {
        let ids = Set(Self.animals.map(\.id))
        #expect(Set(Credits.shared.photos.keys) == ids)
        #expect(Set(Credits.shared.sounds.keys).union(Credits.shared.made.keys) == Set(Self.animals.filter(AnimalVoice.hasSound).map(\.id)))
        Credits.shared.sounds.values.forEach(check)
    }

    @Test func dinosaurCallsAreMarkedAsGuesses() throws {
        let dinosaurs = try #require(Catalog.shared.habitat("dinosaur")).animals.map(\.id)
        #expect(Set(Credits.shared.made.filter(\.value.guess).keys) == Set(dinosaurs))
    }

    @Test func everyCreativeCommonsLicenceHasAnAddress() {
        let used = Set((Array(Credits.shared.photos.values) + Array(Credits.shared.sounds.values)).map(\.license).filter { $0.hasPrefix("CC") })
        #expect(used == Set(Credits.licenses.map(\.0)))
    }

    private func check(_ credit: Credit) {
        #expect(!credit.author.isEmpty)
        #expect(credit.source.hasPrefix("https://"))
        #expect(Self.openLicenses.contains { credit.license.hasPrefix($0) }, "\(credit.license)")
    }
}

struct LandscapeTests {
    @Test func everyHabitatHasALandscape() {
        #expect(Landscape.shared.bands.map(\.id) == Catalog.shared.habitats.map(\.id))
    }

    @Test(arguments: Landscape.shared.bands.map(\.id))
    func textIsReadable(_ id: String) {
        let band = Landscape.shared.band(id)
        #expect(band.ink.contrast(with: band.front) >= 4.5, "Name on the hill")
        #expect(band.deepInk.contrast(with: band.back) >= 4.5, "Title on the sky")
        #expect(band.deepInk.contrast(with: band.paper) >= 4.5, "Name on a card")
    }

    @Test func artOnlyUsesKnownColorsAndMotifs() {
        for band in Landscape.shared.bands {
            for place in band.motifs {
                let shapes = Landscape.shared.motifs[place.motif] ?? []
                #expect(!shapes.isEmpty, "\(place.motif)")
                for shape in shapes {
                    #expect(band.palette[shape.tone] != nil, "\(band.id) has no \(shape.tone)")
                    #expect(!shape.cgPath.isEmpty)
                }
            }
        }
    }

    @Test func hillsJoinUpWhenRepeated() {
        let world = Landscape.shared
        for band in world.bands {
            #expect(abs(world.ridge(band.near, at: 0) - world.ridge(band.near, at: world.period)) < 0.001)
            #expect(abs(world.ridge(band.far, at: 0) - world.ridge(band.far, at: world.period)) < 0.001)
        }
    }

    @Test func svgPathsKeepTheirShape() {
        let path = CGPath.fromSVG("M-10 0 L10 0 Q20 10 10 20 C5 25 -5 25 -10 20 Z")
        #expect(path.contains(CGPoint(x: 0, y: 10)))
        #expect(!path.contains(CGPoint(x: 0, y: -5)))
    }

    @Test func fontIsAvailable() {
        let font = CTFontCreateWithName(SKLabelNode.boldFont as CFString, 20, nil)
        #expect(CTFontCopyPostScriptName(font) as String == SKLabelNode.boldFont)
    }
}
