//
//  OnboardingIllustration.swift
//  Budget Buddy
//

import SwiftUI

struct OnboardingIllustration: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Image(systemName: symbol)
                .font(.system(.largeTitle, weight: .semibold))
                .foregroundStyle(Theme.chartAccent)
                .frame(width: 68, height: 68)
                .background(Theme.summaryMuted.opacity(0.13), in: RoundedRectangle(cornerRadius: 20))

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.summaryInk)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(Theme.summaryMuted)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: Theme.cardRadius)
                .fill(
                    LinearGradient(
                        colors: [Theme.summaryTop, Theme.summaryBottom],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        }
        .accessibilityElement(children: .combine)
    }
}
