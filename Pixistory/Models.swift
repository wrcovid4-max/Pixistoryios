import Foundation
import SwiftData
enum DeviceType:String,CaseIterable,Identifiable,Codable { case phone="PHONE",foldable="FOLDABLE",tablet="TABLET",watch="WATCH",earbuds="EARBUDS",tv="TV",laptop="LAPTOP",camera="CAMERA",accessory="ACCESSORY",other="OTHER"; var id:String{rawValue}; var code:String{switch self{case .phone:"PH";case .foldable:"FD";case .tablet:"TB";case .watch:"WT";case .earbuds:"EB";case .tv:"TV";case .laptop:"LP";case .camera:"CM";case .accessory:"AC";case .other:"OT"}}; var label:String{switch self{case .phone:"Phone";case .foldable:"Foldable";case .tablet:"Tablet";case .watch:"Watch";case .earbuds:"Earbuds";case .tv:"TV / streamer";case .laptop:"Laptop";case .camera:"Camera";case .accessory:"Accessory";case .other:"Other"}} }
enum DeviceStatus:String,CaseIterable,Identifiable {case owned="OWNED",wishlist="WISHLIST",sold="SOLD";var id:String{rawValue};var label:String{switch self{case .owned:"Owned";case .wishlist:"Wishlist";case .sold:"Sold / gone"}}}
enum DeviceCondition:String,CaseIterable,Identifiable {case new="NEW",excellent="EXCELLENT",good="GOOD",fair="FAIR",poor="POOR",broken="BROKEN";var id:String{rawValue};var label:String{switch self{case .new:"New / sealed";case .excellent:"Excellent";case .good:"Good";case .fair:"Fair";case .poor:"Poor";case .broken:"Broken / for parts"}}}
@Model final class DeviceRecord {
 @Attribute(.unique) var id:String
 var name:String;var brand:String;var model:String;var type:String;var status:String
 var releaseYear:Int?;var apiLevel:Int?;var androidVersion:String;var securityPatch:String;var buildNumber:String;var serial:String
 var colorHex:String;var colorName:String;var storageGb:Int?;var ramGb:Int?;var purchaseDate:Date?;var price:Double?;var currency:String
 var condition:String;var notes:String;var groupName:String;var favorite:Bool;var assetTag:String;var photoData:Data?
 var customFieldsJSON:String;var upgradesJSON:String;var createdAt:Date;var updatedAt:Date;var deleted:Bool
 init(name:String="",brand:String="",model:String="",type:DeviceType = .phone,status:DeviceStatus = .owned) {
  id=UUID().uuidString;self.name=name;self.brand=brand;self.model=model;self.type=type.rawValue;self.status=status.rawValue
  releaseYear=nil;apiLevel=nil;androidVersion="";securityPatch="";buildNumber="";serial="";colorHex="";colorName=""
  storageGb=nil;ramGb=nil;purchaseDate=nil;price=nil;currency="PKR";condition=DeviceCondition.good.rawValue
  notes="";groupName="";favorite=false;assetTag="";photoData=nil;customFieldsJSON="{}";upgradesJSON="[]";createdAt = .now;updatedAt = .now;deleted=false
 }
 var deviceType:DeviceType{DeviceType(rawValue:type) ?? .other}
 var deviceStatus:DeviceStatus{DeviceStatus(rawValue:status) ?? .owned}
 var deviceCondition:DeviceCondition{DeviceCondition(rawValue:condition) ?? .good}
}
@Model final class SavedDrawing {
 @Attribute(.unique) var id:String;var title:String;var drawingData:Data;var createdAt:Date
 init(title:String,drawingData:Data){id=UUID().uuidString;self.title=title;self.drawingData=drawingData;createdAt = .now}
}
struct LocalizedText:Decodable{let en:String?;let ur:String?;var display:String{en ?? ur ?? ""}}
struct PixelDrop:Decodable,Identifiable{let id:String;let date:String;let title:LocalizedText;let tie:LocalizedText?;let summary:LocalizedText;let features:[LocalizedText];let devices:[String]?;let note:LocalizedText?}
struct PixelDropsFile:Decodable{let drops:[PixelDrop]}
struct CatalogDevice:Decodable,Identifiable{let name:String;let brand:String;let type:String;let year:Int?;var id:String{name}}

@Model final class ChatMessageRecord {
 @Attribute(.unique) var id:String
 var role:String
 var text:String
 var createdAt:Date
 init(role:String,text:String,createdAt:Date = .now){id=UUID().uuidString;self.role=role;self.text=text;self.createdAt=createdAt}
}

struct DeviceUpgrade:Codable,Identifiable {
 var id:String=UUID().uuidString
 var date:Date = .now
 var from:String
 var to:String
 var note:String
}
extension DeviceRecord {
 var upgradeEntries:[DeviceUpgrade] {
  (try? JSONDecoder().decode([DeviceUpgrade].self,from:Data(upgradesJSON.utf8))) ?? []
 }
}
@Model final class DeviceFileRecord {
 @Attribute(.unique) var id:String
 var deviceId:String
 var displayName:String
 var mime:String
 var data:Data
 var addedAt:Date
 init(deviceId:String,displayName:String,mime:String,data:Data){id=UUID().uuidString;self.deviceId=deviceId;self.displayName=displayName;self.mime=mime;self.data=data;addedAt = .now}
}
