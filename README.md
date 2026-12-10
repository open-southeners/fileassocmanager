# FileAssocManager — PoC

A macOS file associations manager built with SwiftUI, `UniformTypeIdentifiers`, and Launch Services.  
Target: **macOS 12.0+** (macOS 11 fallback paths included).

![screenshot placeholder](art/screenshot.png)

---

## What this does

| Feature | Details |
|---|---|
| List registered handlers | Uses `NSWorkspace.urlsForApplications(toOpenContentType:)` (macOS 12+) or `LSCopyAllRoleHandlersForContentType` as fallback |
| Resolve UTI from extension | `UTType(filenameExtension:)` from `UniformTypeIdentifiers` |
| Show current default | `NSWorkspace.urlForApplication(toOpen:)` via probe URL |
| Change default app | `LSSetDefaultRoleHandlerForContentType` (CoreServices) |
| Browse for any app | `fileImporter` with `.application` UTType |
| Preset common extensions | ~40 extensions loaded on launch |
| Add custom extension | Sheet with validation |

---

## Project setup (Xcode)

1. **Create a new project**  
   Xcode → New Project → macOS → App  
   - Product Name: `FileAssocManager`  
   - Interface: SwiftUI  
   - Language: Swift  
   - Minimum Deployment: macOS 12.0

2. **Replace generated files**  
   Delete the generated `ContentView.swift` and `<AppName>App.swift`, then drag all `.swift` files from this folder into the project.

3. **Set entitlements**  
   - In project target → Signing & Capabilities, remove the **App Sandbox** capability (or set it to OFF).  
   - Point the entitlements file to `FileAssocManager.entitlements` in Build Settings → `CODE_SIGN_ENTITLEMENTS`.

4. **Frameworks — nothing extra needed**  
   `UniformTypeIdentifiers` and `CoreServices` are system frameworks available automatically. Just make sure they are NOT marked optional.

5. **Build & run** — you should see the split view populated with ~40 file types.

---

## Architecture

```
FileAssocManagerApp.swift    — @main, Window scene
│
├── ContentView.swift         — NavigationSplitView root, search, toolbar
│   ├── FileTypeRow.swift     — Sidebar list row
│   └── FileTypeDetailView.swift  — Detail panel (header, default app card, all-apps list)
│       └── AppListRow        — Per-app row inside detail
│
├── AppPickerSheet.swift      — Modal: choose app from registered list or browse filesystem
├── AddExtensionSheet.swift   — Modal: add a custom extension
│
├── FileAssociationStore.swift — @MainActor ObservableObject, all LS/NSWorkspace logic
├── Models.swift               — FileTypeEntry, AppInfo, UTType helpers
└── FileAssocManager.entitlements
```

---

## Why no System Settings integration?

**macOS 13 Ventura rewrote System Settings in SwiftUI** and removed the public `.prefPane` loading mechanism for third-party panes — they still load but in a deprecated compatibility wrapper that feels out of place.

There is no public API for embedding a first-class pane in the new System Settings as of macOS 14/15. Options:

| Approach | Reality |
|---|---|
| `.prefPane` bundle | Still works on macOS 11/12, degraded on 13+ |
| `SettingsUI` extension | Private API used by Apple. Not available to third parties. |
| **Standalone `.app` (this project)** | ✅ Recommended. Works great, fully supported. |
| `SMAppService` Login Item | Good for background helpers, but not for UI panes. |

The cleanest path today is to ship this as a standalone `.app` and optionally add it to **Login Items** so it's always available from the menu bar or Spotlight.

---

## Known limitations / TODO

- [ ] `LSSetDefaultRoleHandlerForContentType` is technically deprecated in macOS 12+ but has no direct public replacement until macOS 14's `NSWorkspace.setDefaultApplication(at:toOpenContentType:completion:)`. Both are included in comments in the store.
- [ ] Sandbox disabled → cannot submit to Mac App Store. An `SMJobBless` privileged helper could work around this for store distribution.
- [ ] No persistence of custom-added extensions between launches (easy fix: `UserDefaults`).
- [ ] No undo for default app changes.

---

## Releasing

CI builds every push and pull request. Releases are built, signed with Developer ID, notarized and published by GitHub Actions when a version tag is pushed.

1. **Bump the version** — set `MARKETING_VERSION` (target → General → Version) to the new three-part version, e.g. `1.1.0`, and commit.
2. **Tag it** — the tag must match `MARKETING_VERSION` (no `v` prefix), and its message becomes the release notes:
   ```sh
   git tag -a 1.1.0 -m "1.1.0" -m "- What changed in this release"
   git push origin 1.1.0
   ```
3. **Done** — the workflow uploads `FileAssocManager-1.1.0.zip` to the GitHub release and asks the Homebrew tap to update. A tag like `1.1.0-beta.1` is published as a prerelease (no Homebrew update).

---

## License

MIT
