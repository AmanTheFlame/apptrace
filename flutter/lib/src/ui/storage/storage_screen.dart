import 'package:flutter/material.dart';
import '../../../apptrace.dart';
import '../common/apptrace_common_ui.dart';

class StorageScreen extends StatelessWidget {
  final VoidCallback onSeedDb;

  const StorageScreen({
    Key? key,
    required this.onSeedDb,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildRow('Seed Room & SQLite DB Tables', 'Inserts users, orders, and products tables', 'SQLITE', Colors.green, onSeedDb),
        _buildRow('Write SharedPreferences / UserDefaults', 'Keys: auth_token, dark_mode, user_id', 'PREFS', Colors.blue, () {
          AppTrace.logEvent('prefs_write', subtitle: 'Keys saved in SharedPreferences / UserDefaults');
        }),
        _buildRow('Rescan Live DB & Preferences', 'AppTrace.refreshDbTables()', 'RESCAN', Colors.purple, () {
          AppTrace.logEvent('db_rescan', subtitle: 'Rescanned local databases and preferences');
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
