import SwiftUI
import SwiftData
@main struct PixistoryApp: App {
 var body: some Scene { WindowGroup { ContentView() }.modelContainer(for: [DeviceRecord.self, SavedDrawing.self, ChatMessageRecord.self, DeviceFileRecord.self]) }
}