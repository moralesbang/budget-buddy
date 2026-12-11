//
//  Theme.swift
//  Budget Buddy
//

import SwiftUI

enum Theme {
    static let ink = Color.primary
    static let muted = Color.secondary
    static let paper = adaptive(light: 0xF5F5EF, dark: 0x101918)
    static let surface = adaptive(light: 0xFFFFFF, dark: 0x1B2826)
    static let keyFill = adaptive(light: 0xE8EEE8, dark: 0x263C36)
    static let accent = adaptive(light: 0x185A4A, dark: 0xAEDFC2)
    static let onAccent = adaptive(light: 0xFFFFFF, dark: 0x16362E)
    static let hairline = Color.primary.opacity(0.12)

    static let summaryTop = rgb(0x173A32)
    static let summaryBottom = rgb(0x0E2924)
    static let summaryInk = rgb(0xF4FBF1)
    static let summaryMuted = rgb(0xB0CEC2)
    static let chartAccent = rgb(0xDBF4AF)
    static let chartBar = rgb(0x74A38D)

    static let horizontalPadding: CGFloat = 20
    static let cardRadius: CGFloat = 24
    static let contentWidth: CGFloat = 540
    static let feedbackAnimation = Animation.snappy(duration: 0.24)

    private static func rgb(_ hex: UInt32) -> Color {
        Color(uiColor: uiColor(hex))
    }

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { uiColor($0.userInterfaceStyle == .dark ? dark : light) })
    }

    private static func uiColor(_ hex: UInt32) -> UIColor {
        UIColor(
            red: CGFloat((hex >> 16) & 255) / 255,
            green: CGFloat((hex >> 8) & 255) / 255,
            blue: CGFloat(hex & 255) / 255,
            alpha: 1
        )
    }
}

extension View {
    func budgetCard() -> some View {
        background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.cardRadius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cardRadius)
                    .strokeBorder(Theme.hairline)
                    .allowsHitTesting(false)
            }
    }
}

struct ActionButtonStyle: ButtonStyle {
    var isPrimary: Bool

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(isPrimary ? Theme.onAccent : Theme.accent)
            .background(
                isPrimary ? Theme.accent : Theme.surface,
                in: RoundedRectangle(cornerRadius: 16)
            )
            .overlay {
                if !isPrimary {
                    RoundedRectangle(cornerRadius: 16)
                        .strokeBorder(Theme.hairline)
                }
            }
            .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.4)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(reduceMotion ? nil : Theme.feedbackAnimation, value: configuration.isPressed)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: isEnabled)
    }
}

struct KeypadKeyStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title2.weight(.medium).monospacedDigit())
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.vertical, 3)
            .foregroundStyle(Theme.ink)
            .background(
                Theme.keyFill.opacity(configuration.isPressed ? 0.5 : 1),
                in: RoundedRectangle(cornerRadius: 14)
            )
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.94 : 1)
            .animation(reduceMotion ? nil : Theme.feedbackAnimation, value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == ActionButtonStyle {
    static var primary: ActionButtonStyle { ActionButtonStyle(isPrimary: true) }
    static var secondary: ActionButtonStyle { ActionButtonStyle(isPrimary: false) }
}
