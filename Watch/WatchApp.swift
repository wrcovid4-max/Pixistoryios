import SwiftUI
@main struct PixistoryWatch:App { var body:some Scene { WindowGroup { Discover() } } }
struct Item:Decodable,Identifiable { let name,brand:String; let year:Int?; var id:String{name} }
struct Discover:View {
 @State private var items:[Item]=[]; @State private var query=""
 var body:some View {
  NavigationStack {
   List(items.filter{query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)}){i in
    VStack(alignment:.leading){Text(i.name);Text("\(i.brand) · \(i.year.map(String.init) ?? "—")").font(.caption2).foregroundStyle(.secondary)}
   }.searchable(text:$query).navigationTitle("Discover")
  }.task{
   if let u=Bundle.main.url(forResource:"catalog",withExtension:"json"),let d=try? Data(contentsOf:u){items=(try? JSONDecoder().decode([Item].self,from:d)) ?? []}
  }
 }
}
