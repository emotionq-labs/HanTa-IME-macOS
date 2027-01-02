# 개발 환경 셋업

클론부터 이 Mac에서 직접 입력해 보기까지의 절차입니다. 기여 규칙은 [CONTRIBUTING.md](../CONTRIBUTING.md)를 참고하세요.

## 준비물

- macOS 13 이상, Xcode 16 이상
- Apple 개발자 계정은 필요 없습니다. 개발 빌드는 ad-hoc 서명을 씁니다.
- 첫 빌드에만 네트워크가 필요합니다. 한자의 음 데이터(Unihan)를 내려받아 SHA-256을 확인한 뒤 빌드 폴더에 보관합니다.

## 1. 안전장치부터 확인

입력기에 버그가 있으면 모든 앱에서 타이핑이 안 될 수 있습니다. **시스템 설정 → 키보드 → 입력 소스 `편집…`** 에 Apple의 한국어 입력기(2벌식)를 남겨 두고, `Ctrl + Space`로 전환되는지 확인하세요.

## 2. 설치하지 않고 테스트

```bash
git clone https://github.com/emotionq-labs/HanTa-IME-macOS.git
cd HanTa-IME-macOS

swift test --package-path HanTaEngine        # 조합·변환 규칙
xcodebuild test -project HanTa.xcodeproj -scheme HanTa -derivedDataPath build HANTA_DEPLOY=NO    # 앱과 주고받는 부분
Tools/check-permissions.sh                   # 권한을 요구하는 API가 없는지
Tools/check-strings.py                       # 빠진 번역이 없는지
```

`xcodebuild test`는 가짜 앱(`HanTaTests/FakeApp.swift`)에 입력합니다. 설치된 한타나 그 설정은 건드리지 않습니다. 실행하는 동안 후보 창이 잠깐 보일 수 있습니다.

> `HANTA_DEPLOY=NO`를 빼면 Debug 빌드가 끝날 때마다 `~/Library/Input Methods/`에 설치되고 실행 중인 한타가 다시 시작됩니다.

## 3. 이 Mac에 설치

1. `HanTa.xcodeproj`를 열고 `⌘B`로 빌드합니다.
2. **처음 설치했다면** 로그아웃 후 다시 로그인합니다.
3. **시스템 설정 → 키보드 → 입력 소스 `편집…` → `+` → 한국어 → HanTa**를 추가합니다.
4. 메뉴 막대의 입력 메뉴에서 HanTa를 선택합니다.

다음부터는 `⌘B`만 누르면 됩니다. 새 빌드는 다음 키를 누를 때 시작합니다.

## 4. 디버깅

입력기는 시스템이 실행하므로 Xcode의 Run 버튼으로는 디버깅할 수 없습니다.

- **중단점**: Debug → Attach to Process → HanTa. 중단점에서 멈춘 동안에는 한타를 쓰는 모든 앱의 입력이 멈춥니다. Xcode에서는 Apple 입력기를 쓰세요.
- **로그**: 사용자가 입력한 내용은 절대 기록하지 않습니다.

```bash
log stream --predicate 'subsystem == "io.github.emotionq.HanTa"'
```

## 문제가 생겼을 때

| 증상 | 해결 |
|---|---|
| 타이핑이 안 됨 | 입력 메뉴에서 **안전 모드**를 켜거나 아래 명령을 실행합니다 |
| 안전 모드가 저절로 켜짐 | 60초 안에 세 번 비정상 종료한 경우입니다. 원인을 고친 뒤 입력 메뉴에서 끕니다 |
| 입력 소스 목록에 없음 | 로그아웃 후 다시 로그인합니다 |
| 선택했는데 키가 오지 않음 | `codesign -d --entitlements - ~/Library/Input\ Methods/HanTa.app`에 `<번들 ID>_Connection` 예외가 있는지 확인합니다 ([기획서 §7.2](PLAN.md)) |

```bash
defaults write io.github.emotionq.inputmethod.HanTa HanTaSafeMode -bool YES && killall HanTa
```
