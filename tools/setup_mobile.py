"""Generate standard native Flutter runners using your installed Flutter SDK.
Run from anywhere with Python 3: python tools/setup_mobile.py
This leaves lib/, test/, pubspec.yaml and the browser preview untouched.
"""
import shutil
import subprocess
import tempfile
from pathlib import Path
import sys

root = Path(__file__).resolve().parents[1]
flutter = shutil.which('flutter')
if not flutter:
    sys.exit('Flutter SDK not found on PATH. Install Flutter first.')
platforms = ['android', 'ios']
with tempfile.TemporaryDirectory() as tmp:
    project = Path(tmp) / 'weather_outfit_advisor'
    subprocess.run([flutter, 'create', '--no-pub', '--platforms=android,ios',
                    '--project-name=weather_outfit_advisor', '--org=com.csci410', str(project)],
                   check=True, shell=sys.platform == 'win32')
    for platform in platforms:
        dest = root / platform
        if not dest.exists():
            shutil.copytree(project / platform, dest)
            print(f'Created {platform}/')
        else:
            print(f'Keeping existing {platform}/')
manifest = root / 'android/app/src/main/AndroidManifest.xml'
text = manifest.read_text(encoding='utf-8')
permission = '<uses-permission android:name="android.permission.INTERNET" />'
if 'android.permission.INTERNET' not in text:
    text = text.replace('<application', permission + '\n    <application', 1)
    manifest.write_text(text, encoding='utf-8')
print('Android Internet permission configured. Run flutter pub get, then flutter run.')
