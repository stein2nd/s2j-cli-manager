import AppKit
import CLIManagerUI
import SwiftUI

final class CLIManagerAppDelegate: NSObject, NSApplicationDelegate {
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

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            for window in sender.windows {
                window.makeKeyAndOrderFront(nil)
            }
        }
        return true
    }
}

@main
struct CLIManagerApp: App {
    @NSApplicationDelegateAdaptor(CLIManagerAppDelegate.self) private var appDelegate
    @Environment(\.openWindow) private var openWindow
    @State private var model = AppModel()
    @State private var tab: AppTab = .dashboard // periphery:ignore

    enum AppTab: String, CaseIterable, Identifiable {
        case dashboard
        case npm
        case composer
        var id: String {
            rawValue
        }
    }

    var body: some Scene {
        WindowGroup {
            TabView(selection: $tab) {
                NavigationStack {
                    DashboardView(model: model)
                }
                .tabItem { Label("ダッシュボード", systemImage: "gauge") }
                .tag(AppTab.dashboard)

                NavigationStack {
                    WorkspaceView(model: model)
                }
                .tabItem { Label("npm", systemImage: "shippingbox") }
                .tag(AppTab.npm)
                .onAppear {
                    model.selectedEcosystem = .npm
                    model.reloadSetupProfiles()
                }

                NavigationStack {
                    WorkspaceView(model: model)
                }
                .tabItem { Label("Composer", systemImage: "shippingbox.fill") }
                .tag(AppTab.composer)
                .onAppear {
                    model.selectedEcosystem = .composer
                    model.reloadSetupProfiles()
                }
            }
            .frame(minWidth: 900, minHeight: 640)
        }
        .windowStyle(.automatic)
        .defaultSize(width: 900, height: 640)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About S2J CLI Manager") {
                    openWindow(id: "about-cli-manager")
                }
            }
        }

        Window("About", id: "about-cli-manager") {
            CLIManagerAboutView(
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
