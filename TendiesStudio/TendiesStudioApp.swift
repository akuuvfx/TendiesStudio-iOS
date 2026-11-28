import SwiftUI

@main
struct TendiesStudioApp: App {
    var body: some Scene {
        WindowGroup {
            StudioWebView()
                .ignoresSafeArea()
                .preferredColorScheme(.dark)
        }
    }
}
