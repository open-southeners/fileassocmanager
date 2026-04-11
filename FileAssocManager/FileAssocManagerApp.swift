import SwiftUI

@main
struct FileAssocManagerApp: App {
    var body: some Scene {
        Window("File Associations Manager", id: "main") {
            ContentView()
        }
        .defaultSize(width: 860, height: 580)
        .windowResizability(.contentMinSize)
        .commands {
            // Remove File > New (not applicable)
            CommandGroup(replacing: .newItem) {}
        }
    }
}
