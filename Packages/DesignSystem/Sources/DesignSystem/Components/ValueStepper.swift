// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

import SwiftUI

/// The range a stepped value stays in, and the size of one step.
public struct StepperBounds: Sendable, Hashable {
    public let range: ClosedRange<Int>
    public let step: Int

    /// - Parameter step: The amount one press adds or takes away. It is at least 1.
    public init(_ range: ClosedRange<Int>, step: Int = 1) {
        self.range = range
        self.step = max(1, step)
    }

    /// Whether a press of minus can make `value` smaller: it is above the lower bound.
    public func canDecrement(_ value: Int) -> Bool {
        value > range.lowerBound
    }

    /// Whether a press of plus can make `value` larger: it is below the upper bound.
    public func canIncrement(_ value: Int) -> Bool {
        value < range.upperBound
    }

    /// The value one step down, never below the lower bound.
    public func decremented(_ value: Int) -> Int {
        let current = clamped(value)
        guard current > range.lowerBound else { return current }
        return current - min(step, current - range.lowerBound)
    }

    /// The value one step up, never above the upper bound.
    public func incremented(_ value: Int) -> Int {
        let current = clamped(value)
        guard current < range.upperBound else { return current }
        return current + min(step, range.upperBound - current)
    }

    /// The value moved into the range.
    public func clamped(_ value: Int) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }
}

/// A value between a minus and a plus button, on a pill-shaped track.
///
/// At the lower bound the minus button is disabled, and at the upper bound the plus button is:
/// it loses its disc and its glyph turns to the disabled colour. A stepper disabled as a whole,
/// on its own or through the row that holds it, draws its value in the disabled text colour on
/// the disabled fill, and neither button has its disc. VoiceOver reads the value as
/// one adjustable element, with the label the caller gives, so a swipe up or down changes it.
/// The buttons stay separate elements, and VoiceOver reports a disabled one as dimmed.
public struct ValueStepper: View {
    @Binding private var value: Int
    private let bounds: StepperBounds
    private let label: LocalizedStringKey

    @Environment(\.isEnabled) private var isEnabled

    /// - Parameters:
    ///   - label: What the value is, as VoiceOver reads it, such as "Daily goal".
    ///   - value: The value. A press never moves it out of `range`.
    ///   - range: The lowest and the highest value.
    ///   - step: The amount one press adds or takes away.
    public init(
        _ label: LocalizedStringKey,
        value: Binding<Int>,
        in range: ClosedRange<Int>,
        step: Int = 1
    ) {
        _value = value
        bounds = StepperBounds(range, step: step)
        self.label = label
    }

    public var body: some View {
        HStack(spacing: Tokens.Dimension.space4) {
            StepButton(glyph: .minus, label: "Decrease", isEnabled: isEnabled && bounds.canDecrement(value)) {
                value = bounds.decremented(value)
            }
            Text(value, format: .number)
                .typography(Tokens.Typography.iOSHeadline)
                .monospacedDigit()
                .lineLimit(1)
                .foregroundStyle(isEnabled ? Tokens.Theme.textPrimary : Tokens.Theme.disabledText)
                .frame(minWidth: 56)
                .accessibilityLabel(label)
                .accessibilityValue(Text(value, format: .number))
                .accessibilityAdjustableAction { direction in
                    guard isEnabled else { return }
                    switch direction {
                    case .increment: value = bounds.incremented(value)
                    case .decrement: value = bounds.decremented(value)
                    @unknown default: break
                    }
                }
            StepButton(glyph: .plus, label: "Increase", isEnabled: isEnabled && bounds.canIncrement(value)) {
                value = bounds.incremented(value)
            }
        }
        .padding(Tokens.Dimension.space4)
        .background(isEnabled ? Tokens.Theme.controlFill : Tokens.Theme.disabledFill, in: Capsule())
        .accessibilityElement(children: .contain)
    }
}

/// One side of the stepper: a 32-point disc with a glyph, which takes a touch over 44 points.
private struct StepButton: View {
    let glyph: Glyph
    let label: LocalizedStringKey
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            GlyphView(glyph, side: 14)
                .foregroundStyle(isEnabled ? Tokens.Theme.iconPrimary : Tokens.Theme.disabledText)
                .frame(width: 32, height: 32)
                .background(isEnabled ? Tokens.Theme.controlSelected : .clear, in: Circle())
                .minimumHitArea()
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .accessibilityLabel(label)
    }
}

#Preview("Light") {
    ValueStepperPreview()
        .preferredColorScheme(.light)
}

#Preview("Dark") {
    ValueStepperPreview()
        .preferredColorScheme(.dark)
}

private struct ValueStepperPreview: View {
    @State private var free = 2
    @State private var atLowerBound = 0
    @State private var atUpperBound = 7

    var body: some View {
        PreviewSurface {
            ValueStepper("Daily goal", value: $free, in: 0...7)
            ValueStepper("Daily goal", value: $atLowerBound, in: 0...7)
            ValueStepper("Daily goal", value: $atUpperBound, in: 0...7)
            ValueStepper("Daily goal", value: $free, in: 0...7)
                .disabled(true)
        }
    }
}
