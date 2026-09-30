import SwiftUI

@main
struct DulleobangApp: App {
    @StateObject private var session = Session.shared

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(session)
                .preferredColorScheme(.light)
                .tint(DB.purple)
                .task { await session.refresh() }
        }
    }
}
