import SwiftUI

@main
struct CarbAdaptApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .task { await model.boot() }
                .onOpenURL { url in
                    let parts = url.path.split(separator: "/").map(String.init)
                    if url.host == "auth", parts.first == "callback", let provider = parts.dropFirst().first {
                        model.open(.callback(provider))
                    } else if parts.first == "auth", parts.dropFirst().first == "callback", let provider = parts.dropFirst(2).first {
                        model.open(.callback(provider))
                    }
                }
        }
    }
}
