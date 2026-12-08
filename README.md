# Voxo (Android + iPhone)

## 1. التجهيز
ثبّت Flutter، وبعدين داخل مجلد chat_app:

    flutter create --platforms=android,ios .
    flutter pub get
    dart run flutter_launcher_icons

## 2. صلاحيات الأندرويد
في `android/app/src/main/AndroidManifest.xml` فوق `<application`:

    <uses-permission android:name="android.permission.INTERNET"/>
    <uses-permission android:name="android.permission.CAMERA"/>
    <uses-permission android:name="android.permission.RECORD_AUDIO"/>
    <uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS"/>
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE"/>

وأضف داخل وسم `<application` (للتجربة بعنوان ws://):

    android:usesCleartextTraffic="true"

## 3. صلاحيات الآيفون
في `ios/Runner/Info.plist` داخل `<dict>`:

    <key>NSCameraUsageDescription</key>
    <string>نحتاج الكاميرا للصور ومكالمات الفيديو</string>
    <key>NSPhotoLibraryUsageDescription</key>
    <string>نحتاج الصور لإرسالها</string>
    <key>NSMicrophoneUsageDescription</key>
    <string>نحتاج المايك للمكالمات</string>
    <key>NSLocalNetworkUsageDescription</key>
    <string>نحتاج الشبكة المحلية للمحادثة بدون نت</string>

بناء نسخة الآيفون يحتاج جهاز Mac وبرنامج Xcode.

## 4. تشغيل السيرفر (للمكالمات)

    cd server
    npm install
    npm start

## 5. تشغيل التطبيق

    flutter run

## الاستخدام
- من الإعدادات اكتب اسمك وشوف عنوان IP مالتك.
- أضف جهة اتصال بعنوان IP مالها. الجهازين لازم على نفس الواي فاي أو الهوتسبوت والتطبيق مفتوح.
- الحالات توصل لجهات الاتصال المتاحة وقت النشر، وتختفي من العرض بعد 24 ساعة.
- المكالمة: عنوان السيرفر ونفس اسم الغرفة بالجهازين.
- للمكالمة من شبكتين مختلفتين: سيرفر على استضافة (wss://)، وأحياناً TURN.

## حدود هذه النسخة
بدون حسابات وتسجيل دخول، بدون تشفير للمحادثة المحلية، بدون إشعارات أو رنين، بدون كروبات.
عنوان IP ممكن يتغير. لا تستخدمه على شبكة عامة.

## النت الضعيف
- الصوت مضبوط على معدل قليل (Opus) ويحاول يعيد الاتصال تلقائياً.
- خلي الفيديو طافي إذا النت ضعيف، وخلي التطبيق مفتوح أثناء المكالمة.
- لشبكات الموبايل أضف سيرفر TURN في `lib/call_page.dart` (المتغير iceServers).
