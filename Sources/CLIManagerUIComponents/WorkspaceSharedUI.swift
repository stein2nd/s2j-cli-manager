import AppKit
import CLIManagerCore
import SwiftUI

struct WorkspacePackageSearchBar: View {
    @Binding var text: String
    var onSubmit: (() -> Void)?

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField(CLIManagerL10n.searchPlaceholder, text: $text)
                .textFieldStyle(.roundedBorder)
                .onSubmit { onSubmit?() }
            if !text.isEmpty {
                Button {
                    text = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(nsColor: .controlBackgroundColor))
        .accessibilityIdentifier("WorkspacePackageSearchBar")
    }
}

struct CatalogPageRangeBar: View {
    @Binding var selection: CatalogPageRange
    let countForRange: (CatalogPageRange) -> Int

    private static let chipColumns = [
        GridItem(.adaptive(minimum: 112, maximum: 320), spacing: 8, alignment: .leading),
    ]

    var body: some View {
        LazyVGrid(columns: Self.chipColumns, alignment: .leading, spacing: 8) {
            ForEach(CatalogPageRange.allCases) { range in
                rangeChip(for: range)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func rangeChip(for range: CatalogPageRange) -> some View {
        Button {
            selection = range
        } label: {
            let count = countForRange(range)
            Text(count > 0 ? "\(range.rawValue) (\(count.formatted()))" : range.rawValue)
                .font(.subheadline)
                .fontWeight(selection == range ? .semibold : .regular)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    selection == range
                        ? Color.accentColor.opacity(0.2)
                        : Color(nsColor: .controlBackgroundColor)
                )
                .clipShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

enum BrewTerminalLauncher {
    static func copyAndRunInTerminal(command: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(command, forType: .string)
        let escaped = command
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        let script = """
        tell application "Terminal"
            activate
            do script "\(escaped)"
        end tell
        """
        var error: NSDictionary?
        NSAppleScript(source: script)?.executeAndReturnError(&error)
    }
}
