import Foundation
import SwiftData
private func appLabel(_ english:String,_ urdu:String)->String{UserDefaults.standard.string(forKey:"appLanguage") == "ur" ? urdu : english}
enum DeviceType:String,CaseIterable,Identifiable,Codable { case phone="PHONE",foldable="FOLDABLE",tablet="TABLET",watch="WATCH",earbuds="EARBUDS",tv="TV",laptop="LAPTOP",camera="CAMERA",accessory="ACCESSORY",other="OTHER"; var id:String{rawValue}; var code:String{switch self{case .phone:"PH";case .foldable:"FD";case .tablet:"TB";case .watch:"WT";case .earbuds:"EB";case .tv:"TV";case .laptop:"LP";case .camera:"CM";case .accessory:"AC";case .other:"OT"}}; var label:String{switch self{case .phone:appLabel("Phone","فون");case .foldable:appLabel("Foldable","فولڈ ایبل");case .tablet:appLabel("Tablet","ٹیبلٹ");case .watch:appLabel("Watch","واچ");case .earbuds:appLabel("Earbuds","ایئربڈز");case .tv:appLabel("TV / streamer","ٹی وی / اسٹریمر");case .laptop:appLabel("Laptop","لیپ ٹاپ");case .camera:appLabel("Camera","کیمرہ");case .accessory:appLabel("Accessory","لوازمات");case .other:appLabel("Other","دیگر")}} }
enum DeviceStatus:String,CaseIterable,Identifiable {case owned="OWNED",wishlist="WISHLIST",sold="SOLD";var id:String{rawValue};var label:String{switch self{case .owned:appLabel("Owned","ملکیت میں");case .wishlist:appLabel("Wishlist","خواہشات کی فہرست");case .sold:appLabel("Sold / gone","فروخت شدہ")}}}
enum DeviceCondition:String,CaseIterable,Identifiable {case new="NEW",excellent="EXCELLENT",good="GOOD",fair="FAIR",poor="POOR",broken="BROKEN";var id:String{rawValue};var label:String{switch self{case .new:appLabel("New / sealed","نیا / سیل بند");case .excellent:appLabel("Excellent","بہترین");case .good:appLabel("Good","اچھی حالت");case .fair:appLabel("Fair","مناسب حالت");case .poor:appLabel("Poor","خراب حالت");case .broken:appLabel("Broken / for parts","خراب / پرزوں کے لیے")}}}
@Model final class DeviceRecord {
 @Attribute(.unique) var id:String
 var name:String;var brand:String;var model:String;var type:String;var status:String
 var releaseYear:Int?;var apiLevel:Int?;var androidVersion:String;var securityPatch:String;var buildNumber:String;var serial:String
 var colorHex:String;var colorName:String;var storageGb:Int?;var ramGb:Int?;var purchaseDate:Date?;var price:Double?;var currency:String
 var condition:String;var notes:String;var groupName:String;var favorite:Bool;var assetTag:String;var photoData:Data?
 var customFieldsJSON:String;var upgradesJSON:String;var createdAt:Date;var updatedAt:Date;var deleted:Bool
 init(name:String="",brand:String="",model:String="",type:DeviceType = .phone,status:DeviceStatus = .owned,currency:String="PKR") {
  id=UUID().uuidString;self.name=name;self.brand=brand;self.model=model;self.type=type.rawValue;self.status=status.rawValue
  releaseYear=nil;apiLevel=nil;androidVersion="";securityPatch="";buildNumber="";serial="";colorHex="";colorName=""
  storageGb=nil;ramGb=nil;purchaseDate=nil;price=nil;self.currency=currency;condition=DeviceCondition.good.rawValue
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
struct LocalizedText:Decodable{let en:String?;let ur:String?;var display:String{let language=UserDefaults.standard.string(forKey:"appLanguage") ?? "en";return language == "ur" ? (ur ?? en ?? "") : (en ?? ur ?? "")}}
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


struct PixelKnowledgeFile:Decodable { let generations:[PixelGenerationData]; let models:[PixelModelData] }
struct PixelGenerationData:Decodable,Identifiable {
 let id:String;let name:LocalizedText;let year:Int;let history:LocalizedText;let features:[LocalizedText]
}
struct PixelModelData:Decodable,Identifiable {
 let id:String;let name:String;let gen:String;let type:String;let released:String;let launchApi:Int;let supportEnds:String
 let specs:[String:String];let faults:[PixelFaultData];let latestApi:Int?;let officialUrl:String?;let officialIsStore:Bool?
 let ifixitScore:Double?;let ifixitUrl:String?;let ifixitNote:String?;let specsUrl:String?;let launch:PixelLaunchData?
}
struct PixelFaultData:Decodable { let en:String?;let ur:String?;let official:Bool?;var display:String{let language=UserDefaults.standard.string(forKey:"appLanguage") ?? "en";return language == "ur" ? (ur ?? en ?? "") : (en ?? ur ?? "")} }
struct PixelLaunchData:Decodable {
 let date:String;let event:LocalizedText;let place:LocalizedText;let presenter:LocalizedText;let query:String
}
enum PixelKnowledgeStore {
 static let data:PixelKnowledgeFile? = {
  guard let url=Bundle.main.url(forResource:"pixel_knowledge",withExtension:"json"),let bytes=try? Data(contentsOf:url) else{return nil}
  return try? JSONDecoder().decode(PixelKnowledgeFile.self,from:bytes)
 }()
 static func match(name:String,model:String)->PixelModelData? {
  func norm(_ s:String)->String{s.lowercased().replacingOccurrences(of:"google",with:"").filter{$0.isLetter || $0.isNumber}}
  let candidates=[name,model].map(norm).filter{$0.contains("pixel") || $0.contains("nexus") || $0.contains("googlebook") || $0.contains("chromebook")}
  return data?.models.first{m in candidates.contains(norm(m.name))}
 }
}


struct AndroidReleaseOption:Identifiable {
 let api:Int;let version:String;let name:String;let year:Int
 var id:Int{api}
}
enum AndroidVersionCatalog {
 static let releases:[AndroidReleaseOption] = [
  .init(api:7,version:"2.1",name:"Eclair",year:2009),.init(api:8,version:"2.2",name:"Froyo",year:2010),.init(api:9,version:"2.3",name:"Gingerbread",year:2010),.init(api:10,version:"2.3.3",name:"Gingerbread",year:2011),
  .init(api:14,version:"4.0",name:"Ice Cream Sandwich",year:2011),.init(api:15,version:"4.0.3",name:"Ice Cream Sandwich",year:2011),.init(api:16,version:"4.1",name:"Jelly Bean",year:2012),.init(api:17,version:"4.2",name:"Jelly Bean",year:2012),.init(api:18,version:"4.3",name:"Jelly Bean",year:2013),.init(api:19,version:"4.4",name:"KitKat",year:2013),
  .init(api:21,version:"5.0",name:"Lollipop",year:2014),.init(api:22,version:"5.1",name:"Lollipop",year:2015),.init(api:23,version:"6.0",name:"Marshmallow",year:2015),.init(api:24,version:"7.0",name:"Nougat",year:2016),.init(api:25,version:"7.1",name:"Nougat",year:2016),.init(api:26,version:"8.0",name:"Oreo",year:2017),.init(api:27,version:"8.1",name:"Oreo",year:2017),.init(api:28,version:"9",name:"Pie",year:2018),
  .init(api:29,version:"10",name:"Android 10",year:2019),.init(api:30,version:"11",name:"Android 11",year:2020),.init(api:31,version:"12",name:"Android 12",year:2021),.init(api:32,version:"12L",name:"Android 12L",year:2022),.init(api:33,version:"13",name:"Android 13",year:2022),.init(api:34,version:"14",name:"Android 14",year:2023),.init(api:35,version:"15",name:"Android 15",year:2024),.init(api:36,version:"16",name:"Android 16",year:2025),.init(api:37,version:"17",name:"Android 17",year:2026)
 ]
 static func api(for version:String)->Int?{releases.first{$0.version.caseInsensitiveCompare(version.trimmingCharacters(in:.whitespacesAndNewlines)) == .orderedSame}?.api}
 static func version(for api:Int)->String?{releases.first{$0.api==api}?.version}
}
