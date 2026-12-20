import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'engine.dart';

const Color _petrol = Color(0xFF0D292C);
const Color _teal = Color(0xFF2A8C8C);
const Color _amber = Color(0xFFE8A317);
const Color _grey = Color(0xFF9AA8A6);
const Color _muted = Color(0xFF6E7C7C);

void _txt(Canvas c, String s, Offset o, {double size = 11, Color color = _petrol, bool bold = false}) {
  final tp = TextPainter(
    text: TextSpan(text: s, style: TextStyle(fontSize: size, color: color, fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
    textDirection: TextDirection.ltr,
  )..layout();
  tp.paint(c, o - Offset(tp.width / 2, tp.height / 2));
}

String _type(int i, int j, int bx, int by) {
  final ex = i == 0 || i == bx;
  final ey = j == 0 || j == by;
  if (ex && ey) return 'زاوية';
  if (ex || ey) return 'طرفي';
  return 'داخلي';
}

Color _color(String t) => t == 'داخلي' ? _petrol : (t == 'طرفي' ? _teal : _amber);

class PlanPainter extends CustomPainter {
  final DrawData d;
  final bool foundations;
  PlanPainter(this.d, this.foundations);
  static const double pad = 34;

  static double scaleFor(DrawData d, double w) => (w - 2 * pad) / (d.lx * d.baysX);
  static double heightFor(DrawData d, double w) => d.ly * d.baysY * scaleFor(d, w) + 2 * pad;

  @override
  void paint(Canvas c, Size size) {
    final s = scaleFor(d, size.width);
    final bx = d.baysX, by = d.baysY;
    final totalW = d.lx * bx * s, totalH = d.ly * by * s;
    final line = Paint()
      ..color = _grey
      ..strokeWidth = 0.8;
    for (var i = 0; i <= bx; i++) {
      final x = pad + i * d.lx * s;
      c.drawLine(Offset(x, pad - 6), Offset(x, pad + totalH + 6), line);
    }
    for (var j = 0; j <= by; j++) {
      final y = pad + j * d.ly * s;
      c.drawLine(Offset(pad - 6, y), Offset(pad + totalW + 6, y), line);
    }
    c.drawRect(
      Rect.fromLTWH(pad, pad, totalW, totalH),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = _petrol
        ..strokeWidth = 1.4,
    );
    for (var i = 0; i < bx; i++) {
      _txt(c, d.lx.toStringAsFixed(2), Offset(pad + (i + 0.5) * d.lx * s, pad - 17), size: 10, color: _muted);
    }
    for (var j = 0; j < by; j++) {
      _txt(c, d.ly.toStringAsFixed(2), Offset(pad - 18, pad + (j + 0.5) * d.ly * s), size: 10, color: _muted);
    }
    for (var i = 0; i <= bx; i++) {
      for (var j = 0; j <= by; j++) {
        final t = _type(i, j, bx, by);
        final center = Offset(pad + i * d.lx * s, pad + j * d.ly * s);
        final col = _color(t);
        final fb = d.footB[t];
        if (foundations && fb != null) {
          final r = Rect.fromCenter(center: center, width: fb * s, height: fb * s);
          c.drawRect(r, Paint()..color = col.withOpacity(0.18));
          c.drawRect(
            r,
            Paint()
              ..style = PaintingStyle.stroke
              ..color = col
              ..strokeWidth = 1.2,
          );
        }
        final cs = math.max(6.0, (d.colSide[t] ?? 400) / 1000 * s);
        c.drawRect(Rect.fromCenter(center: center, width: cs, height: cs), Paint()..color = col);
      }
    }
  }

  @override
  bool shouldRepaint(covariant PlanPainter old) => old.d != d || old.foundations != foundations;
}

class FootingSectionPainter extends CustomPainter {
  final double b, h, c;
  FootingSectionPainter(this.b, this.h, this.c);
  static const double pad = 30;

  static double scaleFor(double b, double w) => math.min((w - 2 * pad) / b, 150.0);
  static double heightFor(double b, double h, double w) => (0.9 + h / 1000) * scaleFor(b, w) + 2 * pad + 8;

  @override
  void paint(Canvas cv, Size size) {
    final s = scaleFor(b, size.width);
    final bw = b * s, hh = h / 1000 * s, cw = c / 1000 * s, colH = 0.9 * s;
    final x0 = (size.width - bw) / 2;
    final y0 = pad;
    final fill = Paint()..color = _petrol.withOpacity(0.10);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = _petrol
      ..strokeWidth = 1.5;
    final footRect = Rect.fromLTWH(x0, y0 + colH, bw, hh);
    final colRect = Rect.fromLTWH((size.width - cw) / 2, y0, cw, colH);
    cv.drawRect(footRect, fill);
    cv.drawRect(footRect, stroke);
    cv.drawRect(colRect, fill);
    cv.drawRect(colRect, stroke);
    final yb = y0 + colH + hh - 0.08 * s;
    cv.drawLine(
      Offset(x0 + 0.075 * s, yb),
      Offset(x0 + bw - 0.075 * s, yb),
      Paint()
        ..color = _amber
        ..strokeWidth = 3,
    );
    final bottom = y0 + colH + hh;
    _txt(cv, '${b.toStringAsFixed(1)} م', Offset(size.width / 2, bottom + 14), size: 11, bold: true);
    _txt(cv, '${h.toStringAsFixed(0)} مم', Offset(x0 + bw + 22, y0 + colH + hh / 2), size: 10, color: _muted);
    _txt(cv, '${c.toStringAsFixed(0)} مم', Offset(size.width / 2, y0 - 12), size: 10, color: _muted);
  }

  @override
  bool shouldRepaint(covariant FootingSectionPainter old) => old.b != b || old.h != h || old.c != c;
}

class SectionPainter extends CustomPainter {
  final String kind;
  final double w, h;
  final int nTop, diaTop, nBot, diaBot;
  SectionPainter(this.kind, this.w, this.h, {this.nTop = 0, this.diaTop = 0, this.nBot = 0, this.diaBot = 0});

  void _row(Canvas cv, double x1, double x2, double y, int n, double rad, Paint p) {
    if (n <= 0) return;
    if (n == 1) {
      cv.drawCircle(Offset((x1 + x2) / 2, y), rad, p);
      return;
    }
    for (var i = 0; i < n; i++) {
      cv.drawCircle(Offset(x1 + (x2 - x1) * i / (n - 1), y), rad, p);
    }
  }

  @override
  void paint(Canvas cv, Size size) {
    double pw, ph;
    var sc = 1.0;
    if (kind == 'slab') {
      pw = 130;
      ph = h * 0.5;
    } else {
      sc = math.min(95 / w, 95 / h);
      pw = w * sc;
      ph = h * sc;
    }
    final r = Rect.fromCenter(center: Offset(size.width / 2 - 8, size.height / 2 - 8), width: pw, height: ph);
    cv.drawRect(r, Paint()..color = _petrol.withOpacity(0.08));
    cv.drawRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = _petrol
        ..strokeWidth = 1.6,
    );
    if (kind != 'slab' && nTop > 0) {
      final cov = 40 * sc;
      final st = r.deflate(cov);
      cv.drawRect(
        st,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = _teal
          ..strokeWidth = 1.2,
      );
      final bar = Paint()..color = _petrol;
      if (kind == 'beam') {
        final rt = math.max(2.4, diaTop * sc / 2);
        final rb = math.max(2.4, diaBot * sc / 2);
        _row(cv, st.left + rt, st.right - rt, st.top + rt, nTop, rt, bar);
        _row(cv, st.left + rb, st.right - rb, st.bottom - rb, nBot, rb, bar);
      } else {
        final rad = math.max(2.4, diaTop * sc / 2);
        final k = (nTop - 4) ~/ 4;
        final x1 = st.left + rad, x2 = st.right - rad, y1 = st.top + rad, y2 = st.bottom - rad;
        _row(cv, x1, x2, y1, k + 2, rad, bar);
        _row(cv, x1, x2, y2, k + 2, rad, bar);
        for (var i = 1; i <= k; i++) {
          final y = y1 + (y2 - y1) * i / (k + 1);
          cv.drawCircle(Offset(x1, y), rad, bar);
          cv.drawCircle(Offset(x2, y), rad, bar);
        }
      }
    }
    final wLabel = kind == 'slab' ? 'شريط 1000' : w.toStringAsFixed(0);
    _txt(cv, wLabel, Offset(r.center.dx, r.bottom + 14), size: 11, bold: true);
    _txt(cv, h.toStringAsFixed(0), Offset(r.right + 20, r.center.dy), size: 11, bold: true);
  }

  @override
  bool shouldRepaint(covariant SectionPainter old) =>
      old.kind != kind || old.w != w || old.h != h || old.nTop != nTop || old.nBot != nBot;
}

class DrawingsSection extends StatelessWidget {
  final DrawData d;
  const DrawingsSection({super.key, required this.d});

  Widget _card(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE7ECEA))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: _petrol)),
        const SizedBox(height: 10),
        ...children,
      ]),
    );
  }

  Widget _legend() {
    return Wrap(spacing: 14, runSpacing: 6, children: [
      for (final t in ['داخلي', 'طرفي', 'زاوية'])
        if (d.colSide.containsKey(t))
          Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 11, height: 11, color: _color(t)),
            const SizedBox(width: 5),
            Text('$t ${d.colSide[t]!.toStringAsFixed(0)} مم', style: const TextStyle(fontSize: 11.5, color: _muted)),
          ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, cons) {
      final w = math.max(200.0, cons.maxWidth - 32);
      final footTypes = ['داخلي', 'طرفي', 'زاوية'].where((t) => d.footB.containsKey(t)).toList();
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Padding(
          padding: EdgeInsets.only(top: 6, bottom: 4),
          child: Text('الرسومات الإنشائية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _petrol)),
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text('رسومات توضيحية مرسومة من الأرقام المحسوبة، وليست مخططات تنفيذية. قضبان الجسور والأعمدة مرسومة بعددها وقطرها المحسوب دون تفاصيل الوصل والتثبيت.', style: TextStyle(fontSize: 11.5, color: _muted, height: 1.5)),
        ),
        _card('مسقط الأعمدة (الأبعاد بالمتر)', [
          SizedBox(width: w, height: PlanPainter.heightFor(d, w), child: CustomPaint(painter: PlanPainter(d, false))),
          const SizedBox(height: 8),
          _legend(),
        ]),
        if (footTypes.isNotEmpty) ...[
          _card('مسقط الأساسات', [
            SizedBox(width: w, height: PlanPainter.heightFor(d, w), child: CustomPaint(painter: PlanPainter(d, true))),
            const SizedBox(height: 8),
            Wrap(spacing: 14, runSpacing: 6, children: [
              for (final t in footTypes)
                Text('قاعدة $t ${d.footB[t]!.toStringAsFixed(1)} × ${d.footB[t]!.toStringAsFixed(1)} م', style: const TextStyle(fontSize: 11.5, color: _muted)),
            ]),
          ]),
          _card('مقاطع القواعد', [
            for (final t in footTypes) ...[
              Text('قاعدة $t', style: const TextStyle(fontWeight: FontWeight.bold, color: _petrol, fontSize: 13)),
              SizedBox(
                width: w,
                height: FootingSectionPainter.heightFor(d.footB[t]!, d.footH[t]!, w),
                child: CustomPaint(painter: FootingSectionPainter(d.footB[t]!, d.footH[t]!, d.colSide[t] ?? 400)),
              ),
              Text('الخط البرتقالي: حديد التسليح السفلي، ${d.footBars[t] ?? ''}', style: const TextStyle(fontSize: 11.5, color: _muted)),
              const SizedBox(height: 14),
            ],
          ]),
        ],
        _card('مقاطع العناصر (الأبعاد بالمليمتر)', [
          Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 10, children: [
            _member('جسر', 'beam', d.beamB, d.beamH, nTop: d.beamTopN, diaTop: d.beamTopDia, nBot: d.beamBotN, diaBot: d.beamBotDia),
            if (d.colSide['داخلي'] != null) _member('عمود داخلي', 'col', d.colSide['داخلي']!, d.colSide['داخلي']!, nTop: d.colN, diaTop: d.colDia),
            _member('بلاطة', 'slab', 1000, d.slabH),
          ]),
        ]),
      ]);
    });
  }

  Widget _member(String label, String kind, double w, double h, {int nTop = 0, int diaTop = 0, int nBot = 0, int diaBot = 0}) {
    return Column(children: [
      SizedBox(width: 170, height: 150, child: CustomPaint(painter: SectionPainter(kind, w, h, nTop: nTop, diaTop: diaTop, nBot: nBot, diaBot: diaBot))),
      Text(label, style: const TextStyle(fontWeight: FontWeight.bold, color: _petrol, fontSize: 13)),
    ]);
  }
}
