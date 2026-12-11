# Budget Buddy

Budget Buddy is a native iPhone app for logging everyday expenses. Enter an expense with the keypad or say something like “I spent $20 on groceries.” Review the details before saving, then see how your spending adds up over the month.

## Demo

[![Animated preview of the spending chart and expense keypad. Open the full demo.](docs/media/budget-buddy-preview.webp)](docs/media/budget-buddy-demo.mp4)

[Open the full demo](docs/media/budget-buddy-demo.mp4) · 38 seconds · Silent MP4

The video has Spanish captions and uses a simulated transcript for voice entry.

## Why I built it

I built Budget Buddy as a personal portfolio project and a reason to get back into Xcode. I wanted to see how coding agents work on a native iOS app, where the interface, device permissions, and on-device APIs all come into play.

I vibe-coded the app in Xcode in two stages. I used **Claude Code** to build the initial app and get the core expense flow working. I used **Codex** to redesign the interface and refine the experience, including the spending dashboard and its chart.

## What you can do

- Add, edit, categorize, and delete expenses.
- Dictate an expense and review its amount, category, and other details before saving.
- Browse past months, see daily spending in an interactive chart, and review expenses grouped by day.

The app uses SwiftUI for the interface, Swift Charts for the spending chart, and SwiftData to store expenses locally. Apple’s Speech framework transcribes voice entries on the device. The app uses Foundation Models to interpret the transcript when available and falls back to rule-based parsing.

## Run it locally

1. Clone the repository and open `Budget Buddy.xcodeproj` in Xcode 27 or later.
2. Select the **Budget Buddy** scheme and an iPhone simulator running iOS 27 or later.
3. Press **Command-R** to run the app or **Command-U** to run its tests.

To try voice entry, run the app on a compatible iPhone and grant microphone access. For a device build, select your own development team under **Signing & Capabilities**. The keypad works independently of voice entry.
