import 'dart:math' as math;

class ProjectInput {
  String id, created, name, building, system, foundation;
  int floors, baysX, baysY;
  double floorHeight, lengthM, widthM, bearing;
  bool soilAvailable;
  List<String> plans, soilFiles;

  ProjectInput({
    required this.id,
    required this.created,
    required this.name,
    required this.building,
    required this.system,
    required this.foundation,
    required this.floors,
    required this.baysX,
    required this.baysY,
    required this.floorHeight,
    required this.lengthM,
    required this.widthM,
    required this.bearing,
    required this.soilAvailable,
    required this.plans,
    required this.soilFiles,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'created': created,
        'name': name,
        'building': building,
        'system': system,
        'foundation': foundation,
        'floors': floors,
        'baysX': baysX,
        'baysY': baysY,
        'floorHeight': floorHeight,
        'lengthM': lengthM,
        'widthM': widthM,
        'bearing': bearing,
        'soilAvailable': soilAvailable,
        'plans': plans,
        'soilFiles': soilFiles,
      };

  factory ProjectInput.fromJson(Map<String, dynamic> j) => ProjectInput(
        id: j['id'] as String,
        created: j['created'] as String,
        name: j['name'] as String,
        building: j['building'] as String,
        system: j['system'] as String,
        foundation: j['foundation'] as String,
        floors: (j['floors'] as num).toInt(),
        baysX: (j['baysX'] as num).toInt(),
        baysY: (j['baysY'] as num).toInt(),
        floorHeight: (j['floorHeight'] as num).toDouble(),
        lengthM: (j['lengthM'] as num).toDouble(),
        widthM: (j['widthM'] as num).toDouble(),
        bearing: (j['bearing'] as num).toDouble(),
        soilAvailable: j['soilAvailable'] as bool,
        plans: List<String>.from(j['plans'] as List),
        soilFiles: List<String>.from(j['soilFiles'] as List),
      );
}

class ResultSection {
  final String title;
  final List<(String, String)> rows;
  final List<String> notes;
  ResultSection(this.title, this.rows, [this.notes = const []]);
}

class DrawData {
  double lx = 0, ly = 0, slabH = 0, beamB = 0, beamH = 0, wallT = 0;
  int baysX = 1, baysY = 1;
  bool hasFrame = false, bearingWall = false;
  int beamTopN = 0, beamTopDia = 0, beamBotN = 0, beamBotDia = 0, colN = 0, colDia = 0;
  final Map<String, double> colSide = {};
  final Map<String, double> footB = {};
  final Map<String, double> footH = {};
  final Map<String, String> footBars = {};
  final Map<String, int> footN = {};
  final Map<String, int> footDia = {};
}

class DesignResult {
  final List<ResultSection> sections;
  final List<String> warnings;
  final DrawData draw;
  DesignResult(this.sections, this.warnings, [DrawData? d]) : draw = d ?? DrawData();
}

const double _fc = 25.0, _fy = 420.0;

double _ceil(double v, double step) => (v / step).ceil() * step;
String _f(double v, [int d = 1]) => v.toStringAsFixed(d);
double _kgPerM(int dia) => dia * dia / 162.2;

class _Flex {
  final bool ok;
  final double as;
  _Flex(this.ok, this.as);
}

// تسليح انحناء لمقطع مستطيل: mu بـ kN.m ، b و d بالمليمتر
_Flex _flex(double muKnm, double b, double d) {
  final mu = muKnm * 1e6;
  final k = 2 * mu / (0.9 * 0.85 * _fc * b * d * d);
  if (k >= 1) return _Flex(false, 0);
  final as = 0.85 * _fc * b * d / _fy * (1 - math.sqrt(1 - k));
  return _Flex(as / (b * d) <= 0.0161, as);
}

class _SlabOut {
  final bool ok;
  final double asPos, asNeg, asMin;
  _SlabOut(this.ok, this.asPos, this.asNeg, this.asMin);
}

_SlabOut _slab(double h, double wu, double span) {
  final ln = math.max(1.0, span - 0.25);
  final d = h - 25;
  final m = wu * ln * ln;
  final pos = _flex(m / 14, 1000, d);
  final neg = _flex(m / 11, 1000, d);
  final vu = 1.15 * wu * ln / 2 * 1000;
  final phiVc = 0.75 * 0.17 * math.sqrt(_fc) * 1000 * d;
  final asMin = 0.0018 * 1000 * h;
  return _SlabOut(pos.ok && neg.ok && vu <= phiVc, math.max(pos.as, asMin), math.max(neg.as, asMin), asMin);
}

// يعيد وصف القضبان لكل متر ومساحة التسليح الفعلية mm2/m
(String, double) _slabBars(double as) {
  for (final dia in [10, 12, 14, 16]) {
    final a = math.pi * dia * dia / 4;
    final sp = math.min(250.0, (1000 * a / as / 10).floorToDouble() * 10);
    if (sp >= 100) return ('Ø$dia @ ${sp.toStringAsFixed(0)} مم', a * 1000 / sp);
  }
  return ('Ø16 @ 100 مم', 2010.6);
}

(int, int, double)? _pick(double as, double bb) {
  for (final dia in [16, 18, 20, 22, 25]) {
    final a = math.pi * dia * dia / 4;
    final n = math.max(2, (as / a).ceil());
    final nmax = ((bb - 100 + 25) / (dia + 25)).floor();
    if (n <= 2 * nmax) return (n, dia, n * a);
  }
  return null;
}

class _BeamOut {
  final bool ok;
  final double hb;
  final int topN, topDia, botN, botDia;
  final double asTop, asBot, stir, w;
  _BeamOut(this.ok, this.hb, this.topN, this.topDia, this.botN, this.botDia, this.asTop, this.asBot, this.stir, this.w);
}

_BeamOut _beam({
  required double span,
  required double wu,
  required double s,
  required double l,
  required double bb,
  required double hStart,
  required double slabH,
  required bool isShortDir,
}) {
  final m = s / l;
  final perSide = isShortDir ? wu * s / 3 : wu * s / 3 * (3 - m * m) / 2;
  for (var hb = hStart; hb <= 1000; hb += 50) {
    final self = 1.2 * 25 * bb / 1000 * (hb - slabH) / 1000;
    final w = 2 * perSide + self;
    final ln = math.max(1.0, span - 0.4);
    final d = hb - 60;
    final neg = _flex(w * ln * ln / 11, bb, d);
    final pos = _flex(w * ln * ln / 14, bb, d);
    if (!neg.ok || !pos.ok) continue;
    final asMin = math.max(0.25 * math.sqrt(_fc) / _fy, 1.4 / _fy) * bb * d;
    final top = _pick(math.max(neg.as, asMin), bb);
    final bot = _pick(math.max(pos.as, asMin), bb);
    if (top == null || bot == null) continue;
    final vu = 1.15 * w * ln / 2 * 1000;
    final vc = 0.17 * math.sqrt(_fc) * bb * d;
    double sp;
    if (vu <= 0.5 * 0.75 * vc) {
      sp = math.min(d / 2, 300.0);
    } else {
      final vs = vu / 0.75 - vc;
      if (vs > 0.66 * math.sqrt(_fc) * bb * d) continue;
      final lim = vs > 0.33 * math.sqrt(_fc) * bb * d ? math.min(d / 4, 300.0) : math.min(d / 2, 600.0);
      sp = math.min(157.08 * _fy * d / vs, lim);
    }
    sp = (sp / 10).floorToDouble() * 10;
    if (sp < 75) continue;
    return _BeamOut(true, hb, top.$1, top.$2, bot.$1, bot.$2, top.$3, bot.$3, sp, w);
  }
  return _BeamOut(false, hStart, 0, 0, 0, 0, 0, 0, 0, 0);
}

class _Footing {
  final bool ok;
  final double b, h;
  final String bars;
  final int n, dia;
  _Footing(this.ok, this.b, this.h, this.bars, [this.n = 0, this.dia = 0]);
}

_Footing _footing({
  required double pu,
  required double ps,
  required double cMm,
  required double q,
}) {
  final area = ps * 1.10 / q;
  final b = math.max(1.0, _ceil(math.sqrt(area), 0.1));
  final bMm = b * 1000;
  final qu = pu * 1000 / (bMm * bMm);
  final sf = math.sqrt(_fc);
  final lv0 = (bMm - cMm) / 2;
  double? dOk;
  for (var d = 200.0; d <= 1500; d += 10) {
    final c1 = cMm + d;
    final vuP = qu * (bMm * bMm - c1 * c1);
    final phiVcP = 0.75 * 0.33 * sf * 4 * c1 * d;
    if (vuP > phiVcP) continue;
    final lever = lv0 - d;
    final vu1 = lever > 0 ? qu * bMm * lever : 0.0;
    final phiVc1 = 0.75 * 0.17 * sf * bMm * d;
    if (vu1 > phiVc1) continue;
    final mu = qu * bMm * lv0 * lv0 / 2;
    final k = 2 * mu / (0.9 * 0.85 * _fc * bMm * d * d);
    if (k >= 1) continue;
    dOk = d;
    break;
  }
  if (dOk == null) return _Footing(false, b, 0, '');
  final h = math.max(400.0, _ceil(dOk + 90, 50));
  final d = h - 90;
  final mu = qu * bMm * lv0 * lv0 / 2;
  final k = 2 * mu / (0.9 * 0.85 * _fc * bMm * d * d);
  final asReq = 0.85 * _fc * bMm * d / _fy * (1 - math.sqrt(1 - k));
  final asMin = 0.0018 * bMm * h;
  final asDes = math.max(asReq, asMin);
  var dia = 16;
  var ab = 201.06;
  int bars(double a) => math.max(math.max(4, (asDes / a).ceil()), ((bMm - 150) / 300).ceil() + 1);
  var n = bars(ab);
  var sp = ((bMm - 150) / (n - 1) / 10).floor() * 10;
  if (sp < 100) {
    dia = 20;
    ab = 314.16;
    n = bars(ab);
    sp = ((bMm - 150) / (n - 1) / 10).floor() * 10;
  }
  return _Footing(true, b, h, '$n Ø$dia بكل اتجاه (تباعد ≈ $sp مم)', n, dia);
}

DesignResult design(ProjectInput p) {
  final warnings = <String>[];
  final sections = <ResultSection>[];
  final lx = p.lengthM / p.baysX, ly = p.widthM / p.baysY;
  final longS = math.max(lx, ly), shortS = math.min(lx, ly);
  final plan = p.lengthM * p.widthM;

  sections.add(ResultSection('ملخص المشروع', [
    ('نوع المبنى', p.building),
    ('عدد الطوابق', '${p.floors}'),
    ('النظام الإنشائي', p.system),
    ('نوع الأساس', p.foundation),
    ('أبعاد المبنى', '${_f(p.lengthM)} × ${_f(p.widthM)} م'),
    ('المحاور', '${p.baysX} × ${p.baysY} فتحة'),
    ('البحر في الاتجاهين', '${_f(lx, 2)} م  و  ${_f(ly, 2)} م'),
    ('مخططات معمارية مرفقة', p.plans.isEmpty ? 'لا يوجد' : p.plans.join('، ')),
  ]));

  if (p.system == 'منشأ فولاذي' || p.system == 'نظام مركب') {
    warnings.add(
        'تصميم المنشآت الفولاذية والمركبة غير مفعّل في هذه النسخة. المتاح حالياً: الإطارات الخرسانية والجدران الحاملة والجدران القصية والنظام المزدوج.');
    return DesignResult(sections, warnings);
  }

  final live = const {'سكني': 2.0, 'تجاري': 4.0, 'إداري': 2.5, 'صناعي': 5.0}[p.building] ?? 2.0;
  final bearingWall = p.system == 'جدران حاملة';

  var slabH = bearingWall
      ? math.max(120.0, _ceil(shortS * 1000 / 24, 10))
      : math.max(120.0, _ceil(2 * (lx + ly) * 1000 / 180, 10));
  final slabBase = slabH;
  double wD = 0, wu = 0, ws = 0;
  var sl = _slab(slabH, 0, shortS);
  for (var it = 0; it < 30; it++) {
    wD = 25 * slabH / 1000 + 2.0 + 1.5;
    wu = 1.2 * wD + 1.6 * live;
    ws = wD + live;
    sl = _slab(slabH, wu, shortS);
    if (sl.ok) break;
    slabH += 10;
  }

  final dd = DrawData()
    ..lx = lx
    ..ly = ly
    ..baysX = p.baysX
    ..baysY = p.baysY
    ..slabH = slabH
    ..bearingWall = bearingWall;

  sections.add(ResultSection('الأحمال المفترضة', [
    ('الحمل الحي', '${_f(live)} kN/m²'),
    ('وزن البلاطة الذاتي', '${_f(25 * slabH / 1000, 2)} kN/m²'),
    ('تشطيبات وقواطع', '2.0 kN/m²'),
    ('وزن تقريبي للجسور والجدران', '1.5 kN/m²'),
    ('الحمل الميت الكلي', '${_f(wD, 2)} kN/m²'),
    ('الحمل التصميمي (1.2D + 1.6L)', '${_f(wu, 2)} kN/m²'),
  ], [
    'مقاومة الخرسانة f′c = 25 MPa وحديد التسليح fy = 420 MPa.'
  ]));

  // البلاطة
  final posS = _slabBars(sl.asPos);
  final negS = _slabBars(sl.asNeg);
  final posL = _slabBars(math.max(sl.asMin, 0.6 * sl.asPos));
  final negL = _slabBars(math.max(sl.asMin, 0.6 * sl.asNeg));
  final slabKgM2 = (posS.$2 + posL.$2 + 0.6 * (negS.$2 + negL.$2)) * 0.00785;
  sections.add(ResultSection('البلاطة', [
    ('سماكة البلاطة', '${_f(slabH, 0)} مم'),
    ('تسليح سفلي: الاتجاه القصير', posS.$1),
    ('تسليح سفلي: الاتجاه الطويل', posL.$1),
    ('تسليح علوي فوق الجسور: القصير', negS.$1),
    ('تسليح علوي فوق الجسور: الطويل', negL.$1),
  ], [
    bearingWall
        ? 'بلاطة باتجاه واحد على الجدران الحاملة.'
        : 'السماكة ≈ المحيط ÷ 180. التسليح بتقدير محافظ: الاتجاه القصير كشريط باتجاه واحد (معاملات ACI)، والطويل ≈ 60٪ منه.',
    if (slabH > slabBase) 'زيدت السماكة من ${_f(slabBase, 0)} إلى ${_f(slabH, 0)} مم لتحقق مقاومة القص والانحناء.',
  ]));

  final types = <(String, double, double, int)>[
    ('داخلي', 1.0, 0.35, (p.baysX - 1) * (p.baysY - 1)),
    ('طرفي', 0.5, 0.25, 2 * (p.baysX - 1) + 2 * (p.baysY - 1)),
    ('زاوية', 0.25, 0.20, 4),
  ];
  final colPu = <String, double>{};
  final colPs = <String, double>{};
  final colSide = <String, double>{};

  double kgBeams = 0, kgCols = 0, kgFoot = 0, kgSlab = slabKgM2 * plan * p.floors;
  double volSlab = plan * slabH / 1000 * p.floors;
  double volBeams = 0, volCols = 0, volFoot = 0;
  var beamsOk = false;
  var colsOk = false;
  var footOk = false;

  if (!bearingWall) {
    final hb0 = math.max(350.0, _ceil(longS * 1000 / 18.5, 50));
    final bb = math.max(250.0, _ceil(hb0 / 2, 50));
    _BeamOut mk(double span, bool sh, double h) =>
        _beam(span: span, wu: wu, s: shortS, l: longS, bb: bb, hStart: h, slabH: slabH, isShortDir: sh);
    var bxo = mk(lx, lx <= ly, hb0);
    var byo = mk(ly, ly <= lx, hb0);
    if (bxo.ok && byo.ok) {
      final hbF = math.max(bxo.hb, byo.hb);
      if (hbF > bxo.hb) bxo = mk(lx, lx <= ly, hbF);
      if (hbF > byo.hb) byo = mk(ly, ly <= lx, hbF);
      beamsOk = bxo.ok && byo.ok;
      final hF = math.max(bxo.hb, byo.hb);
      dd.beamB = bb;
      dd.beamH = hF;
      dd.hasFrame = true;
      final big = lx >= ly ? bxo : byo;
      dd.beamTopN = big.topN;
      dd.beamTopDia = big.topDia;
      dd.beamBotN = big.botN;
      dd.beamBotDia = big.botDia;
      String r(_BeamOut o) => 'علوي ${o.topN} Ø${o.topDia}، سفلي ${o.botN} Ø${o.botDia}';
      sections.add(ResultSection('الجسور', [
        ('مقطع الجسر', '${_f(bb, 0)} × ${_f(hF, 0)} مم'),
        ('تسليح الجسر باتجاه الطول (بحر ${_f(lx, 2)} م)', r(bxo)),
        ('كانات الجسر باتجاه الطول', 'Ø10 @ ${_f(bxo.stir, 0)} مم (ساقان) قرب المساند'),
        ('تسليح الجسر باتجاه العرض (بحر ${_f(ly, 2)} م)', r(byo)),
        ('كانات الجسر باتجاه العرض', 'Ø10 @ ${_f(byo.stir, 0)} مم (ساقان) قرب المساند'),
      ], [
        'العلوي عند المساند والسفلي في منتصف البحر. حُسب لجسر داخلي بمعاملات ACI للجسور المستمرة، ويُطبَّق على الجسور الطرفية بالمقطع نفسه.',
        'لم تُحسب أطوال الوصل والتثبيت ولا تفاصيل التسليح عند العقد.',
      ]));
      if (beamsOk) {
        final perim = (2 * ((bb - 80) + (hF - 80)) + 200) / 1000;
        final lenX = (p.baysY + 1) * p.lengthM;
        final lenY = (p.baysX + 1) * p.widthM;
        double kg(_BeamOut o, double len) =>
            (o.asBot + 0.6 * o.asTop) * 1e-6 * 7850 * len + (len / (o.stir / 1000)) * perim * 0.617;
        kgBeams = (kg(bxo, lenX) + kg(byo, lenY)) * p.floors;
        volBeams = bb / 1000 * (hF - slabH) / 1000 * (lenX + lenY) * p.floors;
      }
    } else {
      warnings.add('تعذّر تصميم الجسور بعمق حتى 1000 مم؛ قلّل البحور (زد عدد الفتحات) أو غيّر النظام الإنشائي.');
      sections.add(ResultSection('الجسور', [('الحالة', 'المقطع غير كافٍ')]));
    }

    final rows = <(String, String)>[];
    for (final t in types) {
      if (t.$4 == 0) continue;
      final at = lx * ly * t.$2;
      final pu = wu * at * p.floors * 1.05;
      final ps = ws * at * p.floors * 1.05;
      final ag0 = pu * 1000 / (t.$3 * _fc);
      final side = math.max(300.0, _ceil(math.sqrt(ag0), 50));
      colPu[t.$1] = pu;
      colPs[t.$1] = ps;
      colSide[t.$1] = side;
      dd.colSide[t.$1] = side;
      final ag = side * side;
      final astReq = (pu * 1000 / (0.8 * 0.65) - 0.85 * _fc * ag) / (_fy - 0.85 * _fc);
      final ast = math.max(0.01 * ag, astReq);
      final rho = ast / ag;
      var dia = 25;
      var n = 4;
      for (final d in [16, 20, 25]) {
        final a = math.pi * d * d / 4;
        final nn = math.max(4, (ast / a / 4).ceil() * 4);
        dia = d;
        n = nn;
        if (nn <= 12) break;
      }
      final tie = math.min(math.min(16.0 * dia, 480.0), side);
      final tieSp = (tie / 10).floorToDouble() * 10;
      if (rho > 0.04) warnings.add('نسبة التسليح للعمود ال${t.$1} تتجاوز 4٪؛ كبّر مقطع العمود.');
      if (t.$1 == 'داخلي') {
        dd.colN = n;
        dd.colDia = dia;
      }
      rows.add((
        'عمود ${t.$1} (${t.$4})',
        '${_f(side, 0)} × ${_f(side, 0)} مم، تسليح $n Ø$dia (ρ = ${_f(n * math.pi * dia * dia / 4 / ag * 100, 1)}٪)، كانات Ø10 @ ${_f(tieSp, 0)} مم'
      ));
      final perim = (4 * (side - 80) + 200) / 1000;
      final perCol = n * _kgPerM(dia) * p.floorHeight + (p.floorHeight / (tieSp / 1000)) * perim * 0.617;
      kgCols += perCol * t.$4 * p.floors;
      volCols += ag / 1e6 * p.floorHeight * t.$4 * p.floors;
    }
    colsOk = true;
    sections.add(ResultSection('الأعمدة', rows, [
      'الأبعاد والتسليح للحمل المحوري فقط (حد أدنى ρ = 1٪)، دون عزوم الإطار ولا الأحمال الجانبية، ويلزم التحقق منها بتحليل كامل.',
    ]));
  }

  if (p.system == 'جدران قصية' || p.system == 'نظام مزدوج') {
    final t = p.floors <= 6 ? 200.0 : (p.floors <= 12 ? 250.0 : 300.0);
    final ratio = p.floors <= 4 ? 0.01 : (p.floors <= 10 ? 0.015 : 0.02);
    final k = p.system == 'نظام مزدوج' ? 0.7 : 1.0;
    final lw = ratio * plan * k / (t / 1000);
    dd.wallT = t;
    sections.add(ResultSection('الجدران القصية', [
      ('سماكة الجدار المقترحة', '${_f(t, 0)} مم'),
      ('مجموع أطوال الجدران في كل اتجاه', '≈ ${_f(lw, 1)} م'),
    ], [
      'تقدير أولي بنسبة مساحة الجدران إلى مساحة الطابق (${_f(ratio * k * 100, 1)}٪). لم يُحسب تسليحها ولا كمياتها، ويلزم تحليل زلزالي.'
    ]));
    warnings.add('كميات حديد الجدران القصية غير محسوبة، فمجموع الحديد أدناه لا يشملها.');
  }

  if (bearingWall) {
    final t = p.floors <= 2 ? 250.0 : 300.0;
    sections.add(ResultSection('الجدران الحاملة', [
      ('سماكة الجدار المقترحة', '${_f(t, 0)} مم'),
    ], [
      'النظام مناسب عادةً لمبانٍ منخفضة، ويحتاج تحقق من مقاومة الجدار وتوزيعها على المخطط.'
    ]));
    if (p.floors > 4) {
      warnings.add('الجدران الحاملة لأكثر من 4 طوابق تتطلب دراسة خاصة؛ يُفضّل نظام إطارات أو جدران قصية.');
    }
  }

  // الأساسات
  if (!p.soilAvailable) {
    sections.add(ResultSection('الأساسات', [('الحالة', 'لم يُصمَّم')], [
      'لا توجد نتائج فحص تربة. لم تُفترض قيمة لتحمّل التربة. أدخل تحمّل التربة المسموح من تقرير الفحص لإتمام تصميم الأساسات.'
    ]));
    warnings.add('لا يُعتمد أي تصميم للأساسات دون تقرير تربة معتمد.');
  } else if (bearingWall) {
    sections.add(ResultSection('الأساسات', [('الحالة', 'غير مفعّل لهذا النظام')], [
      'تصميم الأساسات الشريطية تحت الجدران الحاملة غير مفعّل بعد.'
    ]));
  } else if (p.foundation == 'قواعد منفردة' || p.foundation == 'يُحدد لاحقاً') {
    final rows = <(String, String)>[];
    var totalArea = 0.0;
    var failed = false;
    for (final t in types) {
      if (t.$4 == 0) continue;
      final f = _footing(pu: colPu[t.$1]!, ps: colPs[t.$1]!, cMm: colSide[t.$1]!, q: p.bearing);
      if (!f.ok) {
        failed = true;
        rows.add(('قاعدة ${t.$1}', 'الحمل كبير على هذا التحمّل؛ استخدم أساساً مشتركاً أو لبشة'));
        continue;
      }
      totalArea += t.$4 * f.b * f.b;
      dd.footB[t.$1] = f.b;
      dd.footH[t.$1] = f.h;
      dd.footBars[t.$1] = f.bars;
      dd.footN[t.$1] = f.n;
      dd.footDia[t.$1] = f.dia;
      rows.add(('قاعدة ${t.$1} (${t.$4})', '${_f(f.b, 1)} × ${_f(f.b, 1)} م، السماكة ${_f(f.h, 0)} مم'));
      rows.add(('تسليح القاعدة ${t.$1}', f.bars));
      kgFoot += t.$4 * 2 * f.n * (f.b - 0.1) * _kgPerM(f.dia);
      volFoot += t.$4 * f.b * f.b * f.h / 1000;
    }
    footOk = !failed;
    sections.add(ResultSection('الأساسات: قواعد منفردة', rows, [
      'تحمّل التربة المسموح المُدخل: ${_f(p.bearing, 0)} kPa. حُسبت القواعد لحمل محوري فقط (دون عزوم).',
      'التحقق: القص الثاقب، قص الاتجاه الواحد، والانحناء وفق مبادئ ACI 318.',
    ]));
    final ratio = totalArea / plan;
    if (failed || ratio > 0.5) {
      warnings.add('مجموع مساحة القواعد ≈ ${_f(ratio * 100, 0)}٪ من مساحة المبنى. إذا زادت عن 50٪ فالأفضل عادةً أساس مشترك أو لبشة.');
    }
  } else {
    final avg = ws * p.floors * 1.05;
    sections.add(ResultSection('الأساسات: ${p.foundation}', [
      ('الضغط المتوسط التقريبي على التربة', '≈ ${_f(avg, 0)} kPa'),
      ('تحمّل التربة المُدخل', '${_f(p.bearing, 0)} kPa'),
      ('الحالة', 'تصميم هذا النوع غير مفعّل بعد'),
    ], [
      'الضغط المتوسط يقيس فقط ملاءمة المبدأ، وليس تصميماً للأساس.'
    ]));
    if (avg > p.bearing * 0.8) {
      warnings.add('الضغط المتوسط يقترب من تحمّل التربة؛ يلزم تصميم أساس بمساحة أكبر وتحقق من الهبوط.');
    }
  }

  // الكميات
  if (!bearingWall && beamsOk && colsOk) {
    final totalKg = (kgSlab + kgBeams + kgCols + kgFoot) * 1.10;
    final vol = volSlab + volBeams + volCols + volFoot;
    sections.add(ResultSection('كميات حديد التسليح التقريبية', [
      ('حديد البلاطات', '${_f(kgSlab * 1.1, 0)} كغم'),
      ('حديد الجسور', '${_f(kgBeams * 1.1, 0)} كغم'),
      ('حديد الأعمدة', '${_f(kgCols * 1.1, 0)} كغم'),
      ('حديد الأساسات', footOk ? '${_f(kgFoot * 1.1, 0)} كغم' : 'غير محسوب'),
      ('المجموع', '${_f(totalKg, 0)} كغم ≈ ${_f(totalKg / 1000, 2)} طن'),
      ('حجم الخرسانة التقريبي', '${_f(vol, 1)} م³'),
      ('نسبة الحديد إلى الخرسانة', '≈ ${_f(totalKg / vol, 0)} كغم/م³'),
    ], [
      'تشمل زيادة 10٪ للتراكب والخطافات، ولا تشمل الهدر.',
      'للمقارنة فقط: تتراوح النسبة عادةً بين 80 و130 كغم/م³ في المباني الخرسانية الاعتيادية. تقدير أولي لا يغني عن جدول حصر تنفيذي.',
    ]));
    if (!footOk) warnings.add('مجموع الحديد لا يشمل الأساسات لعدم تصميمها.');
  }

  if (longS > 9) warnings.add('البحر ${_f(longS, 1)} م كبير لإطار خرساني عادي؛ راجع عدد المحاور.');
  if (shortS < 2.5) warnings.add('البحر ${_f(shortS, 1)} م صغير جداً؛ تأكد من عدد الفتحات المُدخل.');
  if (p.floors > 5) {
    warnings.add('الأحمال الجانبية (زلزال/رياح) غير مشمولة وقد تحكم الأبعاد لمبنى بهذا الارتفاع.');
  }
  warnings.add('النتائج تقدير أولي، وليست رسومات تنفيذية. يجب أن يراجعها مهندس إنشائي مرخّص قبل أي تنفيذ.');

  return DesignResult(sections, warnings, dd);
}
