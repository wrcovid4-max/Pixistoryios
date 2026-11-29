import SwiftUI
import SwiftData
enum AppSection:String,CaseIterable,Identifiable {case devices="Devices",shelf="Shelf",drops="Pixel Drops",catalog="Discover",features="Features",askPixi="Ask Pixi",analysis="Analysis",drawings="Drawings",settings="Settings";var id:String{rawValue};var symbol:String{switch self{case .devices:"iphone.gen3";case .shelf:"square.grid.2x2";case .drops:"sparkles";case .catalog:"magnifyingglass";case .features:"globe";case .askPixi:"sparkles";case .analysis:"chart.bar.xaxis";case .drawings:"pencil.tip.crop.circle";case .settings:"gearshape"}}}
struct ContentView:View {
 @Environment(\.modelContext) private var context
 @Query(filter:#Predicate<DeviceRecord>{!$0.deleted},sort:\DeviceRecord.name) private var devices:[DeviceRecord]
 @State private var section:AppSection? = .devices;@State private var selection:String?;@State private var search="";@State private var showNew=false;@State private var editing:DeviceRecord?
 private var filtered:[DeviceRecord]{devices.filter{search.isEmpty || [$0.name,$0.brand,$0.model,$0.assetTag].contains{$0.localizedCaseInsensitiveContains(search)}}}
 private var selected:DeviceRecord?{devices.first{$0.id==selection}}
 var body:some View {
  NavigationSplitView {
   List(selection:$section){Section("Collection"){ForEach([AppSection.devices,.shelf,.analysis]){Label($0.rawValue,systemImage:$0.symbol).tag($0)}};Section("Explore"){ForEach([AppSection.drops,.catalog,.features]){Label($0.rawValue,systemImage:$0.symbol).tag($0)}};Section("Personal"){ForEach([AppSection.askPixi,.drawings,.settings]){Label($0.rawValue,systemImage:$0.symbol).tag($0)}}}.navigationTitle("Pixistory").listStyle(.sidebar)
  } content:{contentColumn} detail:{
   if let selected{DeviceDetailView(device:selected,onEdit:{editing=selected},onDelete:{selected.deleted=true;selected.updatedAt = .now;selection=nil;try? context.save()})}
   else{ContentUnavailableView("Select a device",systemImage:"iphone",description:Text("Choose an item or add a device."))}
  }
  .sheet(isPresented:$showNew){DeviceEditorView(device:DeviceRecord(),isNew:true)}
  .sheet(item:$editing){DeviceEditorView(device:$0,isNew:false)}
  .onChange(of:section){_,s in if s != .devices{selection=nil}}
 }
 @ViewBuilder private var contentColumn:some View {
  switch section ?? .devices {
  case .devices:
   List(selection:$selection){ForEach(filtered){d in NavigationLink(value:d.id){HStack(spacing:12){Image(systemName:d.deviceType == .phone ? "iphone":"shippingbox").font(.title2).frame(width:40,height:44).background(.quaternary,in:RoundedRectangle(cornerRadius:10));VStack(alignment:.leading){Text(d.name.isEmpty ? "Unnamed device":d.name).font(.headline);Text([d.brand,d.model].filter{!$0.isEmpty}.joined(separator:" · ")).font(.subheadline).foregroundStyle(.secondary)};Spacer();if d.favorite{Image(systemName:"star.fill").foregroundStyle(.yellow)}}.padding(.vertical,3)}.tag(d.id)}}
   .searchable(text:$search,prompt:"Search your devices").navigationTitle("Devices").toolbar{ToolbarItem(placement:.primaryAction){Button{showNew=true}{Label("Add device",systemImage:"plus")}}}
  case .shelf:ShelfView(devices:devices)
  case .drops:PixelDropsView()
  case .catalog:CatalogView{item in let d=DeviceRecord(name:item.name,brand:item.brand,type:DeviceType(rawValue:item.type) ?? .phone);context.insert(d);selection=d.id;section = .devices}
  case .features:FeaturesView()
  case .askPixi:AskPixiView()
  case .analysis:AnalysisView(devices:devices)
  case .drawings:DrawingLibraryView()
  case .settings:SettingsView()
  }
 }
}
struct DeviceDetailView:View {
 @Bindable var device:DeviceRecord;var onEdit:()->Void;var onDelete:()->Void
 var body:some View{Form{Section{HStack{Spacer();Image(systemName:"iphone.gen3").font(.system(size:72)).foregroundStyle(.secondary);Spacer()}.padding()}
 Section("Device"){LabeledContent("Name",value:device.name);LabeledContent("Brand",value:device.brand);LabeledContent("Model",value:device.model);LabeledContent("Type",value:device.deviceType.label);LabeledContent("Status",value:device.deviceStatus.label);LabeledContent("Condition",value:device.deviceCondition.label);if !device.assetTag.isEmpty{LabeledContent("Asset tag",value:device.assetTag)}}
 Section("Specifications"){if let y=device.releaseYear{LabeledContent("Release year",value:String(y))};if !device.androidVersion.isEmpty{LabeledContent("Android version",value:device.androidVersion)};if let a=device.apiLevel{LabeledContent("API level",value:String(a))};if !device.securityPatch.isEmpty{LabeledContent("Security patch",value:device.securityPatch)};if let s=device.storageGb{LabeledContent("Storage",value:"\(s) GB")};if let r=device.ramGb{LabeledContent("RAM",value:"\(r) GB")};if !device.colorName.isEmpty{LabeledContent("Colour",value:device.colorName)};if !device.buildNumber.isEmpty{LabeledContent("Build",value:device.buildNumber)};if !device.serial.isEmpty{LabeledContent("Serial",value:device.serial)}}
 if !device.notes.isEmpty{Section("Notes"){Text(device.notes)}}
 Section{Button("Edit device",systemImage:"pencil",action:onEdit);Button("Move to deleted",systemImage:"trash",role:.destructive,action:onDelete)}
 }.navigationTitle(device.name.isEmpty ? "Device":device.name).navigationBarTitleDisplayMode(.inline)}
}
