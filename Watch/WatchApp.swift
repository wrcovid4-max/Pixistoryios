import SwiftUI
@main struct PixistoryWatch:App { var body:some Scene { WindowGroup { Discover() } } }
struct Item:Decodable,Identifiable,Hashable { let name,brand,type:String; let year:Int?; var id:String{name} }
struct Discover:View {
 @State private var items:[Item]=[]
 var body:some View {
  NavigationStack {
   List(Dictionary(grouping:items,by:\.brand).sorted{$0.key<$1.key},id:\.key){brand,list in
    NavigationLink{BrandList(brand:brand,items:list)} label:{LabeledContent(brand,value:"\(list.count)")}
   }.listStyle(.carousel).navigationTitle("Discover")
  }.task{
   if let u=Bundle.main.url(forResource:"catalog",withExtension:"json"),let d=try? Data(contentsOf:u){items=(try? JSONDecoder().decode([Item].self,from:d)) ?? []}
  }
 }
}
struct BrandList:View {
 let brand:String; let items:[Item]
 @State private var query=""
 var body:some View {
  List(items.filter{query.isEmpty || $0.name.localizedCaseInsensitiveContains(query)}.sorted{($0.year ?? 0)>($1.year ?? 0)}){i in
   NavigationLink(i.name){
    ScrollView{VStack(spacing:6){
     Image(systemName:"iphone").font(.largeTitle)
     Text(i.name).font(.headline).multilineTextAlignment(.center)
     Text("\(i.brand) · \(i.type)")
     if let y=i.year{Text(String(y)).foregroundStyle(.secondary)}
    }}
   }
  }.navigationTitle(brand).searchable(text:$query)
 }
}
