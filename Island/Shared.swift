import ActivityKit
struct DeviceActivity:ActivityAttributes {
 struct ContentState:Codable,Hashable { var detail:String }
 var name:String
}
