class RobotTelemetry {
  final int? espOnline;
  final int? frontCountLaser; // fCount: Panel sayan ön lazer
  final int? frontLaser;      // fLaser: Boşluk/kenar durdurma ön lazeri
  final int? rearLaser;       // bLaser: Arka emniyet lazeri
  final double? volt;
  final double? amp;          // Zorlanma akımı (ACS712)
  final int? pct;
  final int? table;
  final int? row;
  final int? panel;
  final bool? clean;
  final bool? moving;
  final bool? estop;
  final int? runSec;          // Aktif çalışma süresi (sn)
  final bool? btsOk;          // BTS7960B sürücü durumu

  RobotTelemetry({
    this.espOnline,
    this.frontCountLaser,
    this.frontLaser,
    this.rearLaser,
    this.volt,
    this.amp,
    this.pct,
    this.table,
    this.row,
    this.panel,
    this.clean,
    this.moving,
    this.estop,
    this.runSec,
    this.btsOk,
  });

  factory RobotTelemetry.fromJson(Map<String, dynamic> j) {
    return RobotTelemetry(
      espOnline: j['esp'] as int?,
      frontCountLaser: j['fCount'] as int?,
      frontLaser: j['fLaser'] as int?,
      rearLaser: j['bLaser'] as int?,
      volt: (j['volt'] as num?)?.toDouble(),
      amp: (j['amp'] as num?)?.toDouble(),
      pct: j['pct'] as int?,
      table: j['table'] as int?,
      row: j['row'] as int?,
      panel: j['panel'] as int?,
      clean: (j['clean'] as int?) == 1,
      moving: (j['moving'] as int?) == 1,
      estop: (j['estop'] as int?) == 1,
      runSec: j['runSec'] as int?,
      btsOk: (j['btsOk'] as int?) == 1,
    );
  }
}
