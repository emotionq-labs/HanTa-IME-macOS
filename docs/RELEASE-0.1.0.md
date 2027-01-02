# 정식 `0.1.0` 릴리스 할 일

> 작성: 2027-01-03 · 현재 공개 버전: [`0.1.0-beta.1`](https://github.com/emotionq-labs/HanTa-IME-macOS/releases/tag/v0.1.0-beta.1) (소스만)
> 일반 절차와 이유는 [릴리스 절차](RELEASE.md)에 있습니다. 이 문서는 `0.1.0`까지 남은 일만 적습니다.

서명한 설치 파일(`.pkg`)을 처음으로 배포하는 릴리스입니다. 위에서부터 차례로 진행합니다.

| 순서 | 할 일 | 담당 | 상태 |
|---|---|---|---|
| 1 | [Apple Developer Program 가입](#1-apple-developer-program-가입) | 계정 소유자 | ⬜ |
| 2 | [인증서와 공증 프로파일](#2-인증서와-공증-프로파일) | 계정 소유자 | ⬜ |
| 3 | [서명한 pkg 빌드](#3-서명한-pkg-빌드) | 메인테이너 | ⬜ 1, 2 필요 |
| 4 | [설치와 앱 확인](#4-설치와-앱-확인) | 메인테이너 | ⬜ 3 필요 |
| — | [공개](#모두-끝나면-공개) | 메인테이너 | ⬜ 4 필요 |

## 1. Apple Developer Program 가입

- [ ] 개인과 조직 중 어느 쪽으로 가입할지 정한다

  | | 개인 | 조직 |
  |---|---|---|
  | 서명에 보이는 이름 | **본인의 법적 이름** | 조직의 법적 이름 |
  | 추가로 필요한 것 | 없음 | 법인 등 법적 실체, D-U-N-S 번호, 계약을 맺을 권한 |

  서명에 보이는 이름은 `.pkg`를 받은 누구나 볼 수 있다. `EmotionQ Labs`로 표시하려면 그 이름의 법적 실체가 있어야 한다.
- [ ] Apple 계정에 이중 인증을 켜고, 이름을 법적 이름으로 맞춘다
- [ ] [가입 페이지](https://developer.apple.com/programs/enroll/)에서 신청하고 결제한다 (연 99 USD, 2027-01-03 확인)
- [ ] 승인되면 계정의 Membership 화면에서 **Team ID**를 확인한다

## 2. 인증서와 공증 프로파일

인증서는 **Account Holder**만 만들 수 있다. 릴리스를 빌드할 Mac에서 진행한다.

- [ ] Xcode → Settings → Accounts에 계정을 추가하고, Manage Certificates…에서 두 인증서를 만든다
  - [ ] **Developer ID Application** (앱 서명)
  - [ ] **Developer ID Installer** (`.pkg` 서명)
- [ ] 두 인증서가 모두 보이는지 확인한다

  ```bash
  security find-identity -v | grep "Developer ID"
  ```

- [ ] 키체인 접근에서 두 인증서를 개인 키와 함께 `.p12`로 내보내 **저장소 밖**에 백업한다
- [ ] [Apple 계정](https://account.apple.com)에서 앱 암호를 만든다
- [ ] 공증 프로파일을 저장한다. 앱 암호는 명령에 적지 않고, 물어볼 때 입력한다

  ```bash
  xcrun notarytool store-credentials "HanTa-Notary" --apple-id "<APPLE_ID>" --team-id "<TEAM_ID>"
  ```

- [ ] 프로파일이 동작하는지 확인한다. 기록이 없다고 나와도 오류가 아니면 정상이다

  ```bash
  xcrun notarytool history --keychain-profile "HanTa-Notary"
  ```

> - 인증서, 개인 키, 앱 암호는 커밋하거나 이슈, 로그, 채팅에 남기지 않는다.
> - Apple 계정 암호를 바꾸면 앱 암호가 모두 취소되므로 프로파일을 다시 저장해야 한다.
> - Installer 인증서가 만료되면 이미 배포한 `.pkg`도 설치되지 않는다. 만료일을 적어 두고, 그 전에 새 인증서로 서명한 `.pkg`를 배포한다.

## 3. 서명한 pkg 빌드

- [ ] `develop`에서 `release/0.1.0`을 만든다
- [ ] `Config/HanTa.xcconfig`: `MARKETING_VERSION = 0.1.0`, `CURRENT_PROJECT_VERSION`은 `2` 이상
- [ ] `CHANGELOG.md`: `[0.1.0]` 절과 날짜, 아래쪽 비교 링크
- [ ] `README.md`: 설치 파일이 없다는 안내(맨 위, 방법 1, 서명과 공증)와 방법 3의 태그
- [ ] `CLAUDE.md`: 상태 설명
- [ ] 변경을 커밋한 뒤 빌드한다. 커밋하지 않은 변경이 있으면 스크립트가 멈춘다

  ```bash
  Tools/build-pkg.sh --release
  ```

- [ ] `build/pkg/`에 `HanTa-0.1.0.pkg`와 `HanTa-0.1.0.pkg.sha256`이 생겼는지 확인한다
- [ ] [릴리스 절차 ⑥](RELEASE.md#-검증--릴리스-차단-조건)의 명령으로 서명과 공증을 확인한다

> **`--release`는 실제 인증서로 실행해 본 적이 없다.** 서명 없는 빌드와 설치만 확인했으므로 첫 실행에서 스크립트를 고쳐야 할 수 있다. 고쳤다면 커밋하고 다시 빌드한다.

## 4. 설치와 앱 확인

3에서 만든 **서명한 `.pkg`** 로 확인한다. 하나라도 실패하면 공개하지 않고, 고친 뒤 3부터 다시 한다.

### 한타를 설치한 적 없는 계정에서

이 Mac에 새 사용자 계정을 만들어 진행한다. Gatekeeper는 내려받은 파일을 검사하므로, `.pkg`를 브라우저나 AirDrop으로 옮겨 실제 사용자와 같은 조건으로 연다.

- [ ] Finder에서 `.pkg`를 열었을 때 Gatekeeper 경고가 없다
- [ ] 설치 화면이 정상으로 보이고, 관리자 암호를 묻지 않는다
- [ ] 로그아웃 후 다시 로그인하면 입력 소스 목록에 한타가 나온다
- [ ] 한글, 영문(`⌥E` `E` → `é`), 한자 변환이 된다
- [ ] **설치부터 사용까지 시스템 권한 대화상자가 한 번도 뜨지 않는다** ← 가장 중요
- [ ] 앱 언어 5개에서 번역 누락이나 잘린 문구가 없다 (설치 화면 포함)
- [ ] `Tools/check-permissions.sh ~/Library/Input\ Methods/HanTa.app`이 통과한다
- [ ] [README의 제거 절차](../README.md#제거)대로 완전히 지워진다

### 앱 10종에서

- [ ] [앱 호환성](COMPATIBILITY.md)의 시나리오 9개를 앱 10종에서 다시 확인하고, 버전 칸을 `0.1.0`으로 바꾼다. 지금 결과는 개발판으로 확인한 것이다

### 아직 확인하지 못한 환경

- [ ] macOS 27.2.1이 아닌 버전. 최소 지원 버전은 macOS 13이다. 확인하지 못하면 릴리스 노트에 확인한 버전만 적는다
- [ ] Intel Mac. 유니버설로 빌드하지만 실행해 보지 않았다. 확인하지 못하면 릴리스 노트에 적는다

## 모두 끝나면: 공개

자세한 방법은 [릴리스 절차 ⑦](RELEASE.md#-github-release)에 있다.

- [ ] 4에서 바뀐 문서를 커밋하고, `release/0.1.0`을 PR로 `main`에 병합한다
- [ ] `.pkg`를 빌드한 커밋과 `main`의 merge commit 사이에 문서 외의 차이가 없는지 확인한다. 앱이나 빌드에 영향을 주는 차이가 있으면 3부터 다시 한다

  ```bash
  git diff --stat <빌드한 커밋> origin/main
  ```

- [ ] merge commit에 annotated tag `v0.1.0`을 달고 push한다
- [ ] GitHub Release를 만들고 `.pkg`와 `.sha256`을 첨부한다. 릴리스 노트에 권한 0개, 알려진 문제, 확인한 macOS 버전을 적는다
- [ ] 공개한 페이지에서 `.pkg`를 다시 내려받아 체크섬과 서명을 확인한다
- [ ] `chore/backmerge-v0.1.0`으로 `develop`에 되돌리고 브랜치를 정리한다

## 참고

- [Apple: 가입 조건](https://developer.apple.com/programs/enroll/)
- [Apple: Developer ID 인증서](https://developer.apple.com/help/account/certificates/create-developer-id-certificates/)
- [Apple: 앱 암호](https://support.apple.com/en-us/102654)
