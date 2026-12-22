import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/actuator/actuator_control_screen.dart';
import 'screens/dashboard/dashboard_screen.dart';
import 'screens/disease/disease_log_screen.dart';
import 'screens/growth/growth_log_screen.dart';
import 'services/api_config.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0xFF101210),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const TumbuhkanApp());
}

class TumbuhkanApp extends StatelessWidget {
  const TumbuhkanApp({super.key});

  static const Color bgObsidian = Color(0xFF0D0E0D);
  static const Color cardCharcoal = Color(0xFF161816);
  static const Color surfaceElevated = Color(0xFF1E211D);
  static const Color hairlineBorder = Color(0xFF262A25);
  static const Color limeAccent = Color(0xFFB8D959);
  static const Color amberAccent = Color(0xFFF5B74F);
  static const Color coralError = Color(0xFFE8635A);
  static const Color textPrimary = Color(0xFFF4F6F2);
  static const Color textMuted = Color(0xFF8E958C);

  @override
  Widget build(BuildContext context) {
    const colorScheme = ColorScheme.dark(
      primary: limeAccent,
      onPrimary: Color(0xFF11140E),
      secondary: amberAccent,
      onSecondary: Color(0xFF18130B),
      tertiary: Color(0xFF7FA84B),
      error: coralError,
      onError: Color(0xFF1A0B0A),
      surface: bgObsidian,
      onSurface: textPrimary,
      onSurfaceVariant: textMuted,
      surfaceContainerLowest: Color(0xFF0A0B0A),
      surfaceContainerLow: Color(0xFF121412),
      surfaceContainer: cardCharcoal,
      surfaceContainerHigh: surfaceElevated,
      surfaceContainerHighest: Color(0xFF262B25),
      outline: Color(0xFF343A33),
      outlineVariant: hairlineBorder,
    );

    return MaterialApp(
      title: 'Tumbuhkan IoT Monitoring',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: bgObsidian,
        canvasColor: bgObsidian,
        cardColor: cardCharcoal,
        dividerColor: hairlineBorder,
        appBarTheme: const AppBarTheme(
          backgroundColor: bgObsidian,
          foregroundColor: textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: surfaceElevated,
          contentTextStyle: const TextStyle(color: textPrimary, fontSize: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: hairlineBorder),
          ),
          behavior: SnackBarBehavior.floating,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: cardCharcoal,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: hairlineBorder),
          ),
        ),
        bottomSheetTheme: const BottomSheetThemeData(
          backgroundColor: Color(0xFF141614),
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
        ),
        textTheme: const TextTheme(
          headlineMedium: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.6,
            color: textPrimary,
          ),
          headlineSmall: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: textPrimary,
          ),
          titleMedium: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: -0.2,
            color: textPrimary,
          ),
          bodyMedium: TextStyle(
            fontSize: 14,
            color: textPrimary,
          ),
          bodySmall: TextStyle(
            fontSize: 12,
            color: textMuted,
          ),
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
        final cs = Theme.of(context).colorScheme;
        return AlertDialog(
          title: const Text('Sumber Data API'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: (ApiConfig.useDummyData ? cs.secondary : cs.primary)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  ApiConfig.useDummyData
                      ? 'Mode Aktif: Dummy Data'
                      : 'Mode Aktif: Live FastAPI',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: ApiConfig.useDummyData ? cs.secondary : cs.primary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Base URL',
                style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
              ),
              const SizedBox(height: 3),
              Text(
                ApiConfig.baseUrl,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Untuk beralih ke backend asli, ubah ApiConfig.useDummyData = false dan sesuaikan baseUrl di lib/services/api_config.dart.',
                style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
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
    final cs = Theme.of(context).colorScheme;
    final isDummy = ApiConfig.useDummyData;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            // Top Brand Bar (mengikuti style header Kalo)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
              child: Row(
                children: <Widget>[
                  const _TumbuhkanBrandMark(size: 30),
                  const SizedBox(width: 10),
                  Text(
                    'Tumbuhkan',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: cs.onSurface,
                    ),
                  ),
                  const Spacer(),
                  // Pill indikator mode data (mirip pill badge kanan atas di desain)
                  InkWell(
                    onTap: _showApiModeDialog,
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainer,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: cs.outlineVariant),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            isDummy
                                ? Icons.local_fire_department_rounded
                                : Icons.sensors_rounded,
                            size: 16,
                            color: isDummy ? cs.secondary : cs.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            isDummy ? 'Dummy' : 'Live',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: cs.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Tombol lingkaran info API
                  InkWell(
                    onTap: _showApiModeDialog,
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: cs.surfaceContainer,
                        shape: BoxShape.circle,
                        border: Border.all(color: cs.outlineVariant),
                      ),
                      child: Icon(
                        Icons.dns_outlined,
                        size: 17,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Isi 4 Modul
            Expanded(
              child: IndexedStack(
                index: _currentIndex,
                children: _screens,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _ObsidianBottomNavBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
      ),
    );
  }
}

/// Emblem daun organik bergaya minimalis seperti logo referensi.
class _TumbuhkanBrandMark extends StatelessWidget {
  const _TumbuhkanBrandMark({this.size = 30});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _LeafMarkPainter(),
      ),
    );
  }
}

class _LeafMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final stemPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[Color(0xFFC8E86A), Color(0xFF8DB33B)],
      ).createShader(Rect.fromLTWH(0, 0, w, h))
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.14
      ..strokeCap = StrokeCap.round;

    // Batang vertikal bergaya minimalis
    canvas.drawLine(
      Offset(w * 0.24, h * 0.14),
      Offset(w * 0.24, h * 0.86),
      stemPaint,
    );

    // Daun atas
    final upperLeaf = Path()
      ..moveTo(w * 0.34, h * 0.50)
      ..quadraticBezierTo(w * 0.42, h * 0.14, w * 0.88, h * 0.14)
      ..quadraticBezierTo(w * 0.84, h * 0.46, w * 0.34, h * 0.50)
      ..close();

    final upperFill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: <Color>[Color(0xFFCEE974), Color(0xFF98BE43)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(upperLeaf, upperFill);

    // Daun bawah
    final lowerLeaf = Path()
      ..moveTo(w * 0.34, h * 0.52)
      ..quadraticBezierTo(w * 0.78, h * 0.52, w * 0.88, h * 0.86)
      ..quadraticBezierTo(w * 0.48, h * 0.84, w * 0.34, h * 0.52)
      ..close();

    final lowerFill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[Color(0xFFB8D959), Color(0xFF7B9F32)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(lowerLeaf, lowerFill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ObsidianBottomNavBar extends StatelessWidget {
  const _ObsidianBottomNavBar({
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  static const List<({String label, IconData icon, IconData activeIcon})>
      _items = <({String label, IconData icon, IconData activeIcon})>[
    (
      label: 'Sensor',
      icon: Icons.bar_chart_rounded,
      activeIcon: Icons.bar_chart_rounded,
    ),
    (
      label: 'Kontrol',
      icon: Icons.tune_rounded,
      activeIcon: Icons.tune_rounded,
    ),
    (
      label: 'Pertumbuhan',
      icon: Icons.spa_outlined,
      activeIcon: Icons.spa_rounded,
    ),
    (
      label: 'Penyakit',
      icon: Icons.health_and_safety_outlined,
      activeIcon: Icons.health_and_safety_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF101210),
        border: Border(
          top: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.9)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: List<Widget>.generate(_items.length, (index) {
              final item = _items[index];
              final selected = index == currentIndex;
              final color = selected ? cs.primary : const Color(0xFF7D847B);

              return Expanded(
                child: InkWell(
                  onTap: () => onTap(index),
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? cs.primary.withValues(alpha: 0.14)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            selected ? item.activeIcon : item.icon,
                            size: 22,
                            color: color,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight:
                                selected ? FontWeight.w600 : FontWeight.w500,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
