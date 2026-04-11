import SwiftUI

struct FileTypeDetailView: View {
    // Use the live entry from the store so updates propagate immediately
    let entryID: UUID
    @ObservedObject var store: FileAssociationStore
    @State private var showAppPicker = false

    init(entry: FileTypeEntry, store: FileAssociationStore) {
        self.entryID = entry.id
        self.store = store
    }

    private var entry: FileTypeEntry? {
        store.entries.first { $0.id == entryID }
    }

    var body: some View {
        Group {
            if let entry {
                content(entry)
            } else {
                Text("Entry removed").foregroundStyle(.secondary)
            }
        }
    }

    @ViewBuilder
    private func content(_ entry: FileTypeEntry) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {

                // ── Header ──────────────────────────────────────────────────
                header(entry)
                    .padding(.horizontal, 28)
                    .padding(.top, 28)
                    .padding(.bottom, 20)

                Divider()

                // ── Default App ──────────────────────────────────────────────
                sectionHeader("Default Application", icon: "star.fill", color: .yellow)
                    .padding(.horizontal, 28)
                    .padding(.top, 20)

                defaultAppCard(entry)
                    .padding(.horizontal, 28)
                    .padding(.top, 8)

                // ── All Apps ────────────────────────────────────────────────
                sectionHeader("All Registered Applications", icon: "square.grid.2x2.fill", color: .blue)
                    .padding(.horizontal, 28)
                    .padding(.top, 24)

                allAppsSection(entry)
                    .padding(.horizontal, 28)
                    .padding(.top, 8)
                    .padding(.bottom, 28)
            }
        }
        .sheet(isPresented: $showAppPicker) {
            AppPickerSheet(entry: entry, store: store)
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showAppPicker = true }
                label: { Label("Change Default App", systemImage: "arrow.triangle.2.circlepath") }
                .help("Change the default application")
            }
            ToolbarItem {
                Button {
                    Task { await store.refresh(entry) }
                }
                label: { Image(systemName: "arrow.clockwise") }
                .help("Refresh")
            }
            ToolbarItem(placement: .destructiveAction) {
                Button(role: .destructive) {
                    store.remove(entry)
                }
                label: { Image(systemName: "trash") }
                .help("Remove from list")
            }
        }
    }

    // MARK: Sub-views

    private func header(_ entry: FileTypeEntry) -> some View {
        HStack(alignment: .center, spacing: 18) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(.blue.opacity(0.10))
                    .frame(width: 64, height: 64)
                Image(systemName: entry.iconSystemName)
                    .font(.system(size: 32, weight: .medium))
                    .foregroundStyle(.blue)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(".\(entry.fileExtension.uppercased())")
                    .font(.system(size: 28, weight: .bold, design: .default))

                Text(entry.displayName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text(entry.utiIdentifier)
                    .font(.system(.caption, design: .monospaced))
                    .foregroundStyle(.tertiary)
                    .padding(.top, 2)
            }
        }
    }

    @ViewBuilder
    private func defaultAppCard(_ entry: FileTypeEntry) -> some View {
        if let app = entry.defaultApp {
            HStack(spacing: 14) {
                if let icon = app.icon {
                    Image(nsImage: icon)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 44, height: 44)
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(app.name)
                        .font(.headline)
                    Text(app.id)
                        .font(.system(.caption, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Change…") { showAppPicker = true }
                    .buttonStyle(.bordered)
            }
            .padding(14)
            .background(.quinary, in: RoundedRectangle(cornerRadius: 10))
        } else {
            HStack {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                Text("No default application is set.")
                    .foregroundStyle(.secondary)
                Spacer()
                Button("Set App…") { showAppPicker = true }
                    .buttonStyle(.borderedProminent)
            }
            .padding(14)
            .background(.quinary, in: RoundedRectangle(cornerRadius: 10))
        }
    }

    @ViewBuilder
    private func allAppsSection(_ entry: FileTypeEntry) -> some View {
        if entry.allApps.isEmpty {
            HStack {
                Image(systemName: "questionmark.circle")
                    .foregroundStyle(.tertiary)
                Text("No applications are registered for this file type on this system.")
                    .foregroundStyle(.secondary)
                    .font(.callout)
            }
            .padding(14)
            .background(.quinary, in: RoundedRectangle(cornerRadius: 10))
        } else {
            VStack(spacing: 0) {
                ForEach(entry.allApps) { app in
                    AppListRow(
                        app: app,
                        isDefault: app.id == entry.defaultApp?.id
                    ) {
                        store.setDefault(app: app, for: entry)
                    }
                    if app.id != entry.allApps.last?.id {
                        Divider().padding(.leading, 48)
                    }
                }
            }
            .background(.quinary, in: RoundedRectangle(cornerRadius: 10))
        }
    }

    private func sectionHeader(_ title: String, icon: String, color: Color) -> some View {
        Label(title, systemImage: icon)
            .font(.headline)
            .foregroundStyle(color, .primary)
            .labelStyle(ColoredIconLabelStyle(color: color))
    }
}

// MARK: - AppListRow

struct AppListRow: View {
    let app: AppInfo
    let isDefault: Bool
    let onSetDefault: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            if let icon = app.icon {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 32, height: 32)
            } else {
                Image(systemName: "app.fill")
                    .frame(width: 32, height: 32)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(app.name)
                    .fontWeight(isDefault ? .semibold : .regular)
                Text(app.id)
                    .font(.system(.caption2, design: .monospaced))
                    .foregroundStyle(.tertiary)
            }

            Spacer()

            if isDefault {
                Label("Default", systemImage: "checkmark.circle.fill")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.green)
            } else {
                Button("Set as Default", action: onSetDefault)
                    .buttonStyle(.borderless)
                    .font(.caption)
                    .foregroundStyle(.blue)
                    .contentShape(Rectangle())
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .contentShape(Rectangle())
    }
}

// MARK: - Label style helper

struct ColoredIconLabelStyle: LabelStyle {
    let color: Color
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.icon.foregroundStyle(color)
            configuration.title
        }
    }
}
