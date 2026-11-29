import SwiftUI
import SwiftData
import PencilKit\nimport UIKit
struct ShelfView:View {
 let devices:[DeviceRecord];private let columns=[GridItem(.adaptive(minimum:170),spacing:14)]
 var body:some View{ScrollView{LazyVGrid(columns:columns,spacing:14){ForEach(devices){d in VStack(alignment:.leading,spacing:7){if let data=d.photoData,let image=UIImage(data:data){Image(uiImage:image).resizable().scaledToFill().frame(height:120).clipped()}else{Image(systemName:"iphone.gen3").font(.system(size:44)).frame(maxWidth:.infinity).frame(height:120).background(.quaternary)};Text(d.name).font(.headline);Text(d.brand).font(.caption).foregroundStyle(.secondary);Text(d.deviceStatus.label).font(.caption2).padding(6).background(.thinMaterial,in:Capsule())}.padding(10).background(.background,in:RoundedRectangle(cornerRadius:16)).overlay(RoundedRectangle(cornerRadius:16).stroke(.quaternary))}}.padding()}.navigationTitle("Shelf")}
}
struct AnalysisView:View {
 let devices:[DeviceRecord]
 var body:some View{List{Section("Collection overview"){LabeledContent("Total devices",value:"\(devices.count)");LabeledContent("Owned",value:"\(devices.filter{$0.deviceStatus == .owned}.count)");LabeledContent("Wishlist",value:"\(devices.filter{$0.deviceStatus == .wishlist}.count)");LabeledContent("Sold / gone",value:"\(devices.filter{$0.deviceStatus == .sold}.count)");LabeledContent("Favourites",value:"\(devices.filter{$0.favorite}.count)")}
 Section("By category"){ForEach(DeviceType.allCases){type in let n=devices.filter{$0.deviceType == type}.count;if n>0{HStack{Text(type.label);Spacer();Text("\(n)").foregroundStyle(.secondary)}}}}\n Section("Collection insights"){LabeledContent("Total storage",value:"\(devices.compactMap{$0.storageGb}.reduce(0,+)) GB");LabeledContent("Total RAM",value:"\(devices.compactMap{$0.ramGb}.reduce(0,+)) GB");LabeledContent("Recorded upgrades",value:"\(devices.reduce(0){$0+$1.upgradeEntries.count})");if let oldest=devices.filter({$0.releaseYear != nil}).min(by:{$0.releaseYear! < $1.releaseYear!}){LabeledContent("Oldest device",value:"\(oldest.name) (\(oldest.releaseYear!))")};if let newest=devices.filter({$0.releaseYear != nil}).max(by:{$0.releaseYear! < $1.releaseYear!}){LabeledContent("Newest release",value:"\(newest.name) (\(newest.releaseYear!))")}}}.navigationTitle("Analysis")}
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
 @Environment(\.modelContext) private var context;@Query private var devices:[DeviceRecord]
 var body:some View{Form{Section("Pixistory"){LabeledContent("Platform",value:"iOS and iPadOS");LabeledContent("Storage",value:"SwiftData");LabeledContent("Apple Pencil",value:"PencilKit")};Section("Data"){ShareLink(item:exportData){Label("Export collection JSON",systemImage:"square.and.arrow.up")};Button("Delete all devices",role:.destructive){devices.forEach{$0.deleted=true};try? context.save()}}}.navigationTitle("Settings")}
 private var exportData:Data{let rows=devices.map{["id":$0.id,"name":$0.name,"brand":$0.brand,"model":$0.model,"type":$0.type,"status":$0.status,"notes":$0.notes]};return (try? JSONSerialization.data(withJSONObject:rows,options:[.prettyPrinted,.sortedKeys])) ?? Data()}
}
