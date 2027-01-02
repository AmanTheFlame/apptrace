import 'package:flutter/material.dart';
import '../../../apptrace.dart';
import '../common/apptrace_common_ui.dart';

class EventsScreen extends StatelessWidget {
  final Function(String title, String subtitle, String meta) onLogEvent;

  const EventsScreen({Key? key, required this.onLogEvent}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildRow('Firebase Analytics Purchase', 'Source: Firebase Analytics • revenue: \$99.99', 'FIREBASE', Colors.orange, () {
          onLogEvent('purchase', 'Order #1042 (\$99.99)', 'Firebase Analytics');
        }),
        _buildRow('Mixpanel Screen View', 'Source: Mixpanel • screen_name: Checkout', 'MIXPANEL', Colors.purple, () {
          onLogEvent('screen_view', 'CheckoutScreen', 'Mixpanel');
        }),
        _buildRow('Amplitude Signup Event', 'Source: Amplitude • plan: Pro', 'AMPLITUDE', Colors.blue, () {
          onLogEvent('signup_completed', 'User #8812 (Pro)', 'Amplitude');
        }),
        _buildRow('Segment Identify Traits', 'Source: Segment • user_id: usr_99', 'SEGMENT', Colors.green, () {
          onLogEvent('identify', 'User usr_99 (Enterprise)', 'Segment');
        }),
        _buildRow('Simulated Exception Crash Log', 'Logged safely without crashing Flutter app', 'CRASH', Colors.red, () {
          AppTrace.logCrash(Exception('Simulated Flutter Exception'), subtitle: 'HomeScreen');
        }),
      ],
    );
  }

  Widget _buildRow(String title, String subtitle, String badge, Color color, VoidCallback onTap) {
    return AppTraceCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AppTraceBadge(label: badge, color: color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            ),
            onPressed: onTap,
            child: const Text('Run', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
