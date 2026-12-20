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
  final Map<String, double> colSide = {};
  final Map<String, double> footB = {};
  final Map<String, double> footH = {};
  final Map<String, String> footBars = {};
}

class DesignResult {
  final List<ResultSection> sections;
  final List<String> warnings;
  final DrawData draw;
  DesignResult(this.sections, this.warnings, [DrawData? d]) : draw = d ?? DrawData();
}

double _ceil(double v, double step) => (v / step).ceil() * step;
String _f(double v, [int d = 1]) => v.toStringAsFixed(d);

class _Footing {
  final bool ok;
  final double b, h;
  final String bars;
  _Footing(this.ok, this.b, this.h, this.bars);
}

_Footing _footing({
  required double pu,
  required double ps,
  required double cMm,
  required double q,
  required double fc,
  required double fy,
}) {
  final area = ps * 1.10 / q;
  final b = math.max(1.0, _ceil(math.sqrt(area), 0.1));
  final bMm = b * 1000;
  final qu = pu * 1000 / (bMm * bMm);
  final sf = math.sqrt(fc);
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
    final k = 2 * mu / (0.9 * 0.85 * fc * bMm * d * d);
    if (k >= 1) continue;
    dOk = d;
    break;
  }
  if (dOk == null) return _Footing(false, b, 0, '');
  final h = math.max(400.0, _ceil(dOk + 90, 50));
  final d = h - 90;
  final mu = qu * bMm * lv0 * lv0 / 2;
  final k = 2 * mu / (0.9 * 0.85 * fc * bMm * d * d);
  final asReq = 0.85 * fc * bMm * d / fy * (1 - math.sqrt(1 - k));
  final asMin = 0.0018 * bMm * h;
  final asDes = math.max(asReq, asMin);
  var dia = 16;
  var ab = 201.06;
  int bars(double a) =>
      math.max(math.max(4, (asDes / a).ceil()), ((bMm - 150) / 300).ceil() + 1);
  var n = bars(ab);
  var sp = ((bMm - 150) / (n - 1) / 10).floor() * 10;
  if (sp < 100) {
    dia = 20;
    ab = 314.16;
    n = bars(ab);
    sp = ((bMm - 150) / (n - 1) / 10).floor() * 10;
  }
  return _Footing(true, b, h, '$n Ø$dia بكل اتجاه (تباعد ≈ $sp مم)');
}

DesignResult design(ProjectInput p) {
  const fc = 25.0, fy = 420.0;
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

  final live = const {
        'سكني': 2.0,
        'تجاري': 4.0,
        'إداري': 2.5,
        'صناعي': 5.0,
      }[p.building] ??
      2.0;
  final bearingWall = p.system == 'جدران حاملة';

  final slabH = bearingWall
      ? math.max(120.0, _ceil(shortS * 1000 / 24, 10))
      : math.max(120.0, _ceil(2 * (lx + ly) * 1000 / 180, 10));
  final wD = 25 * slabH / 1000 + 2.0 + 1.5;
  final wu = 1.2 * wD + 1.6 * live;
  final ws = wD + live;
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

  sections.add(ResultSection('البلاطة', [
    ('سماكة البلاطة', '${_f(slabH, 0)} مم'),
    ('طريقة التقدير',
        bearingWall ? 'بلاطة باتجاه واحد: البحر الأقصر ÷ 24' : 'بلاطة باتجاهين مع جسور: المحيط ÷ 180'),
  ]));

  final types = <(String, double, double, int)>[
    ('داخلي', 1.0, 0.35, (p.baysX - 1) * (p.baysY - 1)),
    ('طرفي', 0.5, 0.25, 2 * (p.baysX - 1) + 2 * (p.baysY - 1)),
    ('زاوية', 0.25, 0.20, 4),
  ];

  final colPu = <String, double>{};
  final colPs = <String, double>{};
  final colSide = <String, double>{};

  if (!bearingWall) {
    final hb = math.max(350.0, _ceil(longS * 1000 / 18.5, 50));
    final bb = math.max(250.0, _ceil(hb / 2, 50));
    dd.beamB = bb;
    dd.beamH = hb;
    dd.hasFrame = true;
    sections.add(ResultSection('الجسور', [
      ('مقطع الجسر المقترح', '${_f(bb, 0)} × ${_f(hb, 0)} مم'),
      ('طريقة التقدير', 'العمق = أطول بحر ÷ 18.5 (جسر مستمر من طرف واحد)'),
    ]));

    final rows = <(String, String)>[];
    for (final t in types) {
      if (t.$4 == 0) continue;
      final at = lx * ly * t.$2;
      final pu = wu * at * p.floors * 1.05;
      final ps = ws * at * p.floors * 1.05;
      final ag = pu * 1000 / (t.$3 * fc);
      final side = math.max(300.0, _ceil(math.sqrt(ag), 50));
      colPu[t.$1] = pu;
      colPs[t.$1] = ps;
      colSide[t.$1] = side;
      dd.colSide[t.$1] = side;
      rows.add((
        'عمود ${t.$1} (${t.$4} عمود)',
        '${_f(side, 0)} × ${_f(side, 0)} مم — الحمل التصميمي ${_f(pu, 0)} kN'
      ));
    }
    sections.add(ResultSection('الأعمدة', rows, [
      'الأبعاد تقدير أولي للحمل المحوري فقط، ولا تتضمن تأثير العزوم والأحمال الجانبية.',
      'لم تُحسب كمية حديد التسليح للأعمدة بعد.',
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
      'تقدير أولي بنسبة مساحة الجدران إلى مساحة الطابق (${_f(ratio * k * 100, 1)}٪)، ويحتاج لتحليل زلزالي لتحديد المواقع والأبعاد الفعلية.'
    ]));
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
    sections.add(ResultSection('الأساسات', [
      ('الحالة', 'لم يُصمَّم'),
    ], [
      'لا توجد نتائج فحص تربة. لم تُفترض قيمة لتحمّل التربة. أدخل تحمّل التربة المسموح من تقرير الفحص لإتمام تصميم الأساسات.'
    ]));
    warnings.add('لا يُعتمد أي تصميم للأساسات دون تقرير تربة معتمد.');
  } else if (bearingWall) {
    sections.add(ResultSection('الأساسات', [
      ('الحالة', 'غير مفعّل لهذا النظام'),
    ], [
      'تصميم الأساسات الشريطية تحت الجدران الحاملة غير مفعّل بعد.'
    ]));
  } else if (p.foundation == 'قواعد منفردة' || p.foundation == 'يُحدد لاحقاً') {
    final rows = <(String, String)>[];
    var totalArea = 0.0;
    var failed = false;
    for (final t in types) {
      if (t.$4 == 0) continue;
      final f = _footing(
        pu: colPu[t.$1]!,
        ps: colPs[t.$1]!,
        cMm: colSide[t.$1]!,
        q: p.bearing,
        fc: fc,
        fy: fy,
      );
      if (!f.ok) {
        failed = true;
        rows.add(('قاعدة ${t.$1}', 'الحمل كبير على هذا التحمّل؛ استخدم أساساً مشتركاً أو لبشة'));
        continue;
      }
      totalArea += t.$4 * f.b * f.b;
      dd.footB[t.$1] = f.b;
      dd.footH[t.$1] = f.h;
      dd.footBars[t.$1] = f.bars;
      rows.add((
        'قاعدة ${t.$1} (${t.$4})',
        '${_f(f.b, 1)} × ${_f(f.b, 1)} م، السماكة ${_f(f.h, 0)} مم'
      ));
      rows.add(('تسليح القاعدة ${t.$1}', f.bars));
    }
    sections.add(ResultSection('الأساسات: قواعد منفردة', rows, [
      'تحمّل التربة المسموح المُدخل: ${_f(p.bearing, 0)} kPa. حُسبت القواعد لحمل محوري فقط (دون عزوم).',
      'التحقق: القص الثاقب، قص الاتجاه الواحد، والانحناء وفق مبادئ ACI 318.',
    ]));
    final ratio = totalArea / plan;
    if (failed || ratio > 0.5) {
      warnings.add(
          'مجموع مساحة القواعد ≈ ${_f(ratio * 100, 0)}٪ من مساحة المبنى. إذا زادت عن 50٪ فالأفضل عادةً أساس مشترك أو لبشة.');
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

  // تنبيهات عامة
  if (longS > 9) warnings.add('البحر ${_f(longS, 1)} م كبير لإطار خرساني عادي؛ راجع عدد المحاور.');
  if (shortS < 2.5) warnings.add('البحر ${_f(shortS, 1)} م صغير جداً؛ تأكد من عدد الفتحات المُدخل.');
  if (p.floors > 5) {
    warnings.add('الأحمال الجانبية (زلزال/رياح) غير مشمولة وقد تحكم الأبعاد لمبنى بهذا الارتفاع.');
  }
  warnings.add('النتائج تقدير أولي لمقاطع العناصر، وليست رسومات تنفيذية. يجب أن يراجعها مهندس إنشائي مرخّص قبل أي تنفيذ.');

  return DesignResult(sections, warnings, dd);
}
