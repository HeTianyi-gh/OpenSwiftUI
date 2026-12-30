//
//  FileImporterTests.swift
//  OpenSwiftUITests

#if os(macOS)
import AppKit
import Foundation
@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing
import UniformTypeIdentifiers

@MainActor
private func anchorView(in view: NSView) -> FileImporterAnchorView? {
    (view as? FileImporterAnchorView) ?? view.subviews.lazy.compactMap { anchorView(in: $0) }.first
}

@MainActor
@Suite(.tags(.aigc))
struct FileImporterTests {
    private func makeHost(
        isPresented: Binding<Bool>,
        types: [UTType],
        multi: Bool,
        onCompletion: @escaping (Result<[URL], any Error>) -> Void
    ) -> (NSWindow, NSHostingView<AnyView>) {
        _ = NSApplication.shared
        let view = AnyView(
            Text("Import").fileImporter(
                isPresented: isPresented,
                allowedContentTypes: types,
                allowsMultipleSelection: multi,
                onCompletion: onCompletion
            )
        )
        let host = NSHostingView(rootView: view)
        let window = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 200, height: 100),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        return (window, host)
    }

    @Test
    func fileImporterConfiguresPanelAndDeliversSelectedURLs() async throws {
        var isPresented = false
        var received: Result<[URL], any Error>?
        let expected = [URL(fileURLWithPath: "/tmp/a.txt"), URL(fileURLWithPath: "/tmp/b.txt")]
        let binding = Binding(get: { isPresented }, set: { isPresented = $0 })
        let (window, host) = makeHost(isPresented: binding, types: [.plainText, .folder], multi: true) {
            received = $0
        }
        defer { window.close() }

        let anchor = try #require(anchorView(in: host))
        var seenMulti = false
        var seenDirs = false
        var seenFiles = false
        var completions = 0
        anchor.presenter = { panel, answer in
            seenMulti = panel.allowsMultipleSelection
            seenDirs = panel.canChooseDirectories
            seenFiles = panel.canChooseFiles
            answer(.OK, expected)
            // Duplicate answer must be ignored.
            answer(.OK, [])
        }

        isPresented = true
        host.rootView = AnyView(
            Text("Import").fileImporter(
                isPresented: binding,
                allowedContentTypes: [.plainText, .folder],
                allowsMultipleSelection: true
            ) {
                received = $0
                completions += 1
            }
        )
        host.layoutSubtreeIfNeeded()
        try await Task.sleep(nanoseconds: 50_000_000)

        #expect(seenMulti)
        #expect(seenDirs)
        #expect(seenFiles)
        #expect(completions == 1)
        #expect(!isPresented)
        guard case let .success(urls) = received else {
            Issue.record("expected .success, got \(String(describing: received))")
            return
        }
        #expect(urls == expected)
    }

    @Test
    func directoryOnlyAndCancelRespectSelectionRules() async throws {
        var isPresented = false
        var called = false
        let binding = Binding(get: { isPresented }, set: { isPresented = $0 })
        let (window, host) = makeHost(isPresented: binding, types: [.directory], multi: false) { _ in
            called = true
        }
        defer { window.close() }

        let anchor = try #require(anchorView(in: host))
        var seenMulti = true
        var seenDirs = false
        var seenFiles = true
        anchor.presenter = { panel, answer in
            seenMulti = panel.allowsMultipleSelection
            seenDirs = panel.canChooseDirectories
            seenFiles = panel.canChooseFiles
            answer(.cancel, [])
        }

        isPresented = true
        host.rootView = AnyView(
            Text("Import").fileImporter(
                isPresented: binding,
                allowedContentTypes: [.directory],
                allowsMultipleSelection: false
            ) { _ in called = true }
        )
        host.layoutSubtreeIfNeeded()
        try await Task.sleep(nanoseconds: 50_000_000)

        #expect(!seenMulti)
        #expect(seenDirs)
        #expect(!seenFiles)
        #expect(!isPresented)
        #expect(!called)
    }
}
#endif
