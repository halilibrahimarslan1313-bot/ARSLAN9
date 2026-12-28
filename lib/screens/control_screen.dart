import 'package:flutter/material.dart';
import '../models/robot_telemetry.dart';
import '../services/esp32_ws_service.dart';

class ControlScreen extends StatefulWidget {
  final Esp32WsService wsService;
  final RobotTelemetry? telemetry;
  final bool isConnected;

  const ControlScreen({
    super.key,
    required this.wsService,
    required this.telemetry,
    required this.isConnected,
  });

  @override
  State<ControlScreen> createState() => _ControlScreenState();
}

class _ControlScreenState extends State<ControlScreen> {
  double _speedPwm = 170;
  bool _cleanOn = false;

  void _drive(int left, int right) {
    widget.wsService.sendDrive(left, right, _speedPwm.round());
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.telemetry;
    final spd = _speedPwm.round();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        // ACİL STOP & DEVAM
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: widget.wsService.sendStop,
                icon: const Icon(Icons.stop_circle),
                label: const Text('STOP', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: widget.wsService.sendResume,
                icon: const Icon(Icons.play_arrow),
                label: const Text('DEVAM', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Hız Ayarı
        Text('Hız (PWM): $spd / 255', style: const TextStyle(fontWeight: FontWeight.bold)),
        Slider(
          value: _speedPwm,
          min: 60,
          max: 255,
          activeColor: const Color(0xFFE6A23C),
          onChanged: (v) => setState(() => _speedPwm = v),
        ),
        const SizedBox(height: 12),

        // Sürüş Kontrolleri
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 18)),
                onPressed: () => _drive(-spd, -spd),
                icon: const Icon(Icons.arrow_back),
                label: const Text('SOLA GİT'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 18)),
                onPressed: () => _drive(spd, spd),
                icon: const Icon(Icons.arrow_forward),
                label: const Text('SAĞA GİT'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Fırça + Su Pompası
        SwitchListTile(
          title: const Text('Fırça + Su Pompası'),
          subtitle: Text(_cleanOn ? 'Aktif' : 'Kapalı'),
          value: _cleanOn,
          activeColor: const Color(0xFFE6A23C),
          onChanged: (val) {
            setState(() => _cleanOn = val);
            widget.wsService.sendClean(val);
          },
        ),
        const SizedBox(height: 10),
        Text(
          'Konum: Masa ${t?.table ?? 1} • Sıra ${t?.row ?? 1} • Panel ${t?.panel ?? 0}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70),
        ),
      ],
    );
  }
}
