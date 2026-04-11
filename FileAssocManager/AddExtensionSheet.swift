import SwiftUI

struct AddExtensionSheet: View {
    @ObservedObject var store: FileAssociationStore
    @Environment(\.dismiss) private var dismiss

    @State private var input = ""
    @State private var isAdding = false
    @State private var showError = false

    private var cleanedInput: String {
        input
            .lowercased()
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "."))
    }

    var body: some View {
        VStack(spacing: 22) {
            // ── Icon + Title ──────────────────────────────────────────────
            VStack(spacing: 8) {
                Image(systemName: "plus.rectangle.on.folder")
                    .font(.system(size: 36))
                    .foregroundStyle(.blue)
                Text("Add File Extension")
                    .font(.title2.weight(.semibold))
            }

            // ── Input ──────────────────────────────────────────────────────
            VStack(alignment: .leading, spacing: 6) {
                Text("Extension")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)

                HStack(spacing: 4) {
                    Text(".")
                        .font(.system(.title2, design: .monospaced))
                        .foregroundStyle(.secondary)
                    TextField("pdf, mp4, swift…", text: $input)
                        .font(.system(.body, design: .monospaced))
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { tryAdd() }
                        .onChange(of: input) { _ in showError = false }
                }
            }
            .frame(width: 240)

            if showError {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundStyle(.red)
                    Text(errorText)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            // ── Buttons ────────────────────────────────────────────────────
            HStack(spacing: 12) {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)

                Button {
                    tryAdd()
                } label: {
                    if isAdding {
                        ProgressView().controlSize(.small)
                    } else {
                        Text("Add")
                    }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
                .disabled(cleanedInput.isEmpty || isAdding)
            }
        }
        .padding(28)
        .frame(width: 320)
    }

    private var errorText: String {
        if store.entries.contains(where: { $0.fileExtension == cleanedInput }) {
            return ".\(cleanedInput) is already in the list."
        }
        return "Could not find UTI information for .\(cleanedInput)."
    }

    private func tryAdd() {
        guard !cleanedInput.isEmpty else { return }
        isAdding = true
        Task {
            let ok = await store.add(extension: cleanedInput)
            isAdding = false
            if ok { dismiss() } else { showError = true }
        }
    }
}
