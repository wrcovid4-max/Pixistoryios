import SwiftUI
import SwiftData
import AppIntents
import CoreSpotlight
import Translation
#if canImport(FoundationModels)
import FoundationModels
#endif

enum Spotlight {
 static func index(_ devices:[DeviceRecord]) {
  let items=devices.map{d in
   let a=CSSearchableItemAttributeSet(contentType:.content)
   a.title=d.name; a.contentDescription="\(d.brand) \(d.model)"
   return CSSearchableItem(uniqueIdentifier:d.id,domainIdentifier:"devices",attributeSet:a)
  }
  CSSearchableIndex.default().deleteSearchableItems(withDomainIdentifiers:["devices"]){_ in
   CSSearchableIndex.default().indexSearchableItems(items)
  }
 }
}

struct CollectionSummaryIntent:AppIntent {
 static var title:LocalizedStringResource="Summarise my devices"
 @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
  let c=try ModelContainer(for:DeviceRecord.self,SavedDrawing.self,ChatMessageRecord.self,DeviceFileRecord.self)
  let all=try c.mainContext.fetch(FetchDescriptor<DeviceRecord>()).filter{!$0.deleted}
  let owned=all.filter{$0.deviceStatus == .owned}.count
  return .result(dialog:"You have \(all.count) devices in Pixistory, \(owned) owned.")
 }
}
struct PixistoryShortcuts:AppShortcutsProvider {
 static var appShortcuts:[AppShortcut] {
  AppShortcut(intent:CollectionSummaryIntent(),phrases:["Summarise my devices in \(.applicationName)"],shortTitle:"My devices",systemImageName:"iphone")
 }
}

struct DeviceExtras:ViewModifier {
 let device:DeviceRecord
 @State private var translating=false
 @State private var insight:String?
 private var text:String{"\(device.name), \(device.brand) \(device.model). \(device.notes)"}
 func body(content:Content)->some View {
  content
   .toolbar{
    Menu("Smart tools",systemImage:"sparkles"){
     Button("Translate",systemImage:"translate"){translating=true}
     Button("AI insight",systemImage:"brain"){Task{await summarise()}}
    }
   }
   .modifier(Translate(shown:$translating,text:text))
   .alert("On-device insight",isPresented:Binding(get:{insight != nil},set:{if !$0{insight=nil}})){Button("OK"){}} message:{Text(insight ?? "")}
 }
 @MainActor private func summarise() async {
  #if canImport(FoundationModels)
  if #available(iOS 26.0,*), case .available=SystemLanguageModel.default.availability {
   do { insight=try await LanguageModelSession().respond(to:"Summarise this device in two sentences: \(text)").content }
   catch { insight=error.localizedDescription }
   return
  }
  #endif
  insight="Apple Intelligence isn't available on this device."
 }
}
private struct Translate:ViewModifier {
 @Binding var shown:Bool; let text:String
 func body(content:Content)->some View {
  if #available(iOS 17.4,*) { content.translationPresentation(isPresented:$shown,text:text) } else { content }
 }
}
