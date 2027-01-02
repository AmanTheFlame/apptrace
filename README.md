# AppTrace — On-Device Inspector for KMP (Android & iOS) and Flutter

[![JitPack](https://jitpack.io/v/AmanTheFlame/apptrace.svg)](https://jitpack.io/#AmanTheFlame/apptrace)
[![pub.dev](https://img.shields.io/pub/v/apptrace_flutter.svg)](https://pub.dev/packages/apptrace_flutter)
[![Platform - Android](https://img.shields.io/badge/platform-Android-3DDC84.svg)](https://developer.android.com)
[![Platform - iOS](https://img.shields.io/badge/platform-iOS-000000.svg)](https://developer.apple.com/ios/)
[![Platform - Flutter](https://img.shields.io/badge/platform-Flutter-02569B.svg)](https://flutter.dev)
[![Kotlin Multiplatform](https://img.shields.io/badge/KMP-2.1.20-7F52FF.svg)](https://kotlinlang.org/docs/multiplatform.html)
[![Compose](https://img.shields.io/badge/Jetpack%20Compose-Material%203-4285F4.svg)](https://developer.android.com/jetpack/compose)
[![SwiftUI](https://img.shields.io/badge/SwiftUI-iOS%2016%2B-FA7343.svg)](https://developer.apple.com/xcode/swiftui/)

**AppTrace** is a modern, **debug-only on-device inspector** for **Kotlin Multiplatform (Android & iOS)** and **Flutter**. Think of it as an all-in-one replacement for Chucker + LeakCanary + on-device analytics/lifecycle/tools debugging — with **zero host-app code required** and **0 bytes in release builds**.

---

## Supported Ecosystems

| Platform / Framework | Tech Stack | Integration | Package Coordinates |
|---|---|---|---|
| **Android (Native)** | Kotlin 2.x + Jetpack Compose | Gradle Plugin, OkHttp Interceptor, Version Catalog | `com.github.AmanTheFlame:apptrace-android` |
| **Android (No-Op)** | Zero-Overhead Release Target | Gradle Version Catalog (`releaseImplementation`) | `com.github.AmanTheFlame:apptrace-no-op` |
| **iOS** | Swift + SwiftUI | Swift Package Manager (SPM), `URLProtocol`, Static Framework | `AppTrace` SPM Package |
| **Kotlin Multiplatform** | `commonMain` + `androidMain` + `iosMain` | KMP Source Sets (`:core:common`, `:domain`, `:data`) | `com.github.AmanTheFlame:apptrace-kmp` |
| **Flutter** | Dart + Flutter Material/Cupertino | `pub.dev` package with HTTP & Dio interceptors | [`apptrace`](https://pub.dev/packages/apptrace) |

---

## Table of Contents

- [Why AppTrace?](#why-apptrace)
- [Features](#features)
- [Getting Started — Android](#getting-started--android)
  - [Version Catalog (`libs.versions.toml`)](#version-catalog-libsversionstoml)
  - [Build Configuration (`build.gradle.kts`)](#build-configuration-buildgradlekts)
  - [Zero Bytes in Release (Debug-Only)](#zero-bytes-in-release-debug-only)
- [Getting Started — iOS (Swift & SwiftUI)](#getting-started--ios-swift--swiftui)
  - [Swift Package Manager (SPM)](#swift-package-manager-spm)
  - [SwiftUI Entry Point](#swiftui-entry-point)
- [Getting Started — Flutter](#getting-started--flutter)
  - [pubspec.yaml Setup](#pubspecyaml-setup)
  - [Flutter Entry Point](#flutter-entry-point)
- [Zero-Host-Code Auto-Instrumentation](#zero-host-code-auto-instrumentation)
- [Device Studio](#device-studio)
- [Configuration & Behavior Matrix](#configuration--behavior-matrix)
- [Privacy, Encryption & Release Safety](#privacy-encryption--release-safety)
- [Public API Cheatsheet](#public-api-cheatsheet)
- [Requirements](#requirements)
- [Build & Verify](#build--verify)

---

## Why AppTrace?

| Capability | AppTrace | Typical HTTP Inspector |
|---|---|---|
| Network Traffic Inspection (Android & iOS) | Zero-code plugin, OkHttp / `URLProtocol` / Dio | Manual interceptor |
| Analytics events (Firebase, Mixpanel, Amplitude, Segment, AppsFlyer, CleverTap, Braze, MoEngage) | **Auto-captured** (10 SDKs) | Not included |
| Crashes & ANRs / Hangs with stack trace + live threads | **Built-in** | Not included |
| API Mocking (method/path, status, delay, JSON, Base64 binary) | **Built-in** | Not included |
| Replay & Edit any captured request | **Built-in** | Usually limited |
| Network Throttling (`4G`, `Slow 3G`, `3s Lag`, `500`, `Offline`) | **Built-in** | Not included |
| Room / SQLite, SharedPreferences & UserDefaults browser | **Built-in** | Separate tool |
| Logcat / OSLog Console, Memory Leaks & Heap Profiler | **Built-in** | Separate tools |
| Screen Lifecycle & Recomposition tracking | **Built-in** | Not included |
| OS Floating Bubble with API / Event / Crash badges | **Built-in** | Notification only |
| Release APK / IPA size | **0 bytes (Debug-only)** | Small no-op |

---

## Features

### Activity Feed
- Unified timeline for **HTTP**, **Crashes**, **ANRs / Hangs**, and **Events** with slideable tabs.
- **Conditional source filter chips** in **Events** (appears automatically when 2+ sources exist, e.g., `Firebase Analytics`, `Mixpanel`, `Amplitude`).
- **HTTP method filter chips** (`ALL`, `GET`, `POST`, `PUT`, `DELETE`, `PATCH`, etc.) with live counts.
- **Per-category expandable grouping** controlled individually from **Settings → Grouping**:
  - API Endpoints (`METHOD + normalized path`), Events, Crashes, ANRs, Mock Rules, Lifecycle Screens, Compose Recompositions, Memory Leaks, Logcat.

### Network Detail, Replay & Export
- Lazy disk-backed body storage for smooth scrolling on multi-MB JSON.
- Collapsible **JSON Tree viewer** with automatic background pagination, search highlighting, and copy.
- **Replay & Edit Request** tab with editable method, URL, headers, and body.
- **Direct topbar Share & Copy** as formatted text, **cURL**, `.txt`, or **`.har`** (Chrome DevTools / Charles).
- Optional **Redact Sensitive Headers** toggle in Settings (`Authorization`, `Cookie`, API keys).

### Smart Event, Crash & ANR Detail
- **Dynamic tabs:** `CRASH` & `ANR` show `Summary`, `Stack Trace` (`All Frames` / `App Only`), and `Threads`.
- **Automatic payload formatting:** valid JSON opens in JSON Tree viewer; key-value payloads render as clean **Properties** rows.

### API Mock Engine
- Match by HTTP method & path pattern, override status code, delay (`ms`), headers, JSON response body, or Base64 binary mock payloads.
- Prefill rules directly from captured network responses or file imports.

### Database & SharedPreferences / UserDefaults Inspector
- Auto-discovers local SQLite, Room, SharedPreferences, DataStore, and UserDefaults files.
- Column search, type badges, row viewer, and clear-table actions with confirmation sheets.

### Persistent Notification & OS Floating Bubble
- Live **notification shade summary** on Android.
- **OS Floating Bubble** with vector badges:
  - **Amber `⚡`:** live Event count
  - **Blue `↕`:** live API call count
  - **Red `bug_report`:** live Crash / ANR / Leak count

---

## Getting Started — Android

AppTrace **auto-initializes** in debug builds via ContentProvider — no `Application.onCreate()` setup required.

### Version Catalog (`libs.versions.toml`)

```toml
[versions]
apptrace = "0.0.1"

[plugins]
apptrace-compose = { id = "com.apptrace.compose-tracker", version.ref = "apptrace" }

[libraries]
# Standard JitPack / Maven Central Coordinates
apptrace-debug = { group = "com.github.AmanTheFlame", name = "apptrace-android", version.ref = "apptrace" }
apptrace-noop = { group = "com.github.AmanTheFlame", name = "apptrace-no-op", version.ref = "apptrace" }

# Alternative Multi-Module JitPack Notation:
# group = "com.github.AmanTheFlame.apptrace", name = "apptrace-android"
```

### Build Configuration (`app/build.gradle.kts`)

```kotlin
plugins {
    alias(libs.plugins.apptrace.compose)
}

dependencies {
    debugImplementation(libs.apptrace.debug)
    releaseImplementation(libs.apptrace.noop)
}
```

### Zero Bytes in Release (Debug-Only)

Using `debugImplementation(libs.apptrace.debug)` + `releaseImplementation(libs.apptrace.noop)` ensures **0 bytes of inspector UI, 0 permissions, and 0 memory overhead** ship in release APKs.

---

## Getting Started — iOS (Swift & SwiftUI)

### Swift Package Manager (SPM)

Add the AppTrace package dependency to your `Package.swift` or Xcode project:

```swift
dependencies: [
    .package(url: "https://github.com/AmanTheFlame/apptrace.git", exact: "0.0.1")
]
```

### SwiftUI Entry Point

In your iOS `AppTraceApp.swift` or `ContentView.swift`:

```swift
import SwiftUI
import AppTrace

@main
struct AppTraceSampleApp: App {
    init() {
        // Internal #if DEBUG guard ensures zero overhead in release builds automatically
        AppTrace.start()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .appTraceOverlay()
        }
    }
}
```

---

## Getting Started — Flutter

AppTrace is published as **[`apptrace`](https://pub.dev/packages/apptrace)** on **pub.dev**.

### pubspec.yaml Setup

```yaml
dependencies:
  apptrace: ^0.0.1
```

### Flutter Entry Point

```dart
import 'package:flutter/material.dart';
import 'package:apptrace/apptrace.dart';

void main() {
  AppTrace.start(
    config: AppTraceConfig(enabled: true),
  );

  runApp(
    AppTraceOverlay(
      child: MyApp(),
    ),
  );
}
```

For Dio & HTTP client interceptors in Flutter:

```dart
// Dio
dio.interceptors.add(AppTraceDioInterceptor());

// Standard HTTP client
final client = AppTraceHttpClient();
```

---

## Device Studio

- **Logcat / OSLog Console** — live host-app logs with OS/OEM noise filtered out.
- **Leaks** — destroyed Activity / ViewController retention warnings with GC sweeps and **💡 How to Fix** cards.
- **Profiler** — live FPS, jank, JVM/native heap, and thread count.
- **Screens** — slideable **Lifecycle** (`ACT` / `FRG` / `SCR` transitions) + **Compose / SwiftUI** evaluations.
- **Tools** — Device Info, Deeplink Launcher, File Browser, Background Jobs, and Shareable Bug Snapshots (`.md`).

---

## Public API Cheatsheet

### Kotlin (Android & KMP)
```kotlin
AppTrace.openInspector(context)
AppTrace.openAsBubble(context)

AppTrace.logEvent(title = "Checkout", subtitle = "Order #1042", meta = "Analytics")
AppTrace.logCrash(throwable)
AppTrace.logAnr(title = "Main Thread Blocked", blockedMs = 5200L)
AppTrace.addMockRule(rule)
AppTrace.clearDbTable(name = "users")
```

### Swift (iOS)
```swift
AppTrace.start()
AppTrace.openInspector()
AppTrace.showFloatingBubble()

AppTrace.logEvent(title: "Checkout", subtitle: "Order #1042", meta: "Analytics")
AppTrace.logCrash(error: err, subtitle: "CheckoutScreen")
AppTrace.addMockRule(rule)
```

### Dart (Flutter)
```dart
AppTrace.start();
AppTrace.openInspector(context);

AppTrace.logEvent(title: 'Checkout', subtitle: 'Order #1042');
AppTrace.logCrash(exception, stackTrace: stack);
```

---

## Requirements

- **Android:** `minSdk 24+`, `compileSdk 35`, Java 17, Kotlin 2.x
- **iOS:** `iOS 16.0+`, Xcode 15+ / 16+, Swift 5.9 / 6.0
- **Flutter:** Flutter 3.x, Dart 3.x

---

## Author & Maintainer

Maintained and developed by **Amanullah Sarker** ([@AmanTheFlame](https://github.com/AmanTheFlame)).

- **GitHub:** [github.com/AmanTheFlame/apptrace](https://github.com/AmanTheFlame/apptrace)
- **Flutter Package:** [pub.dev/packages/apptrace](https://pub.dev/packages/apptrace)
- **Flutter GitHub Repository:** [github.com/AmanTheFlame/apptrace-flutter](https://github.com/AmanTheFlame/apptrace-flutter)

---

## Build & Verify

```bash
# Android & KMP
./gradlew install
./gradlew :apptrace:testDebugUnitTest :apptrace:verifyPublicApi
./gradlew :Android:assembleDebug
./gradlew :Android:assembleRelease
./gradlew :IOS:assemble

# iOS Xcode Build
xcodebuild -project IOS/AppTrace.xcodeproj -scheme AppTrace -sdk iphonesimulator build
```
