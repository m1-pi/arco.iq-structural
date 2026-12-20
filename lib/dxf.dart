import 'dart:math' as math;

import 'engine.dart';

class DxfInfo {
  final double longM, shortM;
  final String unit;
  final int count;
  DxfInfo(this.longM, this.shortM, this.unit, this.count);
}

double _pct(List<double> v, double q) {
  v.sort();
  final i = ((v.length - 1) * q).round();
  return v[i];
}

/// يقرأ ملف DXF نصياً ويقدّر الأبعاد العامة للمخطط بالمتر.
DxfInfo? readDxf(String text) {
  final lines = text.split(RegExp(r'\r?\n'));
  int? insunits;
  var waitUnits = false;
  var inEntities = false;
  var cur = '';
  var count = 0;
  final xs = <double>[], ys = <double>[];
  const geo = {'LINE', 'LWPOLYLINE', 'VERTEX', 'CIRCLE', 'ARC'};
  for (var i = 0; i + 1 < lines.length; i += 2) {
    final code = int.tryParse(lines[i].trim());
    if (code == null) {
      i -= 1;
      continue;
    }
    final val = lines[i + 1].trim();
    if (code == 9) waitUnits = val == r'$INSUNITS';
    if (waitUnits && code == 70) {
      insunits = int.tryParse(val);
      waitUnits = false;
    }
    if (code == 2 && val == 'ENTITIES') inEntities = true;
    if (code == 0 && val == 'ENDSEC') inEntities = false;
    if (!inEntities) continue;
    if (code == 0) {
      cur = val;
      if (geo.contains(cur)) count++;
      continue;
    }
    if (!geo.contains(cur)) continue;
    if (code == 10 || code == 11) {
      final x = double.tryParse(val);
      if (x != null) xs.add(x);
    } else if (code == 20 || code == 21) {
      final y = double.tryParse(val);
      if (y != null) ys.add(y);
    }
  }
  if (xs.length < 4 || ys.length < 4) return null;
  double lo(List<double> v) => v.length > 100 ? _pct(List.of(v), 0.01) : (List.of(v)..sort()).first;
  double hi(List<double> v) => v.length > 100 ? _pct(List.of(v), 0.99) : (List.of(v)..sort()).last;
  final w = hi(xs) - lo(xs), h = hi(ys) - lo(ys);
  var f = 0.0;
  var unit = '';
  switch (insunits) {
    case 1:
      f = 0.0254;
      unit = 'إنش';
    case 2:
      f = 0.3048;
      unit = 'قدم';
    case 4:
      f = 0.001;
      unit = 'مم';
    case 5:
      f = 0.01;
      unit = 'سم';
    case 6:
      f = 1.0;
      unit = 'م';
    default:
      final m = math.max(w, h);
      if (m > 1000) {
        f = 0.001;
        unit = 'مم (تخمين)';
      } else if (m > 100) {
        f = 0.01;
        unit = 'سم (تخمين)';
      } else {
        f = 1.0;
        unit = 'م (تخمين)';
      }
  }
  final a = w * f, b = h * f;
  return DxfInfo(math.max(a, b), math.min(a, b), unit, count);
}

/// يبني ملف DXF (صيغة R12 النصية) لمسقط الأعمدة والأساسات. الإحداثيات بالمليمتر.
String buildDxf(DrawData d, String title) {
  final b = StringBuffer();
  void w(Object code, Object value) => b.write('$code\n$value\n');
  String n(double v) => v.toStringAsFixed(2);

  void line(String layer, double x1, double y1, double x2, double y2) {
    w(0, 'LINE');
    w(8, layer);
    w(10, n(x1));
    w(20, n(y1));
    w(30, '0.0');
    w(11, n(x2));
    w(21, n(y2));
    w(31, '0.0');
  }

  void rect(String layer, double cx, double cy, double side) {
    final h = side / 2;
    line(layer, cx - h, cy - h, cx + h, cy - h);
    line(layer, cx + h, cy - h, cx + h, cy + h);
    line(layer, cx + h, cy + h, cx - h, cy + h);
    line(layer, cx - h, cy + h, cx - h, cy - h);
  }

  void text(String layer, double x, double y, double h, String s) {
    w(0, 'TEXT');
    w(8, layer);
    w(10, n(x));
    w(20, n(y));
    w(30, '0.0');
    w(40, n(h));
    w(1, s);
  }

  const layers = [('GRID', 8), ('BEAMS', 3), ('COLUMNS', 1), ('FOOTINGS', 5), ('TEXT', 7)];
  w(0, 'SECTION');
  w(2, 'HEADER');
  w(9, r'$ACADVER');
  w(1, 'AC1009');
  w(9, r'$INSUNITS');
  w(70, 4);
  w(0, 'ENDSEC');
  w(0, 'SECTION');
  w(2, 'TABLES');
  w(0, 'TABLE');
  w(2, 'LTYPE');
  w(70, 1);
  w(0, 'LTYPE');
  w(2, 'CONTINUOUS');
  w(70, 0);
  w(3, 'Solid line');
  w(72, 65);
  w(73, 0);
  w(40, '0.0');
  w(0, 'ENDTAB');
  w(0, 'TABLE');
  w(2, 'LAYER');
  w(70, layers.length);
  for (final l in layers) {
    w(0, 'LAYER');
    w(2, l.$1);
    w(70, 0);
    w(62, l.$2);
    w(6, 'CONTINUOUS');
  }
  w(0, 'ENDTAB');
  w(0, 'ENDSEC');
  w(0, 'SECTION');
  w(2, 'ENTITIES');

  final sx = d.lx * 1000, sy = d.ly * 1000;
  final totalX = sx * d.baysX, totalY = sy * d.baysY;
  const ext = 1500.0;
  for (var i = 0; i <= d.baysX; i++) {
    final x = i * sx;
    line('GRID', x, -ext, x, totalY + ext);
    text('TEXT', x - 60, totalY + ext + 150, 250, '${i + 1}');
  }
  for (var j = 0; j <= d.baysY; j++) {
    final y = j * sy;
    line('GRID', -ext, y, totalX + ext, y);
    text('TEXT', -ext - 450, y - 100, 250, j < 26 ? String.fromCharCode(65 + j) : 'Y${j + 1}');
  }
  if (d.hasFrame) {
    for (var j = 0; j <= d.baysY; j++) {
      line('BEAMS', 0, j * sy, totalX, j * sy);
    }
    for (var i = 0; i <= d.baysX; i++) {
      line('BEAMS', i * sx, 0, i * sx, totalY);
    }
  }
  String typeOf(int i, int j) {
    final ex = i == 0 || i == d.baysX, ey = j == 0 || j == d.baysY;
    if (ex && ey) return 'C';
    if (ex || ey) return 'E';
    return 'I';
  }

  const nameOf = {'I': 'داخلي', 'E': 'طرفي', 'C': 'زاوية'};
  for (var i = 0; i <= d.baysX; i++) {
    for (var j = 0; j <= d.baysY; j++) {
      final t = typeOf(i, j);
      final key = nameOf[t]!;
      final cx = i * sx, cy = j * sy;
      final fb = d.footB[key];
      if (fb != null) rect('FOOTINGS', cx, cy, fb * 1000);
      rect('COLUMNS', cx, cy, d.colSide[key] ?? 400);
      text('TEXT', cx + 120, cy + 120, 120, 'C-$t');
    }
  }
  for (var i = 0; i < d.baysX; i++) {
    text('TEXT', i * sx + sx / 2 - 200, -ext + 200, 180, n(d.lx).replaceAll('.00', '') + ' m');
  }
  var y = -ext - 1200.0;
  final h = 200.0;
  text('TEXT', 0, y, h * 1.3, title.replaceAll(RegExp(r'[^\x20-\x7E]'), '').trim().isEmpty ? 'ARCO.Q' : title.replaceAll(RegExp(r'[^\x20-\x7E]'), ''));
  y -= 450;
  text('TEXT', 0, y, h, 'PRELIMINARY DESIGN - NOT FOR CONSTRUCTION - REVIEW BY LICENSED ENGINEER');
  y -= 450;
  text('TEXT', 0, y, h, 'Grid ${d.baysX} x ${d.baysY} bays, spans ${d.lx.toStringAsFixed(2)} x ${d.ly.toStringAsFixed(2)} m');
  y -= 400;
  text('TEXT', 0, y, h, 'Slab thickness ${d.slabH.toStringAsFixed(0)} mm');
  y -= 400;
  if (d.hasFrame) {
    text('TEXT', 0, y, h, 'Beams ${d.beamB.toStringAsFixed(0)}x${d.beamH.toStringAsFixed(0)} mm: top ${d.beamTopN}T${d.beamTopDia}, bottom ${d.beamBotN}T${d.beamBotDia}');
    y -= 400;
  }
  for (final e in nameOf.entries) {
    final s = d.colSide[e.value];
    if (s != null) {
      text('TEXT', 0, y, h, 'C-${e.key}: column ${s.toStringAsFixed(0)}x${s.toStringAsFixed(0)} mm');
      y -= 400;
    }
    final fb = d.footB[e.value];
    if (fb != null) {
      text('TEXT', 0, y, h,
          'Footing (${e.key}): ${fb.toStringAsFixed(1)}x${fb.toStringAsFixed(1)} m, thk ${(d.footH[e.value] ?? 0).toStringAsFixed(0)} mm, ${d.footN[e.value] ?? 0}T${d.footDia[e.value] ?? 0} each way');
      y -= 400;
    }
  }
  w(0, 'ENDSEC');
  w(0, 'EOF');
  return b.toString();
}
