import SwiftUI
import SwiftData
import UIKit
import BackgroundTasks

enum NewsRefreshScheduler {
 static let identifier="com.wrcovid.pixistory.news-refresh"
 static func schedule() {
  guard NewsAlerts.isEnabled else { BGTaskScheduler.shared.cancel(taskRequestWithIdentifier:identifier); return }
  let request=BGAppRefreshTaskRequest(identifier:identifier)
  request.earliestBeginDate=Date(timeIntervalSinceNow:60*60)
  try? BGTaskScheduler.shared.submit(request)
 }
}
private final class PixistoryAppDelegate:NSObject,UIApplicationDelegate {
 func application(_ application:UIApplication,didFinishLaunchingWithOptions launchOptions:[UIApplication.LaunchOptionsKey:Any]? = nil)->Bool {
  BGTaskScheduler.shared.register(forTaskWithIdentifier:NewsRefreshScheduler.identifier,using:nil){task in
   guard let refresh=task as? BGAppRefreshTask else {task.setTaskCompleted(success:false);return}
   self.handle(refresh)
  }
  NewsRefreshScheduler.schedule()
  return true
 }
 private func handle(_ task:BGAppRefreshTask) {
  NewsRefreshScheduler.schedule()
  let work=Task { let success=await NewsAlerts.check();task.setTaskCompleted(success:success);NewsRefreshScheduler.schedule() }
  task.expirationHandler={work.cancel()}
 }
}
@main struct PixistoryApp:App {
 @UIApplicationDelegateAdaptor(PixistoryAppDelegate.self) private var appDelegate
 @AppStorage("appTheme") private var appTheme="system"
 var body:some Scene {WindowGroup{ContentView().preferredColorScheme(appTheme == "light" ? .light : appTheme == "dark" ? .dark : nil)}.modelContainer(for:[DeviceRecord.self,SavedDrawing.self,ChatMessageRecord.self,DeviceFileRecord.self])}
}