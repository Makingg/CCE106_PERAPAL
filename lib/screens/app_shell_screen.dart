import 'package:material_ui/material_ui.dart';

import 'dashboard_screen.dart';
import 'history_screen.dart';
import 'convert_screen.dart';
import 'reports_screen.dart';

// AppShell provides PeraPal's four-tab bottom navigation.
class AppShellScreen extends StatefulWidget {
  const AppShellScreen({
    super.key,
    this.initialIndex = 0,
    this.initialHistoryExchangeFilter = false,
  });

  final int initialIndex;
  final bool initialHistoryExchangeFilter;

  @override
  State<AppShellScreen> createState() => _AppShellScreenState();
}

class _AppShellScreenState extends State<AppShellScreen> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    final screens = <Widget>[
      const DashboardScreen(),
      HistoryScreen(
        initialExchangeFilter: widget.initialHistoryExchangeFilter,
        onHomePressed: () => setState(() => _index = 0),
      ),
      const ConvertScreen(),
      const ReportsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) => setState(() => _index = index),
        destinations: const <NavigationDestination>[
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.history), label: 'History'),
          NavigationDestination(icon: Icon(Icons.currency_exchange), label: 'Convert'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Reports'),
        ],
      ),
    );
  }
}
