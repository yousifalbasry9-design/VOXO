"""يضيف الصلاحيات واسم التطبيق تلقائياً بعد flutter create"""
import plistlib
import re

p = 'android/app/src/main/AndroidManifest.xml'
s = open(p, encoding='utf-8').read()
perms = ['INTERNET', 'CAMERA', 'RECORD_AUDIO', 'MODIFY_AUDIO_SETTINGS', 'ACCESS_NETWORK_STATE']
add = ''.join(f'<uses-permission android:name="android.permission.{x}"/>\n    '
              for x in perms if f'android.permission.{x}"' not in s)
s = s.replace('<application', add + '<application', 1)
s = re.sub(r'android:label="[^"]*"', 'android:label="Voxo"', s, count=1)
if 'usesCleartextTraffic' not in s:
    s = s.replace('<application', '<application\n        android:usesCleartextTraffic="true"', 1)
open(p, 'w', encoding='utf-8').write(s)

p = 'ios/Runner/Info.plist'
with open(p, 'rb') as f:
    d = plistlib.load(f)
d.update({
    'CFBundleDisplayName': 'Voxo',
    'NSCameraUsageDescription': 'نحتاج الكاميرا للصور ومكالمات الفيديو',
    'NSPhotoLibraryUsageDescription': 'نحتاج الصور لإرسالها',
    'NSMicrophoneUsageDescription': 'نحتاج المايك للمكالمات',
    'NSLocalNetworkUsageDescription': 'نحتاج الشبكة المحلية للمحادثة بدون نت',
})
with open(p, 'wb') as f:
    plistlib.dump(d, f)
