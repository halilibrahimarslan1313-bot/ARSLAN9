import 'package:flutter/material.dart';
import 'models/robot_telemetry.dart';
import 'services/esp32_ws_service.dart';
import 'screens/map_site_screen.dart';
import 'screens/control_screen.dart';
import 'screens/connection_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VatozVisionApp());
}

class VatozVisionApp extends StatelessWidget {
  const VatozVisionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VATOZ VISION - CİM ENERJİ',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0D1117),
        primaryColor: const Color(0xFFE6A23C),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFE6A23C),
          secondary: Colors.greenAccent,
          surface: Color(0xFF1A222D),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF161B22),
          elevation: 0,
        ),
      ),
      home: const MainShell(),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  late final Esp32WsService _wsService;
  RobotTelemetry? _telemetry;
  bool _isConnected = false;

  @override
  void initState() {
    super.initState();
    _wsService = Esp32WsService(
      onTelemetry: (tel) {
        if (!mounted) return;
        setState(() => _telemetry = tel);
      },
      onStatusChanged: (connected) {
        if (!mounted) return;
        setState(() => _isConnected = connected);
      },
    );
  }

  @override
  void dispose() {
    _wsService.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      MapSiteScreen(
        wsService: _wsService,
        telemetry: _telemetry,
        isConnected: _isConnected,
      ),
      ControlScreen(
        wsService: _wsService,
        telemetry: _telemetry,
        isConnected: _isConnected,
      ),
      ConnectionScreen(
        wsService: _wsService,
        telemetry: _telemetry,
        isConnected: _isConnected,
        onConnectionChanged: () {
          if (mounted) setState(() {});
        },
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'VATOZ VISION',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 1.1),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Row(
              children: [
                Icon(
                  Icons.circle,
                  size: 10,
                  color: _isConnected ? Colors.greenAccent : Colors.redAccent,
                ),
                const SizedBox(width: 6),
                Text(
                  _isConnected ? 'BAĞLI' : 'KOPUK',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _isConnected ? Colors.greenAccent : Colors.redAccent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        backgroundColor: const Color(0xFF161B22),
        selectedItemColor: const Color(0xFFE6A23C),
        unselectedItemColor: Colors.white54,
        onTap: (i) => setState(() => _selectedIndex = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.map_outlined), label: '1. Harita'),
          BottomNavigationBarItem(icon: Icon(Icons.gamepad_outlined), label: '2. Kontrol'),
          BottomNavigationBarItem(icon: Icon(Icons.wifi), label: '3. Bağlantı'),
        ],
      ),
    );
  }
}
