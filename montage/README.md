# مونتاج ذِكْرَى (Cloudflare Worker)
- النشر: Cloudflare ← Workers & Pages ← Create ← Import repo `mmayod114-bit/dhikra` ← Root directory: `montage` (Builds يعيد النشر عند كل push).
- الذكاء: يعمل مباشرة عبر Workers AI (مجاني، Whisper للتفريغ). لتفعيل Claude أضف Secret باسم `ANTHROPIC_API_KEY`.
- حماية اختيارية: Secret باسم `ACCESS_CODE` ثم أدخله في خانة «رمز الدخول».
