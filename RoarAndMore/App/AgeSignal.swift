#if canImport(UIKit)
import DeclaredAgeRange
import UIKit

/// Some places, such as California and Texas, make every app ask the system for the person's age range when it opens.
/// It asks only where iOS says the law requires it, and ignores the answer: the app is the same for everyone.
/// While it asks, iOS covers the app for about a second and presses are lost, so the end-to-end tests skip it.
enum AgeSignal {
    private static var hasAsked = false

    /// Once per launch.
    static func askIfRequired(in viewController: UIViewController?) {
        guard !hasAsked, let viewController, #available(iOS 26.4, *) else { return }
        #if DEBUG
        if CommandLine.arguments.contains("-skipAgeSignal") { return }
        #endif
        hasAsked = true
        Task {
            guard let required = try? await AgeRangeService.shared.requiredRegulatoryFeatures,
                  required.contains(.declaredAgeRangeRequired) else { return }
            // The age groups these laws use: under 13, 13 to 15, 16 to 17, and adult.
            _ = try? await AgeRangeService.shared.requestAgeRange(ageGates: 13, 16, 18, in: viewController)
        }
    }
}
#endif
