import 'dart:convert';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'drawings.dart';
import 'dxf.dart';
import 'engine.dart';

void main() => runApp(const ArcoQApp());

const Color petrol = Color(0xFF0D292C);
const Color petrolLight = Color(0xFF174448);
const Color page = Color(0xFFF4F6F5);
const Color muted = Color(0xFF6E7C7C);
const String phone = '07751133885';

class ArcoQApp extends StatelessWidget {
  const ArcoQApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ARCO.Q',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: page,
        colorScheme: ColorScheme.fromSeed(seedColor: petrol, brightness: Brightness.light),
        appBarTheme: const AppBarTheme(backgroundColor: page, foregroundColor: petrol, elevation: 0, centerTitle: false),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFE3E9E7))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: petrol, width: 1.4)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        ),
      ),
      home: const DashboardPage(),
    );
  }
}

class Store {
  static Future<List<ProjectInput>> all() async {
    final sp = await SharedPreferences.getInstance();
    final list = sp.getStringList('projects') ?? [];
    final out = <ProjectInput>[];
    for (final s in list) {
      try {
        out.add(ProjectInput.fromJson(jsonDecode(s) as Map<String, dynamic>));
      } catch (_) {}
    }
    return out;
  }

  static Future<void> save(ProjectInput p) async {
    final sp = await SharedPreferences.getInstance();
    final list = sp.getStringList('projects') ?? [];
    list.removeWhere((s) {
      try {
        return (jsonDecode(s) as Map<String, dynamic>)['id'] == p.id;
      } catch (_) {
        return true;
      }
    });
    list.insert(0, jsonEncode(p.toJson()));
    await sp.setStringList('projects', list);
  }

  static Future<void> delete(String id) async {
    final sp = await SharedPreferences.getInstance();
    final list = sp.getStringList('projects') ?? [];
    list.removeWhere((s) {
      try {
        return (jsonDecode(s) as Map<String, dynamic>)['id'] == id;
      } catch (_) {
        return true;
      }
    });
    await sp.setStringList('projects', list);
  }
}

class Footer extends StatelessWidget {
  const Footer({super.key});
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(top: 28, bottom: 8),
      child: Column(children: [
        Divider(color: Color(0xFFD5DEDB)),
        SizedBox(height: 10),
        Text('جميع الحقوق محفوظة لمكتب arco.iq', textAlign: TextAlign.center, style: TextStyle(color: petrol, fontWeight: FontWeight.bold, fontSize: 13)),
        SizedBox(height: 4),
        Text('صلاح الدين – سامراء', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12)),
      ]),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  List<ProjectInput> projects = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = await Store.all();
    if (mounted) setState(() => projects = l);
  }

  Future<void> _open(Widget w) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    const steps = [
      ('1', 'ارفع المخطط المعماري', 'ملفات DWG أو DXF أو PDF'),
      ('2', 'حدّد النظام والأساس والتربة', 'النظام الإنشائي ونوع الأساس وتحمّل التربة'),
      ('3', 'استلم التصميم الأولي', 'مقاطع البلاطات والجسور والأعمدة والقواعد'),
    ];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          toolbarHeight: 78,
          title: Row(children: [
            ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset('assets/icon.png', width: 48, height: 48, fit: BoxFit.cover)),
            const SizedBox(width: 12),
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text('ARCO.Q', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2, fontSize: 20)),
              const Text('للعمارة والبناء', style: TextStyle(fontSize: 12.5, color: muted, fontWeight: FontWeight.w600)),
              const Text(phone, textDirection: TextDirection.ltr, style: TextStyle(fontSize: 12.5, color: petrolLight, fontWeight: FontWeight.bold)),
            ]),
          ]),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [petrolLight, petrol]),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('مساحة العمل الهندسية', style: TextStyle(color: Colors.white70, fontSize: 13)),
                      const SizedBox(height: 8),
                      const Text('من المخطط المعماري\nإلى التصميم الإنشائي', style: TextStyle(color: Colors.white, fontSize: 23, height: 1.35, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 18),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: petrol, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13)),
                        onPressed: () => _open(const NewProjectPage()),
                        icon: const Icon(Icons.add),
                        label: const Text('إنشاء مشروع جديد', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 22),
                  const Text('كيف يعمل التطبيق', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: petrol)),
                  const SizedBox(height: 10),
                  for (final s in steps)
                    Container(
                      margin: const EdgeInsets.only(bottom: 9),
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE7ECEA))),
                      child: Row(children: [
                        CircleAvatar(radius: 15, backgroundColor: petrol, child: Text(s.$1, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(s.$2, style: const TextStyle(color: petrol, fontWeight: FontWeight.bold)),
                            Text(s.$3, style: const TextStyle(color: muted, fontSize: 12)),
                          ]),
                        ),
                      ]),
                    ),
                  const SizedBox(height: 14),
                  const Text('مشاريعي', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: petrol)),
                  const SizedBox(height: 8),
                  if (projects.isEmpty)
                    const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('لا توجد مشاريع محفوظة بعد.', style: TextStyle(color: muted))),
                  for (final p in projects)
                    Card(
                      color: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFE7ECEA))),
                      child: ListTile(
                        title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold, color: petrol)),
                        subtitle: Text('${p.system} • ${p.floors} طوابق'),
                        onTap: () => _open(ResultsPage(project: p)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            await Store.delete(p.id);
                            _load();
                          },
                        ),
                      ),
                    ),
                  const Footer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class NewProjectPage extends StatefulWidget {
  const NewProjectPage({super.key});
  @override
  State<NewProjectPage> createState() => _NewProjectPageState();
}

class _NewProjectPageState extends State<NewProjectPage> {
  final name = TextEditingController();
  final floors = TextEditingController(text: '3');
  final height = TextEditingController(text: '3.0');
  final lengthC = TextEditingController();
  final widthC = TextEditingController();
  final baysX = TextEditingController(text: '4');
  final baysY = TextEditingController(text: '3');
  final bearing = TextEditingController();
  String building = 'سكني';
  String system = 'إطارات خرسانية';
  String soil = 'لا تتوفر نتائج فحوص التربة';
  String foundation = 'يُحدد لاحقاً';
  List<String> plans = [];
  List<String> soilFiles = [];

  @override
  void dispose() {
    for (final c in [name, floors, height, lengthC, widthC, baysX, baysY, bearing]) {
      c.dispose();
    }
    super.dispose();
  }

  String _label(PlatformFile f) => '${f.name} (${(f.size / 1024).round()} KB)';

  Future<void> _pickPlans() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf', 'dwg', 'dxf'], allowMultiple: true, withData: true);
    if (r == null) return;
    setState(() => plans = r.files.map(_label).toList());
    String? note;
    for (final f in r.files) {
      final ext = (f.extension ?? '').toLowerCase();
      if (ext == 'dxf' && f.bytes != null) {
        final info = readDxf(utf8.decode(f.bytes!, allowMalformed: true));
        if (info != null) {
          setState(() {
            lengthC.text = info.longM.toStringAsFixed(1);
            widthC.text = info.shortM.toStringAsFixed(1);
            baysX.text = math.max(1, (info.longM / 5).round()).toString();
            baysY.text = math.max(1, (info.shortM / 5).round()).toString();
          });
          note = 'قُرئ مخطط DXF: الأبعاد التقريبية ${info.longM.toStringAsFixed(1)} × ${info.shortM.toStringAsFixed(1)} م (الوحدة: ${info.unit}). عدد الفتحات اقتراح بحر 5 م؛ راجع كل الأرقام قبل المتابعة.';
          break;
        }
        note ??= 'لم أستطع استخراج أبعاد من ملف DXF هذا. أدخل الأبعاد يدوياً.';
      } else if (ext == 'dwg') {
        note ??= 'ملف DWG لا يُقرأ تلقائياً. من AutoCAD احفظ نسخة DXF (Save As ثم DXF) وارفعها لتُقرأ الأبعاد.';
      } else if (ext == 'pdf') {
        note ??= 'ملف PDF حُفظ مع المشروع ولا تُقرأ أبعاده تلقائياً. أدخل الأبعاد يدوياً.';
      }
    }
    if (note != null && mounted) _msg(note);
  }

  Future<void> _pickSoil() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'], allowMultiple: true);
    if (r != null) setState(() => soilFiles = r.files.map(_label).toList());
  }

  void _msg(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t), duration: const Duration(seconds: 8)));

  Future<void> _submit() async {
    final n = name.text.trim();
    final fl = int.tryParse(floors.text.trim());
    final fh = double.tryParse(height.text.trim());
    final len = double.tryParse(lengthC.text.trim());
    final wid = double.tryParse(widthC.text.trim());
    final bx = int.tryParse(baysX.text.trim());
    final by = int.tryParse(baysY.text.trim());
    final soilOk = soil == 'تتوفر نتائج فحوص التربة';
    final q = double.tryParse(bearing.text.trim());
    if (n.isEmpty) return _msg('يرجى إدخال اسم المشروع.');
    if (fl == null || fl < 1 || fl > 40 || fh == null || fh <= 0 || fh > 10) return _msg('تحقق من عدد الطوابق وارتفاع الطابق.');
    if (len == null || wid == null || len < 3 || wid < 3 || len > 200 || wid > 200) return _msg('أدخل طول وعرض المبنى من المخطط بالمتر.');
    if (bx == null || by == null || bx < 1 || by < 1 || bx > 30 || by > 30) return _msg('تحقق من عدد الفتحات بين المحاور.');
    if (soilOk && (q == null || q < 50 || q > 1000)) return _msg('أدخل تحمّل التربة المسموح من تقرير الفحص (kPa).');
    final p = ProjectInput(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      created: DateTime.now().toIso8601String(),
      name: n,
      building: building,
      system: system,
      foundation: foundation,
      floors: fl,
      baysX: bx,
      baysY: by,
      floorHeight: fh,
      lengthM: len,
      widthM: wid,
      bearing: soilOk ? q! : 0,
      soilAvailable: soilOk,
      plans: plans,
      soilFiles: soilFiles,
    );
    await Store.save(p);
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ResultsPage(project: p)));
  }

  @override
  Widget build(BuildContext context) {
    final soilOk = soil == 'تتوفر نتائج فحوص التربة';
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('مشروع إنشائي جديد', style: TextStyle(fontWeight: FontWeight.bold))),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(padding: const EdgeInsets.all(18), children: [
              _h('1) المخططات المعمارية'),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), foregroundColor: petrol, side: const BorderSide(color: Color(0xFFB9C9C5))),
                onPressed: _pickPlans,
                icon: Icon(plans.isEmpty ? Icons.upload_file : Icons.check_circle_outline),
                label: Text(plans.isEmpty ? 'رفع المخطط (DXF / DWG / PDF)' : 'تم اختيار ${plans.length} ملف'),
              ),
              for (final f in plans) Padding(padding: const EdgeInsets.only(top: 4), child: Text('• $f', style: const TextStyle(color: muted, fontSize: 12))),
              _note('ملفات DXF تُقرأ أبعادها تلقائياً. DWG وPDF تُحفظ مع المشروع فقط، لذلك أدخل أبعادها أدناه أو احفظ DWG بصيغة DXF من AutoCAD.'),
              const SizedBox(height: 18),
              _h('2) بيانات المبنى'),
              TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم المشروع', hintText: 'مثال: منزل سكني')),
              const SizedBox(height: 12),
              _drop('نوع المبنى', building, ['سكني', 'تجاري', 'إداري', 'صناعي'], (v) => setState(() => building = v)),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _num(floors, 'عدد الطوابق', false)),
                const SizedBox(width: 10),
                Expanded(child: _num(height, 'ارتفاع الطابق (م)', true)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _num(lengthC, 'طول المبنى (م)', true)),
                const SizedBox(width: 10),
                Expanded(child: _num(widthC, 'عرض المبنى (م)', true)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _num(baysX, 'عدد الفتحات بالطول', false)),
                const SizedBox(width: 10),
                Expanded(child: _num(baysY, 'عدد الفتحات بالعرض', false)),
              ]),
              _note('الفتحة هي المسافة بين محورين متتاليين من الأعمدة. مثال: مبنى طوله 20 م بخمسة أعمدة على طوله يعني 4 فتحات.'),
              const SizedBox(height: 18),
              _h('3) النظام الإنشائي والأساس'),
              _drop('النظام الإنشائي', system, ['إطارات خرسانية', 'جدران حاملة', 'جدران قصية', 'نظام مزدوج', 'منشأ فولاذي', 'نظام مركب'], (v) => setState(() => system = v)),
              const SizedBox(height: 12),
              _drop('نوع الأساسات', foundation, ['يُحدد لاحقاً', 'قواعد منفردة', 'قواعد مشتركة', 'أساسات شريطية', 'لبشة', 'خوازيق'], (v) => setState(() => foundation = v)),
              const SizedBox(height: 18),
              _h('4) بيانات التربة'),
              _drop('حالة بيانات التربة', soil, ['لا تتوفر نتائج فحوص التربة', 'تتوفر نتائج فحوص التربة'], (v) => setState(() => soil = v)),
              if (!soilOk)
                Container(
                  margin: const EdgeInsets.only(top: 10),
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(color: const Color(0xFFFFF5E5), borderRadius: BorderRadius.circular(14)),
                  child: const Text('يمكنك المتابعة، وسيُصمَّم الهيكل العلوي. لن تُفترض قيمة لتحمّل التربة ولن تُصمَّم الأساسات قبل توفر التقرير.', style: TextStyle(fontSize: 12, height: 1.55, color: Color(0xFF76521B))),
                ),
              if (soilOk) ...[
                const SizedBox(height: 12),
                _num(bearing, 'تحمّل التربة المسموح (kPa)', true),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), foregroundColor: petrol, side: const BorderSide(color: Color(0xFFB9C9C5))),
                  onPressed: _pickSoil,
                  icon: Icon(soilFiles.isEmpty ? Icons.attach_file : Icons.check_circle_outline),
                  label: Text(soilFiles.isEmpty ? 'إرفاق تقرير التربة (اختياري)' : 'تم إرفاق ${soilFiles.length} ملف'),
                ),
                _note('الرقم المُدخل يؤخذ من تقرير الفحص المعتمد. المرفق يُحفظ اسمه فقط ولا يُقرأ تلقائياً.'),
              ],
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: petrol, padding: const EdgeInsets.symmetric(vertical: 16)),
                onPressed: _submit,
                child: const Text('احسب التصميم الأولي', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const Footer(),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _h(String t) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: petrol)));
  Widget _note(String t) => Padding(padding: const EdgeInsets.only(top: 8), child: Text(t, style: const TextStyle(fontSize: 11.5, color: muted, height: 1.5)));
  Widget _num(TextEditingController c, String l, bool dec) => TextField(controller: c, keyboardType: TextInputType.numberWithOptions(decimal: dec), decoration: InputDecoration(labelText: l));

  Widget _drop(String label, String value, List<String> options, ValueChanged<String> onChanged) {
    return DropdownButtonFormField<String>(
      value: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: options.map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}

class ResultsPage extends StatelessWidget {
  final ProjectInput project;
  const ResultsPage({super.key, required this.project});

  void _exportDxf(BuildContext context, DrawData d) {
    final text = buildDxf(d, project.name);
    showDialog<void>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('تصدير مسقط DXF'),
          content: const Text(
              'اضغط «نسخ»، ثم افتح Notepad والصق المحتوى واحفظه باسم plan.dxf (اختر All files). يفتح الملف في AutoCAD وبرامج الرسم الأخرى. المسقط يتضمن المحاور والجسور والأعمدة والقواعد وجدول مقاطعها بالإنجليزية.',
              style: TextStyle(height: 1.6)),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: text));
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم النسخ (${(text.length / 1024).round()} KB). الصقه في Notepad.')));
                }
              },
              child: const Text('نسخ'),
            ),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = design(project);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: Text(project.name, style: const TextStyle(fontWeight: FontWeight.bold))),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(padding: const EdgeInsets.all(18), children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFFFFF5E5), borderRadius: BorderRadius.circular(16)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('تنبيهات مهمة', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF76521B))),
                  const SizedBox(height: 6),
                  for (final w in r.warnings) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $w', style: const TextStyle(fontSize: 12.5, height: 1.5, color: Color(0xFF76521B)))),
                ]),
              ),
              const SizedBox(height: 14),
              for (final s in r.sections)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE7ECEA))),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(s.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: petrol)),
                    const SizedBox(height: 8),
                    for (final row in s.rows)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(flex: 4, child: Text(row.$1, style: const TextStyle(color: muted, fontSize: 13))),
                          Expanded(flex: 6, child: Text(row.$2, style: const TextStyle(color: petrol, fontWeight: FontWeight.w600, fontSize: 13))),
                        ]),
                      ),
                    for (final n in s.notes) Padding(padding: const EdgeInsets.only(top: 6), child: Text(n, style: const TextStyle(fontSize: 11.5, color: muted, height: 1.5))),
                  ]),
                ),
              if (r.draw.hasFrame)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14), foregroundColor: petrol, side: const BorderSide(color: Color(0xFFB9C9C5))),
                    onPressed: () => _exportDxf(context, r.draw),
                    icon: const Icon(Icons.download),
                    label: const Text('تصدير مسقط DXF لبرامج الرسم'),
                  ),
                ),
              if (r.draw.hasFrame) DrawingsSection(d: r.draw),
              const Footer(),
            ]),
          ),
        ),
      ),
    );
  }
}
