// Copyright (C) 2026 Darling contributors

import Foundation
import OpenSwiftUICore
import Testing

@MainActor
struct ShaderTests {
    private let url = URL(fileURLWithPath: "/nonexistent/shaders.metallib")

    @Test
    func libraryMemberIsTheFunctionOfThatName() {
        let library = ShaderLibrary(url: url)
        let function = library.ripple
        #expect(function.name == "ripple")
        #expect(function.library == library)
    }

    @Test
    func librariesOfOneURLAreDifferent() {
        #expect(ShaderLibrary(url: url) != ShaderLibrary(url: url))
    }

    @Test
    func callBindsTheArguments() {
        let shader = ShaderLibrary(url: url).ripple(
            .float(1.0), .float3(1.0, 2.0, 3.0), .float4(1.0, 2.0, 3.0, 4.0), .floatArray([1, 2])
        )
        #expect(shader.function.name == "ripple")
        #expect(shader.arguments == [._float(1), ._float3(1, 2, 3), ._float4(1, 2, 3, 4), .floatArray([1, 2])])
    }

    @Test
    func shadersCompareTheirFunctionAndArguments() {
        let library = ShaderLibrary(url: url)
        #expect(library.ripple(.float(1.0)) == library.ripple(.float(1.0)))
        #expect(library.ripple(.float(1.0)) != library.ripple(.float(2.0)))
        #expect(library.ripple() != library.wave())
    }

    @Test
    func compileThrowsAnErrorThatNamesTheFunction() async {
        do {
            try await ShaderLibrary(url: url).ripple().compile(as: .layerEffect)
            Issue.record("Expected an error")
        } catch {
            #expect(error.localizedDescription.contains("ripple"))
        }
    }

    // Pins the QUIRK in ShaderLayerEffect.effectValue(size:).
    @Test
    func enabledLayerEffectDrawsNothing() {
        guard case let .opacity(opacity) = ShaderLayerEffect(isEnabled: true).effectValue(size: .zero) else {
            Issue.record("Expected an opacity")
            return
        }
        #expect(opacity == 0)
    }

    @Test
    func disabledLayerEffectIsTheIdentity() {
        guard case .identity = ShaderLayerEffect(isEnabled: false).effectValue(size: .zero) else {
            Issue.record("Expected the identity")
            return
        }
    }
}
