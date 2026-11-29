import SwiftUI
import SwiftData

private struct PixiTurn { let role:String; let text:String }
private enum PixiError:Error,LocalizedError {
 case missingKey
 case provider(String)
 var errorDescription:String? {switch self{case .missingKey:"Add a Gemini or Anthropic API key in the Xcode build settings to enable Ask Pixi.";case .provider(let s):s}}
}
private enum PixiAI {
 static func key(_ name:String)->String {
  let v=(Bundle.main.object(forInfoDictionaryKey:name) as? String ?? "").trimmingCharacters(in:.whitespacesAndNewlines)
  return v.hasPrefix("$(") ? "" : v
 }
 static func ask(devices:[DeviceRecord],history:[PixiTurn]) async throws -> String {
  let claude=key("ANTHROPIC_API_KEY"),gemini=key("GEMINI_API_KEY")
  guard !claude.isEmpty || !gemini.isEmpty else{throw PixiError.missingKey}
  let system=prompt(devices)
  if !claude.isEmpty{return try await anthropic(claude,key("ANTHROPIC_MODEL").isEmpty ? "claude-sonnet-5-5":key("ANTHROPIC_MODEL"),system,history)}
  let chosen=key("GEMINI_MODEL")
  let models=([chosen].filter{!$0.isEmpty && $0 != "gemini-2.5-flash"}+["gemini-3.8-flash","gemini-3.6-flash","gemini-3.5-flash-lite","gemini-3.1-flash-lite","gemini-2.5-flash-lite"]).reduce(into:[String]()){if !$0.contains($1){$0.append($1)}}
  var last:Error?
  for model in models{do{return try await geminiRequest(gemini,model,system,history)}catch{last=error}}
  throw last ?? PixiError.provider("No Gemini model responded.")
 }
 private static func prompt(_ devices:[DeviceRecord])->String {
  let lines=devices.prefix(200).map{d -> String in
   var v=["- \(d.name)","\(d.brand) \(d.model)",d.deviceType.label,d.deviceStatus.label]
   if let y=d.releaseYear{v.append("released \(y)")}
   if !d.androidVersion.isEmpty{v.append("Android \(d.androidVersion)")}
   if let api=d.apiLevel{v.append("API \(api)")}
   if !d.securityPatch.isEmpty{v.append("patch \(d.securityPatch)")}
   if let n=d.storageGb{v.append("\(n)GB storage")}
   if let n=d.ramGb{v.append("\(n)GB RAM")}
   if !d.notes.isEmpty{v.append("notes: \(d.notes.prefix(150))")}
   return v.joined(separator:" | ")
  }
  return "You are Pixi, the assistant inside Pixistory, a device collection app. Answer questions about the user's own collection and Android hardware. Reply in the language the user uses (English or Urdu). Be concise and honest; never invent collection facts. Collection data:\n"+(lines.isEmpty ? "(empty)" : lines.joined(separator:"\n"))
 }
 private static func anthropic(_ apiKey:String,_ model:String,_ system:String,_ turns:[PixiTurn]) async throws -> String {
  let body:[String:Any]=["model":model,"max_tokens":1500,"system":system,"messages":turns.map{["role":$0.role,"content":$0.text]}]
  var r=URLRequest(url:URL(string:"https://api.anthropic.com/v1/messages")!)
  r.httpMethod="POST";r.setValue("application/json",forHTTPHeaderField:"Content-Type");r.setValue(apiKey,forHTTPHeaderField:"x-api-key");r.setValue("2023-06-01",forHTTPHeaderField:"anthropic-version");r.httpBody=try JSONSerialization.data(withJSONObject:body)
  return try await perform(r,"Anthropic"){j in (j["content"] as? [[String:Any]] ?? []).compactMap{$0["text"] as? String}.joined(separator:"\n")}
 }
 private static func geminiRequest(_ apiKey:String,_ model:String,_ system:String,_ turns:[PixiTurn]) async throws -> String {
  let contents=turns.map{["role":$0.role == "assistant" ? "model":"user","parts":[["text":$0.text]]]} as [[String:Any]]
  let body:[String:Any]=["systemInstruction":["parts":[["text":system]]],"contents":contents]
  var r=URLRequest(url:URL(string:"https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent")!)
  r.httpMethod="POST";r.setValue("application/json",forHTTPHeaderField:"Content-Type");r.setValue(apiKey,forHTTPHeaderField:"x-goog-api-key");r.httpBody=try JSONSerialization.data(withJSONObject:body)
  return try await perform(r,"Gemini"){j in
   let c=(j["candidates"] as? [[String:Any]])?.first?["content"] as? [String:Any]
   return (c?["parts"] as? [[String:Any]] ?? []).compactMap{$0["text"] as? String}.joined(separator:"\n")
  }
 }
 private static func perform(_ r:URLRequest,_ provider:String,extract:([String:Any])->String) async throws -> String {
  let (data,response)=try await URLSession.shared.data(for:r)
  let code=(response as? HTTPURLResponse)?.statusCode ?? 0
  let json=(try? JSONSerialization.jsonObject(with:data)) as? [String:Any] ?? [:]
  guard (200..<300).contains(code) else{let detail=((json["error"] as? [String:Any])?["message"] as? String) ?? "Request failed";throw PixiError.provider("\(provider) error (\(code)): \(detail)")}
  let text=extract(json).trimmingCharacters(in:.whitespacesAndNewlines)
  guard !text.isEmpty else{throw PixiError.provider("\(provider) returned an empty reply")}
  return text
 }
}
struct AskPixiView:View {
 @Environment(\.modelContext) private var context
 @Query(sort:\ChatMessageRecord.createdAt) private var messages:[ChatMessageRecord]
 @Query(filter:#Predicate<DeviceRecord>{!$0.deleted}) private var devices:[DeviceRecord]
 @State private var draft=""
 @State private var busy=false
 @State private var error:String?
 private let suggestions=["Which devices need a software update?","Summarise my collection.","Which Android versions am I missing?","What is my oldest device?"]
 var body:some View {
  VStack(spacing:0) {
   if messages.isEmpty {
    ContentUnavailableView("Ask Pixi",systemImage:"sparkles",description:Text("Your collection-aware assistant for devices and Android."))
    ScrollView(.horizontal,showsIndicators:false){HStack{ForEach(suggestions,id:\.self){s in Button(s){draft=s}.buttonStyle(.bordered).tint(.secondary)}}.padding(.horizontal)}
   } else {
    ScrollViewReader{proxy in ScrollView{LazyVStack(alignment:.leading,spacing:12){ForEach(messages){m in
     HStack(alignment:.top){
      if m.role=="assistant"{Image(systemName:"sparkles").foregroundStyle(.secondary).padding(.top,5)}
      VStack(alignment:.leading,spacing:5){Text(m.role=="assistant" ? "Pixi":"You").font(.caption.weight(.semibold)).foregroundStyle(.secondary);Text(m.text).textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading).padding(12).background(m.role=="assistant" ? Color.secondary.opacity(0.1):Color.accentColor.opacity(0.12),in:RoundedRectangle(cornerRadius:14))}
      if m.role=="user"{Spacer(minLength:25)}
     }.id(m.id)
    };if busy{ProgressView("Pixi is thinking…").padding()}}.padding()}.onChange(of:messages.count){_,_ in if let last=messages.last{withAnimation{proxy.scrollTo(last.id,anchor:.bottom)}}}}
   }
   if let error{Text(error).font(.caption).foregroundStyle(.red).frame(maxWidth:.infinity,alignment:.leading).padding(.horizontal)}
   Divider()
   HStack(alignment:.bottom,spacing:10){TextField("Message Pixi…",text:$draft,axis:.vertical).lineLimit(1...5).textFieldStyle(.roundedBorder).onSubmit{send()};Button(action:send){Image(systemName:"arrow.up.circle.fill").font(.system(size:30))}.disabled(busy || draft.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)}.padding()
  }
  .navigationTitle("Ask Pixi")
  .toolbar{ToolbarItem(placement:.primaryAction){Button("Clear chat",systemImage:"trash",role:.destructive){messages.forEach(context.delete);try? context.save()}.disabled(messages.isEmpty || busy)}}
 }
 private func send(){
  let q=draft.trimmingCharacters(in:.whitespacesAndNewlines);guard !q.isEmpty,!busy else{return}
  draft="";error=nil
  let turns=Array(messages.suffix(20)).map{PixiTurn(role:$0.role,text:$0.text)}+[PixiTurn(role:"user",text:q)]
  context.insert(ChatMessageRecord(role:"user",text:q));try? context.save();busy=true
  Task{
   do{let reply=try await PixiAI.ask(devices:devices,history:turns);await MainActor.run{context.insert(ChatMessageRecord(role:"assistant",text:reply));try? context.save();busy=false}}
   catch{await MainActor.run{self.error=error.localizedDescription;busy=false}}
  }
 }
}
