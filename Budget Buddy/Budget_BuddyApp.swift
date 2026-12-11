//
//  Budget_BuddyApp.swift
//  Budget Buddy
//
//  Created by Juan Morales on 11/12/26.
//

import SwiftData
import SwiftUI

@main
struct Budget_BuddyApp: App {
    @AppStorage("hasOnboarded") private var hasOnboarded = false
    @AppStorage("showOnboardingPreview") private var showOnboardingPreview = false
    @State private var capabilities = CapabilityStatus()

    var body: some Scene {
        WindowGroup {
            Group {
                if hasOnboarded && !showOnboardingPreview {
                    HomeView()
                        .transition(.opacity)
                } else {
                    OnboardingView {
                        withAnimation(.easeInOut(duration: 0.4)) {
                            hasOnboarded = true
                            showOnboardingPreview = false
                        }
                    }
                    .transition(.opacity)
                }
            }
            .environment(capabilities)
            .tint(Theme.accent)
        }
        .modelContainer(for: Expense.self)
    }
}
