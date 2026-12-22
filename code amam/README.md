# المحل الذكي — Flutter

مشروع Flutter بيحمّل **نفس** `smart-shop-secured.html` جوه `InAppWebView`، من غير تعديل على منطق التطبيق أو بياناتك.

## الصلاحيات
- `READ/WRITE_EXTERNAL_STORAGE`، `READ_MEDIA_IMAGES/VIDEO/AUDIO`، `MANAGE_EXTERNAL_STORAGE` — بتُطلب وقت التشغيل من `permission_handler`.
- تصدير البيانات بيتحفظ فعلياً في `Downloads` عبر MethodChannel `com.smartshop.app/storage`.
- التطبيق بيشتغل أوف لاين؛ `INTERNET` للمزامنة الاختيارية بس.

## البناء
محتاج Flutter SDK + Android SDK + JDK 17 على جهازك:
```bash
cd flutter
flutter pub get
flutter build apk --release
```
الناتج: `flutter/build/app/outputs/flutter-apk/app-release.apk`

للتجربة:
```bash
flutter run
```

## ملاحظة
الـ HTML جوه `assets/public/index.html` هو **ناتج البناء**؛ لو عدّلت المصدر في `src/` شغّل `node build.mjs` من مجلد المشروع وانسخ `../smart-shop-secured.html` لـ `flutter/assets/public/index.html`.