"""Verify native patching against small, fresh-template-style fixtures (no Flutter build)."""
from pathlib import Path
import tempfile
import unittest
import json
import plistlib
import shutil
import xml.etree.ElementTree as ET
import configure_native as cfg
from PIL import Image

class NativeConfigurationTest(unittest.TestCase):
    def test_permissions_identity_icons_and_gradle(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            android = root / 'android/app'
            ios = root / 'ios'
            manifest = android / 'src/main/AndroidManifest.xml'
            manifest.parent.mkdir(parents=True)
            manifest.write_text('<manifest xmlns:android="http://schemas.android.com/apk/res/android"><application android:label="nuga_annaem" android:name="${applicationName}" android:icon="@mipmap/ic_launcher"><activity android:name=".MainActivity" android:exported="true"/></application></manifest>')
            (android/'build.gradle.kts').write_text('''android {
    namespace = "com.wooearth.nuga_annaem"
    compileSdk = flutter.compileSdkVersion
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
    }
    defaultConfig {
        applicationId = "com.wooearth.nuga_annaem"
        minSdk = flutter.minSdkVersion
    }
    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}
flutter { source = "../.." }
''')
            (android/'src/main/res').mkdir()
            (ios/'Runner').mkdir(parents=True)
            with (ios/'Runner/Info.plist').open('wb') as f:
                plistlib.dump({'CFBundleIdentifier':'$(PRODUCT_BUNDLE_IDENTIFIER)'}, f)
            (ios/'Runner/AppDelegate.swift').write_text('''import Flutter
import UIKit
@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
''')
            (ios/'Runner.xcodeproj').mkdir()
            (ios/'Runner.xcodeproj/project.pbxproj').write_text('PRODUCT_BUNDLE_IDENTIFIER = com.wooearth.nugaAnnaem;\n'*3 + 'PRODUCT_BUNDLE_IDENTIFIER = com.wooearth.nugaAnnaem.RunnerTests;\nIPHONEOS_DEPLOYMENT_TARGET = 12.0;')
            appicon = ios/'Runner/Assets.xcassets/AppIcon.appiconset'
            appicon.mkdir(parents=True)
            (appicon/'Contents.json').write_text(json.dumps({'images':[{'size':'1024x1024','idiom':'universal'}, {'size':'20x20','scale':'2x','idiom':'ipad','filename':'Icon40.png'}], 'info':{'version':1}}))
            (root/'assets').mkdir()
            shutil.copy(cfg.ROOT/'assets/icon.png', root/'assets/icon.png')
            (root/'scripts/native').mkdir(parents=True)
            shutil.copy(cfg.ROOT/'scripts/native/proguard-rules.pro', root/'scripts/native/proguard-rules.pro')
            original = cfg.ROOT, cfg.ANDROID, cfg.IOS
            try:
                cfg.ROOT, cfg.ANDROID, cfg.IOS = root, android, ios
                cfg.patch_android()
                cfg.patch_ios()
            finally:
                cfg.ROOT, cfg.ANDROID, cfg.IOS = original
            node = ET.parse(manifest).getroot()
            app = node.find('application')
            self.assertEqual(app.get(cfg.A+'label'), '제출 관리')
            self.assertEqual(app.get(cfg.A+'allowBackup'), 'false')
            permissions = {p.get(cfg.A+'name') for p in node.findall('uses-permission')}
            self.assertEqual(permissions, {'android.permission.POST_NOTIFICATIONS','android.permission.VIBRATE','android.permission.RECEIVE_BOOT_COMPLETED'})
            self.assertEqual(len(app.findall('receiver')), 2)
            gradle = (android/'build.gradle.kts').read_text()
            self.assertIn('isCoreLibraryDesugaringEnabled = true',gradle)
            self.assertIn('proguard-rules.pro',gradle)
            self.assertIn('ANDROID_KEYSTORE_PATH',gradle)
            self.assertTrue((android/'proguard-rules.pro').is_file())
            with (ios/'Runner/Info.plist').open('rb') as f:
                plist = plistlib.load(f)
            self.assertEqual(plist['CFBundleDisplayName'],'제출 관리')
            self.assertTrue(plist['NSCameraUsageDescription'])
            self.assertTrue(plist['NSPhotoLibraryUsageDescription'])
            self.assertNotIn('NSMicrophoneUsageDescription',plist)
            self.assertIn('UNUserNotificationCenter.current().delegate', (ios/'Runner/AppDelegate.swift').read_text())
            self.assertIn('didInitializeImplicitFlutterEngine', (ios/'Runner/AppDelegate.swift').read_text())
            self.assertIn('com.wooearth.nuga-annaem;', (ios/'Runner.xcodeproj/project.pbxproj').read_text())
            with Image.open(appicon/'Icon40.png') as img:
                self.assertEqual(img.size,(40,40))
                self.assertEqual(img.mode,'RGB')
            with Image.open(android/'src/main/res/mipmap-xxxhdpi/ic_launcher.png') as img:
                self.assertEqual(img.size,(192,192))

if __name__ == '__main__':
    unittest.main()
