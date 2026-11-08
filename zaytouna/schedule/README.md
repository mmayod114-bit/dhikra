# جدولة الفيديوهات من GitHub

1. من قسم الإدارة في المنصة اضغط «مفتاح ربط GitHub»، وانسخ المفتاح.
2. في GitHub: Settings > Secrets and variables > Actions > New repository secret، الاسم `PLATFORM_TOKEN` والقيمة المفتاح.
3. أضف ملفاً هنا باسم `اسم-ما.json` بهذا الشكل، ثم احفظ (commit): تُنشر المواد تلقائياً.

```json
{ "items": [
  { "subject": "q.asim", "type": "video", "title": "الدرس 1",
    "url": "https://youtu.be/XXXXXXXXXXX", "publish_at": "2026-12-01T20:00" }
] }
```

- `subject`: رمز المكان (مثل q.asim للقرآن/عاصم، s.bukhari، math1، v.cut، x.puzzles).
- `type`: video أو audio أو file أو link أو pdf.
- `publish_at`: بتوقيت ليبيا بصيغة السنة-الشهر-اليومTالساعة:الدقيقة (اختياري: بدونه تظهر فوراً).
- لا يتكرر نشر المادة نفسها إن أُعيد التشغيل.
- لإضافة `#cc` لزر الترجمة ضعها في آخر رابط يوتيوب.


## حقول إضافية (اختيارية)
- `from` / `to`: بداية ونهاية المقطع، بالثواني أو بصيغة `2:30` أو `1:02:30`.
- `week`: رقم الأسبوع.
- `pinned`: `true` لتثبيت المادة في الأعلى.
- `description`: وصف قصير.
- رابط قائمة يوتيوب يُقسَّم تلقائياً إلى حلقات (حتى 100).
