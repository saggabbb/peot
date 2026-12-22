import 'package:flutter/material.dart';

import 'screens/actuator/actuator_control_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/disease/disease_log_screen.dart';
import 'screens/growth/growth_log_screen.dart';
import 'services/api_config.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TumbuhkanApp());
}

class TumbuhkanApp extends StatelessWidget {
  const TumbuhkanApp({super.key});

  @override
  Widget build(BuildContext context) {
    const primaryGreen = Color(0xFF2E7D32);

    return MaterialApp(
      title: 'Tumbuhkan IoT Monitoring',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryGreen,
          primary: primaryGreen,
          surface: const Color(0xFFF4F7F5),
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F7F5),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF1A2421),
          elevation: 0,
          scrolledUnderElevation: 1,
          centerTitle: false,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: primaryGreen.withValues(alpha: 0.14),
          labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>((states) {
            final selected = states.contains(WidgetState.selected);
            return TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: selected ? primaryGreen : Colors.grey.shade600,
            );
          }),
        ),
      ),
      home: const MainNavigationScreen(),
    );
  }
}

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  static const List<String> _titles = <String>[
    'Sensor Hidroponik',
    'Kontrol Aktuator',
    'Log Pertumbuhan',
    'Log Penyakit',
  ];

  static const List<Widget> _screens = <Widget>[
    DashboardScreen(),
    ActuatorControlScreen(),
    GrowthLogScreen(),
    DiseaseLogScreen(),
  ];

  void _showApiModeDialog() {
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Konfigurasi Sumber Data'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Mode aktif: ${ApiConfig.useDummyData ? 'Dummy Data' : 'Live REST API'}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text('Base URL:\n${ApiConfig.baseUrl}'),
              const SizedBox(height: 12),
              Text(
                'Untuk beralih ke backend FastAPI asli, ubah ApiConfig.useDummyData = false dan sesuaikan ApiConfig.baseUrl di lib/services/api_config.dart.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDummy = ApiConfig.useDummyData;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: <Widget>[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFF2E7D32).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.eco_rounded,
                color: Color(0xFF2E7D32),
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    _titles[_currentIndex],
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Tumbuhkan IoT',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: <Widget>[
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ActionChip(
              onPressed: _showApiModeDialog,
              avatar: Icon(
                isDummy ? Icons.science_outlined : Icons.cloud_done_outlined,
                size: 15,
                color: isDummy
                    ? const Color(0xFFE65100)
                    : const Color(0xFF2E7D32),
              ),
              label: Text(
                isDummy ? 'DUMMY' : 'LIVE',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDummy
                      ? const Color(0xFFE65100)
                      : const Color(0xFF2E7D32),
                ),
              ),
              backgroundColor: (isDummy
                      ? const Color(0xFFE65100)
                      : const Color(0xFF2E7D32))
                  .withValues(alpha: 0.1),
              side: BorderSide.none,
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Sensor',
          ),
          NavigationDestination(
            icon: Icon(Icons.toggle_off_outlined),
            selectedIcon: Icon(Icons.toggle_on_rounded),
            label: 'Kontrol',
          ),
          NavigationDestination(
            icon: Icon(Icons.eco_outlined),
            selectedIcon: Icon(Icons.eco_rounded),
            label: 'Pertumbuhan',
          ),
          NavigationDestination(
            icon: Icon(Icons.health_and_safety_outlined),
            selectedIcon: Icon(Icons.health_and_safety_rounded),
            label: 'Penyakit',
          ),
        ],
      ),
    );
  }
}
