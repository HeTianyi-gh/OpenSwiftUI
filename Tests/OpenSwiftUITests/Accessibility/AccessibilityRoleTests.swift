// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import AppKit
@testable import OpenSwiftUI
import OpenSwiftUITestsSupport
import Testing

@MainActor
@Suite(.tags(.aigc))
struct AccessibilityRoleTests {
    private var box: some View {
        Color.red.frame(width: 40, height: 20)
    }

    private func element(_ content: some View) throws -> NSAccessibilityElement {
        _ = NSApplication.shared
        let frame = CGRect(x: 0, y: 0, width: 200, height: 100)
        let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        let host = NSHostingView(rootView: content)
        host.frame = frame
        window.contentView = host
        defer { window.close() }
        host.layoutSubtreeIfNeeded()
        let elements = (host.accessibilityChildren() ?? []).compactMap { $0 as? NSAccessibilityElement }
        #expect(elements.count == 1)
        return try #require(elements.first)
    }

    @Test
    func theElementHasTheRoleThatWasSet() throws {
        #expect(try element(box.accessibilityLabel("Go")).accessibilityRole() == .group)
        #expect(try element(box.accessibilityLabel("Go").accessibilityRole(.button)).accessibilityRole() == .button)
    }

    @Test
    func aRoleAloneMakesAnElement() throws {
        let element = try element(box.accessibilityAddTraits([]).accessibilityRole(.button))
        #expect(element.accessibilityRole() == .button)
    }

    @Test
    func mergingKeepsTheRoleAndPrefersTheOuterOne() {
        var inner = AccessibilityAttachment(label: .verbatim("l"))
        inner.role = .button
        var outer = AccessibilityAttachment(hint: .verbatim("h"))
        #expect(inner.overridden(by: outer).role == .button)
        outer.role = .link
        #expect(inner.overridden(by: outer).role == .link)
    }
}
#endif
