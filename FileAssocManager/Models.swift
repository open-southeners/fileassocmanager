import Foundation
import UniformTypeIdentifiers
import AppKit

// MARK: - AppInfo

struct AppInfo: Identifiable, Hashable, Equatable {
    let id: String         // bundle identifier
    let name: String
    let url: URL
    var icon: NSImage?

    static func == (lhs: AppInfo, rhs: AppInfo) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }

    static func from(url: URL) -> AppInfo? {
        guard let bundle = Bundle(url: url),
              let bundleID = bundle.bundleIdentifier else { return nil }
        let name = (bundle.infoDictionary?["CFBundleDisplayName"] as? String)
            ?? (bundle.infoDictionary?["CFBundleName"] as? String)
            ?? url.deletingPathExtension().lastPathComponent
        let icon = NSWorkspace.shared.icon(forFile: url.path)
        return AppInfo(id: bundleID, name: name, url: url, icon: icon)
    }
}

// MARK: - FileTypeEntry

struct FileTypeEntry: Identifiable, Hashable {
    let id: UUID
    let fileExtension: String   // e.g. "pdf"
    let utType: UTType?
    var defaultApp: AppInfo?
    var allApps: [AppInfo]

    init(
        id: UUID = UUID(),
        fileExtension: String,
        utType: UTType?,
        defaultApp: AppInfo?,
        allApps: [AppInfo]
    ) {
        self.id = id
        self.fileExtension = fileExtension
        self.utType = utType
        self.defaultApp = defaultApp
        self.allApps = allApps
    }

    // Human-readable name for the type
    var displayName: String {
        utType?.localizedDescription
            ?? fileExtension.uppercased() + " File"
    }

    // UTI identifier string shown in the detail view
    var utiIdentifier: String {
        utType?.identifier ?? "Unknown UTI"
    }

    // SF Symbol that best represents this file category
    var iconSystemName: String {
        guard let t = utType else { return "doc" }
        if t.conforms(to: .image)         { return "photo"                              }
        if t.conforms(to: .movie)         { return "film"                               }
        if t.conforms(to: .audio)         { return "music.note"                         }
        if t.conforms(to: .pdf)           { return "doc.richtext"                       }
        if t.conforms(to: .spreadsheet)   { return "tablecells"                         }
        if t.conforms(to: .presentation)  { return "rectangle.on.rectangle"             }
        if t.conforms(to: .sourceCode)    { return "chevron.left.forwardslash.chevron.right" }
        if t.conforms(to: .archive)       { return "archivebox"                         }
        if t.conforms(to: .font)          { return "textformat"                         }
        if t.conforms(to: .xml)           { return "curlybraces"                        }
        if t.conforms(to: .json)          { return "curlybraces"                        }
        if t.conforms(to: .plainText)     { return "doc.text"                           }
        if t.conforms(to: .database)      { return "cylinder"                           }
        return "doc"
    }

    static func == (lhs: FileTypeEntry, rhs: FileTypeEntry) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

// MARK: - UTType convenience extensions

extension UTType {
    /// Returns true if this type has any known registered handlers on the system.
    var hasRegisteredHandlers: Bool {
        guard let handlers = LSCopyAllRoleHandlersForContentType(identifier as CFString, .all)?
                .takeRetainedValue() as? [String] else { return false }
        return !handlers.isEmpty
    }
}
