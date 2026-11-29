import SwiftUI
import Charts
import SwiftData
import PencilKit
import UIKit
import UniformTypeIdentifiers
import UserNotifications
import BackgroundTasks
struct ShelfView:View {
 let devices:[DeviceRecord]
 @State private var currentIndex=0
 @State private var autoAdvance=true
 @AppStorage("shelfMatchColor") private var shelfMatchColor=true
 private var owned:[DeviceRecord]{devices.filter{$0.deviceStatus == .owned}}
 var body:some View {
  ZStack {
   LinearGradient(colors:[Color(red:0.025,green:0.04,blue:0.09),Color(red:0.08,green:0.12,blue:0.25),Color(red:0.12,green:0.08,blue:0.22)],startPoint:.topLeading,endPoint:.bottomTrailing).ignoresSafeArea()
   if owned.isEmpty {ContentUnavailableView("Your shelf is empty",systemImage:"square.grid.2x2",description:Text("Add an owned device to display it here.")).foregroundStyle(.white)}
   else {
    VStack(spacing:18) {
     TimelineView(.periodic(from:.now,by:1)){context in
      VStack(spacing:3){Text(context.date.formatted(date:.omitted,time:.shortened)).font(.system(size:48,weight:.light,design:.rounded)).monospacedDigit();Text(context.date.formatted(date:.complete,time:.omitted)).font(.subheadline).foregroundStyle(.white.opacity(0.72))}
     }.foregroundStyle(.white).padding(.top,16)
     TabView(selection:$currentIndex) {
      ForEach(Array(owned.enumerated()),id:\.element.id){index,device in
       ShelfDeviceCard(device:device,matchColor:shelfMatchColor).tag(index).padding(.horizontal,18)
      }
     }.tabViewStyle(.page(indexDisplayMode:.never)).frame(maxHeight:.infinity)
     HStack(spacing:22) {
      Button{withAnimation{currentIndex=(currentIndex-1+owned.count)%owned.count}}label:{Image(systemName:"chevron.left").font(.title3).frame(width:48,height:48).background(.white.opacity(0.12),in:Circle())}.disabled(owned.count<2)
      Button{autoAdvance.toggle()}label:{Image(systemName:autoAdvance ? "pause.fill":"play.fill").font(.title3).frame(width:56,height:56).background(.white.opacity(0.18),in:Circle())}
      Button{withAnimation{currentIndex=(currentIndex+1)%owned.count}}label:{Image(systemName:"chevron.right").font(.title3).frame(width:48,height:48).background(.white.opacity(0.12),in:Circle())}.disabled(owned.count<2)
     }.buttonStyle(.plain).foregroundStyle(.white).padding(.bottom,20)
     Text("\(currentIndex+1) of \(owned.count) devices").font(.caption).foregroundStyle(.white.opacity(0.65)).padding(.bottom,10)
    }.padding(.horizontal,12)
   }
  }
  .navigationTitle("Shelf")
  .navigationBarTitleDisplayMode(.inline)
  .toolbarColorScheme(.dark,for:.navigationBar)
  .task(id:autoAdvance) {
   guard autoAdvance,owned.count>1 else{return}
   while !Task.isCancelled {
    try? await Task.sleep(for:.seconds(7.6))
    if Task.isCancelled{return}
    withAnimation(.easeInOut(duration:0.6)){currentIndex=(currentIndex+1)%owned.count}
   }
  }
  .onAppear{UIApplication.shared.isIdleTimerDisabled=true}
  .onDisappear{UIApplication.shared.isIdleTimerDisabled=false}
 }
}
private struct ShelfDeviceCard:View {
 let device:DeviceRecord
 let matchColor:Bool
 var body:some View {
  VStack(spacing:16) {
   if let data=device.photoData,let image=UIImage(data:data){Image(uiImage:image).resizable().scaledToFit().frame(maxWidth:360,maxHeight:300).clipShape(RoundedRectangle(cornerRadius:24))}
   else {Image(systemName:device.deviceType == .phone ? "iphone.gen3":"shippingbox").font(.system(size:110,weight:.ultraLight)).frame(maxWidth:.infinity).frame(height:270)}
   VStack(spacing:6) {
    Text(device.name.isEmpty ? device.model : device.name).font(.system(size:30,weight:.semibold,design:.rounded)).multilineTextAlignment(.center)
    Text([device.brand,device.model].filter{!$0.isEmpty}.joined(separator:" · ")).font(.subheadline).foregroundStyle(.white.opacity(0.7))
    HStack(spacing:8){Text(device.deviceType.label);if !device.androidVersion.isEmpty{Text("·");Text("Android \(device.androidVersion)")};if let year=device.releaseYear{Text("·");Text(String(year))}}.font(.caption).foregroundStyle(.white.opacity(0.68))
   }.foregroundStyle(.white)
   if !device.notes.isEmpty{Text(device.notes).font(.subheadline).foregroundStyle(.white.opacity(0.8)).multilineTextAlignment(.center).lineLimit(3).padding(.horizontal,20)}
  }.padding(22).frame(maxWidth:520).frame(maxWidth:.infinity,maxHeight:.infinity).background((matchColor && !device.colorHex.isEmpty ? Color(hex:device.colorHex).opacity(0.22) : Color.white.opacity(0.08)),in:RoundedRectangle(cornerRadius:30)).overlay(RoundedRectangle(cornerRadius:30).stroke(.white.opacity(0.13),lineWidth:1))
 }
}
struct AnalysisView:View {
 let devices:[DeviceRecord]
 private var owned:[DeviceRecord]{devices.filter{$0.deviceStatus == .owned}}
 private var byType:[(String,Int)]{Dictionary(grouping:owned,by:{$0.deviceType.label}).map{($0.key,$0.value.count)}.sorted{$0.1>$1.1}}
 private var byBrand:[(String,Int)]{Dictionary(grouping:owned.filter{!$0.brand.isEmpty},by:{$0.brand}).map{($0.key,$0.value.count)}.sorted{$0.1>$1.1}.prefix(8).map{$0}}
 private var byAndroid:[(String,Int)]{Dictionary(grouping:owned.filter{!$0.androidVersion.isEmpty},by:{$0.androidVersion}).map{($0.key,$0.value.count)}.sorted{$0.0.localizedStandardCompare($1.0) == .orderedAscending}}
 private var byYear:[(String,Int)]{Dictionary(grouping:owned.compactMap{$0.releaseYear},by:{$0}).map{(String($0.key),$0.value.count)}.sorted{$0.0<$1.0}}
 private var patchBuckets:[(String,Int)] {
  var fresh=0,aging=0,old=0,unknown=0
  let formatter=DateFormatter();formatter.dateFormat="yyyy-MM-dd";formatter.locale=Locale(identifier:"en_US_POSIX")
  for d in owned {guard let date=formatter.date(from:d.securityPatch)else{unknown += 1;continue};let days=Calendar.current.dateComponents([.day],from:date,to:Date()).day ?? 0;if days<90{fresh += 1}else if days<180{aging += 1}else{old += 1}}
  return [("Under 90 days",fresh),("90–180 days",aging),("Over 180 days",old),("Unknown",unknown)].filter{$0.1>0}
 }
 private var spend:[(String,Double)]{Dictionary(grouping:devices.filter{$0.deviceStatus != .wishlist && $0.price != nil},by:{$0.currency}).map{($0.key,$0.value.reduce(0){$0+($1.price ?? 0)})}.sorted{$0.0<$1.0}}
 private var upgrades:Int{devices.reduce(0){$0+$1.upgradeEntries.count}}
 var body:some View {
  List {
   Section("Collection overview") {
    LabeledContent("Total devices",value:String(devices.count))
    LabeledContent("Owned",value:String(owned.count))
    LabeledContent("Wishlist",value:String(devices.filter{$0.deviceStatus == .wishlist}.count))
    LabeledContent("Sold / gone",value:String(devices.filter{$0.deviceStatus == .sold}.count))
    LabeledContent("Favourites",value:String(devices.filter{$0.favorite}.count))
    LabeledContent("Recorded upgrades",value:String(upgrades))
   }
   if !byType.isEmpty {Section("Devices by category"){Chart { ForEach(Array(byType.enumerated()),id:\.offset){_,item in BarMark(x:.value("Category",item.0),y:.value("Devices",item.1)).foregroundStyle(by:.value("Category",item.0))} }.frame(height:220)}}
   if !byBrand.isEmpty {Section("Top brands"){Chart { ForEach(Array(byBrand.enumerated()),id:\.offset){_,item in BarMark(x:.value("Brand",item.0),y:.value("Devices",item.1))} }.frame(height:220)}}
   if !byAndroid.isEmpty {Section("Android versions"){Chart { ForEach(Array(byAndroid.enumerated()),id:\.offset){_,item in BarMark(x:.value("Version",item.0),y:.value("Devices",item.1))} }.frame(height:220)}}
   if !byYear.isEmpty {Section("Release years"){Chart { ForEach(Array(byYear.enumerated()),id:\.offset){_,item in BarMark(x:.value("Year",item.0),y:.value("Devices",item.1))} }.frame(height:220)}}
   if !patchBuckets.isEmpty {Section("Security patch health"){Chart { ForEach(Array(patchBuckets.enumerated()),id:\.offset){_,item in SectorMark(angle:.value("Devices",item.1),innerRadius:.ratio(0.58),angularInset:2).foregroundStyle(by:.value("Patch age",item.0))} }.frame(height:220)}}
   Section("Collection insights") {
    LabeledContent("Total storage",value:"\(owned.compactMap{$0.storageGb}.reduce(0,+)) GB")
    LabeledContent("Total RAM",value:"\(owned.compactMap{$0.ramGb}.reduce(0,+)) GB")
    if let oldest=owned.filter({$0.releaseYear != nil}).min(by:{$0.releaseYear! < $1.releaseYear!}){LabeledContent("Oldest device",value:"\(oldest.name) (\(oldest.releaseYear!))")}
    if let newest=owned.filter({$0.releaseYear != nil}).max(by:{$0.releaseYear! < $1.releaseYear!}){LabeledContent("Newest release",value:"\(newest.name) (\(newest.releaseYear!))")}
    if !owned.isEmpty {LabeledContent("Average release age",value:String(format:"%.1f years",owned.compactMap{$0.releaseYear}.map{Double(Calendar.current.component(.year,from:Date())-$0)}.reduce(0,+)/Double(max(1,owned.compactMap{$0.releaseYear}.count))))}
   }
   if !spend.isEmpty {Section("Recorded purchase spending"){ForEach(Array(spend.enumerated()),id:\.offset){_,item in LabeledContent(item.0,value:item.1.formatted(.number.precision(.fractionLength(2))))}}}
   let palette=Dictionary(grouping:owned.filter{!$0.colorHex.isEmpty},by:{$0.colorHex}).map{($0.key,$0.value.count)}.sorted{$0.1>$1.1}
   if !palette.isEmpty {Section("Collection colour palette"){ForEach(Array(palette.enumerated()),id:\.offset){_,item in HStack{RoundedRectangle(cornerRadius:6).fill(Color(hex:item.0)).frame(width:28,height:28);Text(item.0);Spacer();Text("×\(item.1)").foregroundStyle(.secondary)}}}}
  }.navigationTitle("Analysis")
 }
}
private extension Color {
 init(hex:String){let raw=hex.trimmingCharacters(in:CharacterSet.alphanumerics.inverted);let value=UInt64(raw,radix:16) ?? 0;self.init(.sRGB,red:Double((value>>16)&255)/255,green:Double((value>>8)&255)/255,blue:Double(value&255)/255,opacity:1)}
}
struct PixelDropsView:View {
 @Query(filter:#Predicate<DeviceRecord>{!$0.deleted}) private var devices:[DeviceRecord]
 @State private var drops:[PixelDrop]=[]
 @State private var failed=false
 @State private var query=""
 private var ownedIDs:Set<String>{Set(devices.filter{$0.deviceStatus == .owned}.compactMap{PixelKnowledgeStore.match(name:$0.name,model:$0.model)?.id})}
 private var filtered:[PixelDrop]{drops.filter{query.isEmpty || $0.title.display.localizedCaseInsensitiveContains(query) || $0.summary.display.localizedCaseInsensitiveContains(query) || $0.date.localizedCaseInsensitiveContains(query) || $0.features.contains{$0.display.localizedCaseInsensitiveContains(query)}}}
 var body:some View {
  List(filtered.sorted{$0.date>$1.date}){drop in
   NavigationLink{PixelDropDetailView(drop:drop,ownedIDs:ownedIDs)}label:{
    VStack(alignment:.leading,spacing:5){Text(drop.title.display).font(.headline);Text(drop.date).font(.caption).foregroundStyle(.secondary);Text(drop.summary.display).font(.subheadline).lineLimit(3);if !ownedIDs.isDisjoint(with:Set(drop.devices ?? [])){Label("Includes devices in your collection",systemImage:"checkmark.circle.fill").font(.caption).foregroundStyle(.secondary)}}
   }
  }.searchable(text:$query,prompt:"Search Pixel Drops").navigationTitle("Pixel Drops").overlay{if drops.isEmpty{ContentUnavailableView(failed ? "Could not load Pixel Drops":"Loading Pixel Drops",systemImage:"sparkles")}}.task{guard let u=Bundle.main.url(forResource:"pixel_drops",withExtension:"json"),let data=try? Data(contentsOf:u),let file=try? JSONDecoder().decode(PixelDropsFile.self,from:data)else{failed=true;return};drops=file.drops}
 }
}
private struct PixelDropDetailView:View {
 let drop:PixelDrop;let ownedIDs:Set<String>
 var body:some View {
  List {
   Section{Text(drop.summary.display);if let tie=drop.tie{LabeledContent("Android release",value:tie.display)};LabeledContent("Release date",value:drop.date)}
   if let note=drop.note{Section("Note"){Text(note.display)}}
   Section("What's included"){ForEach(Array(drop.features.enumerated()),id:\.offset){_,feature in Label(feature.display,systemImage:"sparkle")}}
   Section("Supported devices") {
    if let ids=drop.devices,!ids.isEmpty {
     ForEach(ids,id:\.self){id in
      let model=PixelKnowledgeStore.data?.models.first{$0.id==id}
      HStack{Text(model?.name ?? id);Spacer();if ownedIDs.contains(id){Label("In your collection",systemImage:"checkmark.circle.fill").font(.caption).foregroundStyle(.secondary)}}
     }
    }
   }
  }.navigationTitle(drop.title.display)
 }
}
struct CatalogView:View {
 var onAdd:(CatalogDevice)->Void;@State private var items:[CatalogDevice]=[];@State private var query=""
 var body:some View{List(items.filter{$0.name.localizedCaseInsensitiveContains(query)}){item in HStack{VStack(alignment:.leading){Text(item.name).font(.headline);Text("\(item.brand) · \(item.year.map(String.init) ?? "—")").font(.caption).foregroundStyle(.secondary)};Spacer();Button("Add"){onAdd(item)}.buttonStyle(.bordered)}}.searchable(text:$query,prompt:"Find a device").navigationTitle("Discover").task{guard let u=Bundle.main.url(forResource:"catalog",withExtension:"json"),let d=try? Data(contentsOf:u),let list=try? JSONDecoder().decode([CatalogDevice].self,from:d)else{return};items=list}}
}
struct DrawingLibraryView:View {
 @Environment(\.modelContext) private var context;@Query(sort:\SavedDrawing.createdAt,order:.reverse) private var drawings:[SavedDrawing];@State private var showCanvas=false
 var body:some View{List{ForEach(drawings){d in NavigationLink(d.title){SavedDrawingView(drawing:d)}}.onDelete{offsets in offsets.map{drawings[$0]}.forEach(context.delete)}}.navigationTitle("Drawings").toolbar{Button(action:{showCanvas=true}){Label("New drawing",systemImage:"plus")}}.sheet(isPresented:$showCanvas){PhoneSketchView()}}
}
struct SavedDrawingView:View {
 let drawing:SavedDrawing
 var body:some View{Group{if let d=try? PKDrawing(data:drawing.drawingData){Image(uiImage:d.image(from:d.bounds,scale:2)).resizable().scaledToFit().padding()}else{ContentUnavailableView("Drawing unavailable",systemImage:"scribble")}}}
}
struct PhoneSketchView:View {
 @Environment(\.modelContext) private var context;@Environment(\.dismiss) private var dismiss;@State private var canvas=PKCanvasView();@State private var title="Phone sketch"
 var body:some View{NavigationStack{VStack(spacing:12){TextField("Drawing title",text:$title).textFieldStyle(.roundedBorder).padding(.horizontal);PencilCanvas(canvas:canvas).clipShape(RoundedRectangle(cornerRadius:14)).padding()}.navigationTitle("Draw a phone").toolbar{ToolbarItem(placement:.cancellationAction){Button("Cancel"){dismiss()}};ToolbarItem(placement:.confirmationAction){Button("Save"){context.insert(SavedDrawing(title:title,drawingData:canvas.drawing.dataRepresentation()));try? context.save();dismiss()}.disabled(canvas.drawing.strokes.isEmpty)}}}.frame(minWidth:500,minHeight:500)}
}
struct PencilCanvas:UIViewRepresentable {
 let canvas:PKCanvasView
 func makeUIView(context:Context)->PKCanvasView{canvas.drawingPolicy = .anyInput;canvas.backgroundColor = .secondarySystemBackground;canvas.isOpaque=true;return canvas}
 func updateUIView(_ view:PKCanvasView,context:Context){}
}
struct SettingsView:View {
 @Environment(\.modelContext) private var context
 @Query private var devices:[DeviceRecord]
 @Query private var drawings:[SavedDrawing]
 @Query private var messages:[ChatMessageRecord]
 @Query private var files:[DeviceFileRecord]
 @AppStorage("defaultCurrency") private var defaultCurrency="PKR"
 @AppStorage("appLanguage") private var appLanguage="en"
 @AppStorage("appTheme") private var appTheme="system"
 @AppStorage("patchAlerts") private var patchAlerts=false
 @AppStorage("patchAlertDays") private var patchAlertDays=180
 @AppStorage("notifDrops") private var notifDrops=false
 @AppStorage("notifDevices") private var notifDevices=false
 @AppStorage("notifLeaks") private var notifLeaks=false
 @AppStorage("notifKilled") private var notifKilled=false
 @AppStorage("notifAvailability") private var notifAvailability=false
 @AppStorage("assetPrefix") private var assetPrefix="PX"
 @AppStorage("assetDigits") private var assetDigits=4
 @AppStorage("nextAssetNumber") private var nextAssetNumber=1
 @AppStorage("shelfMatchColor") private var shelfMatchColor=true
 @AppStorage("assetUseCategory") private var assetUseCategory=true
 @State private var importing=false
 @State private var importMessage:String?
 private var newline:String {String(UnicodeScalar(10)!)}
 var body:some View {
  Form {
   Section("Appearance"){Picker("Theme",selection:$appTheme){Text("System").tag("system");Text("Light").tag("light");Text("Dark").tag("dark")};Picker("App language",selection:$appLanguage){Text("English").tag("en");Text("اردو").tag("ur")}}
   Section("Collection preferences"){Picker("Default currency",selection:$defaultCurrency){ForEach(["PKR","USD","EUR","GBP","SAR","AED","INR","CNY","IRR","IRT","TRY","RUB","JPY","CAD","AUD"],id:\.self){code in Text(code == "IRT" ? "Iranian Toman (IRT)" : code).tag(code)}};TextField("Asset tag prefix",text:$assetPrefix);Stepper("Asset tag digits: \(assetDigits)",value:$assetDigits,in:1...8);Stepper("Next asset tag number: \(nextAssetNumber)",value:$nextAssetNumber,in:1...999999);Toggle("Include device category in asset tags",isOn:$assetUseCategory)}
   Section("Shelf display"){Toggle("Match card tint to device colour",isOn:$shelfMatchColor)}
   Section("Cloud sync"){Text("Cloud sync is not configured in this iOS target. The Android app uses Firebase Authentication and Firestore; an iOS Firebase project configuration is required before account sync can be enabled.").font(.footnote).foregroundStyle(.secondary)}
   Section("Security patch reminders"){Toggle("Remind me about old security patches",isOn:$patchAlerts);if patchAlerts{Picker("Remind when older than",selection:$patchAlertDays){Text("90 days").tag(90);Text("180 days").tag(180);Text("270 days").tag(270);Text("365 days").tag(365)}};Text("Pixistory checks the security patch dates recorded in your collection and schedules a daily local reminder when any owned device is overdue.").font(.caption).foregroundStyle(.secondary)}
   Section("News notifications"){Toggle("Pixel Drops",isOn:$notifDrops);Toggle("New devices",isOn:$notifDevices);Toggle("Leaks and reports",isOn:$notifLeaks);Toggle("Discontinued products",isOn:$notifKilled);Toggle("Feature availability",isOn:$notifAvailability);Text("Pixistory checks for new stories periodically when iOS grants background refresh time. Keep Background App Refresh enabled in iOS Settings for the best chance of timely updates. You can also refresh by opening the app. The first check records existing entries without sending old alerts.").font(.footnote).foregroundStyle(.secondary)}
   Section("Pixistory"){LabeledContent("Platform",value:"iOS and iPadOS");LabeledContent("Storage",value:"SwiftData");LabeledContent("Apple Pencil",value:"PencilKit");LabeledContent("Devices",value:"\(devices.filter{!$0.deleted}.count)")}
   Section("Export and restore"){ShareLink(item:ShareablePNG(data:exportCard.pngData() ?? Data()),preview:SharePreview("Pixistory collection card",image:Image(uiImage:exportCard))){Label("Share collection card",systemImage:"photo")};ShareLink(item:exportJSON,preview:SharePreview("Pixistory full backup.json")){Label("Export full backup",systemImage:"square.and.arrow.up")};Button("Restore from backup",systemImage:"arrow.down.doc"){importing=true};if let importMessage{Text(importMessage).font(.caption).foregroundStyle(.secondary)};ShareLink(item:exportCSV,preview:SharePreview("Pixistory collection.csv")){Label("Export CSV",systemImage:"tablecells")};ShareLink(item:exportPDF,preview:SharePreview("Pixistory collection.pdf")){Label("Export PDF",systemImage:"doc.richtext")};ShareLink(item:exportLabels,preview:SharePreview("Pixistory asset labels.pdf")){Label("Export asset labels",systemImage:"barcode")};ShareLink(item:exportText,preview:SharePreview("Pixistory collection.txt")){Label("Export text",systemImage:"doc.text")}}
   Section("About"){LabeledContent("Version",value:Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0");Text("Pixistory is a device collection and Google Pixel history companion for iPhone and iPad. Your collection is stored locally on this device.");Link("Android source repository",destination:URL(string:"https://github.com/wrcovid4-max/PixistoryAS")!);Link("iOS source repository",destination:URL(string:"https://github.com/wrcovid4-max/Pixistoryios")!)}
   Section("Local data"){LabeledContent("Saved drawings",value:"\(drawings.count)");LabeledContent("Attachments",value:"\(files.count)");LabeledContent("Ask Pixi messages",value:"\(messages.count)");Button("Delete all devices",role:.destructive){devices.forEach{$0.deleted=true};try? context.save()}}
  }
  .navigationTitle("Settings")
  .fileImporter(isPresented:$importing,allowedContentTypes:[.json],allowsMultipleSelection:false){result in
   do{let url=try result.get().first ?? {throw CocoaError(.fileReadNoSuchFile)}();let access=url.startAccessingSecurityScopedResource();defer{if access{url.stopAccessingSecurityScopedResource()}};try restore(Data(contentsOf:url));importMessage="Backup restored successfully."}
   catch{importMessage="Could not restore backup: \(error.localizedDescription)"}
  }
  .task{updatePatchReminder();_ = await NewsAlerts.check()}
  .onChange(of:newsAlertsEnabled){_,enabled in if enabled{requestNewsPermission()}else{BGTaskScheduler.shared.cancel(taskRequestWithIdentifier:"com.wrcovid.pixistory.news-refresh")}}
  .onChange(of:patchAlerts){_,_ in updatePatchReminder()}
  .onChange(of:patchAlertDays){_,_ in updatePatchReminder()}
  .onChange(of:assetPrefix){_,value in let cleaned=String(value.uppercased().prefix(6));if cleaned != value{assetPrefix=cleaned}}
 }
 private var newsAlertsEnabled:Bool{notifDrops || notifDevices || notifLeaks || notifKilled || notifAvailability}
 private func requestNewsPermission(){Task{let granted=(try? await UNUserNotificationCenter.current().requestAuthorization(options:[.alert,.sound,.badge])) ?? false;if granted{_ = await NewsAlerts.check()};NewsRefreshScheduler.schedule()}}
 private func updatePatchReminder(){
  let center=UNUserNotificationCenter.current()
  guard patchAlerts else{center.removePendingNotificationRequests(withIdentifiers:["pixistory.patch-reminder"]);return}
  Task {
   let granted=(try? await center.requestAuthorization(options:[.alert,.sound,.badge])) ?? false
   guard granted else{return}
   let formatter=DateFormatter();formatter.dateFormat="yyyy-MM-dd";formatter.locale=Locale(identifier:"en_US_POSIX")
   let cutoff=Calendar.current.date(byAdding:.day,value:-patchAlertDays,to:Date()) ?? Date()
   let stale=devices.filter{$0.deviceStatus == .owned && !($0.securityPatch.isEmpty) && (formatter.date(from:$0.securityPatch) ?? Date()) < cutoff}
   guard !stale.isEmpty else{center.removePendingNotificationRequests(withIdentifiers:["pixistory.patch-reminder"]);return}
   let content=UNMutableNotificationContent();content.title="Review your device security patches";content.body="\(stale.count) owned device(s) have a security patch older than your reminder threshold.";content.sound = .default
   var components=DateComponents();components.hour=9;components.minute=0
   let trigger=UNCalendarNotificationTrigger(dateMatching:components,repeats:true)
   let request=UNNotificationRequest(identifier:"pixistory.patch-reminder",content:content,trigger:trigger)
   try? await center.add(request)
  }
 }
 private var exportCard:UIImage {
  let renderer=ImageRenderer(content:CollectionShareCard(devices:devices))
  renderer.scale=3
  return renderer.uiImage ?? UIImage()
 }
 private var exportJSON:Data {
  let deviceRows=devices.map{d -> [String:Any] in ["id":d.id,"name":d.name,"brand":d.brand,"model":d.model,"type":d.type,"status":d.status,"releaseYear":d.releaseYear as Any? ?? NSNull(),"apiLevel":d.apiLevel as Any? ?? NSNull(),"androidVersion":d.androidVersion,"securityPatch":d.securityPatch,"buildNumber":d.buildNumber,"serial":d.serial,"colorHex":d.colorHex,"colorName":d.colorName,"storageGb":d.storageGb as Any? ?? NSNull(),"ramGb":d.ramGb as Any? ?? NSNull(),"purchaseDate":d.purchaseDate?.timeIntervalSince1970 as Any? ?? NSNull(),"price":d.price as Any? ?? NSNull(),"currency":d.currency,"condition":d.condition,"notes":d.notes,"groupName":d.groupName,"favorite":d.favorite,"assetTag":d.assetTag,"customFieldsJSON":d.customFieldsJSON,"upgradesJSON":d.upgradesJSON,"createdAt":d.createdAt.timeIntervalSince1970,"updatedAt":d.updatedAt.timeIntervalSince1970,"deleted":d.deleted,"photoBase64":d.photoData?.base64EncodedString() ?? ""]}
  let fileRows=files.map{["id":$0.id,"deviceId":$0.deviceId,"displayName":$0.displayName,"mime":$0.mime,"dataBase64":$0.data.base64EncodedString(),"addedAt":$0.addedAt.timeIntervalSince1970] as [String:Any]}
  let drawingRows=drawings.map{["id":$0.id,"title":$0.title,"drawingBase64":$0.drawingData.base64EncodedString(),"createdAt":$0.createdAt.timeIntervalSince1970] as [String:Any]}
  let chatRows=messages.map{["id":$0.id,"role":$0.role,"text":$0.text,"createdAt":$0.createdAt.timeIntervalSince1970] as [String:Any]}
  let root:[String:Any]=["format":"Pixistory full backup","version":2,"exportedAt":ISO8601DateFormatter().string(from:Date()),"devices":deviceRows,"files":fileRows,"drawings":drawingRows,"chat":chatRows]
  return (try? JSONSerialization.data(withJSONObject:root,options:[.prettyPrinted,.sortedKeys])) ?? Data()
 }
 private var exportCSV:String {
  let header="Name,Brand,Model,Type,Status,Release year,Android version,API level,Security patch,Storage GB,RAM GB,Price,Currency,Condition,Asset tag,Notes"
  let rows=devices.map(csvRow)
  return ([header]+rows).joined(separator:newline)
 }
 private var exportPDF:Data {
  let page=CGRect(x:0,y:0,width:612,height:792)
  let renderer=UIGraphicsPDFRenderer(bounds:page)
  let lines=devices.map{"\($0.name) — \($0.brand) \($0.model) | \($0.deviceType.label) | \($0.deviceStatus.label) | \($0.androidVersion) | \($0.notes)"}
  return renderer.pdfData { pdf in
   for start in stride(from:0,to:max(lines.count,1),by:32) {
    pdf.beginPage()
    let title="Pixistory — Device Collection"
    (title as NSString).draw(at:CGPoint(x:42,y:36),withAttributes:[.font:UIFont.boldSystemFont(ofSize:18)])
    let date=Date().formatted(date:.long,time:.omitted)
    (date as NSString).draw(at:CGPoint(x:42,y:62),withAttributes:[.font:UIFont.systemFont(ofSize:9),.foregroundColor:UIColor.secondaryLabel])
    let end=min(start+32,lines.count)
    let pageLines=lines.isEmpty ? ["No devices in this collection."] : Array(lines[start..<end])
    (pageLines.joined(separator:"\n") as NSString).draw(in:CGRect(x:42,y:94,width:528,height:650),withAttributes:[.font:UIFont.systemFont(ofSize:10),.foregroundColor:UIColor.label])
    ("Page \(start/32+1)" as NSString).draw(at:CGPoint(x:530,y:760),withAttributes:[.font:UIFont.systemFont(ofSize:8),.foregroundColor:UIColor.secondaryLabel])
   }
  }
 }
 private var exportLabels:Data {
  let tagged=devices.filter{!$0.assetTag.isEmpty}
  let page=CGRect(x:0,y:0,width:612,height:792)
  let renderer=UIGraphicsPDFRenderer(bounds:page)
  return renderer.pdfData { pdf in
   for start in stride(from:0,to:max(tagged.count,1),by:10) {
    pdf.beginPage()
    let title="Pixistory — Asset labels"
    (title as NSString).draw(at:CGPoint(x:36,y:28),withAttributes:[.font:UIFont.boldSystemFont(ofSize:17)])
    let end=min(start+10,tagged.count)
    if tagged.isEmpty {("No asset tags have been generated yet." as NSString).draw(at:CGPoint(x:36,y:70),withAttributes:[.font:UIFont.systemFont(ofSize:11)]);continue}
    for index in start..<end {
     let local=index-start,row=local/2,col=local%2
     let rect=CGRect(x:30+CGFloat(col)*276,y:60+CGFloat(row)*140,width:264,height:126)
     UIColor.separator.setStroke();UIBezierPath(roundedRect:rect,cornerRadius:8).stroke()
     let device=tagged[index]
     (device.name as NSString).draw(at:CGPoint(x:rect.minX+12,y:rect.minY+10),withAttributes:[.font:UIFont.boldSystemFont(ofSize:12)])
     ([device.brand,device.model].filter{!$0.isEmpty}.joined(separator:" · ") as NSString).draw(at:CGPoint(x:rect.minX+12,y:rect.minY+28),withAttributes:[.font:UIFont.systemFont(ofSize:9),.foregroundColor:UIColor.secondaryLabel])
     if let image=assetBarcode(device.assetTag){image.draw(in:CGRect(x:rect.minX+12,y:rect.minY+46,width:rect.width-24,height:42))}
     (device.assetTag as NSString).draw(at:CGPoint(x:rect.minX+12,y:rect.maxY-22),withAttributes:[.font:UIFont.monospacedSystemFont(ofSize:10,weight:.medium)])
    }
   }
  }
 }
 private var exportText:String{devices.map{"\($0.name) — \($0.brand) \($0.model) | \($0.deviceType.label) | \($0.deviceStatus.label)"+newline+$0.notes}.joined(separator:newline+newline)}
 private func csvRow(_ d:DeviceRecord)->String {
  var fields:[String]=[]
  fields.append(d.name);fields.append(d.brand);fields.append(d.model);fields.append(d.type);fields.append(d.status)
  fields.append(d.releaseYear.map{String($0)} ?? "")
  fields.append(d.androidVersion)
  fields.append(d.apiLevel.map{String($0)} ?? "")
  fields.append(d.securityPatch)
  fields.append(d.storageGb.map{String($0)} ?? "")
  fields.append(d.ramGb.map{String($0)} ?? "")
  fields.append(d.price.map{String($0)} ?? "")
  fields.append(d.currency);fields.append(d.condition);fields.append(d.assetTag);fields.append(d.notes)
  return fields.map(csv).joined(separator:",")
 }
 private func csv(_ value:String)->String{"\""+value.replacingOccurrences(of:"\"",with:"\"\"")+"\""}
 private func restore(_ data:Data)throws {
  guard let root=try JSONSerialization.jsonObject(with:data) as? [String:Any],root["devices"] != nil else{throw CocoaError(.fileReadCorruptFile)}
  for row in root["devices"] as? [[String:Any]] ?? [] {
   guard let id=row["id"] as? String else{continue}
   let d=devices.first{$0.id==id} ?? DeviceRecord()
   d.id=id;d.name=row["name"] as? String ?? "";d.brand=row["brand"] as? String ?? "";d.model=row["model"] as? String ?? "";d.type=row["type"] as? String ?? "OTHER";d.status=row["status"] as? String ?? "OWNED";d.releaseYear=row["releaseYear"] as? Int;d.apiLevel=row["apiLevel"] as? Int;d.androidVersion=row["androidVersion"] as? String ?? "";d.securityPatch=row["securityPatch"] as? String ?? "";d.buildNumber=row["buildNumber"] as? String ?? "";d.serial=row["serial"] as? String ?? "";d.colorHex=row["colorHex"] as? String ?? "";d.colorName=row["colorName"] as? String ?? "";d.storageGb=row["storageGb"] as? Int;d.ramGb=row["ramGb"] as? Int
   if let t=row["purchaseDate"] as? Double{d.purchaseDate=Date(timeIntervalSince1970:t)}
   d.price=row["price"] as? Double;d.currency=row["currency"] as? String ?? "PKR";d.condition=row["condition"] as? String ?? "GOOD";d.notes=row["notes"] as? String ?? "";d.groupName=row["groupName"] as? String ?? "";d.favorite=row["favorite"] as? Bool ?? false;d.assetTag=row["assetTag"] as? String ?? "";d.customFieldsJSON=row["customFieldsJSON"] as? String ?? "{}";d.upgradesJSON=row["upgradesJSON"] as? String ?? "[]";d.deleted=row["deleted"] as? Bool ?? false
   if let b=row["photoBase64"] as? String{d.photoData=Data(base64Encoded:b)}
   if let t=row["createdAt"] as? Double{d.createdAt=Date(timeIntervalSince1970:t)};if let t=row["updatedAt"] as? Double{d.updatedAt=Date(timeIntervalSince1970:t)}
   if !devices.contains(where:{$0.id==id}){context.insert(d)}
  }
  for row in root["files"] as? [[String:Any]] ?? [] {guard let id=row["id"] as? String,let b=row["dataBase64"] as? String,let bytes=Data(base64Encoded:b) else{continue};let f=files.first{$0.id==id} ?? DeviceFileRecord(deviceId:row["deviceId"] as? String ?? "",displayName:row["displayName"] as? String ?? "Attachment",mime:row["mime"] as? String ?? "application/octet-stream",data:bytes);f.id=id;f.deviceId=row["deviceId"] as? String ?? "";f.displayName=row["displayName"] as? String ?? "Attachment";f.mime=row["mime"] as? String ?? "application/octet-stream";f.data=bytes;if let t=row["addedAt"] as? Double{f.addedAt=Date(timeIntervalSince1970:t)};if !files.contains(where:{$0.id==id}){context.insert(f)}}
  for row in root["drawings"] as? [[String:Any]] ?? [] {guard let id=row["id"] as? String,let b=row["drawingBase64"] as? String,let bytes=Data(base64Encoded:b) else{continue};let d=drawings.first{$0.id==id} ?? SavedDrawing(title:row["title"] as? String ?? "Drawing",drawingData:bytes);d.id=id;d.title=row["title"] as? String ?? "Drawing";d.drawingData=bytes;if let t=row["createdAt"] as? Double{d.createdAt=Date(timeIntervalSince1970:t)};if !drawings.contains(where:{$0.id==id}){context.insert(d)}}
  for row in root["chat"] as? [[String:Any]] ?? [] {guard let id=row["id"] as? String else{continue};let m=messages.first{$0.id==id} ?? ChatMessageRecord(role:row["role"] as? String ?? "assistant",text:row["text"] as? String ?? "");m.id=id;m.role=row["role"] as? String ?? "assistant";m.text=row["text"] as? String ?? "";if let t=row["createdAt"] as? Double{m.createdAt=Date(timeIntervalSince1970:t)};if !messages.contains(where:{$0.id==id}){context.insert(m)}}
  try context.save()
 }
}


struct PixelInsightsView:View {
 let model:PixelModelData
 var body:some View {
  VStack(alignment:.leading,spacing:14) {
   if let generation=PixelKnowledgeStore.data?.generations.first(where:{$0.id==model.gen}) {
    VStack(alignment:.leading,spacing:6){Text(generation.name.display).font(.headline);Text(generation.history.display).font(.body);if !generation.features.isEmpty{Text("Generation highlights").font(.subheadline.weight(.semibold));ForEach(Array(generation.features.enumerated()),id:\.offset){_,feature in Label(feature.display,systemImage:"sparkle").font(.subheadline)}}}
   }
   if let launch=model.launch {
    VStack(alignment:.leading,spacing:5){Text("Launch").font(.headline);LabeledContent("Date",value:launch.date);LabeledContent("Event",value:launch.event.display);LabeledContent("Place",value:launch.place.display);LabeledContent("Presenter",value:launch.presenter.display);if let url=URL(string:"https://www.youtube.com/results?search_query="+(launch.query.addingPercentEncoding(withAllowedCharacters:.urlQueryAllowed) ?? "")){Link("Find launch event",destination:url)}}
   }
   VStack(alignment:.leading,spacing:5){Text("Specifications").font(.headline);ForEach(model.specs.keys.sorted(),id:\.self){key in LabeledContent(key.capitalized,value:model.specs[key] ?? "")};LabeledContent("Released",value:model.released);LabeledContent("Launch Android API",value:String(model.launchApi));LabeledContent("Latest Android API",value:String(model.latestApi ?? 0));LabeledContent("Support ends",value:model.supportEnds)}
   if let score=model.ifixitScore {LabeledContent("iFixit repair score",value:String(format:"%.0f/10",score))}
   if let url=model.officialUrl,let link=URL(string:url){Link("Official product information",destination:link)}
   if let url=model.specsUrl,let link=URL(string:url){Link("Full technical specifications",destination:link)}
   if let url=model.ifixitUrl,let link=URL(string:url){Link("Repair information",destination:link)}
   VStack(alignment:.leading,spacing:6){Text("Known issues").font(.headline);if model.faults.isEmpty{Text("No known issues are listed in the reference data.").foregroundStyle(.secondary)}else{ForEach(Array(model.faults.enumerated()),id:\.offset){_,fault in VStack(alignment:.leading,spacing:3){Text(fault.official == true ? "Officially acknowledged":"Reported issue").font(.caption.weight(.semibold)).foregroundStyle(.secondary);Text(fault.display)}}}}
  }.padding(.vertical,6)
 }
}


struct CollectionShareCard:View {
 let devices:[DeviceRecord]
 private var owned:[DeviceRecord]{devices.filter{$0.deviceStatus == .owned}}
 private var categories:[(String,Int)]{Dictionary(grouping:owned,by:{$0.deviceType.label}).map{($0.key,$0.value.count)}.sorted{$0.1>$1.1}.prefix(5).map{$0}}
 var body:some View {
  VStack(alignment:.leading,spacing:18) {
   Text("MY DEVICE COLLECTION").font(.caption.weight(.bold)).tracking(2).foregroundStyle(.white.opacity(0.7))
   Text("Pixistory").font(.system(size:34,weight:.bold,design:.rounded)).foregroundStyle(.white)
   Text(String(owned.count)).font(.system(size:78,weight:.light,design:.rounded)).foregroundStyle(.white)
   Text("devices owned").font(.title3).foregroundStyle(.white.opacity(0.78))
   HStack(spacing:28){metric(devices.filter{$0.deviceStatus == .wishlist}.count,"Wishlist");metric(devices.filter{$0.deviceStatus == .sold}.count,"Sold");metric(devices.filter{$0.favorite}.count,"Favourites")}
   Divider().overlay(.white.opacity(0.25))
   Text("COLLECTION BREAKDOWN").font(.caption.weight(.bold)).tracking(1.5).foregroundStyle(.white.opacity(0.7))
   ForEach(Array(categories.enumerated()),id:\.offset){_,item in HStack{Text(item.0).foregroundStyle(.white);Spacer();Text(String(item.1)).fontWeight(.semibold).foregroundStyle(.white)}}
   Spacer()
   Text("Created with Pixistory").font(.caption).foregroundStyle(.white.opacity(0.6))
  }.padding(28).frame(width:360,height:450,alignment:.topLeading).background(LinearGradient(colors:[Color(red:0.04,green:0.08,blue:0.16),Color(red:0.10,green:0.20,blue:0.42),Color(red:0.22,green:0.12,blue:0.36)],startPoint:.topLeading,endPoint:.bottomTrailing))
 }
 @ViewBuilder private func metric(_ value:Int,_ label:String)->some View{VStack(alignment:.leading,spacing:3){Text(String(value)).font(.title2.weight(.semibold)).foregroundStyle(.white);Text(label).font(.caption).foregroundStyle(.white.opacity(0.65))}}
}
struct ShareablePNG:Transferable {
 let data:Data
 static var transferRepresentation:some TransferRepresentation {
  DataRepresentation(exportedContentType:.png){item in item.data}
 }
}


private struct PixelNewsFeed:Decodable {let items:[PixelNewsItem]}
private struct PixelNewsItem:Decodable {let id:String;let type:String;let title:String;let body:String;let url:String?}
enum NewsAlerts {
 static var isEnabled:Bool{["notifDrops","notifDevices","notifLeaks","notifKilled","notifAvailability"].contains{UserDefaults.standard.bool(forKey:$0)}}
 static func check() async -> Bool {
  let prefs=UserDefaults.standard
  let enabled=["notifDrops","notifDevices","notifLeaks","notifKilled","notifAvailability"].contains{prefs.bool(forKey:$0)}
  guard enabled else{return true}
  guard let url=URL(string:"https://raw.githubusercontent.com/wrcovid4-max/PixistoryAS/main/feed/news.json"),
        let (data,response)=try? await URLSession.shared.data(from:url),
        !Task.isCancelled,
        (response as? HTTPURLResponse)?.statusCode == 200,
        let feed=try? JSONDecoder().decode(PixelNewsFeed.self,from:data) else{return false}
  let current=Set(feed.items.map{$0.id})
  let seen=Set(prefs.stringArray(forKey:"seenNewsIDs") ?? [])
  if !prefs.bool(forKey:"newsFeedInitialized") {
   prefs.set(Array(current),forKey:"seenNewsIDs");prefs.set(true,forKey:"newsFeedInitialized");return true
  }
  let center=UNUserNotificationCenter.current()
  for item in feed.items where !seen.contains(item.id) {
   let wanted:Bool
   switch item.type {case "drop":wanted=prefs.bool(forKey:"notifDrops");case "device":wanted=prefs.bool(forKey:"notifDevices");case "leak":wanted=prefs.bool(forKey:"notifLeaks");case "killed":wanted=prefs.bool(forKey:"notifKilled");case "availability":wanted=prefs.bool(forKey:"notifAvailability");default:wanted=false}
   if wanted {
    let content=UNMutableNotificationContent();content.title=item.title;content.body=item.body;content.sound = .default
    if let url=item.url,!url.isEmpty{content.userInfo=["url":url]}
    let request=UNNotificationRequest(identifier:"pixistory.news."+item.id,content:content,trigger:nil)
    try? await center.add(request)
   }
  }
  prefs.set(Array(seen.union(current)).sorted(),forKey:"seenNewsIDs")
  return true
 }
}
