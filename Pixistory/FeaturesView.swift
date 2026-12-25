import SwiftUI

private struct FeatureCountry: Decodable, Identifiable {
 let name:String; let iso:String; let slug:String
 var id:String{iso}
 var flag:String { String(String.UnicodeScalarView(iso.uppercased().unicodeScalars.compactMap{UnicodeScalar(127397 + $0.value)})) }
}
private struct AvailabilityFeature: Decodable, Identifiable {
 let id:String; let name:String; let service:String?; let from:String?; let location:Bool?; let language:Bool?; let exclusive:Bool?; let desc:String?; let note:String?; let available:[String]?
}
private struct AvailabilityData:Decodable {let source:String?;let retrieved:String?;let countries:[FeatureCountry];let features:[AvailabilityFeature]}
private struct GraveItem:Decodable,Identifiable {let name:String;let dateOpen:String?;let dateClose:String?;let type:String?;let description:String?;let link:String?;var id:String{name}}
private struct AppDirectory:Decodable {let intro:String?;let updated:String?;let apps:[DirectoryApp]}
private struct DirectoryApp:Decodable,Identifiable {let name:String;let pkg:String?;let publisher:String?;let category:String?;let tag:String?;let note:String?;let source:String?;let url:String?;var id:String{pkg ?? name}}
private enum FeatureTab:String,CaseIterable,Identifiable {case availability="Availability",graveyard="Graveyard",fold="Fold apps",googlebook="Googlebooks";var id:String{rawValue}}

struct FeaturesView:View {
 @State private var tab:FeatureTab = .availability
 @State private var query=""
 @State private var countryCode="PK"
 @State private var availability:AvailabilityData?
 @State private var graveyard:[GraveItem]=[]
 @State private var fold:AppDirectory?
 @State private var googlebook:AppDirectory?
 private var countries:[FeatureCountry]{availability?.countries ?? []}
 private var country:FeatureCountry?{countries.first{$0.iso==countryCode}}
 var body:some View {
  VStack(spacing:0) {
   Picker("Directory",selection:$tab){ForEach(FeatureTab.allCases){Text($0.rawValue).tag($0)}}.pickerStyle(.segmented).padding()
   Group {
    switch tab {
    case .availability: availabilityList
    case .graveyard: graveyardList
    case .fold: appList(fold,title:"Pixel Fold apps")
    case .googlebook: appList(googlebook,title:"Googlebook apps")
    }
   }
  }
  .navigationTitle("Features")
  .searchable(text:$query,prompt:"Search features and apps")
  .task{load()}
 }
 private var availabilityList:some View {
  List {
   if let data=availability {
    Section {
     Picker("Country",selection:$countryCode){ForEach(data.countries){Text("\($0.flag)  \($0.name)").tag($0.iso)}}
     if let date=data.retrieved{Text("Data retrieved: \(date)").font(.caption).foregroundStyle(.secondary)}
    }
    Section("Google features") {
     ForEach(data.features.filter{matches($0.name+" "+($0.desc ?? ""))}) { f in
      NavigationLink { FeatureDetail(feature:f,country:country,source:data.source) } label: {
       VStack(alignment:.leading,spacing:5) {
        HStack {Text(f.name).font(.headline);Spacer();status(f)}
        if let d=f.desc{Text(d).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)}
       }.padding(.vertical,3)
      }
     }
    }
   } else {ContentUnavailableView("Feature data unavailable",systemImage:"globe")}
  }
 }
 private var graveyardList:some View {
  List(graveyard.filter{matches($0.name+" "+($0.description ?? ""))}) { item in
   VStack(alignment:.leading,spacing:5) {
    HStack{Text(item.name).font(.headline);Spacer();Text(item.dateClose ?? "").font(.caption).foregroundStyle(.secondary)}
    Text(item.description ?? "").font(.subheadline).foregroundStyle(.secondary)
    if let s=item.link,let u=URL(string:s){Link("Source / details",destination:u).font(.caption)}
   }.padding(.vertical,4)
  }
 }
 @ViewBuilder private func appList(_ data:AppDirectory?,title:String)->some View {
  List {
   if let data {
    if let intro=data.intro{Section{Text(intro).font(.subheadline).foregroundStyle(.secondary)}}
    Section(title) {
     ForEach(data.apps.filter{matches($0.name+" "+($0.category ?? "")+" "+($0.note ?? ""))}.sorted{!$0.steerAway && $1.steerAway}) { app in
      VStack(alignment:.leading,spacing:5) {
       HStack{Text(app.name).font(.headline);Spacer();if let tag=app.label{Text(tag).foregroundStyle(app.steerAway ? Color.orange : Color.primary).font(.caption2.weight(.semibold)).padding(5).background(.quaternary,in:Capsule())}else if let category=app.category{Text(category).font(.caption).foregroundStyle(.secondary)}}
       if let note=app.note{Text(note).font(.subheadline).foregroundStyle(.secondary)}
       Text([app.publisher,app.source].compactMap{$0}.joined(separator:" · ")).font(.caption).foregroundStyle(.tertiary)
       if let s=app.url,let u=URL(string:s){Link("Open listing",destination:u).font(.caption)}
      }.padding(.vertical,4)
     }
    }
   } else {ContentUnavailableView("Directory unavailable",systemImage:"rectangle.grid.1x2")}
  }
 }
 @ViewBuilder private func status(_ f:AvailabilityFeature)->some View {
  if let c=country,let list=f.available {Text(list.contains(c.name) ? "Available":"Unavailable").font(.caption.weight(.medium)).foregroundStyle(list.contains(c.name) ? .green:.secondary)}
  else {Text("Varies").font(.caption).foregroundStyle(.secondary)}
 }
 private func matches(_ s:String)->Bool{query.isEmpty || s.localizedCaseInsensitiveContains(query)}
 private func load(){
  availability=decode(AvailabilityData.self,"availability")
  graveyard=decode([GraveItem].self,"graveyard") ?? []
  fold=decode(AppDirectory.self,"foldapps")
  googlebook=decode(AppDirectory.self,"googlebook_apps")
  if !countries.contains(where:{$0.iso==countryCode}){countryCode=countries.first?.iso ?? "US"}
 }
 private func decode<T:Decodable>(_ type:T.Type,_ name:String)->T? {
  guard let u=Bundle.main.url(forResource:name,withExtension:"json"),let d=try? Data(contentsOf:u) else{return nil}
  return try? JSONDecoder().decode(type,from:d)
 }
}
private struct FeatureDetail:View {
 let feature:AvailabilityFeature;let country:FeatureCountry?;let source:String?
 var body:some View {
  List {
   Section{Text(feature.desc ?? "No description supplied.")}
   if let country {Section("Availability in \(country.name)"){if let list=feature.available{Label(list.contains(country.name) ? "Available":"Not listed as available",systemImage:list.contains(country.name) ? "checkmark.circle":"minus.circle")}else{Text("Availability varies by device, language, account or region.")}}}
   Section("Availability conditions") {
    if feature.location == true{Label("Location-based",systemImage:"location")}
    if feature.language == true{Label("Language-based",systemImage:"character.bubble")}
    if feature.exclusive == true{Label("Pixel-exclusive",systemImage:"sparkles")}
    if let from=feature.from,!from.isEmpty{LabeledContent("Available from",value:from)}
    if let service=feature.service,!service.isEmpty{LabeledContent("Service",value:service)}
   }
   if let note=feature.note,!note.isEmpty{Section("Note"){Text(note)}}
   if let source,let u=URL(string:source){Section{Link("Availability data source",destination:u)}}
  }.navigationTitle(feature.name)
 }
}

/// Android parity: readable desktop-compatibility tags, with warnings listed last.
private extension DirectoryApp {
 var steerAway:Bool { tag=="BETTER_WEB" || tag=="MOBILE" }
 var label:String? {
  switch tag {
  case "MADE": "Made for desktop"
  case "OPTIMIZED": "Optimized for desktop"
  case "COMPATIBLE": "Compatible with desktop"
  case "BETTER_WEB": "Better on the website"
  case "MOBILE": "Built for mobile"
  default: tag
  }
 }
}
