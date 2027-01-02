import 'package:flutter/material.dart';
import '../common/apptrace_common_ui.dart';

class MocksScreen extends StatelessWidget {
  final VoidCallback onAddMock;
  final VoidCallback onClearMocks;

  const MocksScreen({
    Key? key,
    required this.onAddMock,
    required this.onClearMocks,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildRow('Add Mock: GET /api/v2/users/profile', 'Override status 200 OK with custom JSON', '200 MOCK', Colors.green, onAddMock),
        _buildRow('Add Mock: 500 Server Error Override', 'Override status 500 with failure body', '500 MOCK', Colors.red, onAddMock),
        _buildRow('Add Mock: 3s Network Lag Delay', 'Injects 3,000ms latency to test loading UI', '3s LAG', Colors.orange, onAddMock),
        _buildRow('Clear All Active Mock Rules', 'Resets API mock engine to passthrough', 'CLEAR', Colors.grey, onClearMocks),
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
