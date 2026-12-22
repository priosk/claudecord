import SwiftUI

@main
struct BabyCalendarApp: App {
    @State private var library = PhotoLibrary()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(library)
                .environment(\.locale, Locale(identifier: "ko_KR"))
        }
    }
}
