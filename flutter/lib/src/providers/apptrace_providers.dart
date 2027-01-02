import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../apptrace.dart';

/// Riverpod StateNotifier for managing AppTrace Inspector UI & SDK State
class AppTraceState {
  final bool isEnabled;
  final bool isBubbleVisible;
  final bool isInspectorOpen;
  final String lastAction;

  const AppTraceState({
    this.isEnabled = true,
    this.isBubbleVisible = true,
    this.isInspectorOpen = false,
    this.lastAction = 'Initialized',
  });

  AppTraceState copyWith({
    bool? isEnabled,
    bool? isBubbleVisible,
    bool? isInspectorOpen,
    String? lastAction,
  }) {
    return AppTraceState(
      isEnabled: isEnabled ?? this.isEnabled,
      isBubbleVisible: isBubbleVisible ?? this.isBubbleVisible,
      isInspectorOpen: isInspectorOpen ?? this.isInspectorOpen,
      lastAction: lastAction ?? this.lastAction,
    );
  }
}

class AppTraceNotifier extends StateNotifier<AppTraceState> {
  AppTraceNotifier() : super(const AppTraceState());

  Future<void> start({bool enabled = true}) async {
    await AppTrace.start(enabled: enabled);
    state = state.copyWith(isEnabled: enabled, lastAction: 'Started SDK');
  }

  Future<void> openInspector() async {
    await AppTrace.openInspector();
    state = state.copyWith(isInspectorOpen: true, lastAction: 'Opened Inspector');
  }

  Future<void> toggleBubble() async {
    final next = !state.isBubbleVisible;
    if (next) {
      await AppTrace.showFloatingBubble();
    } else {
      await AppTrace.hideFloatingBubble();
    }
    state = state.copyWith(isBubbleVisible: next, lastAction: next ? 'Show Bubble' : 'Hide Bubble');
  }

  Future<void> logEvent(String title, {String subtitle = '', String meta = 'Analytics'}) async {
    await AppTrace.logEvent(title, subtitle: subtitle, meta: meta);
    state = state.copyWith(lastAction: 'Logged Event: $title');
  }
}

/// Global Riverpod Provider for AppTrace Inspector
final appTraceProvider = StateNotifierProvider<AppTraceNotifier, AppTraceState>((ref) {
  return AppTraceNotifier();
});
