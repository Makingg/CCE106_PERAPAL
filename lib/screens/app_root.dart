import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/app_lock_provider.dart';
import 'app_shell_screen.dart';
import 'first_time_setup_screen.dart';
import 'lock_screen.dart';

// Root decides whether PeraPal shows setup, lock, or the app shell.
class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppLockProvider>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppLockProvider>(
      builder: (context, lock, child) {
        if (lock.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (!lock.hasPin) return const FirstTimeSetupScreen();
        if (lock.isLocked) return const LockScreen();
        return const AppShellScreen();
      },
    );
  }
}
