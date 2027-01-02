import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:apptrace/apptrace.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AppTrace.start();

  runApp(
    const ProviderScope(
      child: AppTraceOverlay(
        child: MyApp(),
      ),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AppTrace Flutter Studio',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6200EE),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6200EE),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _apiCount = 14;
  int _eventCount = 8;
  int _mockCount = 3;
  int _dbCount = 5;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appTraceState = ref.watch(appTraceProvider);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const Text('AppTrace Studio', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.deepPurple.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'v0.0.1 Flutter',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.deepPurple.shade900),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.bug_report),
            tooltip: 'Open AppTrace Inspector',
            onPressed: () => AppTrace.openInspector(),
          ),
          IconButton(
            icon: const Icon(Icons.bubble_chart),
            tooltip: 'Show Floating Bubble',
            onPressed: () => AppTrace.showFloatingBubble(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.swap_vert), text: 'Network'),
            Tab(icon: Icon(Icons.bolt), text: 'Events'),
            Tab(icon: Icon(Icons.tune), text: 'Mocks'),
            Tab(icon: Icon(Icons.storage), text: 'Storage'),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Status: ${appTraceState.lastAction}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.deepPurple.shade700),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _kpiItem('API', '$_apiCount', Icons.arrow_upward, Colors.blue),
                    _kpiItem('Events', '$_eventCount', Icons.bolt, Colors.orange),
                    _kpiItem('Mocks', '$_mockCount', Icons.tune, Colors.purple),
                    _kpiItem('DB Tables', '$_dbCount', Icons.storage, Colors.green),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                NetworkScreen(
                  onLogEvent: (title, subtitle, meta) {
                    ref.read(appTraceProvider.notifier).logEvent(title, subtitle: subtitle, meta: meta);
                    setState(() => _apiCount++);
                  },
                ),
                EventsScreen(
                  onLogEvent: (title, subtitle, meta) {
                    ref.read(appTraceProvider.notifier).logEvent(title, subtitle: subtitle, meta: meta);
                    setState(() => _eventCount++);
                  },
                ),
                MocksScreen(
                  onAddMock: () => setState(() => _mockCount++),
                  onClearMocks: () => setState(() => _mockCount = 0),
                ),
                StorageScreen(
                  onSeedDb: () => setState(() => _dbCount += 3),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -2)),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.bug_report),
                label: const Text('Open AppTrace Inspector'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6200EE),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                onPressed: () => ref.read(appTraceProvider.notifier).openInspector(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              icon: const Icon(Icons.bubble_chart),
              onPressed: () => ref.read(appTraceProvider.notifier).toggleBubble(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kpiItem(String title, String value, IconData icon, Color color) {
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(title, style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
        Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
