//
//  MenuButtonStyle.swift
//  OpenSwiftUI

#if os(macOS)
public import OpenSwiftUICore

/// A specification for the appearance and interaction of a menu button.
@available(OpenSwiftUI_v1_0, *)
@available(macOS, deprecated: 100000.0, message: "Use `MenuStyle` instead.")
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public protocol MenuButtonStyle {}

/// The default menu button style.
///
/// Stored in the environment; deprecated `MenuButton` renders through `Menu` using its active menu style.
@available(OpenSwiftUI_v1_0, *)
@available(macOS, deprecated: 100000.0, message: "Use `DefaultMenuStyle` instead.")
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct DefaultMenuButtonStyle: MenuButtonStyle {
    public init() {}
}

@available(*, unavailable)
extension DefaultMenuButtonStyle: Sendable {}

/// A menu button style that displays a pull-down menu button.
///
/// Stored in the environment; deprecated `MenuButton` renders through `Menu` using its active menu style.
@available(OpenSwiftUI_v1_0, *)
@available(macOS, deprecated: 100000.0, message: "Use `MenuStyle` instead.")
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct PullDownMenuButtonStyle: MenuButtonStyle {
    public init() {}
}

@available(*, unavailable)
extension PullDownMenuButtonStyle: Sendable {}

@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
private struct MenuButtonStyleKey: EnvironmentKey {
    static var defaultValue: any MenuButtonStyle { DefaultMenuButtonStyle() }
}

@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension EnvironmentValues {
    var menuButtonStyle: any MenuButtonStyle {
        get { self[MenuButtonStyleKey.self] }
        set { self[MenuButtonStyleKey.self] = newValue }
    }
}

@available(OpenSwiftUI_v1_0, *)
@available(macOS, deprecated: 100000.0, message: "Use `menuStyle(_:)` instead.")
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension View {
    /// Sets the style for menu buttons within this view.
    nonisolated public func menuButtonStyle<S: MenuButtonStyle>(_ style: S) -> some View {
        environment(\.menuButtonStyle, style)
    }
}
#endif
