import SwiftUI
import UniformTypeIdentifiers

/// The library manager: a standard two-column window for managing the styles
/// the menu bar offers. Generation stays in the menu bar (decision D004).
struct LibraryView: View {
    @Environment(AppModel.self) private var model
    @State private var selection: UUID?

    @State private var isImporting = false
    @State private var exportDocument: StyleDocument?
    @State private var exportFilename = ""
    @State private var importError: String?

    private let importExport = ImportExportService()

    var body: some View {
        content
            .fileImporter(
                isPresented: $isImporting,
                allowedContentTypes: [.loremStyle, .json],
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
            .toolbar {
                ToolbarItemGroup {
                    Button {
                        isImporting = true
                    } label: {
                        Label("Import", systemImage: "square.and.arrow.down")
                    }
                    .help("Import a style file")

                    Button {
                        exportSelectedStyle()
                    } label: {
                        Label("Export", systemImage: "square.and.arrow.up")
                    }
                    .help("Export the selected style")
                    .disabled(selection == nil)
                }
            }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result else {
            if case .failure(let error) = result {
                importError = error.localizedDescription
            }
            return
        }

        for url in urls {
            // The panel grants access to the chosen file only, and only while
            // it is being read.
            let accessed = url.startAccessingSecurityScopedResource()
            defer { if accessed { url.stopAccessingSecurityScopedResource() } }

            do {
                let style = try importExport.importStyle(from: url, existing: model.styles)
                model.add(imported: style)
                selection = style.id
            } catch {
                importError = [
                    (error as? LocalizedError)?.errorDescription ?? error.localizedDescription,
                    (error as? LocalizedError)?.recoverySuggestion,
                ]
                .compactMap { $0 }
                .joined(separator: "\n\n")
                return
            }
        }
    }

    private func exportSelectedStyle() {
        guard
            let style = model.styles.first(where: { $0.id == selection }),
            let data = try? importExport.exportData(for: style)
        else {
            return
        }

        exportFilename = importExport.suggestedFilename(for: style)
        exportDocument = StyleDocument(data: data)
    }

    private var content: some View {
        NavigationSplitView {
            LibrarySidebar(selection: $selection)
                .navigationSplitViewColumnWidth(min: 200, ideal: 240, max: 320)
        } detail: {
            if let style = model.styles.first(where: { $0.id == selection }) {
                StyleDetailView(style: style)
                    .id(style.id)
            } else {
                ContentUnavailableView(
                    "No Style Selected",
                    systemImage: "text.alignleft",
                    description: Text("Choose a style from the sidebar to view or edit it.")
                )
            }
        }
        .navigationTitle("Lorem")
        .onAppear {
            if selection == nil {
                selection = model.selectedStyleID ?? model.styles.first?.id
            }
        }
    }
}
