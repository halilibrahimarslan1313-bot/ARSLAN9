import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../models/robot_telemetry.dart';
import '../services/esp32_ws_service.dart';

class MapSiteScreen extends StatefulWidget {
  final Esp32WsService wsService;
  final RobotTelemetry? telemetry;
  final bool isConnected;

  const MapSiteScreen({
    super.key,
    required this.wsService,
    required this.telemetry,
    required this.isConnected,
  });

  @override
  State<MapSiteScreen> createState() => _MapSiteScreenState();
}

class _MapSiteScreenState extends State<MapSiteScreen> {
  int _rowsPerTable = 2;
  // Esnek sıra yapısı: her sıranın kendi panel sayısı birbirinden bağımsız olabilir
  List<int> _rowPanelCounts = [20, 20, 15, 25];
  final Set<String> _faultPanels = {}; // "row-panel" formatı

  Future<void> _confirmResetWithBackup() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A222D),
        title: const Text('Günlük Verileri Sıfırla'),
        content: const Text(
          'Onayla dediğinde silmeden önce otomatik .json yedeği alınacak ve günlük veriler sıfırlanacak.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Reddet'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Onayla'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final dir = await getApplicationDocumentsDirectory();
      final now = DateTime.now();
      final stamp =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}-${now.minute.toString().padLeft(2, '0')}';
      final file = File('${dir.path}/yedek_$stamp.json');

      final backupData = {
        'createdAt': now.toIso8601String(),
        'rowsPerTable': _rowsPerTable,
        'rowPanelCounts': _rowPanelCounts,
        'faultPanels': _faultPanels.toList(),
      };
      await file.writeAsString(jsonEncode(backupData));

      setState(() {
        _faultPanels.clear();
      });
      widget.wsService.sendResetCount();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Yedek alındı: yedek_$stamp.json • Veriler sıfırlandı.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Yedek hatası: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.telemetry;
    final activeRow = t?.row ?? 1;
    final activePanel = t?.panel ?? 0;

    return Column(
      children: [
        // Üst Ayar Satırı
        Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              const Text('1 Masa = ', style: TextStyle(fontSize: 12)),
              DropdownButton<int>(
                value: _rowsPerTable,
                items: [1, 2, 3, 4, 5]
                    .map((n) => DropdownMenuItem(value: n, child: Text('$n Sıra')))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _rowsPerTable = v);
                },
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _confirmResetWithBackup,
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                label: const Text('Sıfırla', style: TextStyle(color: Colors.redAccent)),
              ),
            ],
          ),
        ),

        // Yakınlaştırılabilir Saha Haritası
        Expanded(
          child: InteractiveViewer(
            minScale: 0.4,
            maxScale: 3.0,
            boundaryMargin: const EdgeInsets.all(80),
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _rowPanelCounts.length,
              itemBuilder: (ctx, rIdx) {
                final rowNo = rIdx + 1;
                final tableNo = ((rIdx) ~/ _rowsPerTable) + 1;
                final count = _rowPanelCounts[rIdx];
                final isCompletedRow = activeRow > rowNo || (activeRow == rowNo && activePanel >= count);

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A222D),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isCompletedRow ? Colors.greenAccent : Colors.white12,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Masa $tableNo • Sıra $rowNo ($count panel)',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isCompletedRow ? Colors.greenAccent : Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 4,
                        runSpacing: 4,
                        children: List.generate(count, (pIdx) {
                          final panelNo = pIdx + 1;
                          final key = '$rowNo-$panelNo';
                          final isFault = _faultPanels.contains(key);
                          final isHere = (rowNo == activeRow && panelNo == activePanel);

                          Color cellColor = const Color(0xFF2B3748);
                          if (isFault) {
                            cellColor = Colors.redAccent;
                          } else if (isCompletedRow || (rowNo == activeRow && panelNo < activePanel)) {
                            cellColor = Colors.green;
                          } else if (isHere) {
                            cellColor = const Color(0xFFE6A23C);
                          }

                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                if (isFault) {
                                  _faultPanels.remove(key);
                                } else {
                                  _faultPanels.add(key);
                                }
                              });
                            },
                            onLongPress: () {
                              widget.wsService.sendSetPos(
                                table: tableNo,
                                row: rowNo,
                                panel: panelNo,
                              );
                            },
                            child: Container(
                              width: 22,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: cellColor,
                                borderRadius: BorderRadius.circular(3),
                              ),
                              child: Text(
                                '$panelNo',
                                style: const TextStyle(fontSize: 8, color: Colors.white),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
