// Copyright (C) 2026 Lubos Dolezel

#if os(macOS)
public import OpenSwiftUICore

@available(OpenSwiftUI_v5_0, *)
extension View {
    /// STUB: the behavior is not documented; the sidebar stays as it was.
    public nonisolated func fixedSidebar(_ fixed: Bool) -> some View {
        if fixed {
            Log.runtimeIssues("fixedSidebar(_:) isn't supported yet")
        }
        return self
    }
}
#endif
