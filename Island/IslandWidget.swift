import SwiftUI
import WidgetKit
import ActivityKit
@main struct IslandBundle:WidgetBundle { var body:some Widget { IslandWidget() } }
struct IslandWidget:Widget {
 var body:some WidgetConfiguration {
  ActivityConfiguration(for:DeviceActivity.self){c in
   Label("\(c.attributes.name) · \(c.state.detail)",systemImage:"iphone").padding()
  } dynamicIsland:{c in
   DynamicIsland {
    DynamicIslandExpandedRegion(.leading){Image(systemName:"iphone")}
    DynamicIslandExpandedRegion(.bottom){Text("\(c.attributes.name) · \(c.state.detail)")}
   } compactLeading:{Image(systemName:"iphone")} compactTrailing:{Text(c.attributes.name).lineLimit(1).frame(maxWidth:64)} minimal:{Image(systemName:"iphone")}
  }
 }
}
