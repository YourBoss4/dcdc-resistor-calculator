import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    // 注意：super.awakeFromNib() 会重置窗口 frame，所以尺寸设置必须放在它之后
    super.awakeFromNib()

    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController
    RegisterGeneratedPlugins(registry: flutterViewController)

    // 横屏矩形窗口：默认 1440×900 居中；最小 1200×700 防止面板挤压换行
    let defaultSize = NSSize(width: 1440, height: 900)
    self.minSize = NSSize(width: 1200, height: 700)
    if let screen = NSScreen.main {
      let frame = NSRect(
        x: screen.frame.midX - defaultSize.width / 2,
        y: screen.frame.midY - defaultSize.height / 2,
        width: defaultSize.width,
        height: defaultSize.height)
      self.setFrame(frame, display: true)
    }
    self.title = "DCDC 电阻设计器"
  }
}
