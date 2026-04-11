import SwiftUI
import UniformTypeIdentifiers

struct AppPickerSheet: View {
    let entry: FileTypeEntry
    @ObservedObject var store: FileAssociationStore
    @Environment(\.dismiss) private var dismiss

    @State private var searchText = ""
    @State private var showFilePicker = false

    private var filteredApps: [AppInfo] {
        guard !searchText.isEmpty else { return entry.allApps }
        return entry.allApps.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.id.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // ── Header ───────────────────────────────────────────────────────
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Choose Application")
                        .font(.headline)
                    Text("Opens .\(entry.fileExtension) files by default")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)

            Divider()

            // ── Search ────────────────────────────────────────────────────────
            HStack(spacing: 6) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                    .font(.callout)
                TextField("Search installed applications…", text: $searchText)
                    .textFieldStyle(.plain)
                if !searchText.isEmpty {
                    Button { searchText = "" }
                    label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.quinary)

            Divider()

            // ── App list ──────────────────────────────────────────────────────
            if filteredApps.isEmpty {
                Spacer()
                VStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.largeTitle).foregroundStyle(.tertiary)
                    Text("No matching applications")
                        .foregroundStyle(.secondary)
                }
                Spacer()
            } else {
                List(filteredApps) { app in
                    Button {
                        store.setDefault(app: app, for: entry)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            if let icon = app.icon {
                                Image(nsImage: icon)
                                    .resizable()
                                    .interpolation(.high)
                                    .frame(width: 36, height: 36)
                            } else {
                                Image(systemName: "app.fill")
                                    .frame(width: 36, height: 36)
                                    .foregroundStyle(.secondary)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(app.name)
                                    .fontWeight(.medium)
                                Text(app.id)
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }

                            Spacer()

                            if app.id == entry.defaultApp?.id {
                                Image(systemName: "checkmark")
                                    .fontWeight(.semibold)
                                    .foregroundStyle(.blue)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
                .listStyle(.plain)
            }

            Divider()

            // ── Footer ─────────────────────────────────────────────────────────
            HStack {
                Button {
                    showFilePicker = true
                } label: {
                    Label("Choose Other App…", systemImage: "folder")
                        .font(.callout)
                }
                .buttonStyle(.borderless)

                Spacer()

                Text("\(filteredApps.count) app\(filteredApps.count == 1 ? "" : "s")")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
        .frame(width: 440, height: 500)
        .fileImporter(
            isPresented: $showFilePicker,
            allowedContentTypes: [.application],
            allowsMultipleSelection: false
        ) { result in
            guard case .success(let urls) = result,
                  let appURL = urls.first,
                  let app = AppInfo.from(url: appURL) else { return }
            store.setDefault(app: app, for: entry)
            dismiss()
        }
    }
}
