import SwiftUI
#if os(iOS)
import CarPlay
#endif
#if os(iOS)
final class CarPlayDelegate:UIResponder,CPTemplateApplicationSceneDelegate {
 var controller:CPInterfaceController?
 func templateApplicationScene(_ scene:CPTemplateApplicationScene,didConnect controller:CPInterfaceController) {
  self.controller=controller
  let list=Bundle.main.url(forResource:"catalog",withExtension:"json").flatMap{try? Data(contentsOf:$0)}.flatMap{try? JSONDecoder().decode([CatalogDevice].self,from:$0)} ?? []
  let brands=Dictionary(grouping:list,by:\.brand).sorted{$0.key<$1.key}.prefix(CPListTemplate.maximumItemCount)
  let rows=brands.map{brand,devices in
   let row=CPListItem(text:brand,detailText:"\(devices.count) devices")
   row.accessoryType = .disclosureIndicator
   row.handler={[weak controller] _,done in
    let items=devices.sorted{($0.year ?? 0)>($1.year ?? 0)}.prefix(CPListTemplate.maximumItemCount).map{CPListItem(text:$0.name,detailText:$0.year.map(String.init))}
    controller?.pushTemplate(CPListTemplate(title:brand,sections:[CPListSection(items:items)]),animated:true,completion:nil)
    done()
   }
   return row
  }
  controller.setRootTemplate(CPListTemplate(title:"Discover",sections:[CPListSection(items:rows)]),animated:false,completion:nil)
 }
}
#endif
/// Placeholders: both need a paid Apple Developer capability.
struct AccountMenu:View {
 var body:some View {
  Menu("Account",systemImage:"person.crop.circle") {
   Button("Sign in with Apple (not active)",systemImage:"apple.logo"){}
   Button("Apple Pay (not active)",systemImage:"creditcard"){}
  }
 }
}
