import 'package:flutter/material.dart';
import '../common/apptrace_common_ui.dart';

class NetworkScreen extends StatelessWidget {
  final Function(String title, String subtitle, String meta) onLogEvent;

  const NetworkScreen({Key? key, required this.onLogEvent}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _buildRow('REST GET 200 Profile', '/api/v2/users/profile • JSON Tree & Table', 'GET', Colors.green, () {
          onLogEvent('network_get', '/api/v2/users/profile', 'HTTP GET 200');
        }),
        _buildRow('REST POST 201 Checkout Order', '/api/v2/orders/checkout • cURL & Headers', 'POST', Colors.blue, () {
          onLogEvent('network_post', '/api/v2/orders/checkout', 'HTTP POST 201');
        }),
        _buildRow('GraphQL Query & Mutation', '/graphql/query • operationName + variables', 'GRAPHQL', Colors.purple, () {
          onLogEvent('graphql_query', 'query GetUser { user { id name } }', 'GraphQL');
        }),
        _buildRow('Binary PNG & PDF Download', '/api/v2/media/invoice.pdf • application/pdf', 'BINARY', Colors.orange, () {
          onLogEvent('binary_pdf', '/api/v2/media/invoice.pdf', 'application/pdf');
        }),
        _buildRow('HTTP 500 Internal Error', '/api/v2/auth/refresh • Error Alert & Retry', '500 ERR', Colors.red, () {
          onLogEvent('network_500', '/api/v2/auth/refresh', 'HTTP 500 Error');
        }),
        _buildRow('Streamed 5 MB JSON Payload', '/api/v2/demo/large-5mb • Multi-MB Stream', '5 MB', Colors.indigo, () {
          onLogEvent('large_json_5mb', '/api/v2/demo/large-5mb', '5 MB Streamed');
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
