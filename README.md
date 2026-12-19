# ARCO.Q — البناء المجاني لكل المنصات

هذا المشروع يُبنى تلقائياً عبر GitHub Actions (مجاني للمستودعات العامة) إلى:
Android (APK) • Windows • macOS • iOS (غير موقّع) • Web (يعمل على الآيفون كتطبيق PWA).

## الخطوات (بدون تثبيت أي أدوات)
1. أنشئ حساباً مجانياً على github.com ثم مستودعاً **عاماً (Public)** جديداً.
2. ارفع محتويات هذا المجلد كلها (بما فيها المجلد المخفي `.github`) إلى المستودع على الفرع `main`.
3. من تبويب **Settings → Pages** اختر Source = **GitHub Actions**.
4. من تبويب **Actions** انتظر انتهاء البناء (10–15 دقيقة تقريباً).
5. من صفحة التشغيل ستجد قسم **Artifacts**: حمّل `ARCO_Q-android-apk` و`ARCO_Q-windows` و`ARCO_Q-macos`.
6. رابط نسخة الويب: `https://اسم-حسابك.github.io/اسم-المستودع/`

## التثبيت
- **Android:** انقل `app-release.apk` للهاتف وثبّته (اسمح بالتثبيت من مصدر غير معروف).
- **Windows:** فك ضغط المجلد وشغّل `arco_q.exe`.
- **iPhone (مجاناً):** افتح رابط الويب في Safari ← زر المشاركة ← **Add to Home Screen**.
- **macOS:** فك الضغط؛ عند أول تشغيل: كليك يمين ← Open.

## ملاحظة عن iOS الأصلي
نسخة iOS الأصلية لا تُثبّت على الآيفون دون توقيع Apple. التوقيع المجاني (Apple ID عادي عبر Xcode) يعمل 7 أيام فقط، والنشر الدائم (TestFlight / App Store) يتطلب اشتراك Apple Developer (99$ سنوياً). لذلك الخيار المجاني الدائم للآيفون هو نسخة الويب.

---
# ARCO.Q — دليل التثبيت والتشغيل (نسخة تأسيسية)

## ما الذي تتضمنه هذه النسخة؟
- تطبيق Flutter مستقل باسم ARCO.Q.
- واجهة عربية باتجاه RTL وهوية لونية مستوحاة من الشعار المرفق.
- شاشة رئيسية وأقسام أولية.
- نموذج إنشاء مشروع: نوع المبنى، عدد الطوابق، ارتفاع الطابق، النظام الإنشائي، نوع الأساس، وحالة بيانات التربة.
- عند عدم توفر نتائج التربة يمكن متابعة إعداد المشروع، دون اختلاق قيمة تحمل أو اعتماد الأساسات للتنفيذ.

## تنبيه مهم
هذه النسخة هي هيكل واجهات (UI prototype) وليست برنامج تصميم إنشائي جاهزاً. لا تنفذ حالياً تحليل أحمال أو تصميم عناصر وفق ACI 318، ولا تقرأ DWG/PDF، ولا تنتج رسومات تنفيذية أو تقارير PDF هندسية. لا تستخدم نتائجها للتنفيذ. هذه الوظائف ستحتاج إلى مراحل برمجة واختبار هندسي مستقلة.

## تثبيت الأدوات على Windows
1. نزّل وثبّت Git for Windows من الموقع الرسمي: https://git-scm.com/download/win
2. نزّل Flutter SDK من: https://docs.flutter.dev/get-started/install/windows/mobile
3. فك ضغط Flutter في مسار بسيط مثل `C:\src\flutter` (تجنب وضعه داخل Program Files).
4. أضف `C:\src\flutter\bin` إلى متغير Path في Windows، ثم افتح نافذة PowerShell جديدة.
5. ثبّت Android Studio من: https://developer.android.com/studio
6. من Android Studio افتح SDK Manager وثبّت Android SDK Platform وAndroid SDK Build-Tools وAndroid SDK Command-line Tools، ثم وافق على التراخيص.
7. ثبّت إضافة Flutter وإضافة Dart في VS Code (اختياري لكنه مريح).
8. افتح PowerShell ونفّذ:

```powershell
flutter doctor
flutter doctor --android-licenses
```

اقرأ مخرجات `flutter doctor` وعالج أي بند Android toolchain غير مكتمل.

## فتح المشروع وتشغيله
1. فك ضغط `ARCO_Q_starter.zip`.
2. افتح المجلد `ARCO_Q` في VS Code أو Android Studio. يجب أن يكون `pubspec.yaml` في جذر المجلد المفتوح.
3. افتح Terminal داخل المجلد ونفّذ:

```powershell
flutter pub get
flutter analyze
flutter run
```

4. لتشغيله على هاتف Android فعلي: فعّل Developer options ثم USB debugging في الهاتف، وصله بالحاسوب، وافق على رسالة السماح، ثم نفّذ `flutter devices` وبعدها `flutter run`.
5. أو شغّل Android Emulator من Device Manager في Android Studio ثم نفّذ `flutter run`.

## إنشاء ملف APK للتثبيت
من داخل مجلد المشروع نفّذ:

```powershell
flutter build apk --release
```

ستجد الملف عادة في:
`build\app\outputs\flutter-apk\app-release.apk`

انقل APK إلى هاتف Android وثبّته. قد يطلب Android السماح بالتثبيت من هذا المصدر.

## تشغيل iPhone
بناء نسخة iOS يتطلب جهاز Mac عليه Xcode. لا يمكن بناء IPA محلياً من Windows وحده. انقل المشروع إلى جهاز Mac ثم نفّذ:

```bash
flutter doctor
flutter pub get
flutter run
```

ولإنشاء نسخة iOS:

```bash
flutter build ios --release
```

إعداد التوقيع والتوزيع على iPhone يحتاج Apple Developer signing حسب طريقة التثبيت.

## إذا ظهر خطأ
انسخ كامل مخرجات الأمر الذي فشل، خصوصاً أول رسالة خطأ حمراء، وأرسلها. لا تحذف ملفات المشروع أو تغيّر إصدارات الحزم عشوائياً.
