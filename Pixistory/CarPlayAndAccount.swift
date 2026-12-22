import SwiftUI
import CarPlay
final class CarPlayDelegate:UIResponder,CPTemplateApplicationSceneDelegate {
 var controller:CPInterfaceController?
 func templateApplicationScene(_ scene:CPTemplateApplicationScene,didConnect controller:CPInterfaceController) {
  self.controller=controller
  let list=Bundle.main.url(forResource:"catalog",withExtension:"json").flatMap{try? Data(contentsOf:$0)}.flatMap{try? JSONDecoder().decode([CatalogDevice].self,from:$0)} ?? []
  let rows=list.prefix(CPListTemplate.maximumItemCount).map{CPListItem(text:$0.name,detailText:$0.brand)}
  controller.setRootTemplate(CPListTemplate(title:"Discover",sections:[CPListSection(items:rows)]),animated:false,completion:nil)
 }
}
/// Placeholders: both need a paid Apple Developer capability.
struct AccountMenu:View {
 var body:some View {
  Menu("Account",systemImage:"person.crop.circle") {
   Button("Sign in with Apple (not active)",systemImage:"apple.logo"){}
   Button("Apple Pay (not active)",systemImage:"creditcard"){}
  }
 }
}
