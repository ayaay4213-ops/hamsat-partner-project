# خريطة فروع HAMSAT — سياسة العمل المعتمدة

تاريخ الجرد: 2026-12-31

## القرار الحالي

- **فرع Flutter النشط:** `flutter/rebuild-clean`
- **مرجع الويب الأصلي:** `hamsat-official` (للقراءة والمقارنة فقط؛ لا ندمج تطبيق الويب في Flutter).
- **فرع Flutter الأقدم:** `flutter/android-migration` (سلف للفرع النشط؛ لا نواصل التطوير عليه).
- **main:** فرع GitHub الافتراضي، ليس قاعدة تطوير Flutter.
- **لا يوجد فرع معلن مكتملًا بعد.** نجاح البناء لا يعني اكتمال وظائف التطبيق أو مطابقة التصميم.

## دليل الاختيار

- رأس `flutter/rebuild-clean`: `1aeea6a415e72b2fa4ccdc15953bacb3fe545ada`.
- رأس `flutter/android-migration`: `232bb935bcf9726cf1b8464427dd509a80ebfd78`.
- مقارنة GitHub أظهرت أن `flutter/rebuild-clean` متقدم عن `flutter/android-migration` بـ 93 commit ولا توجد commits خلفه؛ أي إن فرع الهجرة الأقدم سلف مباشر في التاريخ المشترك.
- آخر فحص جودة للفرع النشط: Run 527، نجاح.
- آخر بناء APK للفرع النشط: Run 586، نجاح.
- رأس `hamsat-official` مختلف عن تاريخ Flutter؛ يستخدم مرجعًا للمصدر والوظائف والتصميم، لا قاعدة دمج آلي.

## تصنيف الفروع

### 1. فروع التطبيق
- `flutter/rebuild-clean` — نشط ومعتمد للتطوير الحالي.
- `flutter/android-migration` — قديم؛ متوقف عن التطوير.
- `android/capacitor-cloud` — مسار Capacitor قديم/بديل؛ لا يدمج في Flutter دون حاجة موثقة.

### 2. مرجع الويب
- `hamsat-official` — المصدر المرجعي الأصلي.
- `hamsat-unified` — فرع توحيد ويب تاريخي؛ ليس بديلًا عن المصدر الرسمي الحالي.

### 3. فروع مرجعية مستقلة
- `main` — الفرع الافتراضي للمستودع؛ ليس قاعدة Flutter النشطة.
- `hamsat-approved-baseline-2026-11-25` — خط أساس تاريخي للمراجعة، وليس فرع التطوير الحالي.

### 4. فروع النسخ الاحتياطية
- `backup/flutter-android-migration-before-original-sync-20261216`
- `backup/hamsat-before-fixes-2026-11-23`
- `backup/last-known-good-2026-11-20`
- `backup/pre-unification-2026-11-12`

تُحفظ كما هي للاسترجاع، ولا يُطوّر عليها ولا تُحذف ضمن التنظيف الأول.

### 5. فروع التصميم
- `design/full-mobile-app-redesign`
- `design/hamsat-profile-room-overhaul-2026-11-25`

مراجع تاريخية للمقارنة البصرية فقط؛ لا تُدمج كاملة دون مراجعة انتقائية.

### 6. فروع البناء
- `build/hamsat-complete-app`
- `build/hamsat-migration-order-fix`
- `build/hamsat-review-20261203`
- `build/production-foundation`

فروع تاريخية؛ لا تستخدم لإصدار البناء الحالي ما دام Workflow الفرع النشط يعمل.

### 7. فروع المزايا
- `feat/real-rooms-without-audio`
- `feature/connect-supabase-auth-and-data`
- `feature/hamsat-security-core-2026-11-23`
- `feature/live-audio-mvp`
- `feature/me-page-profile-levels-only`
- `feature/real-rooms-text-chat`
- `feature/room-background-prices-10day`
- `feature/supabase-auth-foundation`
- `feature/supabase-social-wallet-foundation`

لا تُدمج الفروع دفعة واحدة؛ تُراجع وظيفة محددة ويُنقل فقط ما يثبت أنه غير موجود في الفرع النشط.

### 8. فروع الإصلاح
- `fix/auth-password-validation`
- `fix/direct-signup-feedback`
- `fix/hamsat-host-mic-seat-2026-11-20`
- `fix/hamsat-security-and-core-2026-11-23`
- `fix/profiles-table-grants`

تُعامل كمصادر محتملة لإصلاحات منفردة، بعد مقارنة الكود والاختبارات.

### 9. فروع الاستعادة
- `recovery/consolidated-0019-0026-reference`
- `recovery/hamsat-pre-layout-overrides-2026-11-25`
- `recovery/0017-0018-original-source`
- `recovery/0019-friends-and-follows`
- `recovery/0020-resend-friend-requests`
- `recovery/0021-public-user-ids`
- `recovery/0022-room-ids-seat-controls`
- `recovery/0023-room-seat-limit-guard`
- `recovery/0024-room-participant-mute`
- `recovery/0026-super-admin-owner-only`

مراجع استعادة تاريخية؛ لا تُدمج كحزمة واحدة.

### 10. فروع العمل والمراجعة
- `integration/hamsat-consolidation-2026-11-25`
- `review/hamsat-safe-transfer-plan-2026-11-25`
- `repair/unify-zip-github`
- `work/hamsat-all-saved-requirements-2026-11-17`
- `work/hamsat-complete-update`
- `work/hamsat-complete-update-2026-11-18`
- `work/hamsat-design-updates-2026-11-21`
- `work/hamsat-main-update-review-2026-11-20`
- `work/hamsat-migration-order-fix`
- `work/hamsat-reference-redo-2026-11-21`
- `work/hamsat-room-background-staff-pwa-2026-11-20`
- `work/hamsat-room-layered-layout-2026-11-26`
- `work/hamsat-room-simple-functional-2026-11-29`
- `work/hamsat-room-ui-redesign-2026-11-22`
- `work/hamsat-safe-hardening-2026-12-01`

مراجع تاريخية؛ تُستخرج منها تغييرات محددة فقط بعد إثبات الحاجة.

## قواعد منع التكرار

1. كل ميزة تُعدّل في فرع Flutter النشط فقط.
2. لا ننشئ فرعًا جديدًا لكل تعديل صغير.
3. لا ندمج فرعًا تاريخيًا كاملًا لمجرد أن اسمه يوحي بأنه مكتمل.
4. قبل نقل أي ملف: نقارن النسخة الحالية ومصدرها ونختبر التعارضات.
5. الأصول المشتركة تُحفظ في مسار واحد مع خريطة واضحة، ولا تُنسخ إلى مجلدات مكررة.
6. لا حذف لأي فرع backup أو recovery قبل فحصه وموافقة صريحة.
7. لا يُعلن أي فرع مكتملًا إلا بعد نجاح البناء واختبارات الوظائف والاختبار على أجهزة فعلية.

## الخطوة التالية

تدقيق الفروع التاريخية المرشحة واحدةً واحدة، واستخراج تغييرات فريدة مفيدة إلى `flutter/rebuild-clean` فقط. لا توجد عملية دمج أو حذف ضمن هذا الجرد.
