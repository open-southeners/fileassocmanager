import SwiftUI

struct ContentView: View {
    @StateObject private var store = FileAssociationStore()
    @State private var selectedEntry: FileTypeEntry?
    @State private var searchText = ""
    @State private var showAddSheet = false

    var filteredEntries: [FileTypeEntry] {
        guard !searchText.isEmpty else { return store.entries }
        return store.entries.filter {
            $0.fileExtension.localizedCaseInsensitiveContains(searchText) ||
            $0.displayName.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationSplitView {
            sidebar
        } detail: {
            detail
        }
        .onAppear { store.loadDefaults() }
        // ---- sheets & alerts ----
        .sheet(isPresented: $showAddSheet) {
            AddExtensionSheet(store: store)
        }
        .alert("Error", isPresented: Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } }
        )) {
            Button("OK") { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "")
        }
        .alert("Done", isPresented: Binding(
            get: { store.successMessage != nil },
            set: { if !$0 { store.successMessage = nil } }
        )) {
            Button("OK") { store.successMessage = nil }
        } message: {
            Text(store.successMessage ?? "")
        }
    }

    // -------------------------------------------------------------------------
    // MARK: Sidebar
    // -------------------------------------------------------------------------

    private var sidebar: some View {
        Group {
            if store.isLoading {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Scanning file associations…")
                        .foregroundStyle(.secondary)
                        .font(.callout)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filteredEntries.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .font(.largeTitle)
                        .foregroundStyle(.tertiary)
                    Text("No results")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(filteredEntries, selection: $selectedEntry) { entry in
                    FileTypeRow(entry: entry)
                        .tag(entry)
                        .contextMenu {
                            Button(role: .destructive) { store.remove(entry) }
                            label: { Label("Remove", systemImage: "trash") }
                        }
                }
                .listStyle(.sidebar)
            }
        }
        .navigationSplitViewColumnWidth(min: 230, ideal: 250, max: 320)
        .searchable(text: $searchText, placement: .sidebar, prompt: "Search…")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button { showAddSheet = true }
                label: { Image(systemName: "plus") }
                .help("Add file extension")
            }
            ToolbarItem {
                Button { store.loadDefaults() }
                label: { Image(systemName: "arrow.clockwise") }
                .help("Reload all associations")
            }
        }
    }

    // -------------------------------------------------------------------------
    // MARK: Detail
    // -------------------------------------------------------------------------

    @ViewBuilder
    private var detail: some View {
        if let entry = selectedEntry,
           store.entries.contains(where: { $0.id == entry.id }) {
            FileTypeDetailView(entry: entry, store: store)
        } else {
            emptyState
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            Image(systemName: "doc.badge.gearshape")
                .font(.system(size: 52))
                .foregroundStyle(.tertiary)
            Text("Select a file type")
                .font(.title2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text("Pick an extension from the sidebar to view\nand change its default application.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.tertiary)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
