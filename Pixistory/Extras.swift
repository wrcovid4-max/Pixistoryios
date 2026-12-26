import SwiftUI
import SwiftData
import AppIntents
import CoreSpotlight
#if os(iOS)
import Translation
#endif
#if os(iOS)
import ActivityKit
#endif
import UserNotifications
#if canImport(FoundationModels)
import FoundationModels
#endif

enum Spotlight {
 static func index(_ devices:[DeviceRecord]) {
  let items=devices.filter{!$0.deleted}.map{DeviceEntity(id:$0.id,name:$0.name,brand:$0.brand)}
  Task{
   try? await CSSearchableIndex.default().deleteAppEntities(ofType:DeviceEntity.self)
   try? await CSSearchableIndex.default().indexAppEntities(items)
   PixistoryShortcuts.updateAppShortcutParameters()
  }
 }
}

struct CollectionSummaryIntent:AppIntent {
 static var title:LocalizedStringResource="Summarise my devices"
 @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
  let c=try SharedStore.container()
  let all=try c.mainContext.fetch(FetchDescriptor<DeviceRecord>()).filter{!$0.deleted}
  let owned=all.filter{$0.deviceStatus == .owned}.count
  return .result(dialog:"You have \(all.count) devices in Pixistory, \(owned) owned.")
 }
}
struct PixistoryShortcuts:AppShortcutsProvider {
 static var appShortcuts:[AppShortcut] {
  AppShortcut(intent:CollectionSummaryIntent(),phrases:["Summarise my devices in \(.applicationName)"],shortTitle:"My devices",systemImageName:"iphone")
  AppShortcut(intent:OpenDeviceIntent(),phrases:["Open \(\.$target) in \(.applicationName)"],shortTitle:"Open device",systemImageName:"iphone.gen3")
  AppShortcut(intent:SearchDevicesIntent(),phrases:["Search \(.applicationName)"],shortTitle:"Search devices",systemImageName:"magnifyingglass")
 }
}

struct DeviceExtras:ViewModifier {
 let device:DeviceRecord
 @State private var translating=false
 @State private var insight:String?
 private var text:String{"\(device.name), \(device.brand) \(device.model). \(device.notes)"}
 func body(content:Content)->some View {
  content
   .userActivity("com.wrcovid.pixistory.viewDevice"){a in a.title=device.name; a.appEntityIdentifier=EntityIdentifier(for:DeviceEntity.self,identifier:device.id)}
   .toolbar{
    Menu("Smart tools",systemImage:"sparkles"){
#if os(iOS)
     Button("Translate",systemImage:"translate"){translating=true}
#endif
#if os(iOS)
     Button("Pin to Dynamic Island",systemImage:"pin"){_ = try? Activity.request(attributes:DeviceActivity(name:device.name),content:.init(state:.init(detail:"\(device.brand) \(device.model)"),staleDate:nil))}
#endif
#if os(iOS)
     Button("Unpin",systemImage:"pin.slash"){Task{for a in Activity<DeviceActivity>.activities{await a.end(nil,dismissalPolicy:.immediate)}}}
#endif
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
#if os(iOS)
  if #available(iOS 17.4,*) { content.translationPresentation(isPresented:$shown,text:text) } else { content }
#else
  content
#endif
 }
}

enum PatchReminder {
 static func check(_ devices:[DeviceRecord]) async {
  let f=DateFormatter(); f.locale=Locale(identifier:"en_US_POSIX"); f.dateFormat="yyyy-MM-dd"
  let limit=Date.now.addingTimeInterval(-90*86400)
  let old=devices.filter{d in d.deviceStatus == .owned && (f.date(from:d.securityPatch).map{$0<limit} ?? false)}
  let center=UNUserNotificationCenter.current(), today=f.string(from:.now)
  guard !old.isEmpty, UserDefaults.standard.string(forKey:"patchReminderDay") != today,
        (try? await center.requestAuthorization(options:[.alert])) == true else { return }
  let c=UNMutableNotificationContent(); c.title="Old security patches"
  c.body="\(old.count) owned device(s) have patches over 90 days old."
  try? await center.add(UNNotificationRequest(identifier:"patch",content:c,trigger:nil))
  UserDefaults.standard.set(today,forKey:"patchReminderDay")
 }
}

struct DeviceEntity:AppEntity,IndexedEntity {
 static var typeDisplayRepresentation:TypeDisplayRepresentation="Device"
 static var defaultQuery=DeviceQuery()
 let id:String; let name:String; let brand:String
 var displayRepresentation:DisplayRepresentation{DisplayRepresentation(title:"\(name)",subtitle:"\(brand)")}
}
struct DeviceQuery:EntityStringQuery {
 @MainActor private func all() throws -> [DeviceEntity] {
  let c=try SharedStore.container()
  return try c.mainContext.fetch(FetchDescriptor<DeviceRecord>()).filter{!$0.deleted}.map{DeviceEntity(id:$0.id,name:$0.name,brand:$0.brand)}
 }
 func entities(for ids:[String]) async throws -> [DeviceEntity] { try await all().filter{ids.contains($0.id)} }
 func entities(matching s:String) async throws -> [DeviceEntity] { try await all().filter{$0.name.localizedCaseInsensitiveContains(s)} }
 func suggestedEntities() async throws -> [DeviceEntity] { try await all() }
}
struct OpenDeviceIntent:OpenIntent {
 static var title:LocalizedStringResource="Open device"
 @Parameter(title:"Device") var target:DeviceEntity
 func perform() async throws -> some IntentResult { UserDefaults.standard.set(target.id,forKey:"openDevice"); return .result() }
}
struct SiriOpen:ViewModifier {
 @AppStorage("openDevice") private var requested=""
 @Binding var section:AppSection?
 @Binding var selection:String?
 func body(content:Content)->some View {
  content.task(id:requested){ guard !requested.isEmpty else {return}; section = .devices; selection=requested; requested="" }
   .background {
    ForEach(Array(AppSection.allCases.prefix(9).enumerated()),id:\.offset){ index,item in
     Button(item.rawValue){section=item}.keyboardShortcut(KeyEquivalent(Character("\(index+1)")),modifiers:.command)
    }.opacity(0).accessibilityHidden(true)
   }
 }
}

/// Android parity: one tap saves the device the app is running on.
struct AddThisDevice:View {
 @Environment(\.modelContext) private var context
 @Query private var devices:[DeviceRecord]
 @State private var message:String?
 var body:some View {
  Button("Add this device",systemImage:"iphone.badge.plus"){add()}
   .alert(message ?? "",isPresented:Binding(get:{message != nil},set:{if !$0{message=nil}})){Button("OK"){}}
 }
 private func add() {
  var info=utsname(); uname(&info)
  let model=withUnsafeBytes(of:info.machine){String(decoding:$0.prefix{$0 != 0},as:UTF8.self)}
  guard !devices.contains(where:{$0.model==model && !$0.deleted}) else { message="This device is already saved."; return }
  let kind=UIDevice.current.model
  let device=DeviceRecord(name:"My \(kind)",brand:"Apple",model:model,type:.phone)
  if UIDevice.current.userInterfaceIdiom == .pad, let tablet=DeviceType.allCases.first(where:{"\($0)".lowercased()=="tablet"}) { device.type=tablet.rawValue }
  device.ramGb=Int((Double(ProcessInfo.processInfo.physicalMemory)/1_073_741_824).rounded(.up))
  if let bytes=try? URL.documentsDirectory.resourceValues(forKeys:[.volumeTotalCapacityKey]).volumeTotalCapacity {
   device.storageGb=[64,128,256,512,1000,2000].first{Double($0) >= Double(bytes)/1_000_000_000}
  }
  device.notes="Added from this device, running \(UIDevice.current.systemName) \(UIDevice.current.systemVersion)."
  context.insert(device); try? context.save(); message="Added \(model)."
 }
}

/// One database container reused by every Siri request.
@MainActor enum SharedStore {
 private static var cached:ModelContainer?
 static func container() throws -> ModelContainer {
  if let cached { return cached }
  let c=try ModelContainer(for:DeviceRecord.self,SavedDrawing.self,ChatMessageRecord.self,DeviceFileRecord.self)
  cached=c; return c
 }
}

/// Android parity: a two-second splash, once per launch, skipped with a tap.
struct LaunchSplash:ViewModifier {
 @MainActor private static var shown=false
 @State private var visible=true
 func body(content:Content)->some View {
  content
   .overlay {
    if visible {
     VStack(spacing:16) {
      Image(systemName:"iphone.gen3").font(.system(size:96))
      Text("Pixistory").font(.largeTitle.bold())
      Text("© WR COVID").font(.footnote)
     }
     .foregroundStyle(.white)
     .frame(maxWidth:.infinity,maxHeight:.infinity)
     .background(Color(red:23/255,green:42/255,blue:67/255))
     .ignoresSafeArea()
     .onTapGesture { visible=false }
     .transition(.opacity)
    }
   }
   .animation(.easeOut(duration:0.4),value:visible)
   .task {
    guard !Self.shown else { visible=false; return }
    Self.shown=true
    try? await Task.sleep(for:.seconds(2))
    visible=false
   }
 }
}

/// Android parity: take a photo of a device, or remove its custom image.
struct DevicePhotoButtons:View {
 let hasPhoto:Bool
 let onChange:(Data?)->Void
 @State private var camera=false
 var body:some View {
#if os(iOS)
  if UIImagePickerController.isSourceTypeAvailable(.camera) {
   Button("Take photo",systemImage:"camera"){camera=true}
    .fullScreenCover(isPresented:$camera){CameraPicker(onImage:{onChange($0)}).ignoresSafeArea()}
  }
#endif
  if hasPhoto { Button("Remove custom image",systemImage:"trash",role:.destructive){onChange(nil)} }
 }
}
#if os(iOS)
struct CameraPicker:UIViewControllerRepresentable {
 let onImage:(Data)->Void
 @Environment(\.dismiss) private var dismiss
 func makeCoordinator()->Coordinator { Coordinator(self) }
 func makeUIViewController(context:Context)->UIImagePickerController {
  let picker=UIImagePickerController(); picker.sourceType = .camera; picker.delegate=context.coordinator; return picker
 }
 func updateUIViewController(_ controller:UIImagePickerController,context:Context) {}
 final class Coordinator:NSObject,UIImagePickerControllerDelegate,UINavigationControllerDelegate {
  let parent:CameraPicker
  init(_ parent:CameraPicker){self.parent=parent}
  func imagePickerController(_ picker:UIImagePickerController,didFinishPickingMediaWithInfo info:[UIImagePickerController.InfoKey:Any]) {
   if let data=(info[.originalImage] as? UIImage)?.jpegData(compressionQuality:0.8) { parent.onImage(data) }
   parent.dismiss()
  }
  func imagePickerControllerDidCancel(_ picker:UIImagePickerController) { parent.dismiss() }
 }
}

#endif
/// Lets Siri pass a device to other apps as text.
extension DeviceEntity:Transferable {
 static var transferRepresentation:some TransferRepresentation {
  ProxyRepresentation(exporting:{ "\($0.brand) \($0.name)" })
 }
}

/// iPad: drag a device into another app, pointer highlight and a context menu.
struct DeviceRowExtras:ViewModifier {
 let device:DeviceRecord
 func body(content:Content)->some View {
  let summary="\(device.brand) \(device.name) \(device.model)"
  content
   .draggable(summary)
   .hoverEffect()
   .contextMenu {
    Button("Copy details",systemImage:"doc.on.doc"){UIPasteboard.general.string=summary}
    ShareLink(item:summary)
   }
 }
}
struct SearchDevicesIntent:ShowInAppSearchResultsIntent {
 static var title:LocalizedStringResource="Search devices"
 static var searchScopes:[StringSearchScope]=[.general]
 @Parameter(title:"Search") var criteria:StringSearchCriteria
 func perform() async throws -> some IntentResult { UserDefaults.standard.set(criteria.term,forKey:"siriSearch"); return .result() }
}
struct SiriSearch:ViewModifier {
 @AppStorage("siriSearch") private var term=""
 @Binding var search:String
 @Binding var section:AppSection?
 func body(content:Content)->some View {
  content.task(id:term){ guard !term.isEmpty else {return}; section = .devices; search=term; term="" }
 }
}

/// Liquid Glass where the platform has it; standard styles on Vision Pro.
extension View {
 @ViewBuilder func pixiButton(prominent:Bool=false)->some View {
#if os(visionOS)
  if prominent { buttonStyle(.borderedProminent) } else { buttonStyle(.bordered) }
#else
  if prominent { buttonStyle(.glassProminent) } else { buttonStyle(.glass) }
#endif
 }
 @ViewBuilder func pixiPanel(in shape:some Shape)->some View {
#if os(visionOS)
  background(.regularMaterial,in:shape)
#else
  glassEffect(.regular,in:shape)
#endif
 }
 @ViewBuilder func pixiStatusBar(hidden:Bool)->some View {
#if os(visionOS)
  self
#else
  statusBarHidden(hidden)
#endif
 }
}

/// Android parity: a shareable collection card.
struct CollectionCard:View {
 let lines:[String]
 var body:some View {
  VStack(alignment:.leading,spacing:12) {
   Text("My Pixistory Collection").font(.largeTitle.bold())
   ForEach(Array(lines.prefix(12).enumerated()),id:\.offset){ _,line in Text(line) }
   Text("Made with Pixistory").font(.footnote).opacity(0.7)
  }
  .padding(40).frame(width:600,alignment:.leading)
  .background(Color(red:23/255,green:42/255,blue:67/255))
  .foregroundStyle(.white)
 }
}
struct CollectionImage:Transferable {
 let lines:[String]
 static var transferRepresentation:some TransferRepresentation {
  DataRepresentation(exportedContentType:.png){ file in await file.render() }
 }
 @MainActor func render()->Data {
  let renderer=ImageRenderer(content:CollectionCard(lines:lines)); renderer.scale=2
  return renderer.uiImage?.pngData() ?? Data()
 }
}
struct CollectionShare:View {
 let devices:[DeviceRecord]
 private var lines:[String] {
  let live=devices.filter{!$0.deleted}
  let owned=live.filter{$0.deviceStatus == .owned}.count
  let rows:[String]=live.map{"\($0.brand) \($0.name)"}
  return ["\(owned) owned, \(live.count) in total"]+rows
 }
 var body:some View {
  ShareLink(item:CollectionImage(lines:lines),preview:SharePreview("Collection card")){Label("Share collection card",systemImage:"photo")}
 }
}

/// Android parity: the shelf's cursive font.
func shelfFont(_ name:String,size:CGFloat,weight:Font.Weight = .regular,design:Font.Design)->Font {
 name=="cursive" ? .custom("SnellRoundhand",size:size).weight(weight) : .system(size:size,weight:weight,design:design)
}
