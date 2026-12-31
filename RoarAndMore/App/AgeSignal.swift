import DeclaredAgeRange
import Foundation
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

/// Some places, such as California and Texas, make every app ask the system for the person's age range when it opens.
/// It asks only where the system says the law requires it, and ignores the answer: the app is the same for everyone.
/// While it asks, the system covers the app for about a second and presses are lost, so the end-to-end tests skip it.
enum AgeSignal {
    #if canImport(UIKit)
    typealias Anchor = UIViewController
    #else
    typealias Anchor = NSWindow
    #endif

    private static var hasAsked = false

    /// Once per launch.
    static func askIfRequired(in anchor: Anchor?) {
        guard !hasAsked, let anchor, #available(iOS 26.4, macOS 26.4, *) else { return }
        #if DEBUG
        if CommandLine.arguments.contains("-skipAgeSignal") { return }
        // The unit tests on the Mac play in this window.
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil { return }
        #endif
        hasAsked = true
        Task {
            guard let required = try? await AgeRangeService.shared.requiredRegulatoryFeatures,
                  required.contains(.declaredAgeRangeRequired) else { return }
            // The age groups these laws use: under 13, 13 to 15, 16 to 17, and adult.
            _ = try? await AgeRangeService.shared.requestAgeRange(ageGates: 13, 16, 18, in: anchor)
        }
    }
}
