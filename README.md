# SplitUs

Flutter Web 기반 더치페이 정산 앱입니다.

## 기능

- 그룹 생성 및 관리
- 그룹 내 멤버 추가/삭제
- 지출 내역 기록 (결제자, 분할 대상 지정)
- 자동 정산 계산 (최소 송금 횟수 알고리즘)
- 반응형 UI (Web / Mobile)

## 기술 스택

- Flutter Web (Dart SDK ^3.10.8)
- Firebase Firestore (`cloud_firestore` ^6.1.3)
- `flutter_bloc` ^9.1.1
- Material 3

## 로컬 실행

1. 저장소 클론
2. FlutterFire CLI 설치
   ```bash
   dart pub global activate flutterfire_cli
   ```
3. Firebase 프로젝트 생성 후 설정 파일 생성
   ```bash
   flutterfire configure
   ```
4. 의존성 설치 및 실행
   ```bash
   flutter pub get
   flutter run -d chrome
   ```

> `lib/firebase_options.dart`는 보안상 gitignore 처리되어 있습니다. 직접 Firebase 프로젝트를 연결해야 합니다.
