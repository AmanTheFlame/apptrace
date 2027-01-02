library apptrace;

import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

export 'src/providers/apptrace_providers.dart';
export 'src/ui/common/apptrace_common_ui.dart';
export 'src/ui/network/network_screen.dart';
export 'src/ui/events/events_screen.dart';
export 'src/ui/mocks/mocks_screen.dart';
export 'src/ui/storage/storage_screen.dart';

/// Flutter entry point for AppTrace KMP Inspector.
class AppTrace {
  static const MethodChannel _channel = MethodChannel('com.apptrace/flutter');

  static Future<void> start({
    bool enabled = true,
    bool autoShowBubble = true,
  }) async {
    try {
      await _channel.invokeMethod('start', {
        'enabled': enabled,
        'autoShowBubble': autoShowBubble,
      });
    } on PlatformException catch (e) {
      debugPrint('AppTrace.start failed: ${e.message}');
    }
  }

  static Future<void> logEvent(String title, {String subtitle = '', String meta = 'Analytics'}) async {
    try {
      await _channel.invokeMethod('logEvent', {
        'title': title,
        'subtitle': subtitle,
        'meta': meta,
      });
    } on PlatformException catch (e) {
      debugPrint('AppTrace.logEvent failed: ${e.message}');
    }
  }

  static Future<void> logCrash(Object exception, {StackTrace? stackTrace, String subtitle = ''}) async {
    try {
      await _channel.invokeMethod('logCrash', {
        'message': exception.toString(),
        'subtitle': subtitle,
        'stackTrace': stackTrace?.toString() ?? '',
      });
    } on PlatformException catch (e) {
      debugPrint('AppTrace.logCrash failed: ${e.message}');
    }
  }

  static Future<void> openInspector() async {
    try {
      await _channel.invokeMethod('openInspector');
    } on PlatformException catch (e) {
      debugPrint('AppTrace.openInspector failed: ${e.message}');
    }
  }

  static Future<void> showFloatingBubble() async {
    try {
      await _channel.invokeMethod('showFloatingBubble');
    } on PlatformException catch (e) {
      debugPrint('AppTrace.showFloatingBubble failed: ${e.message}');
    }
  }

  static Future<void> hideFloatingBubble() async {
    try {
      await _channel.invokeMethod('hideFloatingBubble');
    } on PlatformException catch (e) {
      debugPrint('AppTrace.hideFloatingBubble failed: ${e.message}');
    }
  }
}

/// Floating bubble overlay wrapper widget for Flutter apps.
class AppTraceOverlay extends StatelessWidget {
  final Widget child;
  const AppTraceOverlay({Key? key, required this.child}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return child;
  }
}
