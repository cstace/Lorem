import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// The library manager: a source-list window for managing the styles the menu
/// bar offers. Generation stays in the menu bar (decision D004).
struct LibraryView: View {
    @Environment(AppModel.self) private var model

    @State private var isImporting = false
    @State private var exportDocument: StyleDocument?
    @State private var exportFilename = ""
    @State private var importError: String?
    @State private var searchText = ""
    @State private var showsInspector = true
    @State private var category: LibraryCategory = .all

    private let importExport = ImportExportService()

    var body: some View {
        content
            .fileImporter(
                isPresented: $isImporting,
                allowedContentTypes: [.loremStyle],
                allowsMultipleSelection: true
            ) { result in
                handleImport(result)
            }
            .fileExporter(
                isPresented: Binding(
                    get: { exportDocument != nil },
                    set: { if !$0 { exportDocument = nil } }
                ),
                document: exportDocument,
                contentType: .loremStyle,
                defaultFilename: exportFilename
            ) { _ in
                exportDocument = nil
            }
            .alert(
                "Couldn’t Import Style",
                isPresented: Binding(
                    get: { importError != nil },
                    set: { if !$0 { importError = nil } }
                )
            ) {
                Button("OK", role: .cancel) { importError = nil }
            } message: {
                Text(importError ?? "")
            }
            .confirmationDialog(
                "Delete “\(model.pendingDeletion?.name ?? "")”?",
                isPresented: Binding(
                    get: { model.pendingDeletion != nil },
                    set: { if !$0 { model.pendingDeletion = nil } }
                )
            ) {
                Button("Delete", role: .destructive) {
                    if let style = model.pendingDeletion {
                        model.delete(style)
                    }
                    model.pendingDeletion = nil
                }
                Button("Cancel", role: .cancel) { model.pendingDeletion = nil }
            } message: {
                Text("This can’t be undone. Export it first if you want to keep a copy.")
            }
            .onChange(of: model.importRequested) { _, requested in
                guard requested else { return }
                isImporting = true
                model.importRequested = false
            }
            .onChange(of: model.exportRequest) { _, request in
                guard request != nil else { return }
                exportSelectedStyle()
                model.clearExportRequest()
            }
            // Only what belongs to the window itself. Import, Export and
            // Duplicate are menu commands with shortcuts; Font Book keeps its
            // toolbar this sparse for the same reason.
            .toolbar {
                // Leading placement puts it over the sidebar, where Font Book's
                // sits. The window is a plain NSWindow hosting SwiftUI, so it
                // gets no sidebar control of its own.
                ToolbarItem(placement: .navigation) {
                    Button {
                        NSApp.sendAction(
                            #selector(NSSplitViewController.toggleSidebar(_:)),
                            to: nil,
                            from: nil
                        )
                    } label: {
                        Label("Sidebar", systemImage: "sidebar.leading")
                    }
                    .help("Hide or show the sidebar")
                }

                ToolbarItem {
                    previewFontMenu
                }

                ToolbarItem {
                    previewSizeSlider
                }

                ToolbarItem {
                    // A Toggle, not a Button: a button never draws the selected
                    // appearance and VoiceOver reads it the same whether the
                    // inspector is open or shut. Every Apple inspector toggle
                    // is a two-state control.
                    Toggle(isOn: $showsInspector) {
                        Label("Inspector", systemImage: "info.circle")
                    }
                    .toggleStyle(.button)
                    .help("Show or hide the inspector")
                }
            }
    }

    private var content: some View {
        @Bindable var model = model

        return NavigationSplitView {
            LibrarySidebar(selection: $category)
                .navigationSplitViewColumnWidth(min: 160, ideal: 190, max: 240)
        } content: {
            StyleListView(
                category: category,
                selection: $model.librarySelection,
                searchText: $searchText
            )
            .navigationSplitViewColumnWidth(min: 200, ideal: 240, max: 320)
        } detail: {
            detail
        }
        .inspector(isPresented: $showsInspector) {
            inspector
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            statusStrip
        }
        // No navigationTitle here. The app's name belongs in the window's title
        // bar, not printed inside the window — no first-party app does that,
        // and the middle column is titled with the category instead (D022).
        .onAppear {
            if model.librarySelection == nil {
                model.librarySelection = model.selectedStyleID ?? model.styles.first?.id
            }
            revealSelectionIfNeeded()
        }
        .onChange(of: model.librarySelection) { _, _ in
            revealSelectionIfNeeded()
        }
        // The other direction. Without this, choosing a category left the
        // specimen and the inspector showing a style the list no longer
        // contains, with no row highlighted — three panes disagreeing with the
        // fourth. Font Book selects the first item in the collection you pick.
        .onChange(of: category) { _, newCategory in
            guard
                let id = model.librarySelection,
                let style = model.styles.first(where: { $0.id == id }),
                !newCategory.contains(style)
            else {
                return
            }
            model.librarySelection = model.styles.first(where: newCategory.contains)?.id
        }
    }

    /// Keeps the selected style visible when something outside this column
    /// changes it — a new style, an import, or an Export command aimed at a
    /// style the current category does not contain.
    private func revealSelectionIfNeeded() {
        guard
            let id = model.librarySelection,
            let style = model.styles.first(where: { $0.id == id }),
            !category.contains(style)
        else {
            return
        }
        category = style.origin == .bundled ? .builtIn : .custom
    }

    @ViewBuilder
    private var detail: some View {
        if let style = model.styles.first(where: { $0.id == model.librarySelection }) {
            StyleDetailView(style: style)
                .id(style.id)
        } else if model.styles.isEmpty {
            ContentUnavailableView {
                Label("No Styles", systemImage: "paragraphsign")
            } description: {
                Text("Create a style to generate placeholder text from.")
            } actions: {
                Button("New Style") {
                    model.librarySelection = model.createStyle().id
                }
            }
        } else {
            ContentUnavailableView(
                "No Style Selected",
                systemImage: "paragraphsign",
                description: Text("Choose a style from the list to view or edit it.")
            )
        }
    }

    @ViewBuilder
    private var inspector: some View {
        if let style = model.styles.first(where: { $0.id == model.librarySelection }) {
            StyleInspector(style: style)
                .id(style.id)
                .inspectorColumnWidth(min: 240, ideal: 280, max: 360)
        } else {
            // Deliberately empty. The detail pane already carries the one
            // empty state this condition warrants; a second one beside it said
            // the same thing in different words, and illustrated it with the
            // inspector's own toolbar glyph. No Apple inspector does that.
            Color.clear
                .inspectorColumnWidth(min: 240, ideal: 280, max: 360)
        }
    }

    /// Typeface and size for reading sentences. Display only — generated text
    /// is plain text and carries neither.
    /// Typeface only. The size is dragged, not chosen — see `previewSizeSlider`.
    private var previewFontMenu: some View {
        @Bindable var model = model

        return Menu {
            Picker("Typeface", selection: $model.previewTypeface) {
                ForEach(PreviewTypeface.allCases, id: \.self) { typeface in
                    Text(typeface.displayName).tag(typeface)
                }
            }
            .pickerStyle(.inline)
        } label: {
            Label("Preview Typeface", systemImage: "textformat")
        }
        .help("Change the typeface sentences are displayed in here")
    }

    /// The size sentences are read at, as Font Book does it: a slider between a
    /// small A and a large one, rather than presets buried in a menu (D030).
    private var previewSizeSlider: some View {
        @Bindable var model = model

        // No `step:`. On macOS a stepped slider draws a tick for every stop,
        // which put twenty-seven marks under the track. The value is rounded
        // where it is stored instead.
        return Slider(
            value: $model.previewTextSize,
            in: PreviewTextSize.range
        ) {
            Text("Preview Size")
        } minimumValueLabel: {
            Text("A").font(.system(size: 9))
        } maximumValueLabel: {
            Text("A").font(.system(size: 15))
        }
        .labelsHidden()
        .frame(width: 120)
        .help("Change the size sentences are displayed at here")
        .accessibilityLabel("Preview size")
        .accessibilityValue("\(Int(model.previewTextSize)) points")
    }

    /// A quiet strip along the bottom, in the manner of a status bar, rather
    /// than a dialog. These are conditions to know about, not to act on
    /// immediately, and one unreadable file should not interrupt the work.
    @ViewBuilder
    private var statusStrip: some View {
        if let message = statusMessage {
            Divider()
            HStack(spacing: 6) {
                Image(systemName: "exclamationmark.triangle")
                Text(message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Warning. \(message)")
        }
    }

    private var statusMessage: String? {
        if let error = model.lastPersistenceError {
            return "Couldn’t save changes: \(error)"
        }

        switch model.unreadableStyleFiles.count {
        case 0:
            return nil
        case 1:
            return "One style file couldn’t be read. It has been left in place."
        case let count:
            return "\(count) style files couldn’t be read. They have been left in place."
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result else {
            if case .failure(let error) = result {
                importError = error.localizedDescription
            }
            return
        }

        var failures: [String] = []

        for url in urls {
            // The panel grants access to the chosen file only, and only while
            // it is being read.
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }

            do {
                let style = try importExport.importStyle(
                    from: url,
                    existing: model.styles,
                    isIdentifierTaken: model.isStyleFileOnDisk
                )
                model.add(imported: style)
                model.librarySelection = style.id
            } catch {
                // Carry on with the rest: one bad file in a selection of ten
                // must not silently abandon the other nine.
                let reason = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                failures.append("\(url.lastPathComponent): \(reason)")
            }
        }

        if !failures.isEmpty {
            importError = failures.joined(separator: "\n\n")
        }
    }

    private func exportSelectedStyle() {
        guard
            let style = model.styles.first(where: { $0.id == model.librarySelection }),
            let data = try? importExport.exportData(for: style)
        else {
            return
        }

        exportFilename = importExport.suggestedFilename(for: style)
        exportDocument = StyleDocument(data: data)
    }
}
