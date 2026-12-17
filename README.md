# نادي أجيال الفريحيين الرياضي — C.A.F.S

موقع النادي: موقع عمومي + بلاصة إدارة، بهوية وألوان C.A.F.S.

- التيليفون / واتساب: 0669731459
- الدخول للإدارة: بنمرة التيليفون 0669731459 + كلمة السر
  (داخلياً كتتحوّل لـ 0669731459@cafs-football.local في Supabase Auth)
- الفئات: الصغار، الفتيان، الشباب، الكبار
- الأثمنة: الشهر 100، واجب الانخراط 50، البدلة 220، التندار الصغار 250 والكبار 280 درهم
- الحصة: يوم الأحد من 9:00 إلى 12:00، ملعب الريزو

## التفعيل (خطوات Supabase)
1. صايب مشروع Supabase جديد خاص بالنادي (منفصل على هيركوليس).
2. Authentication > URL Configuration: Site URL =
   https://hmarzoki3-sys.github.io/cafs-football/
   و Redirect URLs فيها https://hmarzoki3-sys.github.io/cafs-football/admin.html
   و https://hmarzoki3-sys.github.io/cafs-football/**
3. شغّل `supabase/schema.sql` كامل في SQL Editor.
4. Authentication > Users > Add user: الإيميل الداخلي
   0669731459@cafs-football.local، Auto Confirm، وكلمة سر يختارها صاحب النادي
   (ما تكتبش كلمة السر في حتى ملف ولا محادثة).
5. شغّل سطر إضافة app_admins اللي في آخر schema.sql.
6. عمّر `config.js` بـ Project URL و anon public key، وانشر.
