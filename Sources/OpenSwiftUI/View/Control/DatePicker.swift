// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
import AppKit
#endif
public import Foundation
public import OpenSwiftUICore

/// The parts of a date that a date picker shows.
@available(OpenSwiftUI_v1_0, *)
public struct DatePickerComponents: OptionSet, Sendable {
    // The values are those of the elements of NSDatePicker.
    public let rawValue: UInt

    public init(rawValue: UInt) {
        self.rawValue = rawValue
    }

    /// The hour and minute, in the format of the locale.
    public static let hourAndMinute = DatePickerComponents(rawValue: 0x0C)

    /// The day, month and year, in the format of the locale.
    public static let date = DatePickerComponents(rawValue: 0xE0)
}

/// A type that specifies the appearance and interaction of all date pickers
/// within a view hierarchy.
@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
public protocol DatePickerStyle {}

/// The default date picker style.
@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
public struct DefaultDatePickerStyle: DatePickerStyle {
    public init() {}
}

@available(*, unavailable)
extension DefaultDatePickerStyle: Sendable {}

@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
extension DatePickerStyle where Self == DefaultDatePickerStyle {
    public static var automatic: DefaultDatePickerStyle { .init() }
}

/// A date picker style that displays the components in an editable field.
@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
public struct FieldDatePickerStyle: DatePickerStyle {
    public init() {}
}

@available(*, unavailable)
extension FieldDatePickerStyle: Sendable {}

@available(OpenSwiftUI_v1_0, *)
@available(iOS, unavailable)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
@available(visionOS, unavailable)
extension DatePickerStyle where Self == FieldDatePickerStyle {
    public static var field: FieldDatePickerStyle { .init() }
}

/// A date picker style that displays an interactive calendar or clock.
@available(OpenSwiftUI_v2_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
public struct GraphicalDatePickerStyle: DatePickerStyle {
    public init() {}
}

@available(*, unavailable)
extension GraphicalDatePickerStyle: Sendable {}

@available(OpenSwiftUI_v2_0, *)
@available(tvOS, unavailable)
@available(watchOS, unavailable)
extension DatePickerStyle where Self == GraphicalDatePickerStyle {
    public static var graphical: GraphicalDatePickerStyle { .init() }
}

@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
private struct DatePickerStyleKey: EnvironmentKey {
    static var defaultValue: any DatePickerStyle { DefaultDatePickerStyle() }
}

@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
extension EnvironmentValues {
    var datePickerStyle: any DatePickerStyle {
        get { self[DatePickerStyleKey.self] }
        set { self[DatePickerStyleKey.self] = newValue }
    }
}

@available(OpenSwiftUI_v1_0, *)
@available(tvOS, unavailable)
extension View {
    /// Sets the style for date pickers within this view.
    nonisolated public func datePickerStyle<S: DatePickerStyle>(_ style: S) -> some View {
        environment(\.datePickerStyle, style)
    }
}

/// A control for choosing a date.
@available(OpenSwiftUI_v1_0, *)
public nonisolated struct DatePicker<Label: View>: View {
    public typealias Components = DatePickerComponents

    @Binding private var selection: Date
    private let range: ClosedRange<Date>?
    private let components: Components
    private let label: Label

    /// Creates an instance that selects a `Date` with an unbounded range.
    nonisolated public init(
        selection: Binding<Date>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        _selection = selection
        range = nil
        components = displayedComponents
        self.label = label()
    }

    /// Creates an instance that selects a `Date` in a closed range.
    nonisolated public init(
        selection: Binding<Date>,
        in range: ClosedRange<Date>,
        displayedComponents: Components = [.hourAndMinute, .date],
        @ViewBuilder label: () -> Label
    ) {
        _selection = selection
        self.range = range
        components = displayedComponents
        self.label = label()
    }

    @MainActor
    @preconcurrency
    public var body: some View {
        #if os(macOS)
        HStack {
            if #available(OpenSwiftUI_v6_0, *) {
                TextFieldLabel(label: label)
            } else {
                label
            }
            AppKitDatePicker(selection: $selection, range: range, components: components)
        }
        #else
        label
        #endif
    }
}

@available(*, unavailable)
extension DatePicker: Sendable {}

@available(OpenSwiftUI_v1_0, *)
extension DatePicker where Label == Text {
    /// Creates a date picker with a localized title.
    nonisolated public init(
        _ titleKey: LocalizedStringKey,
        selection: Binding<Date>,
        displayedComponents: Components = [.hourAndMinute, .date]
    ) {
        self.init(selection: selection, displayedComponents: displayedComponents, label: { Text(titleKey) })
    }
}

#if os(macOS)
private func clampDate(_ date: Date, to range: ClosedRange<Date>?) -> Date {
    guard let range else { return date }
    return min(max(date, range.lowerBound), range.upperBound)
}

@available(OpenSwiftUI_v1_0, *)
private struct AppKitDatePicker: NSViewRepresentable {
    @Binding var selection: Date
    var range: ClosedRange<Date>?
    var components: DatePickerComponents

    func makeCoordinator() -> Coordinator {
        Coordinator(selection: $selection, range: range)
    }

    private func appKitStyle(for style: any DatePickerStyle) -> NSDatePicker.Style {
        if style is FieldDatePickerStyle {
            return .textField
        }
        if #available(OpenSwiftUI_v2_0, *), style is GraphicalDatePickerStyle {
            return .clockAndCalendar
        }
        return .textFieldAndStepper
    }

    func makeNSView(context: Context) -> NSDatePicker {
        let picker = NSDatePicker(frame: .zero)
        picker.datePickerStyle = appKitStyle(for: context.environment.datePickerStyle)
        picker.target = context.coordinator
        picker.action = #selector(Coordinator.dateChanged(_:))
        return picker
    }

    func updateNSView(_ picker: NSDatePicker, context: Context) {
        context.coordinator.selection = $selection
        context.coordinator.range = range
        let environment = context.environment
        let desiredStyle = appKitStyle(for: environment.datePickerStyle)
        if picker.datePickerStyle != desiredStyle {
            picker.datePickerStyle = desiredStyle
            picker.invalidateIntrinsicContentSize()
        }
        picker.datePickerElements = .init(rawValue: components.rawValue)
        if picker.minDate != range?.lowerBound || picker.maxDate != range?.upperBound {
            // Clear before assigning to avoid transient minDate > maxDate when the range shifts.
            picker.minDate = nil
            picker.maxDate = nil
            picker.minDate = range?.lowerBound
            picker.maxDate = range?.upperBound
        }
        picker.locale = environment.locale
        // Darling's date picker reads the time zone only from its calendar.
        var calendar = environment.calendar
        calendar.timeZone = environment.timeZone
        picker.calendar = calendar
        picker.timeZone = environment.timeZone
        picker.isEnabled = environment.isEnabled
        let targetDate = clampDate(selection, to: range)
        // Setting the same date again would end the editing of a part of it.
        if picker.dateValue != targetDate {
            picker.dateValue = targetDate
        }
    }

    static func dismantleNSView(_ picker: NSDatePicker, coordinator: Coordinator) {
        picker.target = nil
    }

    @MainActor
    final class Coordinator: NSObject {
        var selection: Binding<Date>
        var range: ClosedRange<Date>?

        init(selection: Binding<Date>, range: ClosedRange<Date>?) {
            self.selection = selection
            self.range = range
        }

        @objc func dateChanged(_ picker: NSDatePicker) {
            // Guard against AppKit delivering actions to a disabled control.
            guard picker.isEnabled else {
                picker.dateValue = clampDate(selection.wrappedValue, to: range)
                return
            }
            let next = clampDate(picker.dateValue, to: range)
            selection.wrappedValue = next
            // The binding may have refused or changed the date.
            let accepted = clampDate(selection.wrappedValue, to: range)
            if picker.dateValue != accepted {
                picker.dateValue = accepted
            }
        }
    }
}
#endif
