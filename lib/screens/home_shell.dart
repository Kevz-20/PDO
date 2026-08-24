import 'package:flutter/material.dart';

import '../services/key_storage_service.dart';
import '../services/license_issuer_service.dart';
import '../services/license_log_service.dart';
import '../services/theme_controller.dart';
import 'history_screen.dart';
import 'issue_screen.dart';
import 'settings_screen.dart';
import 'setup_screen.dart';

/// Top-level shell: a bottom nav bar switching between issuing a new
/// license, browsing the local history log, the setup/keys screen, and
/// app settings. Services are constructed once here and threaded down,
/// so all tabs share the same DB/secure-storage handles.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.themeController});

  final ThemeController themeController;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  final _keyStorage = KeyStorageService();
  late final _logService = LicenseLogService();
  late final _issuerService = LicenseIssuerService(
    keyStorage: _keyStorage,
    logService: _logService,
  );

  int _tabIndex = 0;
  final _visitedTabs = <int>{0};
  final _historyKey = GlobalKey<HistoryScreenState>();

  @override
  void dispose() {
    _logService.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Built lazily and kept alive once visited: History and Setup open a
    // DB/secure-storage connection in initState, so we don't want that
    // work (or those platform channel calls) happening at app startup
    // for tabs the user hasn't opened yet.
    final tabs = [
      _visitedTabs.contains(0)
          ? IssueScreen(issuerService: _issuerService)
          : const SizedBox.shrink(),
      _visitedTabs.contains(1)
          ? HistoryScreen(key: _historyKey, issuerService: _issuerService)
          : const SizedBox.shrink(),
      _visitedTabs.contains(2)
          ? SetupScreen(keyStorage: _keyStorage)
          : const SizedBox.shrink(),
      _visitedTabs.contains(3)
          ? SettingsScreen(themeController: widget.themeController)
          : const SizedBox.shrink(),
    ];

    return Scaffold(
      body: IndexedStack(index: _tabIndex, children: tabs),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (index) => setState(() {
          _tabIndex = index;
          _visitedTabs.add(index);
          if (index == 1) {
            // Re-fetch every time History is opened — it's kept alive by
            // IndexedStack, so it wouldn't otherwise notice licenses
            // issued while the user was on another tab.
            _historyKey.currentState?.reload();
          }
        }),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.qr_code_2_rounded),
            label: 'Issue',
          ),
          NavigationDestination(
            icon: Icon(Icons.history_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.vpn_key_rounded),
            label: 'Setup',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
