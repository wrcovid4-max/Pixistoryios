import SwiftUI
import SwiftData
@main struct PixistoryApp: App {
 @AppStorage("appTheme") private var appTheme = "system"\n var body: some Scene { WindowGroup { ContentView().preferredColorScheme(appTheme == "light" ? .light : appTheme == "dark" ? .dark : nil) }.modelContainer(for: [DeviceRecord.self, SavedDrawing.self, ChatMessageRecord.self, DeviceFileRecord.self]) }
}