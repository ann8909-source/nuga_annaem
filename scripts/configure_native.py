"""Apply application identity, permissions, icon and release build settings to fresh Flutter native projects."""
from pathlib import Path
import json
import plistlib
import re
import xml.etree.ElementTree as ET
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ANDROID = ROOT / 'android' / 'app'
IOS = ROOT / 'ios'
A = '{http://schemas.android.com/apk/res/android}'
ET.register_namespace('android', A[1:-1])

def require(condition, message):
    if not condition:
        raise RuntimeError(message)

def replace_once(text, pattern, replacement, label):
    text, count = re.subn(pattern, replacement, text, count=1, flags=re.M)
    require(count == 1, f'Could not patch {label}; Flutter template may have changed.')
    return text

def patch_android():
    manifest_path = ANDROID / 'src/main/AndroidManifest.xml'
    tree = ET.parse(manifest_path)
    manifest = tree.getroot()
    app = manifest.find('application')
    require(app is not None, 'Android application missing')
    app.set(A+'label', '제출 관리')
    app.set(A+'allowBackup', 'false')
    app.set(A+'fullBackupContent', 'false')
    app.set(A+'icon', '@mipmap/ic_launcher')
    # Camera uses image_picker's external camera app via intent. Do not request
    # the direct CAMERA permission, microphone, storage or internet.
    for permission in ['POST_NOTIFICATIONS', 'VIBRATE', 'RECEIVE_BOOT_COMPLETED']:
        name = 'android.permission.' + permission
        if not any(p.get(A+'name') == name for p in manifest.findall('uses-permission')):
            manifest.insert(0, ET.Element('uses-permission', {A+'name': name}))
    for class_name in ('ScheduledNotificationReceiver', 'ScheduledNotificationBootReceiver'):
        full = 'com.dexterous.flutterlocalnotifications.' + class_name
        receiver = ET.SubElement(app, 'receiver', {A+'name': full, A+'exported': 'false'})
        if class_name.endswith('BootReceiver'):
            filters = ET.SubElement(receiver, 'intent-filter')
            for action in ['android.intent.action.BOOT_COMPLETED', 'android.intent.action.MY_PACKAGE_REPLACED', 'android.intent.action.QUICKBOOT_POWERON', 'com.htc.intent.action.QUICKBOOT_POWERON']:
                ET.SubElement(filters, 'action', {A+'name': action})
    ET.indent(tree, space='    ')
    tree.write(manifest_path, encoding='utf-8', xml_declaration=True)

    gradle_path = ANDROID / 'build.gradle.kts'
    require(gradle_path.exists(), 'Expected the current Flutter Kotlin Gradle template.')
    text = gradle_path.read_text()
    text = replace_once(text, r'compileSdk\s*=\s*[^\n]+', 'compileSdk = maxOf(flutter.compileSdkVersion, 35)', 'compileSdk')
    text = replace_once(text, r'minSdk\s*=\s*[^\n]+', 'minSdk = maxOf(flutter.minSdkVersion, 24)', 'minSdk')
    text = replace_once(text, r'compileOptions\s*\{', 'compileOptions {\n        isCoreLibraryDesugaringEnabled = true', 'desugaring')
    text = replace_once(text, r'buildTypes\s*\{\s*release\s*\{', 'buildTypes {\n        release {\n            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")', 'release proguard')
    # A persistent user-owned keystore is optional. Otherwise Flutter's generated
    # test/debug signing is retained, which is installable but not update-stable.
    text = replace_once(text, r'buildTypes\s*\{', '''signingConfigs {
        if (System.getenv("ANDROID_KEYSTORE_PATH") != null) {
            create("upload") {
                storeFile = file(System.getenv("ANDROID_KEYSTORE_PATH"))
                storePassword = System.getenv("ANDROID_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("ANDROID_KEY_ALIAS")
                keyPassword = System.getenv("ANDROID_KEY_PASSWORD")
            }
        }
    }
    buildTypes {''', 'signingConfig')
    text = replace_once(text, r'signingConfig\s*=\s*signingConfigs\.getByName\("debug"\)', 'signingConfig = if (System.getenv("ANDROID_KEYSTORE_PATH") != null) signingConfigs.getByName("upload") else signingConfigs.getByName("debug")', 'release signing')
    text += '''
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("androidx.window:window:1.0.0")
    implementation("androidx.window:window-java:1.0.0")
}
'''
    require('com.wooearth.nuga_annaem' in text, 'Incorrect Android project identity')
    gradle_path.write_text(text)
    (ANDROID / 'proguard-rules.pro').write_bytes((ROOT / 'scripts/native/proguard-rules.pro').read_bytes())
    res = ANDROID / 'src/main/res'
    (res / 'drawable').mkdir(exist_ok=True)
    (res / 'drawable/ic_notification.xml').write_text('''<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#FFFFFFFF" android:pathData="M5,3L19,3L19,21L5,21Z M8,8L10,10L16,5L17.4,6.4L10,13L6.6,9.4Z" android:fillType="evenOdd"/>
</vector>''')
    (res / 'raw').mkdir(exist_ok=True)
    (res / 'raw/keep.xml').write_text('<resources xmlns:tools="http://schemas.android.com/tools" tools:keep="@drawable/ic_notification,@mipmap/ic_launcher"/>\n')
    icon = Image.open(ROOT / 'assets/icon.png').convert('RGB')
    for density, size in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]:
        folder = res / ('mipmap-' + density)
        folder.mkdir(exist_ok=True)
        icon.resize((size,size), Image.Resampling.LANCZOS).save(folder / 'ic_launcher.png')
    # Remove adaptive placeholder launcher resources if a future template has them.
    for path in res.glob('mipmap-anydpi*/ic_launcher.xml'):
        path.unlink()

def patch_ios():
    plist_path = IOS / 'Runner/Info.plist'
    with plist_path.open('rb') as f:
        info = plistlib.load(f)
    info.update({
        'CFBundleDisplayName': '제출 관리',
        'CFBundleName': '제출 관리',
        'CFBundleDevelopmentRegion': 'ko',
        'CFBundleLocalizations': ['ko'],
        'NSCameraUsageDescription': '가정통신문과 제출물 안내문을 촬영해 앱에 보관하기 위해 카메라를 사용합니다.',
        'NSPhotoLibraryUsageDescription': '촬영 기능에서 사진 정보를 처리하기 위해 필요할 수 있습니다. 앱은 사진첩을 직접 열지 않습니다.',
    })
    # Local notifications use UNUserNotificationCenter authorization, not a plist permission string.
    # Neither video recording nor image library export is implemented.
    with plist_path.open('wb') as f:
        plistlib.dump(info, f, sort_keys=False)
    project_path = IOS / 'Runner.xcodeproj/project.pbxproj'
    project = project_path.read_text()
    project, count = re.subn(r'(PRODUCT_BUNDLE_IDENTIFIER\s*=\s*)com\.wooearth\.[^;]+;', lambda m: m.group(1) + ('com.wooearth.nuga-annaem.RunnerTests' if 'RunnerTests' in m.group(0) else 'com.wooearth.nuga-annaem') + ';', project)
    require(count >= 3, 'iOS bundle identifiers not found')
    # Keep iOS at 13+ for image_picker; never lower a newer Flutter template.
    project = re.sub(r'IPHONEOS_DEPLOYMENT_TARGET\s*=\s*(\d+(?:\.\d+)?);', lambda m: m.group(0) if float(m.group(1)) >= 13 else 'IPHONEOS_DEPLOYMENT_TARGET = 13.0;', project)
    project_path.write_text(project)
    pod = IOS / 'Podfile'
    if pod.exists():
        body = pod.read_text()
        body = re.sub(r'(?m)^\s*#\s*platform :ios,.*$', "platform :ios, '13.0'", body, count=1)
        body = re.sub(r"(?m)^platform :ios, ['\"](\d+(?:\.\d+)?)['\"]", lambda m: m.group(0) if float(m.group(1)) >= 13 else "platform :ios, '13.0'", body)
        pod.write_text(body)
    delegate_path = IOS / 'Runner/AppDelegate.swift'
    delegate = delegate_path.read_text()
    if 'import UserNotifications' not in delegate:
        delegate = 'import UserNotifications\n' + delegate
    hook = '    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate\n'
    if re.search(r'\)\s*->\s*Bool\s*\{', delegate):
        delegate = replace_once(delegate, r'\)\s*->\s*Bool\s*\{', lambda m: m.group(0)+'\n'+hook, 'AppDelegate notifications')
    else:
        # New UIScene templates may only include didInitializeImplicitFlutterEngine.
        class_match = re.search(r'class AppDelegate:[^\n]*\{', delegate)
        require(class_match is not None, 'AppDelegate class missing')
        pos = class_match.end()
        delegate = delegate[:pos] + '''
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
''' + delegate[pos:]
    delegate_path.write_text(delegate)
    # Use Flutter's current asset catalog shape, including iPhone/iPad sizes.
    appicon = IOS / 'Runner/Assets.xcassets/AppIcon.appiconset'
    contents_file = appicon / 'Contents.json'
    contents = json.loads(contents_file.read_text())
    icon = Image.open(ROOT / 'assets/icon.png').convert('RGB')
    for i, entry in enumerate(contents['images']):
        size = float(entry.get('size', '1024x1024').split('x')[0])
        scale = float(entry.get('scale', '1x').rstrip('x'))
        pixels = round(size * scale)
        filename = entry.get('filename', f'Icon-{i}-{pixels}.png')
        icon.resize((pixels,pixels), Image.Resampling.LANCZOS).save(appicon / filename)
        entry['filename'] = filename
    contents_file.write_text(json.dumps(contents, indent=2))

if __name__ == '__main__':
    patch_android()
    patch_ios()
    print('Native Android/iOS configuration complete.')
