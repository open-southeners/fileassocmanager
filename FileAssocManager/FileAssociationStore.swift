import Foundation
import UniformTypeIdentifiers
import AppKit
import CoreServices
import Combine

// MARK: - FileAssociationStore

/// Central ObservableObject that owns all file-type / app-association state.
/// All mutations happen on the MainActor so SwiftUI never races.
@MainActor
final class FileAssociationStore: ObservableObject {

    @Published var entries: [FileTypeEntry] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    // ---------------------------------------------------------------------------
    // MARK: Preset extensions shown on first launch
    // ---------------------------------------------------------------------------

    private let defaultExtensions: [String] = [
        // Documents
        "pdf", "txt", "md", "rtf", "docx", "xlsx", "pptx", "csv", "odt",
        // Web / Code
        "html", "css", "js", "ts", "json", "xml", "yaml", "toml",
        "swift", "go", "py", "rb", "php", "sh",
        // Images
        "jpg", "jpeg", "png", "gif", "webp", "svg", "heic", "tiff",
        // Video / Audio
        "mp4", "mov", "mkv", "avi", "mp3", "flac", "aac", "wav", "ogg",
        // Archives
        "zip", "tar", "gz", "7z", "rar",
        // Other
        "dmg", "pkg", "torrent"
    ]

    // ---------------------------------------------------------------------------
    // MARK: Load
    // ---------------------------------------------------------------------------

    func loadDefaults() {
        isLoading = true
        Task {
            var result: [FileTypeEntry] = []
            for ext in defaultExtensions {
                if let entry = await makeEntry(for: ext) {
                    result.append(entry)
                }
            }
            // Sort alphabetically by extension
            self.entries = result.sorted { $0.fileExtension < $1.fileExtension }
            self.isLoading = false
        }
    }

    // ---------------------------------------------------------------------------
    // MARK: Add / Remove
    // ---------------------------------------------------------------------------

    /// Returns `true` on success, `false` if already present or UTI not resolvable.
    func add(extension ext: String) async -> Bool {
        let clean = ext
            .lowercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "."))
        guard !clean.isEmpty else { return false }
        guard !entries.contains(where: { $0.fileExtension == clean }) else { return false }

        if let entry = await makeEntry(for: clean) {
            entries.append(entry)
            entries.sort { $0.fileExtension < $1.fileExtension }
            return true
        }
        return false
    }

    func remove(_ entry: FileTypeEntry) {
        entries.removeAll { $0.id == entry.id }
    }

    // ---------------------------------------------------------------------------
    // MARK: Set Default App
    // ---------------------------------------------------------------------------

    func setDefault(app: AppInfo, for entry: FileTypeEntry) {
        guard let utType = entry.utType else {
            errorMessage = "Cannot determine the UTI for .\(entry.fileExtension). The association cannot be changed."
            return
        }

        // LSSetDefaultRoleHandlerForContentType is the only public API that covers
        // all macOS versions from 11 onward for changing the default handler.
        // NSWorkspace.setDefaultApplication(at:toOpenContentType:completion:) is
        // available from macOS 14 but internally still calls Launch Services.
        let status = LSSetDefaultRoleHandlerForContentType(
            utType.identifier as CFString,
            .all,
            app.id as CFString
        )

        if status == noErr {
            if let idx = entries.firstIndex(where: { $0.id == entry.id }) {
                entries[idx].defaultApp = app
            }
            successMessage = "Default app for .\(entry.fileExtension) set to \(app.name)."
        } else {
            let detail: String
            switch status {
            case kLSApplicationNotFoundErr:
                detail = "Application not found in Launch Services database."
            case kLSUnknownTypeErr:
                detail = "Unknown file type — the app may not declare support for .\(entry.fileExtension)."
            default:
                detail = "Launch Services error code \(status)."
            }
            errorMessage = "Could not change default app: \(detail)"
        }
    }

    // ---------------------------------------------------------------------------
    // MARK: Refresh
    // ---------------------------------------------------------------------------

    func refresh(_ entry: FileTypeEntry) async {
        guard let idx = entries.firstIndex(where: { $0.id == entry.id }) else { return }
        if let updated = await makeEntry(for: entry.fileExtension) {
            // Preserve the same UUID so the selection in the sidebar doesn't jump
            entries[idx] = FileTypeEntry(
                id: entry.id,
                fileExtension: updated.fileExtension,
                utType: updated.utType,
                defaultApp: updated.defaultApp,
                allApps: updated.allApps
            )
        }
    }

    // ---------------------------------------------------------------------------
    // MARK: Private helpers
    // ---------------------------------------------------------------------------

    private func makeEntry(for ext: String) async -> FileTypeEntry? {
        // 1. Resolve UTI
        let utType = UTType(filenameExtension: ext)

        // 2. Enumerate all registered handlers via Launch Services.
        //    LSCopyAllRoleHandlersForContentType works on every macOS version
        //    this app targets, and unlike NSWorkspace.urlsForApplications(toOpen:)
        //    it takes a UTI directly rather than a concrete file URL.
        var allApps: [AppInfo] = []
        if let uti = utType,
           let handlers = LSCopyAllRoleHandlersForContentType(
               uti.identifier as CFString, .all
           )?.takeRetainedValue() as? [String] {
            allApps = handlers.compactMap { bundleID -> AppInfo? in
                guard let url = NSWorkspace.shared.urlForApplication(
                    withBundleIdentifier: bundleID
                ) else { return nil }
                return AppInfo.from(url: url)
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        }

        // 3. Resolve the current default app directly from the LS database so it
        //    stays consistent with what LSSetDefaultRoleHandlerForContentType writes.
        //    Using NSWorkspace.urlForApplication(toOpen:) with a non-existent probe
        //    URL can bypass the LS database and return stale results.
        let defaultApp: AppInfo?
        if let uti = utType,
           let defaultBundleID = LSCopyDefaultRoleHandlerForContentType(
               uti.identifier as CFString, .all
           )?.takeRetainedValue() as String? {
            defaultApp = NSWorkspace.shared
                .urlForApplication(withBundleIdentifier: defaultBundleID)
                .flatMap { AppInfo.from(url: $0) }
        } else {
            // Fallback for extensions with no resolvable UTI
            let probeURL = URL(fileURLWithPath: NSTemporaryDirectory())
                .appendingPathComponent("probe.\(ext)")
            defaultApp = NSWorkspace.shared
                .urlForApplication(toOpen: probeURL)
                .flatMap { AppInfo.from(url: $0) }
        }

        // Make sure the default is included in allApps (it might not be if LS
        // registration is incomplete, e.g. apps that only register via CFBundleDocumentTypes).
        if let def = defaultApp,
           !allApps.contains(where: { $0.id == def.id }) {
            allApps.insert(def, at: 0)
        }

        // Skip entries where we found nothing useful
        if allApps.isEmpty && defaultApp == nil && utType == nil { return nil }

        return FileTypeEntry(
            fileExtension: ext,
            utType: utType,
            defaultApp: defaultApp,
            allApps: allApps
        )
    }
}
