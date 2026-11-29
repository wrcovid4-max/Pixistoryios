# Pixistory for iOS and iPadOS

Native SwiftUI port of the Pixistory Android application.

## First port milestone

Implemented native device records and editing, adaptive iPad navigation, shelf view, collection analysis, Pixel Drops, device catalog, local JSON export, and saved PencilKit drawings. Native SwiftUI text fields support Scribble. Device records use SwiftData.

This is an incremental port, not yet feature-complete. Remaining Android functionality includes complete Pixel knowledge and feature discovery, attachments, upgrade history, asset-tag workflows, Ask Pixi/Gemini, Firebase authentication and cloud sync, notifications, import/backup formats, and advanced export formats. These are planned for subsequent passes. The Google Pixel-only drawing similarity feature is deliberately deferred until the existing Android functionality has been ported.

## Build

Open Pixistory.xcodeproj in Xcode 15 or later. Minimum deployment target: iOS/iPadOS 17.


## Ask Pixi API configuration

Ask Pixi uses Gemini by default and Claude when an Anthropic key is configured. Set `GEMINI_API_KEY` as an Xcode build setting or in a private, untracked xcconfig file. Optional settings: `GEMINI_MODEL`, `ANTHROPIC_API_KEY`, and `ANTHROPIC_MODEL`. Never commit API keys to this repository. Keys are sent only to their respective AI provider.
