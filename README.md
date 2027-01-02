<div align="center">

# 한타 (HanTa)

**Mac을 위한 한글·한자 입력기**

[![License: MIT OR Apache-2.0](https://img.shields.io/badge/License-MIT%20OR%20Apache--2.0-blue.svg)](#라이선스)
[![macOS 13+](https://img.shields.io/badge/macOS-13%2B-black.svg)](#요구-사항)
[![Swift 5.9](https://img.shields.io/badge/Swift-5.9-orange.svg)](#개발)
[![권한 0개](https://img.shields.io/badge/시스템%20권한-0개-brightgreen.svg)](#권한을-요구하지-않습니다)

</div>

---

> 🚧 **개발 중입니다.** 첫 베타 [`0.1.0-beta.1`](https://github.com/emotionq-labs/HanTa-IME-macOS/releases/tag/v0.1.0-beta.1)은 소스만 공개했고 설치 파일은 아직 없습니다. 지금은 [소스에서 빌드](#방법-3--소스에서-빌드)해서 쓸 수 있습니다. 아래 기능은 지금 소스에서 동작하며, 앱 10종에서 확인한 결과는 [앱 호환성](docs/COMPATIBILITY.md)에 있습니다.

한타는 macOS의 InputMethodKit으로 만든 오픈소스 한글·한자 입력기입니다.
입력 소스 하나로 **한글과 영문을 모두 입력**하고, 한글을 한자로 변환합니다.

## 권한을 요구하지 않습니다

한타는 설치 후 **어떤 시스템 권한 대화상자도 띄우지 않습니다.**

- ❌ 입력 모니터링 권한 — 요구하지 않음
- ❌ 손쉬운 사용 권한 — 요구하지 않음
- ❌ 네트워크 접속 — 하지 않음
- ❌ 문서·데스크탑·다운로드 폴더 접근 — 하지 않음

한타는 **App Sandbox 안에서 실행됩니다.** 샌드박스가 켜진 입력기는 시스템 전역 키보드 접근이 운영체제 차원에서 차단됩니다. 즉 "안 하겠다"는 약속이 아니라, **할 수 없도록 macOS가 보증하는 구조**입니다.

입력한 내용은 어떤 형태로도 기기 밖으로 나가지 않습니다. 사용자 폴더에 저장되는 것은 설정과 한자 변환 기록(사용 빈도, 이어서 변환한 단어)뿐입니다. 비밀번호 입력란(보안 입력 모드)에서는 한타가 아무 동작도 하지 않고 즉시 물러납니다.

## 요구 사항

- macOS 13 (Ventura) 이상
- Apple Silicon · Intel (유니버설 바이너리)

## 설치

### 방법 1 — 설치 프로그램 (권장)

> 🚧 첫 정식 버전부터 제공합니다. 그때까지는 아래 내려받기 링크가 동작하지 않습니다.

1. [Releases](https://github.com/EmotionQ-Labs/HanTa-IME-macOS/releases/latest)에서 **`HanTa-x.y.z.pkg`** 를 내려받습니다.
2. 내려받은 `.pkg`를 열고 안내를 따릅니다.
   **관리자 암호가 필요 없습니다.** 사용자 홈 폴더(`~/Library/Input Methods/`)에만 설치됩니다.
3. 설치가 끝나면 **로그아웃 후 다시 로그인**합니다.
   *(macOS가 새 입력기를 인식하는 데 필요합니다. 건너뛰면 4번 목록에 나타나지 않을 수 있습니다.)*
4. **시스템 설정 → 키보드 → 텍스트 입력 → 입력 소스 `편집…`** 을 엽니다.
5. 왼쪽 아래 **`+`** → **한국어** → **한타(HanTa)** 를 선택하고 **`추가`** 를 누릅니다.
6. 메뉴 막대의 입력 소스 아이콘에서 **한타**를 선택합니다.

### 방법 2 — Homebrew

```bash
brew install --cask hanta
```

> 🚧 Homebrew Cask 등록은 v1.0 릴리스 이후 예정입니다.

### 방법 3 — 소스에서 빌드

```bash
git clone --branch v0.1.0-beta.1 https://github.com/EmotionQ-Labs/HanTa-IME-macOS.git
cd HanTa-IME-macOS
open HanTa.xcodeproj
```

Xcode에서 `⌘B`로 빌드하면 `~/Library/Input Methods/`에 자동 배포됩니다. 이후 위 3~6번 과정을 따릅니다.

### 서명과 공증

배포하는 `.pkg`는 두 가지를 거칩니다.

- **서명**: 안에 든 앱은 `Developer ID Application`, `.pkg`는 `Developer ID Installer` 인증서로 서명합니다. 누가 만들었는지와, 그 뒤로 내용이 바뀌지 않았는지를 macOS가 확인할 수 있습니다.
- **공증(notarization)**: Apple에 보내 악성 코드 자동 검사를 받습니다. Apple이 앱의 기능이나 품질을 심사했다는 뜻은 아닙니다.

> 🚧 아직 서명해서 배포한 버전이 없습니다. 첫 정식 릴리스부터 적용하며, **서명하지 않은 `.pkg`는 배포하지 않습니다.**

입력기는 모든 키 입력을 다루므로 설치하기 전에 확인하는 것이 좋습니다. 내려받은 폴더에서 실행합니다.

```bash
pkgutil --check-signature HanTa-x.y.z.pkg           # 서명한 사람과 인증서
spctl --assess --type install -vv HanTa-x.y.z.pkg   # accepted, source=Notarized Developer ID가 나와야 합니다
shasum -a 256 -c HanTa-x.y.z.pkg.sha256             # 함께 올린 체크섬과 같은지
```

소스에서 직접 빌드한 한타에는 개발자 인증서가 없는 로컬 서명(ad-hoc)이 붙습니다. 빌드한 Mac에서 쓰는 데는 문제가 없지만, 다른 사람에게 나눠 주는 용도로는 맞지 않습니다.

### 설치가 안 될 때

**입력 소스 목록에 한타가 보이지 않습니다**

로그아웃 후 다시 로그인해 주세요. 그래도 보이지 않으면 터미널에서 다음을 실행하고 재시도합니다.

```bash
killall -9 cfprefsd
```

**"확인되지 않은 개발자" 경고가 뜹니다**

배포하는 `.pkg`는 Apple의 공증을 받으므로 정상이라면 경고가 뜨지 않습니다. **경고를 무시하고 설치하지 마세요.** Releases에서 다시 내려받고, [서명과 공증](#서명과-공증)의 명령으로 확인해 주세요. 그래도 경고가 뜨면 이슈로 알려 주세요.

**타이핑이 아예 되지 않습니다**

한타의 문제일 수 있습니다. 다음 명령으로 한타를 **안전 모드**(모든 키를 그대로 통과시킴)로 전환한 뒤, [이슈](https://github.com/EmotionQ-Labs/HanTa-IME-macOS/issues)로 알려 주세요.

```bash
defaults write io.github.emotionq.inputmethod.HanTa HanTaSafeMode -bool YES && killall HanTa
```

되돌리려면 `-bool YES`를 `-bool NO`로 바꿔 다시 실행합니다.

## 제거

1. **시스템 설정 → 키보드 → 텍스트 입력 → 입력 소스 `편집…`** 에서 한타를 선택하고 **`−`** 로 제거합니다.
2. 앱 번들과 설정을 지웁니다.

```bash
rm -rf ~/Library/Input\ Methods/HanTa.app
pkgutil --volume ~ --forget io.github.emotionq.inputmethod.HanTa   # .pkg로 설치했을 때만
defaults delete io.github.emotionq.inputmethod.HanTa
```

3. Finder의 **이동 → 폴더로 이동…** 에서 `~/Library/Containers`를 열고 `io.github.emotionq.inputmethod.HanTa`(또는 `HanTa`) 폴더를 휴지통에 넣습니다. 설정과 한자 변환 기록이 여기에 있습니다.
4. 로그아웃 후 다시 로그인합니다.

## 사용법

| 동작 | 기본 단축키 |
|---|---|
| 한글 ↔ 영문 전환 | `Shift + Space` |
| 한자 변환 | `Option + Return` |
| 후보 선택 | `1`~`9` 또는 방향키 + `Return` |
| 변환 취소 | `Esc` |

전환 키는 입력 메뉴의 **한타 설정…** 에서 우측 `Command` 키로 바꿀 수 있습니다. 앱별 모드 기억, 한자 변환 기록 삭제, 앱 언어 선택도 여기에 있습니다.

> **Caps Lock으로 전환하고 싶다면**: 한타는 Caps Lock을 직접 가로채지 않습니다(그러려면 입력 모니터링 권한이 필요합니다). 대신 macOS 자체 기능을 쓰세요 — **시스템 설정 → 키보드 → 입력 소스 `편집…` → "Caps Lock 키로 ABC 입력 소스 전환"**.

## 기능

- **한글 입력** — 두벌식. 물리 키 위치 기준 매핑이라 Dvorak·Colemak 사용자도 한글이 정상 동작합니다.
- **영문 입력** — 시스템 키보드 레이아웃을 그대로 사용합니다. 데드 키(`⌥E` → `é`)와 Option 조합 문자가 평소처럼 동작합니다.
- **한자 변환** — 글자 단위 변환. 자주 쓰는 한자가 위로 올라오고, 이어서 변환한 단어를 기억합니다(기기 안에서만 학습). `한`과 `자`를 차례로 `漢字`로 바꾸면, 다음에는 `한자`를 입력하고 변환할 때 `漢字`가 맨 위에 나옵니다. 입력한 글자를 입력기에 알려 주지 않는 앱에서는 글자 단위로만 변환합니다.
- **앱 언어** — 화면을 한국어, 영어, 중국어(간체·번체), 일본어로 볼 수 있습니다. 입력하는 언어와 따로 고릅니다.
- **앱별 모드 기억** — 터미널은 영문, 메신저는 한글처럼 앱마다 마지막 상태를 복원합니다.

### 다른 언어도 입력해야 한다면 — HanTa Global

기본 한타는 한글·한자·영문 입력에만 집중합니다. 프랑스어·독일어·러시아어처럼 키보드 배열로 쓰는 언어를 더하려면 별도로 배포하는 **HanTa Global**을 쓰세요. 권한을 요구하지 않는 것은 똑같습니다. 일본어·중국어처럼 변환이 필요한 언어는 아직 지원하지 않습니다.

> 🚧 HanTa Global은 기본 한타 v1.0 이후에 나올 예정입니다. 두 앱은 함께 설치할 수 있지만 설정과 한자 변환 기록은 공유하지 않습니다.

계획적으로 **넣지 않는 기능**: 전역 단축키, 키 리매핑, 텍스트 확장, 클립보드 히스토리. 모두 추가 권한을 요구하게 되므로 위의 약속과 양립하지 않습니다. 자세한 근거는 [기획서 §5.3](docs/PLAN.md)을 참고하세요.

## 개발

```bash
# 조합 엔진 테스트 — 입력기를 설치하지 않고도 실행됩니다
swift test --package-path HanTaEngine

# 설치하지 않고 앱만 빌드 (Xcode 16 이상)
xcodebuild -project HanTa.xcodeproj -scheme HanTa HANTA_DEPLOY=NO build
```

한타는 두 부분으로 나뉩니다.

- **`HanTaEngine`** — 한글 조합·한자 조회 로직. AppKit과 InputMethodKit에 의존하지 않는 순수 Swift 패키지라 터미널에서 바로 테스트됩니다.
- **`HanTa`** — InputMethodKit 브릿지. 시스템과 주고받는 부분만 담당합니다.

조합 규칙 버그는 입력기를 설치하지 않고 **엔진에 테스트를 추가하는 것만으로** 고칠 수 있습니다.

문서: [기획서](docs/PLAN.md) · [개발 환경 셋업](docs/SETUP.md) · [릴리스 절차](docs/RELEASE.md) · [앱 호환성](docs/COMPATIBILITY.md) · [변경 이력](CHANGELOG.md)

## 기여

이슈와 PR을 환영합니다. 버그 리포트에는 다음을 함께 적어 주세요.

- macOS 버전
- 문제가 생긴 앱 이름
- 입력한 키 순서
- 기대한 결과와 실제 결과

PR을 보내실 때는 **모든 커밋에 `Signed-off-by`가 필요합니다**(DCO). `git commit -s`를 쓰면 자동으로 붙습니다. CLA 서명은 없습니다.

자세한 내용은 [CONTRIBUTING.md](CONTRIBUTING.md)와 [SECURITY.md](SECURITY.md)를 참고하세요.

## 배포 채널

정식 배포는 **GitHub Releases**(`.pkg`)와 **Homebrew Cask** 두 곳뿐입니다.

> ℹ️ **Mac App Store에서는 배포하지 않습니다.** Apple 정책상 입력기(Input Method)는 App Store로 배포할 수 없습니다. 다른 경로에서 "한타"를 배포하는 곳이 있다면 공식 배포가 아니니 사용하지 마세요.

## 라이선스

[Apache License 2.0](LICENSE-APACHE) 또는 [MIT license](LICENSE-MIT) 중 원하는 쪽을 선택해 사용할 수 있습니다.

명시적으로 달리 밝히지 않는 한, 이 프로젝트에 포함하려고 의도적으로 제출한 기여물은 추가 조건 없이 위와 같이 이중 라이선스됩니다.

한자의 음은 Unicode Consortium의 Unihan Database에서 생성하고, 훈은 이 프로젝트에서 직접 작성합니다. 출처와 라이선스는 [NOTICE](NOTICE)를 참고하세요.

---

<div align="center">
Made by <a href="https://github.com/EmotionQ-Labs">EmotionQ Labs</a>
</div>
