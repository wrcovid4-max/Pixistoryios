import SwiftUI
import SwiftData
import PhotosUI
struct DeviceEditorView:View {
 @Environment(\.modelContext) private var context;@Environment(\.dismiss) private var dismiss
 @Bindable var device:DeviceRecord;let isNew:Bool;@State private var selectedPhoto:PhotosPickerItem?
 @AppStorage("assetPrefix") private var assetPrefix="PX"
 @AppStorage("assetDigits") private var assetDigits=4
 @AppStorage("assetUseCategory") private var assetUseCategory=true
 @AppStorage("nextAssetNumber") private var nextAssetNumber=1
 var body:some View{NavigationStack{Form{
 Section("Identity"){TextField("Device name",text:$device.name);TextField("Brand",text:$device.brand);TextField("Model",text:$device.model);Picker("Type",selection:$device.type){ForEach(DeviceType.allCases){Text($0.label).tag($0.rawValue)}};Picker("Status",selection:$device.status){ForEach(DeviceStatus.allCases){Text($0.label).tag($0.rawValue)}};Picker("Condition",selection:$device.condition){ForEach(DeviceCondition.allCases){Text($0.label).tag($0.rawValue)}};Toggle("Favourite",isOn:$device.favorite)}
 Section("Specifications"){TextField("Release year",value:$device.releaseYear,format:.number).keyboardType(.numberPad);TextField("Android version",text:$device.androidVersion);TextField("Android API level",value:$device.apiLevel,format:.number).keyboardType(.numberPad);TextField("Security patch",text:$device.securityPatch);TextField("Build number",text:$device.buildNumber);TextField("Serial number",text:$device.serial);TextField("Colour name",text:$device.colorName);TextField("Colour hex",text:$device.colorHex);TextField("Storage (GB)",value:$device.storageGb,format:.number).keyboardType(.numberPad);TextField("RAM (GB)",value:$device.ramGb,format:.number).keyboardType(.numberPad)}
 Section("Organisation"){TextField("Group",text:$device.groupName);TextEditor(text:$device.customFieldsJSON).frame(minHeight:90).overlay(alignment:.topLeading){if device.customFieldsJSON.isEmpty{Text("Custom fields JSON").foregroundStyle(.tertiary).padding(.top,8).padding(.leading,5)}}}
 Section("Purchase"){DatePicker("Purchase date",selection:Binding(get:{device.purchaseDate ?? .now},set:{device.purchaseDate=$0}),displayedComponents:.date);TextField("Price",value:$device.price,format:.number).keyboardType(.decimalPad);TextField("Currency",text:$device.currency);TextField("Asset tag",text:$device.assetTag);if device.assetTag.isEmpty{Button("Generate asset tag",systemImage:"barcode"){let category=assetUseCategory ? "-\\(device.deviceType.code)" : "";device.assetTag="\\(assetPrefix.trimmingCharacters(in:.whitespacesAndNewlines).uppercased().isEmpty ? "PX" : assetPrefix.uppercased())\\(category)-\\(String(format:"%0*d",max(1,min(8,assetDigits)),nextAssetNumber))";nextAssetNumber += 1}}}
 Section("Photo"){PhotosPicker(selection:$selectedPhoto,matching:.images){Label("Choose device photo",systemImage:"photo")};if let data=device.photoData,let image=UIImage(data:data){Image(uiImage:image).resizable().scaledToFit().frame(maxHeight:180)}}
 Section("Notes"){TextEditor(text:$device.notes).frame(minHeight:120)}
 }.navigationTitle(isNew ? "New device":"Edit device").toolbar{ToolbarItem(placement:.cancellationAction){Button("Cancel"){dismiss()}};ToolbarItem(placement:.confirmationAction){Button("Save"){device.updatedAt = .now;if isNew{context.insert(device)};try? context.save();dismiss()}.disabled(device.name.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)}}.onChange(of:selectedPhoto){_,item in Task{if let data=try? await item?.loadTransferable(type:Data.self){device.photoData=data}}}}.frame(minWidth:360,minHeight:500)}
}
