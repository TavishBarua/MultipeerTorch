import SwiftUI

@main
struct TorchApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark) // Flashlight apps should default to dark
        }
    }
}
