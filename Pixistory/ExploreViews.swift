import SwiftUI
import SwiftData
import PencilKit
import UIKit
struct ShelfView:View {
 let devices:[DeviceRecord];private let columns=[GridItem(.adaptive(minimum:170),spacing:14)]
 var body:some View{ScrollView{LazyVGrid(columns:columns,spacing:14){ForEach(devices){d in VStack(alignment:.leading,spacing:7){if let data=d.photoData,let image=UIImage(data:data){Image(uiImage:image).resizable().scaledToFill().frame(height:120).clipped()}else{Image(systemName:"iphone.gen3").font(.system(size:44)).frame(maxWidth:.infinity).frame(height:120).background(.quaternary)};Text(d.name).font(.headline);Text(d.brand).font(.caption).foregroundStyle(.secondary);Text(d.deviceStatus.label).font(.caption2).padding(6).background(.thinMaterial,in:Capsule())}.padding(10).background(.background,in:RoundedRectangle(cornerRadius:16)).overlay(RoundedRectangle(cornerRadius:16).stroke(.quaternary))}}.padding()}.navigationTitle("Shelf")}
}
struct AnalysisView:View {
 let devices:[DeviceRecord]
 var body:some View{List{Section("Collection overview"){LabeledContent("Total devices",value:"\(devices.count)");LabeledContent("Owned",value:"\(devices.filter{$0.deviceStatus == .owned}.count)");LabeledContent("Wishlist",value:"\(devices.filter{$0.deviceStatus == .wishlist}.count)");LabeledContent("Sold / gone",value:"\(devices.filter{$0.deviceStatus == .sold}.count)");LabeledContent("Favourites",value:"\(devices.filter{$0.favorite}.count)")}
 Section("By category"){ForEach(DeviceType.allCases){type in let n=devices.filter{$0.deviceType == type}.count;if n>0{HStack{Text(type.label);Spacer();Text("\(n)").foregroundStyle(.secondary)}}}}
 Section("Collection insights"){LabeledContent("Total storage",value:"\(devices.compactMap{$0.storageGb}.reduce(0,+)) GB");LabeledContent("Total RAM",value:"\(devices.compactMap{$0.ramGb}.reduce(0,+)) GB");LabeledContent("Recorded upgrades",value:"\(devices.reduce(0){$0+$1.upgradeEntries.count})");if let oldest=devices.filter({$0.releaseYear != nil}).min(by:{$0.releaseYear! < $1.releaseYear!}){LabeledContent("Oldest device",value:"\(oldest.name) (\(oldest.releaseYear!))")};if let newest=devices.filter({$0.releaseYear != nil}).max(by:{$0.releaseYear! < $1.releaseYear!}){LabeledContent("Newest release",value:"\(newest.name) (\(newest.releaseYear!))")}}}.navigationTitle("Analysis")}
}
struct PixelDropsView:View {
 @State private var drops:[PixelDrop]=[];@State private var failed=false
 var body:some View{List(drops.sorted{$0.date>$1.date}){drop in NavigationLink{List{Section{Text(drop.summary.display)};if let tie=drop.tie{Section("Android release"){Text(tie.display)}};Section("What's included"){ForEach(Array(drop.features.enumerated()),id:\.offset){_,f in Label(f.display,systemImage:"sparkle")}};if let ds=drop.devices,!ds.isEmpty{Section("Devices"){Text(ds.joined(separator:", "))}};if let note=drop.note{Section("Note"){Text(note.display)}}}.navigationTitle(drop.title.display)}label:{VStack(alignment:.leading,spacing:5){Text(drop.title.display).font(.headline);Text(drop.date).font(.caption).foregroundStyle(.secondary);Text(drop.summary.display).font(.subheadline).lineLimit(3)}}}.navigationTitle("Pixel Drops").overlay{if drops.isEmpty{ContentUnavailableView(failed ? "Could not load Pixel Drops":"Loading Pixel Drops",systemImage:"sparkles")}}.task{guard let u=Bundle.main.url(forResource:"pixel_drops",withExtension:"json"),let data=try? Data(contentsOf:u),let file=try? JSONDecoder().decode(PixelDropsFile.self,from:data)else{failed=true;return};drops=file.drops}}
}
struct CatalogView:View {
 var onAdd:(CatalogDevice)->Void;@State private var items:[CatalogDevice]=[];@State private var query=""
 var body:some View{List(items.filter{$0.name.localizedCaseInsensitiveContains(query)}){item in HStack{VStack(alignment:.leading){Text(item.name).font(.headline);Text("\(item.brand) · \(item.year.map(String.init) ?? "—")").font(.caption).foregroundStyle(.secondary)};Spacer();Button("Add"){onAdd(item)}.buttonStyle(.bordered)}}.searchable(text:$query,prompt:"Find a device").navigationTitle("Discover").task{guard let u=Bundle.main.url(forResource:"catalog",withExtension:"json"),let d=try? Data(contentsOf:u),let list=try? JSONDecoder().decode([CatalogDevice].self,from:d)else{return};items=list}}
}
struct DrawingLibraryView:View {
 @Environment(\.modelContext) private var context;@Query(sort:\SavedDrawing.createdAt,order:.reverse) private var drawings:[SavedDrawing];@State private var showCanvas=false
 var body:some View{List{ForEach(drawings){d in NavigationLink(d.title){SavedDrawingView(drawing:d)}}.onDelete{offsets in offsets.map{drawings[$0]}.forEach(context.delete)}}.navigationTitle("Drawings").toolbar{Button{showCanvas=true}{Label("New drawing",systemImage:"plus")}}.sheet(isPresented:$showCanvas){PhoneSketchView()}}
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
 private var newline:String {String(UnicodeScalar(10)!)}
 var body:some View {
  Form {
   Section("Pixistory"){LabeledContent("Platform",value:"iOS and iPadOS");LabeledContent("Storage",value:"SwiftData");LabeledContent("Apple Pencil",value:"PencilKit");LabeledContent("Devices",value:"\(devices.filter{!$0.deleted}.count)")}
   Section("Export collection"){ShareLink(item:exportJSON,preview:SharePreview("Pixistory collection.json")){Label("Export JSON",systemImage:"curlybraces")};ShareLink(item:exportCSV,preview:SharePreview("Pixistory collection.csv")){Label("Export CSV",systemImage:"tablecells")};ShareLink(item:exportText,preview:SharePreview("Pixistory collection.txt")){Label("Export text",systemImage:"doc.text")}}
   Section("Data management"){LabeledContent("Saved drawings",value:"\(drawings.count)");LabeledContent("Attachments",value:"\(files.count)");LabeledContent("Ask Pixi messages",value:"\(messages.count)");Button("Delete all devices",role:.destructive){devices.forEach{$0.deleted=true};try? context.save()}}
  }.navigationTitle("Settings")
 }
 private var exportJSON:Data {
  let rows=devices.map{d -> [String:Any] in
   ["id":d.id,"name":d.name,"brand":d.brand,"model":d.model,"type":d.type,"status":d.status,"releaseYear":d.releaseYear as Any? ?? NSNull(),"apiLevel":d.apiLevel as Any? ?? NSNull(),"androidVersion":d.androidVersion,"securityPatch":d.securityPatch,"buildNumber":d.buildNumber,"serial":d.serial,"colorHex":d.colorHex,"colorName":d.colorName,"storageGb":d.storageGb as Any? ?? NSNull(),"ramGb":d.ramGb as Any? ?? NSNull(),"price":d.price as Any? ?? NSNull(),"currency":d.currency,"condition":d.condition,"notes":d.notes,"groupName":d.groupName,"favorite":d.favorite,"assetTag":d.assetTag,"customFieldsJSON":d.customFieldsJSON,"upgradesJSON":d.upgradesJSON,"deleted":d.deleted,"photoBase64":d.photoData?.base64EncodedString() ?? ""]
  }
  return (try? JSONSerialization.data(withJSONObject:["format":"Pixistory backup","version":1,"exportedAt":ISO8601DateFormatter().string(from:Date()),"devices":rows],options:[.prettyPrinted,.sortedKeys])) ?? Data()
 }
 private var exportCSV:String {
  let header="Name,Brand,Model,Type,Status,Release year,Android version,API level,Security patch,Storage GB,RAM GB,Price,Currency,Condition,Asset tag,Notes"
  let rows=devices.map{d in [d.name,d.brand,d.model,d.type,d.status,d.releaseYear.map(String.init) ?? "",d.androidVersion,d.apiLevel.map(String.init) ?? "",d.securityPatch,d.storageGb.map(String.init) ?? "",d.ramGb.map(String.init) ?? "",d.price.map(String.init) ?? "",d.currency,d.condition,d.assetTag,d.notes].map(csv).joined(separator:",")}
  return ([header]+rows).joined(separator:newline)
 }
 private var exportText:String {
  devices.map{"\($0.name) — \($0.brand) \($0.model) | \($0.deviceType.label) | \($0.deviceStatus.label)"+newline+$0.notes}.joined(separator:newline+newline)
 }
 private func csv(_ value:String)->String{"\""+value.replacingOccurrences(of:"\"",with:"\"\"")+"\""}
}
