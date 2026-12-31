# 기여 가이드

한타에 관심을 가져 주셔서 감사합니다. 이슈와 PR 모두 환영합니다.

## 시작하기 전에 — 이 프로젝트의 두 가지 원칙

기여 내용이 아래 두 원칙과 충돌하면 아쉽지만 병합할 수 없습니다. 큰 작업을 시작하기 전에 이슈로 먼저 상의해 주세요.

### 1. 시스템 권한을 요구하지 않는다

한타는 키보드 입력을 받는 것 외에 **어떤 시스템 권한도 요구하지 않습니다.** 이건 기능 하나가 아니라 제품의 정체성입니다.

따라서 다음 API는 **사용할 수 없습니다.** CI가 소스 전체에서 검사해 발견되면 빌드가 실패합니다.

```
CGEvent · CGEventTap · AXIsProcessTrusted · AXUIElement
IOHIDRequestAccess · URLSession · NSURLConnection
SMAppService · UNUserNotificationCenter
```

`Info.plist`에 `NS...UsageDescription` 키를 추가하는 것도 같은 이유로 불가합니다. 권한 요청 문구가 없으면 권한을 요청할 수 없습니다.

이 원칙 때문에 **전역 단축키, 키 리매핑, 텍스트 확장, 클립보드 히스토리, 사용 통계 수집**은 영구적으로 받지 않습니다. 좋은 기능 제안이라도 마찬가지입니다. 자세한 근거는 [기획서 §5](docs/PLAN.md)에 있습니다.

### 2. 엔진과 브릿지를 분리한다

- **`HanTaEngine`** — 한글 조합·한자 조회 로직. `import AppKit`과 `import InputMethodKit`을 **하지 않습니다.** 순수 함수로 유지합니다.
- **`HanTa`** — InputMethodKit 브릿지. 시스템과 주고받는 부분만 담당합니다.

이 분리 덕분에 조합 규칙 버그는 입력기를 설치하지 않고도 고칠 수 있습니다. 기여 진입 장벽을 낮추는 장치이므로 지켜 주세요.

## 개발 환경

```bash
git clone https://github.com/EmotionQ-Labs/HanTa-IME-macOS.git
cd HanTa-IME-macOS

# 조합 엔진 테스트 — Xcode도, 입력기 설치도 필요 없습니다
swift test --package-path HanTaEngine
```

입력기 전체를 실행해 보려면 `HanTa.xcodeproj`를 열고 `⌘B`로 빌드합니다. `~/Library/Input Methods/`에 자동 배포됩니다. 자세한 절차는 [docs/SETUP.md](docs/SETUP.md)를 참고하세요.

> ⚠️ **개발 시작 전에 반드시**: 시스템 설정에 기본 한글 입력기를 함께 등록해 두고 `Ctrl + Space`로 전환되는지 확인하세요. 입력기에 버그를 넣으면 **타이핑 자체가 불가능해집니다.** 복구가 안 되면 다음 명령으로 안전 모드에 진입할 수 있습니다.
>
> ```bash
> defaults write io.github.emotionq.inputmethod.HanTa HanTaSafeMode -bool YES && killall HanTa
> ```

## 브랜치와 PR

한타는 **Git flow**와 **유의적 버전(SemVer)** 을 따릅니다. MasterQ·LyricQ와 같은 규칙입니다.

| 브랜치 | 용도 | 분기 | 병합 대상 |
|---|---|---|---|
| `main` | 릴리스된 코드만 둡니다. 릴리스마다 `vX.Y.Z` 태그를 답니다. | — | — |
| `develop` | 다음 릴리스를 위한 통합 브랜치. **PR은 이 브랜치로 보내 주세요.** | `main` | — |
| `feature/<name>` · `bugfix/<name>` | 새 기능과 급하지 않은 수정 | `develop` | `develop` |
| `release/<X.Y.Z>` | 릴리스 준비. 버전, 변경 기록, 최종 수정만 | `develop` | `main` → `develop` |
| `hotfix/<X.Y.Z>` | 릴리스된 버전의 긴급 수정 | `main` | `main` → `develop` |
| `chore/backmerge-v<X.Y.Z>` | 릴리스 뒤 `main`을 `develop`에 되돌림 | `main` | `develop` |

1. `git checkout develop && git pull` 후 `git checkout -b feature/<name>`으로 시작합니다.
2. `develop`으로 PR을 엽니다. `test (macos-15)`와 `branch-policy` 검사를 통과해야 병합할 수 있습니다.
3. 모든 PR은 **merge commit**으로 병합합니다. squash와 rebase 병합은 꺼져 있습니다.
4. 대상 브랜치보다 뒤처진 브랜치는 *Update branch*로 갱신하고 검사를 다시 통과해야 합니다.
5. `main`과 `develop`에는 관리자도 직접 push할 수 없습니다. 어떤 브랜치를 어디로 병합할 수 있는지는 `branch-policy`가 검사합니다.

릴리스는 `release/X.Y.Z`를 `main`에 병합하고 그 merge commit에 annotated tag `vX.Y.Z`를 단 뒤, `chore/backmerge-vX.Y.Z` PR로 `develop`에 되돌립니다. 서명과 공증은 [릴리스 절차](docs/RELEASE.md)를 참고하세요.

## 좋은 버그 리포트

입력기 버그는 재현 정보가 없으면 고칠 수 없습니다. 다음을 꼭 적어 주세요.

- macOS 버전 (예: 14.5)
- 문제가 생긴 앱과 번들 ID (예: VS Code, `com.microsoft.VSCode`)
- **입력한 키 순서** (예: `d`, `k`, `s`, `s`, `u`, `d`)
- 기대한 결과와 실제 결과
- 한글 모드였는지 영문 모드였는지

## 개발자 원산지 증명 (DCO)

한타는 **DCO(Developer Certificate of Origin)** 를 사용합니다. CLA 서명은 필요 없습니다. 대신 모든 커밋에 `Signed-off-by` 한 줄을 넣어 주세요.

```bash
git commit -s -m "한글 겹받침 역조합 버그 수정"
```

`-s` 옵션이 다음 줄을 자동으로 추가합니다.

```
Signed-off-by: 홍길동 <gildong@example.com>
```

이 서명은 **"내가 이 코드를 기여할 권리가 있고, 프로젝트 라이선스로 배포되는 데 동의한다"** 는 뜻입니다. DCO 전문은 <https://developercertificate.org/> 에 있습니다. 이름과 이메일은 `git config user.name` / `user.email` 값과 일치해야 합니다.

서명을 빠뜨렸다면 다음으로 고칠 수 있습니다.

```bash
git commit --amend -s --no-edit        # 마지막 커밋
git rebase --signoff develop           # 여러 커밋
```

CI가 PR의 모든 커밋을 검사합니다.

## 라이선스

한타는 **GPLv3** 로 배포됩니다. 기여한 코드도 같은 라이선스로 배포됩니다.

**왜 GPLv3인가** — 입력기는 사용자의 모든 키 입력을 보는 위치에 있습니다. 한타의 가치는 "권한을 요구하지 않고, 소스를 검증할 수 있다"는 데 있는데, 관대한 라이선스로는 이 성질이 파생물로 이어지지 않습니다. 누군가 한타를 포크해 키로거를 넣고 소스를 닫은 채 배포할 수 있기 때문입니다. GPLv3는 한타에서 파생된 입력기도 반드시 소스를 공개하게 만듭니다.

새 소스 파일을 추가할 때는 다음 헤더를 넣어 주세요.

```swift
//
//  HanTa — Mac을 위한 한글·한자 입력기
//  Copyright (C) 2026 EmotionQ Labs
//
//  This program is free software: you can redistribute it and/or modify
//  it under the terms of the GNU General Public License as published by
//  the Free Software Foundation, either version 3 of the License, or
//  (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program.  If not, see <https://www.gnu.org/licenses/>.
//
```

## 행동 강령

모든 참여자는 [행동 강령](CODE_OF_CONDUCT.md)을 따릅니다.
