import 'dart:async';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/robot_telemetry.dart';

class Esp32WsService {
  static const String _wsUrl = 'ws://192.168.4.1:81';

  WebSocketChannel? _channel;
  Timer? _hbTimer;
  int _seq = 0;
  bool isConnected = false;

  final void Function(RobotTelemetry tel)? onTelemetry;
  final void Function(bool connected)? onStatusChanged;

  Esp32WsService({this.onTelemetry, this.onStatusChanged});

  void connect() {
    disconnect();
    try {
      _channel = WebSocketChannel.connect(Uri.parse(_wsUrl));
      isConnected = true;
      onStatusChanged?.call(true);

      _channel!.stream.listen(
        (msg) {
          try {
            final data = jsonDecode(msg as String);
            if (data is Map<String, dynamic> && data['type'] == 'tel') {
              onTelemetry?.call(RobotTelemetry.fromJson(data));
            }
          } catch (_) {}
        },
        onError: (_) => disconnect(),
        onDone: () => disconnect(),
      );

      // 500 ms'de bir yaşam sinyali (5 sn watchdog'u sıfır tutar)
      _hbTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
        _send({'type': 'hb'});
      });
    } catch (_) {
      disconnect();
    }
  }

  void disconnect() {
    _hbTimer?.cancel();
    _hbTimer = null;
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
    if (isConnected) {
      isConnected = false;
      onStatusChanged?.call(false);
    }
  }

  void _send(Map<String, dynamic> payload) {
    if (_channel == null) return;
    payload['v'] = 1;
    payload['seq'] = ++_seq;
    try {
      _channel!.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void sendStop() => _send({'type': 'stop'});
  void sendResume() => _send({'type': 'resume'});
  void sendResetCount() => _send({'type': 'reset_count'});
  void sendClean(bool on) => _send({'type': 'clean', 'on': on ? 1 : 0});
  void sendDrive(int leftPwm, int rightPwm, int spd) =>
      _send({'type': 'drive', 'l': leftPwm, 'r': rightPwm, 'spd': spd});
  void sendSetPos({required int table, required int row, required int panel}) =>
      _send({'type': 'set_pos', 'table': table, 'row': row, 'panel': panel});
}
