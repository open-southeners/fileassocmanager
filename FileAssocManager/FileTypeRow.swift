import SwiftUI
import UniformTypeIdentifiers

struct FileTypeRow: View {
    let entry: FileTypeEntry

    var body: some View {
        HStack(spacing: 10) {
            // Type icon
            ZStack {
                RoundedRectangle(cornerRadius: 6)
                    .fill(iconColor.opacity(0.12))
                    .frame(width: 30, height: 30)
                Image(systemName: entry.iconSystemName)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(iconColor)
            }

            // Extension + default app name
            VStack(alignment: .leading, spacing: 2) {
                Text(".\(entry.fileExtension)")
                    .font(.system(.body, design: .monospaced).weight(.semibold))

                Group {
                    if let app = entry.defaultApp {
                        Text(app.name)
                    } else {
                        Text("No default app")
                            .foregroundStyle(.tertiary)
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }

            Spacer(minLength: 4)

            // App icon thumbnail
            if let icon = entry.defaultApp?.icon {
                Image(nsImage: icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 22, height: 22)
            }
        }
        .padding(.vertical, 3)
    }

    private var iconColor: Color {
        guard let t = entry.utType else { return .gray }
        if t.conforms(to: .image)       { return .blue   }
        if t.conforms(to: .movie)       { return .purple }
        if t.conforms(to: .audio)       { return .pink   }
        if t.conforms(to: .pdf)         { return .red    }
        if t.conforms(to: .spreadsheet) { return .green  }
        if t.conforms(to: .sourceCode)  { return .teal   }
        if t.conforms(to: .archive)     { return .orange }
        return .gray
    }
}
