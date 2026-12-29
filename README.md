# بوت تحميل (@T7meel_9_bot)

بوت تليجرام بيحمّل من أي موقع عن طريق yt-dlp + ffmpeg.

## التشغيل محليًا
```
export BOT_TOKEN=xxxx
export ALLOWED_IDS=6806479117
python3 bot.py
```

## متغيرات البيئة
- `BOT_TOKEN` أو `BOT_TOKEN_FILE`: توكن البوت.
- `ALLOWED_IDS`: أرقام تليجرام المسموح لها (افتراضي: صاحب البوت).
- `COOKIES_FILE`: ملف كوكيز يوتيوب (اختياري، لو يوتيوب طلب تسجيل دخول).
- `POT_URL`: عنوان سيرفر PO token (افتراضي 127.0.0.1:4416).
- `PORT`: بورت سيرفر الصحة (للاستضافة).

## يوتيوب: المعمارية الحالية
يوتيوب بيحجب IP بتاع Render، فالمسار بقى:

1. **Cloudflare Worker** (`worker.js`، منشور على `https://t7meel-yt.aawaadd1999.workers.dev/`): بيستدعي `clipto.com` من IP بتاع Cloudflare، بينزّل الميديا بنفسه (روابط googlevideo مقيّدة بالـIP)، ويرجّعها bytes للبوت.
   - `{"url": "...", "mode": "video"}` → الستريم المدمج 360p (itag 18) — الأسرع (~4 ثواني).
   - `{"url": "...", "mode": "vhq"}` → أعلى h264 منفصل تحت 42 ميجا (غالباً 720p itag 136) — بطيء (~110 ثانية+).
   - `{"url": "...", "mode": "audio"}` → أفضل صوت m4a — بطيء.
   - `{"url": "...", "mode": "vhq", "meta": true}` → معلومات بس من غير تنزيل.
2. البوت: worker → clipto مباشرة → هيلبر الكمبيوتر (لو شغال) → رسالة واضحة للمستخدم.

زرار «⬆️ جودة أعلى (720p)» تحت كل فيديو يوتيوب: بينزّل 720p في الخلفية، وبياخد الصوت من ملف الـ360p نفسه، ويدمجهم بـ `ffmpeg -map 0:v:0 -map 1:a:0 -c copy` (من غير إعادة ترميز).

### نشر الوركر
```
curl -X PUT "https://api.cloudflare.com/client/v4/accounts/<ACCOUNT_ID>/workers/scripts/t7meel-yt" \
  -H "Authorization: Bearer <TOKEN>" \
  -F 'metadata={"main_module":"worker.js"};type=application/json' \
  -F 'worker.js=@worker.js;type=application/javascript+module'
```
التوكن المحدود (Workers Scripts فقط) محفوظ في الـvault باسم `cloudflare-worker-token`، أو اعمله من داشبورد Cloudflare.

### متغيرات يوتيوب
- `YT_WORKER`: عنوان الوركر (افتراضي اللي فوق).
- `CLIPTO_API`: عنوان clipto (افتراضي `https://www.clipto.com/api/youtube`).
- `CLIPTO`: `0` يقفل مسار clipto المباشر.
- `YT_HQ`: `1` يخلي الفيديو العادي يجرب 720p الأول (افتراضي `0`).

**ملاحظة:** clipto خدمة خارجية مجانية وممكن تتغير أو تقف في أي وقت. لو وقفت: البوت بيرجع للهيلبر أو بيقول للمستخدم إن يوتيوب واقف مؤقتاً. الحل الدائم وقتها: بروكسي مدفوع أو سيرفر Bot API محلي.

## إبقاء البوت صاحي (Keep-alive)
Render المجاني بينيم الخدمة بعد ~١٥ دقيقة من غير طلبات داخلية، وساعتها رسايل تليجرام مش بتتوصل. GitHub Actions cron مش مضمون (شغّل مرتين في ساعات).

الحل: وركر تاني `ping.js` (اسمه `t7meel-ping`) عليه cron كل ٥ دقايق بيضرب `https://t7meel-bot.onrender.com/ka`. الـ`/ka` بيرجّع عدّاد، فتقدر تتأكد إن الـcron شغال: `curl https://t7meel-bot.onrender.com/ka`.

```
curl -X PUT "https://api.cloudflare.com/client/v4/accounts/<ACCOUNT_ID>/workers/scripts/t7meel-ping/schedules" \
  -H "Authorization: Bearer <TOKEN>" -H 'content-type: application/json' \
  -d '[{"cron":"*/5 * * * *"}]'
```

## السرعة: التنزيل المتوازي والرفع عبر الوركر
- **الرفع**: البوت بيبعت الملف للوركر (`POST /upload` مع الهيدرز x-bot-token / x-chat-id / x-kind / x-filename)، والوركر يرفعه لتليجرام من شبكة Cloudflare. الفرق: 11 ميجا اترفعت في 2.6 ثانية بدل ~462 ثانية من Render.
- **التنزيل**: googlevideo بيخنق الاتصال الواحد (~74 كيلو/ثانية). الوركر بيقرا `Location` بعد 302 يدوياً (`redirect: "manual"`)، وبعدين بيجيب الملف في ٨ طلبات Range متوازية ويجمّعهم. النتيجة ~1.7 ميجا/ثانية (٢٣ ضعف) بنفس الجودة.
- **مفيش كاش بين الطلبات**: روابط clipto الموقّعة مربوطة بـIP خروج Cloudflare، والـIP بيتغير، فالكاش بيرجّع 403. كل طلب بيجيب روابطه بنفسه، ولو حصل 403 بيعيد المحاولة مرة واحدة.
- قياسات حقيقية (فيديو 4 دقايق، 360p): تنزيل 4.2 ث + رفع 2.8 ث = 7 ثواني إجمالي (كان 695.7 ثانية).
