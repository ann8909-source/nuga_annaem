# 제출 관리

고등학교 담임교사를 위한 **가정통신문 및 제출물 관리 앱**입니다.

## 고정 프로젝트 정보

| 항목 | 설정 |
|---|---|
| 앱 표시 이름 | 제출 관리 |
| 프로젝트 이름 | nuga_annaem |
| 조직 | com.wooearth |
| Android application ID | com.wooearth.nuga_annaem |
| iOS bundle ID | com.wooearth.nuga-annaem |
| 대상 | Android / iOS (iPhone 및 iPad) |
| 버전 | 1.0.0+1 |
| SDK | GitHub Actions에서 Flutter 최신 stable 사용 |
| 상태 관리 | Flutter ChangeNotifier (추가 상태 관리 패키지 없음) |
| 데이터 저장 | shared_preferences (명단·제출물·제출 이력), 앱 전용 저장소(첨부 사진) |

iOS 번들 식별자에는 밑줄을 사용할 수 없어 프로젝트 이름의 밑줄만 하이픈으로 바꾸었습니다. 표시 이름, 프로젝트 이름, 조직은 지정된 그대로입니다. 출시·설치 후 식별자를 변경하면 기존 앱 데이터와 호환되지 않을 수 있습니다.

## 사용 방법

1. **학생** 탭에서 학생 명단을 등록합니다. 한 명만 등록하거나 아래 형식으로 여러 명을 붙여 넣을 수 있습니다. 번호 없이 이름만 입력하면 사용하지 않는 번호를 자동 배정합니다.

   ```text
   1 김민지
   2 이서준
   3 박하늘
   ```

   번호와 이름 사이에 탭이나 쉼표도 사용할 수 있습니다. 학급 이름은 학생 탭 또는 설정에서 바꿀 수 있습니다.

2. **제출물** 탭에서 제출물 이름, 종류(가정통신문/동의서/과제/기타), 마감일과 메모를 설정합니다.
3. 등록한 제출물을 열어 학생별 체크박스로 제출 여부를 기록합니다. 전체 제출/전체 해제는 검색과 필터와 관계없이 등록된 모든 학생에게 적용됩니다(확인 창 표시).
4. 미제출/제출 필터 및 번호·이름 검색으로 필요한 학생만 확인합니다. 학생 탭에서 학생을 누르면 그 학생의 전체 미제출 항목도 볼 수 있습니다.
5. 제출률과 미제출자 수가 자동 계산됩니다. 전체 미제출 건수는 제출물×학생 조합 중 아직 제출하지 않은 건의 합계입니다. 학생이 한 명도 없으면 완료 및 제출률을 0으로 처리하고 화면에 학생 미등록으로 표시합니다.
6. 미제출 안내 메시지는 전체 미제출 명단 또는 학생 한 명을 대상으로 작성하고 복사합니다. 앱이 자동 발송하지는 않습니다.
7. **마감 알림** 스위치를 켜면 해당 날짜의 오전 8시 전후에 휴대폰에 로컬 알림이 예약됩니다. 앱이 종료되어 있어도 OS가 예약을 처리하며, 배터리 절약·알림 설정에 따라 지연 또는 누락될 수 있습니다. 이미 오전 8시가 지난 날짜에는 예약할 수 없습니다. 최대 60건을 예약할 수 있습니다. 개인정보 노출 방지를 위해 알림 내용에 학생 이름을 포함하지 않습니다.
8. **가정통신문 사진**의 카메라 버튼으로 안내문 원본을 촬영해 보관합니다. 사진은 제출물당 1장입니다. 사진첩 접근/동영상/마이크 기능은 없습니다.

## GitHub Actions 빌드 (PC에 Flutter 설치 불필요)

이 프로젝트는 소스와 네이티브 프로젝트 생성/설정 스크립트를 갖추고 있습니다. APK와 IPA는 GitHub Actions에서 빌드합니다. `android/`, `ios/`는 GitHub Actions 실행 시 동일한 Flutter SDK로 자동 생성한 뒤 권한과 아이콘 등을 덮어씁니다. 생성된 폴더는 저장소에 커밋할 필요가 없습니다.

### 처음 빌드하기

1. ZIP 파일을 압축 해제합니다.
2. GitHub에서 새 **Private** 저장소를 만듭니다. 추천 이름은 `nuga_annaem`입니다.
3. 압축을 푼 프로젝트의 **내부 파일 전체**를 저장소 루트에 올립니다. 반드시 숨김 폴더 `.github/workflows/build.yml`이 저장소에 올라가야 합니다. 업로드 결과에서 아래 파일 구조를 확인하세요.

   ```text
   .github/workflows/build.yml
   assets/icon.png
   lib/main.dart
   lib/models.dart
   lib/store.dart
   lib/services.dart
   scripts/prepare_platforms.sh
   scripts/configure_native.py
   scripts/test_native_config.py
   scripts/native/proguard-rules.pro
   test/store_test.dart
   test/widget_test.dart
   pubspec.yaml
   analysis_options.yaml
   README.md
   ```

   GitHub 웹에서 숨김 폴더 업로드가 누락됐다면 **Add file → Create new file**로 `.github/workflows/build.yml`을 만들고 제공된 워크플로 파일의 내용을 그대로 붙여 넣으세요. Git 사용이 가능하다면 프로젝트 내부에서 `git add -A`로 파일 전체를 올릴 수 있습니다. 실제 학생 자료나 서명 비밀 키는 저장소에 올리지 마세요.

4. push(커밋)하면 **Build Android & iOS**가 자동 실행됩니다. 또는 GitHub 저장소 **Actions → Build Android & iOS → Run workflow**를 누르면 수동 빌드할 수 있습니다.
5. 두 작업(Android APK, iOS unsigned IPA)이 완료되면 실행 상세 화면 아래 **Artifacts**에서 다운로드합니다.
   - `nuga_annaem-android` → 압축을 풀면 `nuga_annaem.apk`
   - `nuga_annaem-ios-unsigned` → 압축을 풀면 `nuga_annaem-unsigned.ipa`

### Android 설치 및 업데이트

APK는 서명되어야 Android에서 설치할 수 있습니다. 기본 워크플로는 테스트용 디버그 서명으로 릴리스 APK를 빌드합니다. 이 파일은 테스트 설치용이며, GitHub Actions의 러너마다 키가 바뀔 수 있어 이후 버전으로 업데이트하지 못하거나 앱을 삭제해야 할 수 있습니다. 앱 삭제 시 저장된 학생 데이터가 사라질 수 있으므로 **실제 학생 데이터를 사용하기 전에 지속적인 서명 키를 설정하는 것을 권장**합니다.

동일한 Android 서명 키를 계속 사용하려면 **Settings → Secrets and variables → Actions → New repository secret**에서 다음 네 항목을 추가하세요.

- `ANDROID_KEYSTORE_BASE64`: 사용자가 안전하게 보관한 JKS 파일의 Base64 내용
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

네 항목을 모두 설정하면 워크플로가 키 파일을 일시적으로 복원해 서명합니다. 비밀 키 파일과 비밀번호를 소스 저장소에 올리지 마세요. 앱을 Android에서 업데이트하려면 동일한 패키지 ID·서명 키를 유지하고 버전 코드를 올려야 합니다.

### iOS 설치 (중요)

`nuga_annaem-unsigned.ipa`는 실제 iOS 기기용 Runner.app을 `Payload/Runner.app` 형태로 묶은 **미서명 IPA**입니다. 그대로 iPhone 또는 iPad에 설치할 수 없으며, 사용할 기기와 배포 방법에 맞는 Apple 인증서·프로비저닝 프로파일을 사용한 별도의 서명이 필요합니다. App Store용 배포도 별도 서명 및 심사 절차가 필요합니다. 이번 워크플로에는 Apple 계정 정보, 인증서 또는 비밀 키가 필요하지 않습니다.

## 네이티브 권한 / 릴리스 설정

| 기능 | Android | iOS |
|---|---|---|
| 앱 표시 이름·아이콘 | AndroidManifest label, mipmap | Info.plist, AppIcon.appiconset |
| 마감 로컬 알림 | POST_NOTIFICATIONS, VIBRATE | UNUserNotificationCenter에서 권한 요청 |
| 재부팅 후 알림 복원 | RECEIVE_BOOT_COMPLETED + 알림 수신기 | OS 예약 알림 |
| 촬영 | image_picker 외부 카메라 인텐트 (직접 CAMERA 권한 불필요) | NSCameraUsageDescription |
| 사진 플러그인 요구 항목 | 저장소 권한 불필요 | NSPhotoLibraryUsageDescription (사진첩 선택 기능은 제공하지 않음) |
| 기기 내부 저장 | 앱 전용 디렉터리 및 SharedPreferences | App Support / NSUserDefaults |

- `scripts/configure_native.py`가 매 빌드 때 필수 Info.plist 문구, AndroidManifest 권한, 로컬 알림 수신기, 알림 아이콘 및 앱 아이콘을 자동 구성합니다.
- WorkManager 또는 home_widget 패키지를 사용하지 않습니다. 다만 `scripts/native/proguard-rules.pro`를 Android 릴리스 Gradle에 연결하며, 알림 클래스 보호 규칙 및 향후 WorkManager용 규칙을 포함했습니다.
- 알림 패키지에 필요한 Java desugaring과 리소스 보존 규칙을 자동 적용합니다. Android 12L 이상 관련 호환 설정도 포함됩니다.
- Android 24(API 24, Android 7.0) 이상 및 iOS 13 이상을 최소로 요청하되, Flutter 최신 stable 템플릿이 더 높은 최소 버전을 요구하면 해당 버전을 사용합니다.

## 개인정보 보호

- 서버, 계정, 광고, 분석 SDK, 자동 메시지 전송 또는 사용자 데이터 업로드 기능이 없습니다.
- 앱 전용 저장소이지만 SharedPreferences는 앱 자체의 별도 암호화 저장소가 아닙니다. 기기 화면 잠금 및 학교 개인정보 방침을 적용하세요. Android 앱 백업을 비활성화했으며, iOS의 시스템 백업 정책에 따라 기기 백업에 포함될 수 있습니다.
- 안내 메시지에 학생 이름이 포함될 수 있습니다. 공개 학급 채팅방에 보내지 말고 개별 안내를 권장합니다.
- 다중 학급, 동기화, 백업/복원 내보내기 기능은 이번 버전에 포함하지 않았습니다. 앱 삭제 또는 기기 변경 시 기록을 잃을 수 있습니다.
- 학생 삭제 시 해당 학생의 기존 제출 기록도 삭제합니다. 설정에서 전체 초기화가 가능합니다.

## 테스트 및 현재 검증 범위

- 네이티브 설정용 Python 스크립트의 테스트(모의 Flutter 템플릿 기준), 셸 스크립트 문법, YAML 구조, 아이콘 생성 결과를 확인했습니다.
- GitHub Actions에서는 `flutter analyze`, 단위 테스트, 위젯 테스트를 수행한 뒤 각 플랫폼 빌드를 수행합니다.
- 현재 소스 제공 시점에는 실제 GitHub 저장소에 push하지 않았고, Flutter 컴파일 및 APK/IPA 생성, 실기기 동작을 확인하지 못했습니다. GitHub Actions 로그 및 아래 항목으로 처음 빌드를 검증하세요.
  - 신규 학생 일괄 등록 → 제출물 생성 → 체크 및 앱 재실행 후 유지
  - 전체 제출 및 전체 해제, 미제출자 필터, 메시지 복사
  - 사진 촬영/취소/재촬영/사진 삭제, 권한 거부 시 처리
  - 마감 알림 허용 및 거부, 기기 재부팅, 날짜 변경, 알림 삭제
  - iPhone/iPad 및 Android에서 화면 확대·회전과 실제 설치
  - Android 재빌드 후 같은 키를 사용할 때 업데이트되는지 확인

참고 공식 문서:
- https://docs.flutter.dev/deployment/ios
- https://docs.flutter.dev/release/breaking-changes/uiscenedelegate
- https://pub.dev/packages/image_picker
- https://pub.dev/packages/flutter_local_notifications/versions/19.5.0
- https://pub.dev/packages/flutter_timezone/versions/4.1.1
