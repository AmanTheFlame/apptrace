# apptrace

A debug-only, on-device inspector for Flutter apps. It captures network traffic, events, crashes, and lets you mock API responses, all from a floating bubble and an in-app inspector. It wraps the native AppTrace SDKs for Android and iOS.

Nothing is included in release builds.

## Features

- Network traffic inspector (REST, GraphQL, gRPC, and more)
- Event logging and crash logging
- API mock engine (override status codes, latency, and payloads)
- Floating bubble and inspector overlay
- Riverpod provider (`appTraceProvider`) for reactive UI

## Installation

```yaml
dependencies:
  apptrace: ^0.0.1
```

Or use the git ref:

```yaml
dependencies:
  apptrace:
    git:
      url: https://github.com/AmanTheFlame/apptrace.git
      ref: 0.0.1
      path: flutter
```

## Usage

```dart
import 'package:apptrace/apptrace.dart';

void main() async {
  await AppTrace.start();
  AppTrace.logEvent('app_open');
  runApp(const MyApp());
}

// Open the inspector from anywhere
AppTrace.openInspector();
AppTrace.showFloatingBubble();
```

Wrap your app with `AppTraceOverlay` to show the floating bubble on top of your UI.

## Platform support

- Android: minSdk 24
- iOS: iOS 16+

## License

MIT. See [LICENSE](LICENSE).
