# SplitUs

Flutter Web 기반 더치페이 정산 앱입니다.

**배포 URL**: https://split-us-6eb5a.web.app

---

## 주요 기능

### 그룹 관리
- 그룹 생성 / 수정 / 삭제 (삭제 시 하위 멤버/지출/정산기록 함께 삭제)
- 멤버 추가 / 수정 / 삭제
- 멤버 삭제 시 관련 지출 자동 처리 (결제 지출 삭제, 분담 지출·직접 분할 금액에서 제외)
- 삭제 동작은 모두 확인 다이얼로그를 거침

### 지출 관리
- 지출 기록 (결제자, 금액, 분담 대상 지정)
- 균등 분할 / 직접 입력 불균등 분할 선택 가능
- 지출 수정 / 삭제 (삭제 확인 다이얼로그 포함)

### 정산 계산
- 최소 송금 횟수 알고리즘 (Greedy)
- 멤버별 받을/줄 금액 표시
- 정산 항목별 완료 처리 / 되돌리기 (정산 기록으로 별도 저장)
- 정산 결과 클립보드 복사

### URL 딥링크
- `/group/:groupId` 로 특정 그룹 직접 진입
- 브라우저 뒤로가기/앞으로가기 지원

### 반응형 UI
- Web: 사이드바 + 상세 패널 레이아웃
- Mobile: 리스트 + 네비게이션 레이아웃
- 기준: 600px 브레이크포인트

### 인증
- 로그인 없이 게스트(익명)로 바로 시작
- 필요할 때 Google 계정을 연결하면 기기가 바뀌어도 데이터 유지 (기존 게스트 데이터는 계정에 그대로 연결됨)

---

## 기술 스택

| 영역 | 기술 |
|------|------|
| 프레임워크 | Flutter Web (Dart SDK ^3.10.8) |
| 데이터베이스 | Firebase Firestore |
| 인증 | Firebase Auth (게스트 기본 + Google 계정 선택적 연결) |
| 상태관리 | flutter_bloc ^9.1.1 |
| 라우팅 | go_router ^17.2.1 |
| UI | Material 3 |
| 오프라인 | Firestore 오프라인 캐시 + connectivity_plus |

---

## 보안

- Firebase Auth 기반 사용자 인증 (게스트/익명 기본 + Google 계정 선택적 연결)
  - 앱 시작 시 항상 익명 세션으로 바로 진입, 로그인 강제 게이트 없음
  - Google 계정 연결은 `linkWithPopup`으로 기존 익명 계정에 연결되어 게스트 데이터가 유지됨
    (단, 그 Google 계정이 이미 다른 uid로 가입돼 있으면 연결 대신 해당 계정으로 전환되며 이 기기의 게스트 데이터는 이어지지 않음)
- Firestore 보안 규칙으로 데이터 격리 (익명/Google 구분 없이 `ownerId == request.auth.uid`만 검사)
  - 그룹: `ownerId == request.auth.uid` 만 접근
  - 멤버/지출/정산기록: 부모 그룹의 ownerId 검증 (하위 컬렉션)

### Firestore 컬렉션 구조

```
groups/{groupId}
  - name, description, ownerId, createdAt

groups/{groupId}/members/{memberId}
  - name, joinedAt

groups/{groupId}/expenses/{expenseId}
  - title, amount, paidBy, splitWith, splitAmounts?, createdAt
  # splitAmounts: 불균등 분할 시 {memberId: amount}, 없으면 균등 분할

groups/{groupId}/settlement_records/{recordId}
  - fromId, toId, amount, completedAt
```

---

## 아키텍처

```
lib/
├── core/
│   ├── auth/          # AuthStateNotifier (GoRouter refreshListenable)
│   ├── router/        # GoRouter 설정
│   ├── services/      # TestDataService (개발용 시나리오 생성)
│   ├── theme/         # Material 3 테마
│   ├── utils/         # SettlementCalculator, Responsive
│   └── widgets/       # OfflineBanner
├── data/
│   ├── models/        # GroupModel, MemberModel, ExpenseModel, SettlementModel, SettlementRecordModel
│   └── repositories/  # GroupRepository, MemberRepository, ExpenseRepository, SettlementRepository, AuthRepository
└── presentation/
    ├── blocs/         # GroupBloc, MemberBloc, ExpenseBloc, SettlementBloc, AuthBloc
    ├── pages/         # HomePage, GroupDetailPage, LoginPage, AdminPage
    └── widgets/       # AddGroupDialog, AddMemberDialog, AddExpenseDialog, ConfirmDeleteDialog
```

**BLoC 패턴**:
- 내부 이벤트(`GroupsDataReceived` 등)로 Firestore 스트림을 BLoC에 전달
- StreamSubscription은 `close()`에서 취소

---

## 로컬 실행

### 요구사항
- Flutter SDK ^3.10.8
- Firebase 프로젝트 (Firestore, Authentication 활성화)

### 설정

1. 저장소 클론

2. Firebase 설정
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```

3. Firebase Authentication에서 **Google** 및 **Anonymous** 로그인 활성화

4. 의존성 설치 및 실행
   ```bash
   flutter pub get
   flutter run -d chrome
   ```

> `lib/firebase_options.dart`는 보안상 gitignore 처리되어 있습니다.  
> 로그인 없이 항상 게스트(익명) 세션으로 바로 진입합니다 (debug/release 공통).

### Google 계정 연결 테스트
사이드바 계정 메뉴 → **Google 계정 연결**에서 확인 가능합니다. 팝업 기반 로그인이라 배포 도메인(또는 `localhost`)이 Firebase Console → Authentication → Settings → Authorized domains에 등록되어 있어야 합니다.

---

## 배포

```bash
flutter build web --release
firebase deploy --only hosting --project split-us-6eb5a
```

> 이 저장소에는 `.firebaserc`가 없어 `--project` 플래그를 매번 명시해야 합니다.

Firebase Console → Authentication → Settings → Authorized domains 에 배포 도메인 등록 필요.

---

## 개발자 도구 (debug 빌드 전용)

`/admin` 경로 또는 사이드바 하단 링크로 접근:

- 테스트 시나리오 자동 생성 (제주도 여행 / 팀 회식 / 간단 테스트)
- 내 모든 데이터 삭제
- 현재 로그인 유저 정보 확인

---

## 테스트

```bash
flutter test
```

- `test/settlement_calculator_test.dart`: 정산 계산 로직 단위 테스트
- `test/widget_test.dart`: 정산 계산 로직 / 모델 / BLoC 이벤트·상태 단위 테스트
