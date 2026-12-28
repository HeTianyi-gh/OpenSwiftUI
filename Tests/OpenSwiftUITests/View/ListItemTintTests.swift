//
//  ListItemTintTests.swift
//  OpenSwiftUITests

import Foundation
@testable import OpenSwiftUI
import OpenSwiftUICore
import Testing

#if os(macOS)
import AppKit

@MainActor
private final class IdentityTracker {
    var makeCount = 0
    var view: NSView?
    var stateValue = 0
    var tintColors: [String: Color?] = [:]
    var symbolColors: [String: Color?] = [:]
}

private struct IdentityMarker: NSViewRepresentable {
    let tracker: IdentityTracker

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        tracker.makeCount += 1
        tracker.view = view
        return view
    }

    func updateNSView(_ view: NSView, context: Context) {}
}

@available(macOS 12.0, *)
private struct TintProbe: View {
    let id: String
    let tracker: IdentityTracker
    @Environment(\.tintColor) private var tintColor

    var body: some View {
        tracker.tintColors[id] = tintColor
        return Text(verbatim: id)
    }
}

/// A label whose symbol and title record their colors.
@available(macOS 12.0, *)
private struct ProbeLabel: View {
    struct Part: View {
        let id: String
        let tracker: IdentityTracker
        @Environment(\.self) private var environment

        var body: some View {
            tracker.symbolColors[id] = environment.foregroundStyle?.fallbackColor(in: environment)
            return Color.clear.frame(width: 10, height: 10)
        }
    }

    let id: String
    let tracker: IdentityTracker

    var body: some View {
        Label { Part(id: "\(id) title", tracker: tracker) } icon: { Part(id: id, tracker: tracker) }
    }
}

@available(macOS 12.0, *)
private struct StatefulTintedRow: View {
    let tracker: IdentityTracker
    let onReady: (@escaping (Int) -> Void) -> Void
    @State private var value = 42

    var body: some View {
        tracker.stateValue = value
        return IdentityMarker(tracker: tracker)
            .frame(width: 20, height: 20)
            .background(ProbeLabel(id: "toggle", tracker: tracker))
            .onAppear {
                onReady { value = $0 }
            }
    }
}

@available(macOS 12.0, *)
private struct ToggleTintList: View {
    let tracker: IdentityTracker
    let onReady: (@escaping (ListItemTint?) -> Void, @escaping (Int) -> Void) -> Void
    @State private var itemTint: ListItemTint? = nil

    var body: some View {
        List {
            StatefulTintedRow(tracker: tracker) { setter in
                onReady({ itemTint = $0 }, setter)
            }
            .listItemTint(itemTint)
        }
    }
}

@MainActor
private func settle(in view: NSView, until condition: () -> Bool) {
    let end = Date().addingTimeInterval(3)
    while !condition() && Date() < end {
        view.layoutSubtreeIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.02))
    }
}

@MainActor
private func withHosted<Content: View>(
    _ content: Content,
    height: CGFloat = 200,
    check: (NSWindow, NSHostingView<Content>) throws -> Void
) throws {
    _ = NSApplication.shared
    let frame = CGRect(x: 0, y: 0, width: 240, height: height)
    let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    let host = NSHostingView(rootView: content)
    host.frame = frame
    window.contentView = host
    defer { window.close() }
    try check(window, host)
}
#endif

@MainActor
@Suite(.serialized)
struct ListItemTintTests {
    @Test
    func factoriesAndTraitDefault() {
        #expect(ListItemTint.fixed(.red).storage == .fixed(.red))
        #expect(ListItemTint.preferred(.blue).storage == .preferred(.blue))
        #expect(ListItemTint.monochrome.storage == .monochrome)
        #expect(ListItemTintTraitKey.defaultValue == nil)
    }

    @Test
    func listItemTintWritesTrait() throws {
        let preferred = Text("Row").listItemTint(.preferred(.green))
        let preferredModifier = try #require(
            preferred as? ModifiedContent<Text, _TraitWritingModifier<ListItemTintTraitKey>>
        )
        #expect(preferredModifier.modifier.value?.storage == .preferred(.green))

        let colorView = Text("Row").listItemTint(.orange)
        let colorModifier = try #require(
            colorView as? ModifiedContent<Text, _TraitWritingModifier<ListItemTintTraitKey>>
        )
        #expect(colorModifier.modifier.value?.storage == .fixed(.orange))

        let clearedView = Text("Row").listItemTint(nil as ListItemTint?)
        let clearedModifier = try #require(
            clearedView as? ModifiedContent<Text, _TraitWritingModifier<ListItemTintTraitKey>>
        )
        #expect(clearedModifier.modifier.value == nil)
    }

    #if os(macOS)
    // The colors were observed on macOS 26.7.3.
    @Test
    func symbolColorsFollowTheStyleOfTheList() {
        func color(_ tint: ListItemTint?, sidebar: Bool = false, prominent: Bool = false) -> Color {
            ListSymbolColor(itemTint: tint, isSidebar: sidebar, isProminent: prominent).color
        }
        #expect(color(.fixed(.red)) == .red)
        #expect(color(.preferred(.red)) == .red)
        #expect(color(.monochrome) == .secondary)
        #expect(color(nil) == Color(NSColor.controlAccentColor))
        for tint in [ListItemTint.fixed(.red), .preferred(.red), .monochrome, nil] {
            #expect(color(tint, prominent: true) == .primary)
        }
        for prominent in [false, true] {
            #expect(color(.fixed(.red), sidebar: true, prominent: prominent) == .red)
            for tint in [ListItemTint.preferred(.red), .monochrome, nil] {
                #expect(color(tint, sidebar: true, prominent: prominent) == .primary)
            }
        }
    }

    @Test(arguments: [false, true])
    @available(macOS 12.0, *)
    func itemTintColorsOnlyTheSymbolOfALabel(isSidebar: Bool) throws {
        let tracker = IdentityTracker()
        let accent = Color(NSColor.controlAccentColor)
        let list = List {
            ProbeLabel(id: "plain", tracker: tracker)
            ProbeLabel(id: "fixed", tracker: tracker).listItemTint(.fixed(.red))
            ProbeLabel(id: "outer", tracker: tracker).listItemTint(.purple).listItemTint(.orange)
            ProbeLabel(id: "own", tracker: tracker).foregroundStyle(.blue)
            ProbeLabel(id: "own and fixed", tracker: tracker).foregroundStyle(.blue).listItemTint(.fixed(.red))
            ProbeLabel(id: "explicit style", tracker: tracker).labelStyle(.titleAndIcon).listItemTint(.fixed(.red))
            VStack { TintProbe(id: "stack", tracker: tracker) }.listItemTint(.fixed(.red))
        }
        .tint(.green)
        let view = Group { if isSidebar { list.listStyle(.sidebar) } else { list.listStyle(.plain) } }
        try withHosted(view, height: 400) { _, host in
            settle(in: host) { tracker.symbolColors.count == 12 && tracker.tintColors.count == 1 }
            #expect(tracker.symbolColors["plain"] == .some(isSidebar ? .primary : accent))
            #expect(tracker.symbolColors["fixed"] == .some(.red))
            #expect(tracker.symbolColors["outer"] == .some(.purple))
            #expect(tracker.symbolColors["own"] == .some(isSidebar ? .primary : .blue))
            #expect(tracker.symbolColors["own and fixed"] == .some(isSidebar ? .red : .blue))
            #expect(tracker.symbolColors["explicit style"] == .some(nil))
            #expect(tracker.symbolColors["fixed title"] == .some(nil))
            #expect(tracker.symbolColors["own title"] == .some(.blue))
            // The tint of the row stays the one of the list.
            #expect(tracker.tintColors["stack"] == .some(.green))
        }
    }

    @Test
    @available(macOS 12.0, *)
    func aLabelOutsideAListKeepsItsColor() throws {
        let tracker = IdentityTracker()
        try withHosted(ProbeLabel(id: "label", tracker: tracker).listItemTint(.fixed(.red))) { _, host in
            settle(in: host) { tracker.symbolColors.count == 2 }
            #expect(tracker.symbolColors["label"] == .some(nil))
        }
    }

    @Test
    @available(macOS 12.0, *)
    func togglingListItemTintPreservesRowIdentity() throws {
        let tracker = IdentityTracker()
        var setTint: ((ListItemTint?) -> Void)?
        var setRowValue: ((Int) -> Void)?
        let view = ToggleTintList(tracker: tracker) { tintSetter, valueSetter in
            setTint = tintSetter
            setRowValue = valueSetter
        }

        try withHosted(view) { _, host in
            settle(in: host) {
                tracker.makeCount == 1 && setTint != nil && setRowValue != nil && tracker.symbolColors["toggle"] == .some(Color(NSColor.controlAccentColor))
            }
            let initialView = try #require(tracker.view)
            #expect(tracker.makeCount == 1)
            #expect(tracker.stateValue == 42)
            #expect(tracker.symbolColors["toggle"] == .some(Color(NSColor.controlAccentColor)))

            setRowValue?(99)
            settle(in: host) { tracker.stateValue == 99 }
            #expect(tracker.stateValue == 99)

            setTint?(.fixed(.red))
            settle(in: host) { tracker.symbolColors["toggle"] == .some(.red) }
            #expect(tracker.symbolColors["toggle"] == .some(.red))
            #expect(tracker.makeCount == 1)
            #expect(tracker.view === initialView)
            #expect(tracker.stateValue == 99)

            setTint?(nil)
            settle(in: host) { tracker.symbolColors["toggle"] == .some(Color(NSColor.controlAccentColor)) }
            #expect(tracker.symbolColors["toggle"] == .some(Color(NSColor.controlAccentColor)))
            #expect(tracker.makeCount == 1)
            #expect(tracker.view === initialView)
            #expect(tracker.stateValue == 99)
        }
    }
    #endif
}
