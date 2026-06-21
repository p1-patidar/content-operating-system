import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    self.makeKeyAndOrderFront(nil) // FORCE WINDOW VISIBILITY


    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
