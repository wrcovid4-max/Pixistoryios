import SwiftUI
import AVFoundation
import UniformTypeIdentifiers
import Charts
import SwiftData
import PencilKit
import UIKit
import UniformTypeIdentifiers
import UserNotifications
import BackgroundTasks
struct ShelfView:View {
 let devices:[DeviceRecord]
 var onExit:()->Void = {}
 var onOpenDevice:(DeviceRecord)->Void = {_ in}
 @AppStorage("animatedShelfMatchColor") private var matchColor=(UserDefaults.standard.object(forKey:"shelfMatchColor") as? Bool) ?? true
 @AppStorage("animatedShelfBackground") private var background="midnight"
 @AppStorage("animatedShelfBackgroundPath") private var backgroundPath=""
 @AppStorage("animatedShelfMusicPath") private var musicPath=""
 @AppStorage("animatedShelfFont") private var fontName="rounded"
 @AppStorage("animatedShelfFontSize") private var fontSize=30.0
 @AppStorage("animatedShelfFontColor") private var fontColor="#FFFFFF"
 @AppStorage("animatedShelfVisibleIDs") private var visibleIDs="*"
 @AppStorage("animatedShelfCycleSeconds") private var cycleSeconds=8.0
 @AppStorage("animatedShelfAutoMyShelf") private var autoMyShelf=true
 @AppStorage("animatedShelfMyShelfSeconds") private var myShelfSeconds=5.0
 @State private var currentIndex=0
 @State private var autoAdvance=true
 @State private var showingMyShelf=false
 @State private var showingSettings=false
 @StateObject private var audio=ShelfAudioController()
 private var owned:[DeviceRecord]{devices.filter{$0.deviceStatus == .owned}}
 private var visible:[DeviceRecord]{if visibleIDs == "*" { return owned }; let allowed=Set(visibleIDs.split(separator:",").map(String.init)); return owned.filter{allowed.contains($0.id)}}
 private var foreground:Color{Color(hex:fontColor)}
 private var design:Font.Design{switch fontName{case "serif":.serif;case "monospaced":.monospaced;case "rounded":.rounded;default:.default}}
 private var backgroundColor:Color{switch background{case "ocean":Color(red:0.02,green:0.28,blue:0.48);case "forest":Color(red:0.06,green:0.28,blue:0.18);case "sunset":Color(red:0.48,green:0.16,blue:0.08);case "plain":Color(white:0.13);default:Color(red:0.025,green:0.04,blue:0.09)}}
 var body:some View {
  GeometryReader{geometry in
   ZStack {
    shelfBackdrop(background,backgroundPath,fallback:backgroundColor)
    if showingMyShelf {
     MyShelfView(devices:devices,onBack:{showingMyShelf=false},onOpenDevice:onOpenDevice)
    } else {
     VStack(spacing:geometry.size.width > 700 ? 28 : 18) {
      HStack(spacing:16) {
       Button(action:onExit){Image(systemName:"chevron.left").font(.system(size:geometry.size.width > 700 ? 25 : 18,weight:.semibold)).frame(width:geometry.size.width > 700 ? 58 : 42,height:geometry.size.width > 700 ? 58 : 42).background(.white.opacity(0.12),in:Circle())}
       VStack(alignment:.leading,spacing:3){Text("Animated Shelf").font(shelfFont(fontName,size:geometry.size.width > 700 ? 30 : 21,weight:.semibold,design:design));Text("Your owned devices").font(.system(size:geometry.size.width > 700 ? 16 : 12)).foregroundStyle(foreground.opacity(0.7))}
       Spacer()
       Button(action: { showingMyShelf = true }) { Label("My Shelf",systemImage:"square.grid.2x2").font(.system(size:geometry.size.width > 700 ? 18 : 14,weight:.medium)).padding(.horizontal,14).padding(.vertical,12).background(.white.opacity(0.12),in:Capsule())}
       Button(action: { showingSettings = true }) { Image(systemName:"gearshape").font(.system(size:geometry.size.width > 700 ? 25 : 19)).frame(width:geometry.size.width > 700 ? 58 : 42,height:geometry.size.width > 700 ? 58 : 42).background(.white.opacity(0.12),in:Circle())}
      }.foregroundStyle(foreground).padding(.horizontal,geometry.size.width > 700 ? 40 : 18).padding(.top,geometry.safeAreaInsets.top + 10)
      if visible.isEmpty {
       ContentUnavailableView("Your shelf is empty",systemImage:"square.grid.2x2",description:Text("Add owned devices or change the device visibility in Shelf Settings.")).foregroundStyle(foreground)
      } else {
       TimelineView(.periodic(from:.now,by:1)){context in
        VStack(spacing:4){Text(context.date.formatted(date:.omitted,time:.shortened)).font(shelfFont(fontName,size:geometry.size.width > 700 ? 72 : 48,weight:.light,design:design)).monospacedDigit();Text(context.date.formatted(date:.complete,time:.omitted)).font(.system(size:geometry.size.width > 700 ? 19 : 13)).foregroundStyle(foreground.opacity(0.72))}
       }.foregroundStyle(foreground)
       TabView(selection:$currentIndex) {
        ForEach(Array(visible.enumerated()),id:\.element.id){index,device in
         Button(action: { onOpenDevice(device) }) { ShelfDeviceCard(device:device,matchColor:matchColor,fontName:fontName,fontSize:fontSize * (geometry.size.width > 700 ? 1.35 : 1),fontColor:foreground,isPad:geometry.size.width > 700)}.buttonStyle(.plain).tag(index).padding(.horizontal,geometry.size.width > 700 ? 54 : 18)
        }
       }.tabViewStyle(.page(indexDisplayMode:.never)).frame(maxHeight:.infinity)
       HStack(spacing:geometry.size.width > 700 ? 32 : 22) {
        Button(action: { withAnimation { currentIndex = (currentIndex - 1 + visible.count) % visible.count } }) { Image(systemName:"chevron.left").font(.system(size:geometry.size.width > 700 ? 28 : 18,weight:.semibold)).frame(width:geometry.size.width > 700 ? 68 : 48,height:geometry.size.width > 700 ? 68 : 48).background(.white.opacity(0.12),in:Circle())}.disabled(visible.count<2)
        Button(action: { autoAdvance.toggle() }) { Image(systemName:autoAdvance ? "pause.fill":"play.fill").font(.system(size:geometry.size.width > 700 ? 30 : 20)).frame(width:geometry.size.width > 700 ? 82 : 56,height:geometry.size.width > 700 ? 82 : 56).background(.white.opacity(0.18),in:Circle())}
        Button(action: { withAnimation { currentIndex = (currentIndex + 1) % visible.count } }) { Image(systemName:"chevron.right").font(.system(size:geometry.size.width > 700 ? 28 : 18,weight:.semibold)).frame(width:geometry.size.width > 700 ? 68 : 48,height:geometry.size.width > 700 ? 68 : 48).background(.white.opacity(0.12),in:Circle())}.disabled(visible.count<2)
       }.buttonStyle(.plain).foregroundStyle(foreground)
       Text("\(min(currentIndex+1,visible.count)) of \(visible.count) devices").font(.system(size:geometry.size.width > 700 ? 16 : 12)).foregroundStyle(foreground.opacity(0.65)).padding(.bottom,geometry.size.width > 700 ? 24 : 12)
      }
     }
    }
   }.foregroundStyle(foreground).frame(maxWidth:.infinity,maxHeight:.infinity)
  }
  .ignoresSafeArea()
  .pixiStatusBar(hidden:true)
  .toolbar(.hidden,for:.navigationBar)
  .sheet(isPresented:$showingSettings){ShelfSettingsView(isMyShelf:false,devices:devices).presentationDetents([.large]).presentationDragIndicator(.visible)}
  .onAppear{audio.play(path:musicPath)}
  .onChange(of:musicPath){_,path in if !showingMyShelf { audio.play(path:path) }}
  .onChange(of:showingMyShelf){_,show in if show { audio.stop() } else { audio.play(path:musicPath) }}
  .onDisappear{audio.stop()}
  .task(id:autoAdvance) {
   guard autoAdvance,visible.count>0 else{return}
   while !Task.isCancelled {
    try? await Task.sleep(for:.seconds(cycleSeconds))
    if Task.isCancelled{return}
    withAnimation(.easeInOut(duration:0.6)){currentIndex=(currentIndex+1)%visible.count}
    if autoMyShelf && currentIndex == visible.count-1 {
     try? await Task.sleep(for:.milliseconds(500))
     showingMyShelf=true
     try? await Task.sleep(for:.seconds(myShelfSeconds))
     if Task.isCancelled{return}
     showingMyShelf=false
    }
   }
  }
  .onChange(of:visible.count){_,count in currentIndex=min(currentIndex,max(0,count-1))}
 }
}
private struct MyShelfView:View {
 let devices:[DeviceRecord]
 var onBack:()->Void
 var onOpenDevice:(DeviceRecord)->Void
 @AppStorage("myShelfMatchColor") private var matchColor=(UserDefaults.standard.object(forKey:"shelfMatchColor") as? Bool) ?? true
 @AppStorage("myShelfBackground") private var background="midnight"
 @AppStorage("myShelfBackgroundPath") private var backgroundPath=""
 @AppStorage("myShelfMusicPath") private var musicPath=""
 @AppStorage("myShelfFont") private var fontName="rounded"
 @AppStorage("myShelfFontSize") private var fontSize=30.0
 @AppStorage("myShelfFontColor") private var fontColor="#FFFFFF"
 @AppStorage("myShelfVisibleIDs") private var visibleIDs="*"
 @AppStorage("myShelfColumns") private var columns=3
 @AppStorage("myShelfSort") private var sortMode="year"
 @AppStorage("myShelfDisplay") private var displayMode="photo"
 @AppStorage("myShelfSpecs") private var specs="model,storage,ram,year"
 @State private var showingSettings=false
 @StateObject private var audio=ShelfAudioController()
 private var owned:[DeviceRecord]{devices.filter{$0.deviceStatus == .owned}}
 private var visible:[DeviceRecord]{let rows:[DeviceRecord];if visibleIDs == "*" { rows=owned } else { let allowed=Set(visibleIDs.split(separator:",").map(String.init)); rows=owned.filter{allowed.contains($0.id)} };switch sortMode{case "category":return rows.sorted{$0.deviceType.label<$1.deviceType.label};case "status":return rows.sorted{$0.deviceStatus.label<$1.deviceStatus.label};default:return rows.sorted{($0.purchaseDate ?? $0.createdAt) > ($1.purchaseDate ?? $1.createdAt)}}}
 private var shownSpecs:Set<String>{Set(specs.split(separator:",").map(String.init))}
 private var foreground:Color{Color(hex:fontColor)}
 private var design:Font.Design{switch fontName{case "serif":.serif;case "monospaced":.monospaced;case "rounded":.rounded;default:.default}}
 var body:some View {
  GeometryReader{geometry in
   ZStack {
    shelfBackdrop(background,backgroundPath,fallback:background == "ocean" ? Color.blue.opacity(0.55) : background == "forest" ? Color.green.opacity(0.35) : background == "sunset" ? Color.orange.opacity(0.3) : Color(red:0.025,green:0.04,blue:0.09))
    VStack(spacing:geometry.size.width > 700 ? 24 : 14) {
     HStack {
      Button(action:onBack){Image(systemName:"chevron.left").font(.system(size:geometry.size.width > 700 ? 25 : 18,weight:.semibold)).frame(width:geometry.size.width > 700 ? 58 : 42,height:geometry.size.width > 700 ? 58 : 42).background(.white.opacity(0.12),in:Circle())}
      Text("My Shelf").font(shelfFont(fontName,size:fontSize * (geometry.size.width > 700 ? 1.2 : 0.85),weight:.semibold,design:design))
      Spacer()
      Text("#\(owned.count)").font(shelfFont(fontName,size:geometry.size.width > 700 ? 22 : 16,weight:.bold,design:design))
      Button(action: { showingSettings = true }) { Image(systemName:"gearshape").font(.system(size:geometry.size.width > 700 ? 25 : 19)).frame(width:geometry.size.width > 700 ? 58 : 42,height:geometry.size.width > 700 ? 58 : 42).background(.white.opacity(0.12),in:Circle())}
     }.foregroundStyle(foreground).padding(.horizontal,geometry.size.width > 700 ? 42 : 18).padding(.top,geometry.safeAreaInsets.top + 10)
     if visible.isEmpty {ContentUnavailableView("Your collection is empty",systemImage:"square.grid.2x2",description:Text("Add owned devices or change My Shelf Settings." )).foregroundStyle(foreground).frame(maxHeight:.infinity)}
     else {
      ScrollView {
       LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:geometry.size.width > 700 ? 22 : 12),count:geometry.size.width > 700 ? max(4,columns) : max(1,columns)),spacing:geometry.size.width > 700 ? 22 : 12) {
        ForEach(visible){device in
         Button(action: { onOpenDevice(device) }) {
         VStack(spacing:geometry.size.width > 700 ? 14 : 8) {
          if displayMode == "photo",let data=device.photoData,let image=UIImage(data:data){Image(uiImage:image).resizable().scaledToFit().frame(maxWidth:geometry.size.width > 700 ? 190 : 120,maxHeight:geometry.size.width > 700 ? 190 : 120)}
          else {Image(systemName:device.deviceType == .phone ? "iphone.gen3":"shippingbox").font(.system(size:geometry.size.width > 700 ? 72 : 44,weight:.ultraLight)).frame(maxWidth:.infinity).frame(height:geometry.size.width > 700 ? 190 : 120)}
          Text(device.name.isEmpty ? device.model : device.name).font(shelfFont(fontName,size:fontSize * (geometry.size.width > 700 ? 0.78 : 0.56),weight:.semibold,design:design)).multilineTextAlignment(.center).lineLimit(2)
          if shownSpecs.contains("model") && !device.model.isEmpty {Text(device.model).font(shelfFont(fontName,size:fontSize * 0.43,design:design)).lineLimit(1)}
          if shownSpecs.contains("storage"),let value=device.storageGb{Text("\(value) GB storage").font(shelfFont(fontName,size:fontSize * 0.43,design:design))}
          if shownSpecs.contains("ram"),let value=device.ramGb{Text("\(value) GB RAM").font(shelfFont(fontName,size:fontSize * 0.43,design:design))}
          if shownSpecs.contains("year"){Text("Added \(Calendar.current.component(.year,from:device.purchaseDate ?? device.createdAt))").font(shelfFont(fontName,size:fontSize * 0.43,design:design))}
         }.foregroundStyle(foreground).frame(maxWidth:.infinity,minHeight:geometry.size.width > 700 ? 300 : 210).padding(geometry.size.width > 700 ? 20 : 12).background(matchColor && !device.colorHex.isEmpty ? Color(hex:device.colorHex).opacity(0.25) : Color.white.opacity(0.09),in:RoundedRectangle(cornerRadius:geometry.size.width > 700 ? 26 : 18)).overlay(RoundedRectangle(cornerRadius:geometry.size.width > 700 ? 26 : 18).stroke(.white.opacity(0.12),lineWidth:1))
         }.buttonStyle(.plain)
        }
       }
       .padding(.horizontal,geometry.size.width > 700 ? 38 : 16)
       .padding(.bottom,30)
      }
     }
    }
   }.frame(maxWidth:.infinity,maxHeight:.infinity)
  }
  .ignoresSafeArea()
  .toolbar(.hidden,for:.navigationBar)
  .sheet(isPresented:$showingSettings){ShelfSettingsView(isMyShelf:true,devices:devices).presentationDetents([.large]).presentationDragIndicator(.visible)}
  .onAppear{audio.play(path:musicPath)}
  .onChange(of:musicPath){_,path in audio.play(path:path)}
  .onDisappear{audio.stop()}
 }
}
private struct ShelfDeviceCard:View {
 let device:DeviceRecord
 let matchColor:Bool
 let fontName:String
 let fontSize:Double
 let fontColor:Color
 let isPad:Bool
 private var design:Font.Design{switch fontName{case "serif":.serif;case "monospaced":.monospaced;case "rounded":.rounded;default:.default}}
 var body:some View {
  VStack(spacing:isPad ? 26 : 16) {
   if let data=device.photoData,let image=UIImage(data:data){Image(uiImage:image).resizable().scaledToFit().frame(maxWidth:isPad ? 560 : 360,maxHeight:isPad ? 470 : 300).clipShape(RoundedRectangle(cornerRadius:isPad ? 34 : 24))}
   else {Image(systemName:device.deviceType == .phone ? "iphone.gen3":"shippingbox").font(.system(size:isPad ? 190 : 110,weight:.ultraLight)).frame(maxWidth:.infinity).frame(height:isPad ? 430 : 270)}
   VStack(spacing:8) {
    Text(device.name.isEmpty ? device.model : device.name).font(shelfFont(fontName,size:fontSize,weight:.semibold,design:design)).multilineTextAlignment(.center)
    Text([device.brand,device.model].filter{!$0.isEmpty}.joined(separator:" · ")).font(.system(size:fontSize * 0.5)).foregroundStyle(fontColor.opacity(0.7))
    HStack(spacing:8){Text(device.deviceType.label);if !device.androidVersion.isEmpty{Text("·");Text("Android \(device.androidVersion)")};if let year=device.releaseYear{Text("·");Text(String(year))}}.font(.system(size:fontSize * 0.42)).foregroundStyle(fontColor.opacity(0.68))
   }.foregroundStyle(fontColor)
   if !device.notes.isEmpty{Text(device.notes).font(.system(size:fontSize * 0.48)).foregroundStyle(fontColor.opacity(0.8)).multilineTextAlignment(.center).lineLimit(3).padding(.horizontal,20)}
  }.padding(isPad ? 34 : 22).frame(maxWidth:isPad ? 1050 : 650).frame(maxWidth:.infinity,maxHeight:.infinity).background((matchColor && !device.colorHex.isEmpty ? Color(hex:device.colorHex).opacity(0.22) : Color.white.opacity(0.08)),in:RoundedRectangle(cornerRadius:isPad ? 38 : 30)).overlay(RoundedRectangle(cornerRadius:isPad ? 38 : 30).stroke(.white.opacity(0.13),lineWidth:1))
 }
}
private struct ShelfAudioPlayer {
 static func play(_ path:String)->AVAudioPlayer? {
  guard !path.isEmpty else{return nil}
  let player=try? AVAudioPlayer(contentsOf:URL(fileURLWithPath:path))
  player?.numberOfLoops = -1
  player?.prepareToPlay()
  player?.play()
  return player
 }
}
private func shelfBackdrop(_ preset:String,_ path:String,fallback:Color)->some View {
 ZStack {
  LinearGradient(colors:[fallback,fallback.opacity(0.72),Color.black.opacity(0.88)],startPoint:.topLeading,endPoint:.bottomTrailing)
  if !path.isEmpty,let image=UIImage(contentsOfFile:path){Image(uiImage:image).resizable().scaledToFill().overlay(.black.opacity(0.32))}
 }.ignoresSafeArea()
}
private struct ShelfSettingsView:View {
 let isMyShelf:Bool
 let devices:[DeviceRecord]
 @Environment(\.dismiss) private var dismiss
 @AppStorage("syncShelfCustomization") private var syncCustomization=true
 @AppStorage("animatedShelfMatchColor") private var aMatch=(UserDefaults.standard.object(forKey:"shelfMatchColor") as? Bool) ?? true
 @AppStorage("animatedShelfBackground") private var aBackground="midnight"
 @AppStorage("animatedShelfBackgroundPath") private var aBackgroundPath=""
 @AppStorage("animatedShelfMusicPath") private var aMusicPath=""
 @AppStorage("animatedShelfFont") private var aFont="rounded"
 @AppStorage("animatedShelfFontSize") private var aFontSize=30.0
 @AppStorage("animatedShelfFontColor") private var aFontColor="#FFFFFF"
 @AppStorage("animatedShelfVisibleIDs") private var aVisibleIDs="*"
 @AppStorage("animatedShelfCycleSeconds") private var aCycleSeconds=8.0
 @AppStorage("animatedShelfAutoMyShelf") private var aAutoMyShelf=true
 @AppStorage("animatedShelfMyShelfSeconds") private var aMyShelfSeconds=5.0
 @AppStorage("myShelfMatchColor") private var mMatch=(UserDefaults.standard.object(forKey:"shelfMatchColor") as? Bool) ?? true
 @AppStorage("myShelfBackground") private var mBackground="midnight"
 @AppStorage("myShelfBackgroundPath") private var mBackgroundPath=""
 @AppStorage("myShelfMusicPath") private var mMusicPath=""
 @AppStorage("myShelfFont") private var mFont="rounded"
 @AppStorage("myShelfFontSize") private var mFontSize=30.0
 @AppStorage("myShelfFontColor") private var mFontColor="#FFFFFF"
 @AppStorage("myShelfVisibleIDs") private var mVisibleIDs="*"
 @AppStorage("myShelfColumns") private var mColumns=3
 @AppStorage("myShelfSort") private var mSort="year"
 @AppStorage("myShelfDisplay") private var mDisplay="photo"
 @AppStorage("myShelfSpecs") private var mSpecs="model,storage,ram,year"
 @State private var importingImage=false
 @State private var importingMusic=false
 private var match:Binding<Bool>{Binding(get:{isMyShelf ? mMatch:aMatch},set:{if isMyShelf{mMatch=$0;if syncCustomization{aMatch=$0}}else{aMatch=$0;if syncCustomization{mMatch=$0}}})}
 private var background:Binding<String>{Binding(get:{isMyShelf ? mBackground:aBackground},set:{if isMyShelf{mBackground=$0;mBackgroundPath="";if syncCustomization{aBackground=$0;aBackgroundPath=""}}else{aBackground=$0;aBackgroundPath="";if syncCustomization{mBackground=$0;mBackgroundPath=""}}})}
 private var backgroundPath:Binding<String>{Binding(get:{isMyShelf ? mBackgroundPath:aBackgroundPath},set:{if isMyShelf{mBackgroundPath=$0;if syncCustomization{aBackgroundPath=$0}}else{aBackgroundPath=$0;if syncCustomization{mBackgroundPath=$0}}})}
 private var musicPath:Binding<String>{Binding(get:{isMyShelf ? mMusicPath:aMusicPath},set:{if isMyShelf{mMusicPath=$0;if syncCustomization{aMusicPath=$0}}else{aMusicPath=$0;if syncCustomization{mMusicPath=$0}}})}
 private var font:Binding<String>{Binding(get:{isMyShelf ? mFont:aFont},set:{if isMyShelf{mFont=$0;if syncCustomization{aFont=$0}}else{aFont=$0;if syncCustomization{mFont=$0}}})}
 private var fontSize:Binding<Double>{Binding(get:{isMyShelf ? mFontSize:aFontSize},set:{if isMyShelf{mFontSize=$0;if syncCustomization{aFontSize=$0}}else{aFontSize=$0;if syncCustomization{mFontSize=$0}}})}
 private var fontColor:Binding<String>{Binding(get:{isMyShelf ? mFontColor:aFontColor},set:{if isMyShelf{mFontColor=$0;if syncCustomization{aFontColor=$0}}else{aFontColor=$0;if syncCustomization{mFontColor=$0}}})}
 private var visibleIDs:Binding<String>{Binding(get:{isMyShelf ? mVisibleIDs:aVisibleIDs},set:{if isMyShelf{mVisibleIDs=$0;if syncCustomization{aVisibleIDs=$0}}else{aVisibleIDs=$0;if syncCustomization{mVisibleIDs=$0}}})}
 private func visibleBinding(_ id:String)->Binding<Bool>{Binding(get:{let raw=visibleIDs.wrappedValue;return raw == "*" || raw.split(separator:",").contains(Substring(id))},set:{enabled in var ids=visibleIDs.wrappedValue == "*" ? Set(devices.filter{$0.deviceStatus == .owned}.map{$0.id}):Set(visibleIDs.wrappedValue.split(separator:",").map(String.init));if enabled{ids.insert(id)}else{ids.remove(id)};let all=Set(devices.filter{$0.deviceStatus == .owned}.map{$0.id});visibleIDs.wrappedValue=ids == all ? "*":ids.sorted().joined(separator:",")})}
 private func syncFromCurrent(){if isMyShelf{aMatch=mMatch;aBackground=mBackground;aBackgroundPath=mBackgroundPath;aMusicPath=mMusicPath;aFont=mFont;aFontSize=mFontSize;aFontColor=mFontColor;aVisibleIDs=mVisibleIDs}else{mMatch=aMatch;mBackground=aBackground;mBackgroundPath=aBackgroundPath;mMusicPath=aMusicPath;mFont=aFont;mFontSize=aFontSize;mFontColor=aFontColor;mVisibleIDs=aVisibleIDs}}
 private func saveImported(_ url:URL,image:Bool){let access=url.startAccessingSecurityScopedResource();defer{if access{url.stopAccessingSecurityScopedResource()}};do{let directory=FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0].appendingPathComponent("ShelfMedia",isDirectory:true);try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true);let destination=directory.appendingPathComponent(UUID().uuidString).appendingPathExtension(url.pathExtension.isEmpty ? (image ? "jpg":"mp3"):url.pathExtension);try FileManager.default.copyItem(at:url,to:destination);if image{backgroundPath.wrappedValue=destination.path}else{musicPath.wrappedValue=destination.path}}catch{}}
 var body:some View {
  NavigationStack {
   Form {
    Section("Customization"){Toggle("Sync Customization",isOn:$syncCustomization).onChange(of:syncCustomization){_,enabled in if enabled{syncFromCurrent()}};Text("When enabled, appearance, music, typography and device visibility changes are shared by both shelves.").font(.footnote).foregroundStyle(.secondary)}
    Section("Appearance"){Toggle("Tint cards using device colour",isOn:match);Picker("Background",selection:background){Text("Midnight").tag("midnight");Text("Ocean").tag("ocean");Text("Forest").tag("forest");Text("Sunset").tag("sunset");Text("Plain").tag("plain")};Button(backgroundPath.wrappedValue.isEmpty ? "Choose background image":"Change background image"){importingImage=true};if !backgroundPath.wrappedValue.isEmpty{Button("Remove custom background",role:.destructive){backgroundPath.wrappedValue=""}}}
    Section("Music"){Button(musicPath.wrappedValue.isEmpty ? "Choose MP3":"Change MP3"){importingMusic=true};if !musicPath.wrappedValue.isEmpty{Button("Remove music",role:.destructive){musicPath.wrappedValue=""}};Text("Selected audio loops while this shelf is open.").font(.footnote).foregroundStyle(.secondary)}
    Section("Typography"){Picker("Font",selection:font){Text("System").tag("system");Text("Rounded").tag("rounded");Text("Serif").tag("serif");Text("Monospaced").tag("monospaced");Text("Cursive").tag("cursive")};Slider(value:fontSize,in:16...48,step:1){Text("Font size: \(Int(fontSize.wrappedValue)) pt")};Picker("Font colour",selection:fontColor){Text("White").tag("#FFFFFF");Text("Gold").tag("#FFD166");Text("Ice blue").tag("#B8D8FF");Text("Mint").tag("#B7F7C1");Text("Coral").tag("#FFB4A2")}}
    Section("Visible devices"){ForEach(devices.filter{$0.deviceStatus == .owned}){device in Toggle(device.name.isEmpty ? device.model:device.name,isOn:visibleBinding(device.id))}}
    if isMyShelf {
     Section("Collection layout"){Stepper("Devices per row: \(mColumns)",value:$mColumns,in:1...6);Picker("Organize collection",selection:$mSort){Text("By year").tag("year");Text("By category").tag("category");Text("Active / archived").tag("status")};Picker("Device image",selection:$mDisplay){Text("Device photo").tag("photo");Text("Emoji / icon").tag("emoji")};ForEach(["model","storage","ram","year"],id:\.self){key in Toggle(key == "year" ? "Acquisition year":key.uppercased(),isOn:Binding(get:{mSpecs.split(separator:",").contains(Substring(key))},set:{enabled in var set=Set(mSpecs.split(separator:",").map(String.init));if enabled{set.insert(key)}else{set.remove(key)};mSpecs=set.sorted().joined(separator:",")}))}}
    } else {
     Section("Animation"){Slider(value:$aCycleSeconds,in:4...20,step:1){Text("Time per device: \(Int(aCycleSeconds)) seconds")};Toggle("Show My Shelf after each animation cycle",isOn:$aAutoMyShelf);if aAutoMyShelf{Slider(value:$aMyShelfSeconds,in:1...30,step:1){Text("My Shelf display time: \(Int(aMyShelfSeconds)) seconds")}}}
    }
   }
   .navigationTitle(isMyShelf ? "My Shelf Settings":"Animated Shelf Settings")
   .navigationBarTitleDisplayMode(.inline)
   .toolbar{ToolbarItem(placement:.confirmationAction){Button("Done"){dismiss()}}}
   .fileImporter(isPresented:$importingImage,allowedContentTypes:[.image]){result in if case .success(let url)=result{saveImported(url,image:true)}}
   .fileImporter(isPresented:$importingMusic,allowedContentTypes:[.audio]){result in if case .success(let url)=result{saveImported(url,image:false)}}
  }
 }
}
private final class ShelfAudioController:ObservableObject {
 private var player:AVAudioPlayer?
 func play(path:String){stop();guard !path.isEmpty,let next=try? AVAudioPlayer(contentsOf:URL(fileURLWithPath:path))else{return};next.numberOfLoops = -1;next.prepareToPlay();next.play();player=next}
 func stop(){player?.stop();player=nil}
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
 var body:some View{List(items.filter{$0.name.localizedCaseInsensitiveContains(query)}){item in HStack{VStack(alignment:.leading){Text(item.name).font(.headline);Text("\(item.brand) · \(item.year.map(String.init) ?? "—")").font(.caption).foregroundStyle(.secondary)};Spacer();Button("Add"){onAdd(item)}.pixiButton()}}.searchable(text:$query,prompt:"Find a device").navigationTitle("Discover").toolbar{AccountMenu()}.task{guard let u=Bundle.main.url(forResource:"catalog",withExtension:"json"),let d=try? Data(contentsOf:u),let list=try? JSONDecoder().decode([CatalogDevice].self,from:d)else{return};items=list}}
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
 var body:some View{NavigationStack{DrawingLayout(title:$title,canvas:canvas).navigationTitle("Draw a phone").toolbar{ToolbarItem(placement:.cancellationAction){Button("Cancel"){dismiss()}};ToolbarItem(placement:.confirmationAction){Button("Save"){context.insert(SavedDrawing(title:title,drawingData:canvas.drawing.dataRepresentation()));try? context.save();dismiss()}.disabled(canvas.drawing.strokes.isEmpty)}}}.frame(minWidth:500,minHeight:500)}
}
struct PencilCanvas:UIViewRepresentable {
 let canvas:PKCanvasView
 @AppStorage("pencilOnly") private var pencilOnly=false
 func makeCoordinator()->PKToolPicker{PKToolPicker()}
 func makeUIView(context:Context)->PKCanvasView{
  canvas.backgroundColor = .secondarySystemBackground; canvas.isOpaque=true
  context.coordinator.addObserver(canvas); context.coordinator.setVisible(true,forFirstResponder:canvas)
  DispatchQueue.main.async{canvas.becomeFirstResponder()}
  return canvas
 }
 func updateUIView(_ view:PKCanvasView,context:Context){view.drawingPolicy = pencilOnly ? .pencilOnly : .anyInput}
}
struct PencilOnlyToggle:View {
 @AppStorage("pencilOnly") private var pencilOnly=false
 var body:some View{Toggle("Draw with Apple Pencil only",isOn:$pencilOnly).padding(.horizontal)}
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
 @AppStorage("assetUseCategory") private var assetUseCategory=true
 @State private var importing=false
 @State private var importMessage:String?
 private var newline:String {String(UnicodeScalar(10)!)}
 var body:some View {
  Form {
   Section("Appearance"){Picker("Theme",selection:$appTheme){Text("System").tag("system");Text("Light").tag("light");Text("Dark").tag("dark")};Picker("App language",selection:$appLanguage){Text("English").tag("en");Text("اردو").tag("ur")}}
   Section("Collection preferences"){Picker("Default currency",selection:$defaultCurrency){ForEach(["PKR","USD","EUR","GBP","SAR","AED","INR","CNY","IRR","IRT","TRY","RUB","JPY","CAD","AUD"],id:\.self){code in Text(code == "IRT" ? "Iranian Toman (IRT)" : code).tag(code)}};TextField("Asset tag prefix",text:$assetPrefix);Stepper("Asset tag digits: \(assetDigits)",value:$assetDigits,in:1...8);Stepper("Next asset tag number: \(nextAssetNumber)",value:$nextAssetNumber,in:1...999999);Toggle("Include device category in asset tags",isOn:$assetUseCategory)}
   Section("Shelf settings"){
    NavigationLink { ShelfSettingsView(isMyShelf:false,devices:devices) } label: { Label("Animated Shelf",systemImage:"play.rectangle") }
    NavigationLink { ShelfSettingsView(isMyShelf:true,devices:devices) } label: { Label("My Shelf",systemImage:"square.grid.2x2") }
   }
   Section("Cloud sync"){Text("Cloud sync is not configured in this iOS target. The Android app uses Firebase Authentication and Firestore; an iOS Firebase project configuration is required before account sync can be enabled.").font(.footnote).foregroundStyle(.secondary)}
   Section("Security patch reminders"){Toggle("Remind me about old security patches",isOn:$patchAlerts);if patchAlerts{Picker("Remind when older than",selection:$patchAlertDays){Text("90 days").tag(90);Text("180 days").tag(180);Text("270 days").tag(270);Text("365 days").tag(365)}};Text("Pixistory checks the security patch dates recorded in your collection and schedules a daily local reminder when any owned device is overdue.").font(.caption).foregroundStyle(.secondary)}
   Section("News notifications"){Toggle("Pixel Drops",isOn:$notifDrops);Toggle("New devices",isOn:$notifDevices);Toggle("Leaks and reports",isOn:$notifLeaks);Toggle("Discontinued products",isOn:$notifKilled);Toggle("Feature availability",isOn:$notifAvailability);Text("Pixistory checks for new stories periodically when iOS grants background refresh time. Keep Background App Refresh enabled in iOS Settings for the best chance of timely updates. You can also refresh by opening the app. The first check records existing entries without sending old alerts.").font(.footnote).foregroundStyle(.secondary)}
   Section("Pixistory"){LabeledContent("Platform",value:"iOS and iPadOS");LabeledContent("Storage",value:"SwiftData");LabeledContent("Apple Pencil",value:"PencilKit");LabeledContent("Devices",value:"\(devices.filter{!$0.deleted}.count)")}
   Section("Export and restore"){ShareLink(item:ShareablePNG(data:exportCard.pngData() ?? Data()),preview:SharePreview("Pixistory collection card",image:Image(uiImage:exportCard))){Label("Share collection card",systemImage:"photo")};ShareLink(item:exportJSON,preview:SharePreview("Pixistory full backup.json")){Label("Export full backup",systemImage:"square.and.arrow.up")};Button("Restore from backup",systemImage:"arrow.down.doc"){importing=true};if let importMessage{Text(importMessage).font(.caption).foregroundStyle(.secondary)};ShareLink(item:exportCSV,preview:SharePreview("Pixistory collection.csv")){Label("Export CSV",systemImage:"tablecells")};ShareLink(item:exportPDF,preview:SharePreview("Pixistory collection.pdf")){Label("Export PDF",systemImage:"doc.richtext")};ShareLink(item:exportLabels,preview:SharePreview("Pixistory asset labels.pdf")){Label("Export asset labels",systemImage:"barcode")};CollectionShare(devices:devices);ShareLink(item:exportText,preview:SharePreview("Pixistory collection.txt")){Label("Export text",systemImage:"doc.text")}}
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

/// On a partly folded iPhone Duo the canvas and controls move to opposite halves (iOS 27.1).
struct DrawingLayout:View {
 @Binding var title:String
 let canvas:PKCanvasView
 @Environment(\.horizontalSizeClass) private var width
 @Environment(\.verticalSizeClass) private var height
 var body:some View {
#if os(iOS)
  if #available(iOS 27.1,*), width == .regular, height == .regular {
   ArrangementView { pad } secondary: { VStack { controls; Spacer() } }.arrangementViewStyle(.split)
  } else {
   VStack { controls; pad }
  }
#else
  VStack { controls; pad }
#endif
 }
 @ViewBuilder private var controls:some View {
  TextField("Drawing title",text:$title).textFieldStyle(.roundedBorder).padding(.horizontal)
  PencilOnlyToggle()
 }
 private var pad:some View { PencilCanvas(canvas:canvas).clipShape(RoundedRectangle(cornerRadius:14)).padding() }
}
