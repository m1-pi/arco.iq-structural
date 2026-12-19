import 'package:flutter/material.dart';

void main() => runApp(const ArcoQApp());

const Color petrol = Color(0xFF0D292C);
const Color petrolLight = Color(0xFF174448);
const Color page = Color(0xFFF4F6F5);
const Color muted = Color(0xFF6E7C7C);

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
        fontFamily: 'Arial',
        appBarTheme: const AppBarTheme(
          backgroundColor: page, foregroundColor: petrol, elevation: 0,
          centerTitle: false,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true, fillColor: Colors.white,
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

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final modules = [
      ('الأساسات', Icons.foundation, 'القواعد واللبشة والأساسات الشريطية'),
      ('الأنظمة الإنشائية', Icons.account_tree_outlined, 'إطارات، جدران حاملة، جدران قصية وغيرها'),
      ('العناصر الخرسانية', Icons.domain, 'أعمدة وجسور وبلاطات وسلالم'),
      ('التحليل الإنشائي', Icons.query_stats, 'أحمال وتحليل وفحوص واستقرار'),
      ('التفاصيل التنفيذية', Icons.architecture, 'تسليح ومقاطع وتفاصيل وصلات'),
      ('التقارير والمخرجات', Icons.picture_as_pdf_outlined, 'تقارير PDF وجداول وملفات رسومات'),
    ];
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: Row(children: [
            ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.asset('assets/arco_q_logo.webp', width: 38, height: 38, fit: BoxFit.cover)),
            const SizedBox(width: 10),
            const Text('ARCO.Q', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          ]),
          actions: [
            IconButton(onPressed: () {}, icon: const Icon(Icons.notifications_none_rounded)),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: petrol, borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(begin: Alignment.topRight, end: Alignment.bottomLeft, colors: [petrolLight, petrol]),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('مساحة العمل الهندسية', style: TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 8),
                  const Text('من المخطط المعماري\nإلى التصميم الإنشائي', style: TextStyle(color: Colors.white, fontSize: 23, height: 1.35, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: petrol, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13)),
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewProjectPage())),
                    icon: const Icon(Icons.add),
                    label: const Text('إنشاء مشروع جديد', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ]),
              ),
              const SizedBox(height: 24),
              const Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('الأقسام الهندسية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: petrol)),
                Text('الإصدار الأولي', style: TextStyle(color: muted, fontSize: 12)),
              ]),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
                itemCount: modules.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 11, mainAxisSpacing: 11, childAspectRatio: 1.08),
                itemBuilder: (context, i) {
                  final m = modules[i];
                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('سيتم تفعيل هذا القسم ضمن مراحل التطوير التالية.'))),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFFE7ECEA))),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        Container(width: 40, height: 40, decoration: BoxDecoration(color: const Color(0xFFEAF1EF), borderRadius: BorderRadius.circular(12)), child: Icon(m.$2, color: petrol)),
                        Text(m.$1, style: const TextStyle(color: petrol, fontWeight: FontWeight.bold, fontSize: 14)),
                        Text(m.$3, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: muted, fontSize: 10.5, height: 1.4)),
                      ]),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(color: const Color(0xFFEAF0EE), borderRadius: BorderRadius.circular(16)),
                child: const Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(Icons.verified_user_outlined, color: petrol),
                  SizedBox(width: 10),
                  Expanded(child: Text('مخرجات ARCO.Q ستكون قابلة للمراجعة الهندسية. لا تُعتمد الرسومات أو الحسابات للتنفيذ قبل مراجعتها والتحقق من بيانات المشروع والكود المعتمد.', style: TextStyle(color: petrol, fontSize: 12, height: 1.55))),
                ]),
              ),
            ],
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
  final floors = TextEditingController(text: '1');
  final height = TextEditingController(text: '3.0');
  String building = 'سكني';
  String system = 'إطارات خرسانية';
  String soil = 'لا تتوفر نتائج فحوص التربة';
  String foundation = 'يُحدد لاحقاً';
  bool hasPlan = false;

  @override
  void dispose() { name.dispose(); floors.dispose(); height.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text('مشروع إنشائي جديد', style: TextStyle(fontWeight: FontWeight.bold))),
        body: ListView(padding: const EdgeInsets.all(18), children: [
          const Text('بيانات المشروع', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: petrol)),
          const SizedBox(height: 14),
          TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم المشروع', hintText: 'مثال: منزل سكني')),
          const SizedBox(height: 12),
          _drop('نوع المبنى', building, ['سكني','تجاري','إداري','صناعي'], (v) => setState(() => building = v)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: TextField(controller: floors, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'عدد الطوابق'))),
            const SizedBox(width: 10),
            Expanded(child: TextField(controller: height, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'ارتفاع الطابق (م)'))),
          ]),
          const SizedBox(height: 12),
          _drop('النظام الإنشائي', system, ['إطارات خرسانية','جدران حاملة','جدران قصية','نظام مزدوج','منشأ فولاذي','نظام مركب'], (v) => setState(() => system = v)),
          const SizedBox(height: 12),
          _drop('نوع الأساسات', foundation, ['يُحدد لاحقاً','قواعد منفردة','قواعد مشتركة','أساسات شريطية','لبشة','خوازيق'], (v) => setState(() => foundation = v)),
          const SizedBox(height: 22),
          const Text('بيانات التربة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: petrol)),
          const SizedBox(height: 8),
          _drop('حالة بيانات التربة', soil, ['لا تتوفر نتائج فحوص التربة','تتوفر نتائج فحوص التربة'], (v) => setState(() => soil = v)),
          if (soil == 'لا تتوفر نتائج فحوص التربة')
            Container(margin: const EdgeInsets.only(top: 10), padding: const EdgeInsets.all(13), decoration: BoxDecoration(color: const Color(0xFFFFF5E5), borderRadius: BorderRadius.circular(14)), child: const Text('يمكن متابعة إعداد المشروع والتحليل المبدئي. لن تُختلق قيمة لتحمل التربة، وسيُطلب استكمال البيانات والتحقق الجيوتكنيكي قبل اعتماد تصميم الأساسات للتنفيذ.', style: TextStyle(fontSize: 12, height: 1.55, color: Color(0xFF76521B)))),
          const SizedBox(height: 22),
          const Text('المخططات المعمارية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: petrol)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16), foregroundColor: petrol, side: const BorderSide(color: Color(0xFFB9C9C5))),
            onPressed: () => setState(() => hasPlan = !hasPlan),
            icon: Icon(hasPlan ? Icons.check_circle_outline : Icons.upload_file),
            label: Text(hasPlan ? 'تم تحديد المخطط (واجهة تجريبية)' : 'رفع مخطط معماري (سيُفعّل لاحقاً)'),
          ),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: petrol, padding: const EdgeInsets.symmetric(vertical: 16)),
            onPressed: () {
              if (name.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('يرجى إدخال اسم المشروع.')));
                return;
              }
              final floorCount = int.tryParse(floors.text.trim());
              final floorHeight = double.tryParse(height.text.trim());
              if (floorCount == null || floorCount < 1 || floorCount > 200 || floorHeight == null || floorHeight <= 0 || floorHeight > 20) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تحقق من عدد الطوابق وارتفاع الطابق المدخلين.')));
                return;
              }
              showDialog(context: context, builder: (_) => AlertDialog(
                title: const Text('تم التحقق من بيانات الإدخال'),
                content: Text('المشروع: ${name.text.trim()}\nعدد الطوابق: $floorCount\nارتفاع الطابق: $floorHeight م\nالنظام: $system\nالأساسات: $foundation\nالتربة: $soil\n\nهذه نسخة واجهات أولية؛ لم تُنفذ بعد محركات التحليل والتصميم أو قراءة ملفات CAD.'),
                actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('حسناً'))],
              ));
            },
            child: const Text('متابعة إلى إعداد التصميم', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ]),
      ),
    );
  }

  Widget _drop(String label, String value, List<String> options, ValueChanged<String> onChanged) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(labelText: label),
      items: options.map((e) => DropdownMenuItem(value: e, child: Text(e, overflow: TextOverflow.ellipsis))).toList(),
      onChanged: (v) { if (v != null) onChanged(v); },
    );
  }
}
