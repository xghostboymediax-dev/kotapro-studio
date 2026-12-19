import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  static var pendingOpenPath: String?

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  override func application(_ sender: NSApplication, openFile filename: String) -> Bool {
    AppDelegate.pendingOpenPath = filename
    return true
  }

  override func application(_ application: NSApplication, open urls: [URL]) {
    AppDelegate.pendingOpenPath = urls.first?.path
  }
}
