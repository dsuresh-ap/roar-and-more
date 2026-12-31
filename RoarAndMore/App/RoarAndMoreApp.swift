import AVFoundation
import CoreText
import OSLog
import SwiftUI

@main
struct RoarAndMoreApp: App {
    @State private var stage: Stage
    @Environment(\.scenePhase) private var phase

    init() {
        Self.registerFonts()
        Self.prepareAudio()
        let preferences = Preferences()
        #if DEBUG
        if CommandLine.arguments.contains("-resetChoices") { preferences.reset() }
        #endif
        _stage = State(initialValue: Stage(preferences: preferences))
    }

    var body: some Scene {
        #if os(macOS)
        Window("Roar and More", id: "main") { main.frame(minWidth: 420, minHeight: 560) }
            .windowStyle(.hiddenTitleBar)
            .defaultSize(width: 1100, height: 760)
        #else
        WindowGroup { main.statusBarHidden().persistentSystemOverlays(.hidden) }
        #endif
    }

    private var main: some View {
        StageViewHost(stage: stage)
            .ignoresSafeArea()
            .sheet(isPresented: $stage.isShowingAbout) { AboutView() }
            .onChange(of: phase) { _, phase in
                stage.appBecameActive(phase == .active)
                #if canImport(UIKit)
                if phase == .active { AgeSignal.askIfRequired(in: stage.view.window?.rootViewController) }
                #else
                if phase == .active { AgeSignal.askIfRequired(in: stage.view.window) }
                #endif
            }
    }

    private static func registerFonts() {
        for name in ["Andika-Regular", "Andika-Bold"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else { fatalError("\(name).ttf is missing from the app") }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    /// Sound is the whole point of the app, so it plays even with the ringer off.
    private static func prepareAudio() {
        #if canImport(UIKit)
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            Logger(subsystem: "RoarAndMore", category: "audio").error("Can't start audio: \(error)")
        }
        #endif
    }
}
