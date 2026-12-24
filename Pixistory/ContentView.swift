import SwiftUI
import UIKit
import SwiftData
import CoreSpotlight
import UniformTypeIdentifiers
import CoreImage.CIFilterBuiltins
enum AppSection:String,CaseIterable,Identifiable {case devices="Devices",shelf="Shelf",drops="Pixel Drops",catalog="Discover",features="Features",askPixi="Ask Pixi",analysis="Analysis",drawings="Drawings",settings="Settings";var id:String{rawValue};var symbol:String{switch self{case .devices:"iphone.gen3";case .shelf:"square.grid.2x2";case .drops:"sparkles";case .catalog:"magnifyingglass";case .features:"globe";case .askPixi:"sparkles";case .analysis:"chart.bar.xaxis";case .drawings:"pencil.tip.crop.circle";case .settings:"gearshape"}}}
struct ContentView:View {
 @Environment(\.modelContext) private var context
 @AppStorage("defaultCurrency") private var defaultCurrency="PKR"
 @AppStorage("appLanguage") private var appLanguage="en"
 @Query(filter:#Predicate<DeviceRecord>{!$0.deleted},sort:\DeviceRecord.name) private var devices:[DeviceRecord]
 @State private var section:AppSection? = .devices;@State private var splitVisibility:NavigationSplitViewVisibility = .all;@State private var selection:String?;@State private var search="";@State private var showNew=false;@State private var editing:DeviceRecord?;@State private var statusFilter="All";@State private var typeFilter="All";@State private var sortOrder="Name"
 private var filtered:[DeviceRecord] {
  let matching=devices.filter{d in
   let statusOK:Bool
   switch statusFilter {case "Owned":statusOK=d.deviceStatus == .owned;case "Wishlist":statusOK=d.deviceStatus == .wishlist;case "Sold":statusOK=d.deviceStatus == .sold;case "Favourites":statusOK=d.favorite;default:statusOK=true}
   let typeOK=typeFilter == "All" || d.type == typeFilter
   let queryOK=search.isEmpty || [d.name,d.brand,d.model,d.assetTag,d.serial,d.groupName,d.notes,d.androidVersion].contains{$0.localizedCaseInsensitiveContains(search)}
   return statusOK && typeOK && queryOK
  }
  switch sortOrder {case "Newest":return matching.sorted{($0.releaseYear ?? 0)>($1.releaseYear ?? 0)};case "Oldest":return matching.sorted{($0.releaseYear ?? Int.max)<($1.releaseYear ?? Int.max)};case "Recently added":return matching.sorted{$0.createdAt>$1.createdAt};default:return matching.sorted{$0.name.localizedStandardCompare($1.name) == .orderedAscending}}
 }
 private var selected:DeviceRecord?{devices.first{$0.id==selection}}
 var body:some View {
  NavigationSplitView(columnVisibility:$splitVisibility) {
   List(selection:$section){Section("Collection"){ForEach([AppSection.devices,.shelf,.analysis]){Label(LocalizedStringKey($0.rawValue),systemImage:$0.symbol).tag($0)}};Section("Explore"){ForEach([AppSection.drops,.catalog,.features]){Label($0.rawValue,systemImage:$0.symbol).tag($0)}};Section("Personal"){ForEach([AppSection.askPixi,.drawings,.settings]){Label($0.rawValue,systemImage:$0.symbol).tag($0)}}}.navigationTitle("Pixistory").listStyle(.sidebar)
  } content:{contentColumn} detail:{
   if section == .shelf { ShelfView(devices:devices,onExit:{section = .devices;selection=nil;splitVisibility = .all},onOpenDevice:{device in selection=device.id;section = .devices;splitVisibility = .all}) }
   else if let selected{DeviceDetailView(device:selected,onEdit:{editing=selected},onDelete:{selected.deleted=true;selected.updatedAt = .now;selection=nil;try? context.save()}).modifier(DeviceExtras(device:selected))}
   else{ContentUnavailableView("Select a device",systemImage:"iphone",description:Text("Choose an item or add a device."))}
  }
  .sheet(isPresented:$showNew){DeviceEditorView(device:DeviceRecord(currency:defaultCurrency),isNew:true)}
  .sheet(item:$editing){DeviceEditorView(device:$0,isNew:false)}
  .onChange(of:section){_,s in
   if s != .devices{selection=nil}
   if UIDevice.current.userInterfaceIdiom == .pad { splitVisibility = s == .shelf ? .detailOnly : .all }
  }
  .task{_ = await NewsAlerts.check();await PatchReminder.check(devices)}
  .modifier(SiriOpen(section:$section,selection:$selection))
  .modifier(SiriSearch(search:$search,section:$section))
  .task(id:devices.map(\.updatedAt)){Spotlight.index(devices)}
  .onContinueUserActivity(CSSearchableItemActionType){if let id=$0.userInfo?[CSSearchableItemActivityIdentifier] as? String{section = .devices;selection=id}}
  .environment(\.locale,Locale(identifier:appLanguage == "ur" ? "ur" : "en"))
  .environment(\.layoutDirection,appLanguage == "ur" ? .rightToLeft : .leftToRight)
 }
 @ViewBuilder private var contentColumn:some View {
  switch section ?? .devices {
  case .devices:
   VStack(spacing:0) {
    Picker("Status",selection:$statusFilter){ForEach(["All","Owned","Wishlist","Sold","Favourites"],id:\.self){Text($0).tag($0)}}.pickerStyle(.segmented).padding(.horizontal).padding(.top,8)
    HStack {
     Menu("Type: \(typeFilter == "All" ? "All" : (DeviceType(rawValue:typeFilter)?.label ?? typeFilter))") {Button("All types"){typeFilter="All"};ForEach(DeviceType.allCases){type in Button(type.label){typeFilter=type.rawValue}}}
     Spacer()
     Menu("Sort: \(sortOrder)") {ForEach(["Name","Newest","Oldest","Recently added"],id:\.self){option in Button(option){sortOrder=option}}}
    }.font(.subheadline).padding(.horizontal,16).padding(.vertical,6)
    List(selection:$selection){ForEach(filtered){d in NavigationLink(value:d.id){HStack(spacing:12){Image(systemName:d.deviceType == .phone ? "iphone":"shippingbox").font(.title2).frame(width:40,height:44).background(.quaternary,in:RoundedRectangle(cornerRadius:10));VStack(alignment:.leading){Text(d.name.isEmpty ? "Unnamed device":d.name).font(.headline);Text([d.brand,d.model].filter{!$0.isEmpty}.joined(separator:" · ")).font(.subheadline).foregroundStyle(.secondary)};Spacer();if d.favorite{Image(systemName:"star.fill").foregroundStyle(.yellow)}}.padding(.vertical,3)}.modifier(DeviceRowExtras(device:d)).tag(d.id)}}
    .searchable(text:$search,prompt:"Search your devices")
   }
   .navigationTitle("Devices").toolbar{ToolbarItem(placement:.primaryAction){Button(action:{showNew=true}){Label("Add device",systemImage:"plus")}.keyboardShortcut("n")
  AddThisDevice()}}
  case .shelf:ContentUnavailableView("Shelf",systemImage:"square.grid.2x2")
  case .drops:PixelDropsView()
  case .catalog:CatalogView{item in let d=DeviceRecord(name:item.name,brand:item.brand,type:DeviceType(rawValue:item.type) ?? .phone,currency:defaultCurrency);context.insert(d);selection=d.id;section = .devices}
  case .features:FeaturesView()
  case .askPixi:AskPixiView()
  case .analysis:AnalysisView(devices:devices)
  case .drawings:DrawingLibraryView()
  case .settings:SettingsView()
  }
 }
}
struct DeviceDetailView:View {
 @Environment(\.modelContext) private var context
 @Bindable var device:DeviceRecord
 var onEdit:()->Void
 var onDelete:()->Void
 @Query private var allFiles:[DeviceFileRecord]
 @State private var importing=false
 @State private var showUpgrade=false
 private var files:[DeviceFileRecord]{allFiles.filter{$0.deviceId==device.id}.sorted{$0.addedAt>$1.addedAt}}
 private var customFields:[(String,String)] {
  guard let data=device.customFieldsJSON.data(using:.utf8),let values=try? JSONSerialization.jsonObject(with:data) as? [String:String] else{return []}
  return values.sorted{$0.key.localizedStandardCompare($1.key) == .orderedAscending}.map{($0.key,$0.value)}
 }
 private var shareSummary:String {
  var lines=[device.name, [device.brand,device.model].filter{!$0.isEmpty}.joined(separator:" "),device.deviceType.label,device.deviceStatus.label]
  if !device.androidVersion.isEmpty{lines.append("Android "+device.androidVersion)}
  if let api=device.apiLevel{lines.append("API level "+String(api))}
  if !device.securityPatch.isEmpty{lines.append("Security patch "+device.securityPatch)}
  if let year=device.releaseYear{lines.append("Release year "+String(year))}
  if !device.assetTag.isEmpty{lines.append("Asset tag "+device.assetTag)}
  if !device.notes.isEmpty{lines.append(device.notes)}
  return lines.filter{!$0.isEmpty}.joined(separator:"\n")
 }
 var body:some View {
  Form {
   Section{HStack{Spacer();Image(systemName:"iphone.gen3").font(.system(size:72)).foregroundStyle(.secondary);Spacer()}.padding()}
   Section("Device"){LabeledContent("Name",value:device.name);LabeledContent("Brand",value:device.brand);LabeledContent("Model",value:device.model);LabeledContent("Type",value:device.deviceType.label);LabeledContent("Status",value:device.deviceStatus.label);LabeledContent("Condition",value:device.deviceCondition.label);if !device.assetTag.isEmpty{LabeledContent("Asset tag",value:device.assetTag)}}
   if !device.assetTag.isEmpty { Section("Asset tag") { Text(device.assetTag).font(.headline).textSelection(.enabled); if let image=assetBarcode(device.assetTag){Image(uiImage:image).resizable().interpolation(.none).scaledToFit().frame(height:72).frame(maxWidth:.infinity)} } }
   Section("Specifications"){if let y=device.releaseYear{LabeledContent("Release year",value:String(y))};if !device.androidVersion.isEmpty{LabeledContent("Android version",value:device.androidVersion)};if let a=device.apiLevel{LabeledContent("API level",value:String(a))};if !device.securityPatch.isEmpty{LabeledContent("Security patch",value:device.securityPatch)};if let s=device.storageGb{LabeledContent("Storage",value:"\(s) GB")};if let r=device.ramGb{LabeledContent("RAM",value:"\(r) GB")};if !device.colorName.isEmpty{LabeledContent("Colour",value:device.colorName)};if !device.buildNumber.isEmpty{LabeledContent("Build",value:device.buildNumber)};if !device.serial.isEmpty{LabeledContent("Serial",value:device.serial)};if !device.groupName.isEmpty{LabeledContent("Group",value:device.groupName)}}
   if let purchase=device.purchaseDate {Section("Purchase"){LabeledContent("Purchase date",value:purchase.formatted(date:.abbreviated,time:.omitted));if let price=device.price{LabeledContent("Price",value:"\(price.formatted(.number.precision(.fractionLength(2)))) \(device.currency)")}}}
   if !customFields.isEmpty {Section("Custom fields"){ForEach(Array(customFields.enumerated()),id:\.offset){_,field in LabeledContent(field.0,value:field.1)}}}
   if let pixel=PixelKnowledgeStore.match(name:device.name,model:device.model){Section("Google device history"){PixelInsightsView(model:pixel)};if let latest=pixel.latestApi,latest > (device.apiLevel ?? 0),let version=AndroidVersionCatalog.version(for:latest){Section("Latest supported Android"){LabeledContent("Latest version",value:"Android \(version)");Button("Mark device as updated",systemImage:"checkmark.circle"){var entries=device.upgradeEntries;entries.append(DeviceUpgrade(from:device.androidVersion,to:version,note:"Marked as latest supported release"));if let data=try? JSONEncoder().encode(entries),let json=String(data:data,encoding:.utf8){device.upgradesJSON=json};device.androidVersion=version;device.apiLevel=latest;device.updatedAt = .now;try? context.save()}}}}
   Section("Upgrade history") {
    if device.upgradeEntries.isEmpty{Text("No upgrades recorded").foregroundStyle(.secondary)}
    ForEach(device.upgradeEntries){u in VStack(alignment:.leading,spacing:4){Text("\(u.from) → \(u.to)").font(.headline);Text(u.date.formatted(date:.abbreviated,time:.omitted)).font(.caption).foregroundStyle(.secondary);if !u.note.isEmpty{Text(u.note).font(.subheadline)}}}
    Button("Log an upgrade",systemImage:"arrow.up.circle"){showUpgrade=true}
   }
   Section("Attachments") {
    if files.isEmpty{Text("No attached files").foregroundStyle(.secondary)}
    ForEach(files){file in HStack{Image(systemName:"doc");VStack(alignment:.leading){Text(file.displayName).lineLimit(1);Text(file.addedAt.formatted(date:.abbreviated,time:.shortened)).font(.caption).foregroundStyle(.secondary)};Spacer();ShareLink(item:file.data,preview:SharePreview(file.displayName)){Image(systemName:"square.and.arrow.up")}}}
    .onDelete{offsets in offsets.map{files[$0]}.forEach(context.delete);try? context.save()}
    Button("Attach files",systemImage:"paperclip"){importing=true}
   }
   if !device.notes.isEmpty{Section("Notes"){Text(device.notes)}}
   Section{ShareLink(item:shareSummary){Label("Share device",systemImage:"square.and.arrow.up")};Button("Edit device",systemImage:"pencil",action:onEdit);Button("Move to deleted",systemImage:"trash",role:.destructive,action:onDelete)}
  }
  .navigationTitle(device.name.isEmpty ? "Device":device.name)
  .navigationBarTitleDisplayMode(.inline)
  .fileImporter(isPresented:$importing,allowedContentTypes:[.item],allowsMultipleSelection:true){result in
   guard case .success(let urls)=result else{return}
   for url in urls {
    let access=url.startAccessingSecurityScopedResource()
    defer{if access{url.stopAccessingSecurityScopedResource()}}
    if let data=try? Data(contentsOf:url){context.insert(DeviceFileRecord(deviceId:device.id,displayName:url.lastPathComponent,mime:"application/octet-stream",data:data))}
   }
   try? context.save()
  }
  .sheet(isPresented:$showUpgrade){UpgradeEntryEditor(currentVersion:device.androidVersion){entry in
   var entries=device.upgradeEntries;entries.append(entry)
   if let data=try? JSONEncoder().encode(entries),let json=String(data:data,encoding:.utf8){device.upgradesJSON=json;device.androidVersion=entry.to;device.updatedAt = .now;try? context.save()}
  }}
 }
}
private struct UpgradeEntryEditor:View {
 @Environment(\.dismiss) private var dismiss
 @State private var date=Date()
 @State private var from:String
 @State private var to=""
 @State private var note=""
 let onSave:(DeviceUpgrade)->Void
 init(currentVersion:String,onSave:@escaping(DeviceUpgrade)->Void){_from=State(initialValue:currentVersion);self.onSave=onSave}
 var body:some View {
  NavigationStack{Form{TextField("From version",text:$from);TextField("To version",text:$to);DatePicker("Date",selection:$date,displayedComponents:.date);TextField("Notes",text:$note,axis:.vertical).lineLimit(2...5)}
   .navigationTitle("Log upgrade")
   .toolbar{ToolbarItem(placement:.cancellationAction){Button("Cancel"){dismiss()}};ToolbarItem(placement:.confirmationAction){Button("Save"){onSave(DeviceUpgrade(date:date,from:from,to:to,note:note));dismiss()}.disabled(to.trimmingCharacters(in:.whitespaces).isEmpty)}}
  }
 }
}

/// Barcodes are cached so scrolling does not redraw them.
let barcodeCache=NSCache<NSString,UIImage>()
func assetBarcode(_ value:String)->UIImage? {
 if let hit=barcodeCache.object(forKey:value as NSString) { return hit }
 guard let image=makeBarcode(value) else { return nil }
 barcodeCache.setObject(image,forKey:value as NSString)
 return image
}
func makeBarcode(_ value:String)->UIImage? {
 let filter=CIFilter.code128BarcodeGenerator()
 filter.message=Data(value.utf8)
 filter.quietSpace=10
 guard let output=filter.outputImage?.transformed(by:CGAffineTransform(scaleX:3,y:3)) else{return nil}
 let context=CIContext()
 guard let cg=context.createCGImage(output,from:output.extent) else{return nil}
 return UIImage(cgImage:cg)
}
