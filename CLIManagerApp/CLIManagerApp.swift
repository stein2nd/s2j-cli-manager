import AppKit
import CLIManagerUIComponents
import SwiftUI

/// macOS 起動時のウィンドウ表示と Dock からの再表示を制御する。
final class CLIManagerAppDelegate: NSObject, NSApplicationDelegate {
    /// 2 プロセス目は既存インスタンスを前面化して即終了する (`LSMultipleInstancesProhibited` の保険)。
    func applicationWillFinishLaunching(_: Notification) {
        _ = SingleInstanceLaunchGuard.terminateIfAnotherInstanceIsRunning()
    }

    /// 通常アプリとして前面化し、初回ウィンドウを表示する。
    func applicationDidFinishLaunching(_: Notification) {
        NSApplication.shared.setActivationPolicy(.regular)
        NSApplication.shared.activate(ignoringOtherApps: true)

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            if let window = NSApplication.shared.windows.first {
                window.makeKeyAndOrderFront(nil)
                window.orderFrontRegardless()
            }
        }
    }

    /// Dock アイコンクリック時にウィンドウが無ければ既存ウィンドウを前面に出す。
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            for window in sender.windows {
                window.makeKeyAndOrderFront(nil)
            }
        }
        return true
    }
}

/// S2J CLI Manager の SwiftUI エントリポイント（タブ UI と About ウィンドウ）。
@main
struct CLIManagerApp: App {
    @NSApplicationDelegateAdaptor(CLIManagerAppDelegate.self) private var appDelegate
    @Environment(\.openWindow) private var openWindow
    @State private var model = AppModel()

    /// メインウィンドウ・ルートナビ・About 用シーン構成。
    var body: some Scene {
        Window(CLIManagerL10n.navigationTitle, id: "main-window") {
            RootShellView(model: model)
                .frame(minWidth: 900, minHeight: 640)
        }
        .windowStyle(.automatic)
        .defaultSize(width: 900, height: 640)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandGroup(replacing: .appInfo) {
                Button(CLIManagerL10n.menuAbout) {
                    openWindow(id: "about-cli-manager")
                }
            }
        }

        Window("About", id: "about-cli-manager") {
            CLIManagerAboutView(
                appName: CLIManagerL10n.navigationTitle,
                markdown: CLIManagerAbout.markdown,
                licenseResourceName: CLIManagerAbout.licenseResourceName,
                acknowledgementsResourceName: CLIManagerAbout.acknowledgementsResourceName,
                primaryLinkTitle: CLIManagerAbout.primaryLinkTitle,
                primaryLinkURL: CLIManagerAbout.primaryLinkURL
            )
        }
        .defaultSize(width: 480, height: 520)
    }
}
