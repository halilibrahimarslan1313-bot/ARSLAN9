import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:wifi_iot/wifi_iot.dart';
import 'package:wifi_scan/wifi_scan.dart';
import '../models/robot_telemetry.dart';
import '../services/esp32_ws_service.dart';

class ConnectionScreen extends StatefulWidget {
  final Esp32WsService wsService;
  final RobotTelemetry? telemetry;
  final bool isConnected;
  final VoidCallback onConnectionChanged;

  const ConnectionScreen({
    super.key,
    required this.wsService,
    required this.telemetry,
    required this.isConnected,
    required this.onConnectionChanged,
  });

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  static const String _targetSsid = 'ESP32_VATOZ_AP';

  List<WiFiAccessPoint> _networks = [];
  bool _isScanning = false;
  String? _activeSsid;
  String _statusMsg = 'Hazır — Tarama başlatılmadı';

  String _formatRunTime(int? sec) {
    if (sec == null) return '--';
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Future<void> _scanNetworks() async {
    final statuses = await [
      Permission.locationWhenInUse,
      Permission.nearbyWifiDevices,
    ].request();

    if (!(statuses[Permission.locationWhenInUse]?.isGranted ?? false)) {
      setState(() => _statusMsg = 'Konum izni gerekli.');
      return;
    }

    setState(() {
      _isScanning = true;
      _statusMsg = 'Ağlar taranıyor...';
    });

    try {
      await WiFiScan.instance.startScan();
      final results = await WiFiScan.instance.getScannedResults();
      results.sort((a, b) {
        final aIsRobot = a.ssid == _targetSsid ? 1 : 0;
        final bIsRobot = b.ssid == _targetSsid ? 1 : 0;
        if (aIsRobot != bIsRobot) return bIsRobot.compareTo(aIsRobot);
        return b.level.compareTo(a.level);
      });

      setState(() {
        _networks = results.where((e) => e.ssid.isNotEmpty).toList();
        _statusMsg = '${_networks.length} ağ bulundu.';
        _isScanning = false;
      });
    } catch (e) {
      setState(() {
        _statusMsg = 'Tarama hatası: $e';
        _isScanning = false;
      });
    }
  }

  Future<void> _connectToRobot() async {
    await WiFiForIoTPlugin.forceWifiUsage(true);
    widget.wsService.connect();
    setState(() {
      _activeSsid = _targetSsid;
      _statusMsg = 'Trafik 192.168.4.1 üzerine kilitlendi.';
    });
    widget.onConnectionChanged();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.telemetry;

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        // Canlı Mühendis Teşhis Paneli
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFF12171E),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: widget.isConnected ? Colors.greenAccent : Colors.white12,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ESP32: ${widget.isConnected ? "ÇALIŞIYOR" : "BAĞLI DEĞİL"}   •   BTS7960B: ${t?.btsOk == true ? "AKTİF" : "KESİLDİ"}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: widget.isConnected ? Colors.greenAccent : Colors.orangeAccent,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _miniStat('Voltaj', t?.volt != null ? '${t!.volt!.toStringAsFixed(1)} V' : '--'),
                  _miniStat('Zorlanma Akımı', t?.amp != null ? '${t!.amp!.toStringAsFixed(2)} A' : '--'),
                  _miniStat('Çalışma Süresi', _formatRunTime(t?.runSec)),
                ],
              ),
              const Divider(color: Colors.white12, height: 18),
              Text(
                'Ön Lazer 1 (Sayıcı): ${t?.frontCountLaser == 1 ? "PANEL" : "ARALIK"}',
                style: const TextStyle(fontSize: 11, color: Color(0xFFE6A23C)),
              ),
              Text(
                'Ön Lazer 2 (Kenar/Dur): ${t?.frontLaser == 1 ? "GÜVENLİ" : "BOŞLUK — DUR!"}',
                style: TextStyle(
                  fontSize: 11,
                  color: t?.frontLaser == 1 ? Colors.greenAccent : Colors.redAccent,
                ),
              ),
              Text(
                'Arka Lazer (Emniyet): ${t?.rearLaser == 1 ? "GÜVENLİ" : "BOŞLUK — DUR!"}',
                style: TextStyle(
                  fontSize: 11,
                  color: t?.rearLaser == 1 ? Colors.greenAccent : Colors.redAccent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Text(_statusMsg, style: const TextStyle(fontSize: 11, color: Color(0xFFE6A23C))),
        const SizedBox(height: 8),

        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFFE6A23C),
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          onPressed: _isScanning ? null : _scanNetworks,
          icon: const Icon(Icons.radar),
          label: Text(_isScanning ? 'TARANIYOR...' : 'AĞLARI TARA (Wi-Fi)'),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green.shade700,
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
          onPressed: _connectToRobot,
          icon: const Icon(Icons.link),
          label: const Text('DOĞRUDAN ESP32 (192.168.4.1) BAĞLAN'),
        ),
        const SizedBox(height: 12),

        ..._networks.map((ap) => ListTile(
              leading: Icon(
                ap.ssid == _targetSsid ? Icons.precision_manufacturing : Icons.wifi,
                color: ap.ssid == _targetSsid ? const Color(0xFFE6A23C) : Colors.white70,
              ),
              title: Text(ap.ssid),
              subtitle: Text('${ap.level} dBm${ap.ssid == _activeSsid ? " • Bağlı" : ""}'),
            )),
      ],
    );
  }

  Widget _miniStat(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.white54)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
