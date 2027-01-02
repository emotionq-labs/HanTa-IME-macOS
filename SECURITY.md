# 보안 정책

한타는 사용자의 **모든 키 입력을 보는 위치**에서 동작합니다. 이 프로젝트가 보안을 어떻게 다루는지는 기능만큼 중요합니다.

## 한타가 할 수 없는 일

한타는 **App Sandbox 안에서 실행됩니다.** 샌드박스가 켜진 입력기는 시스템 전역 키보드 접근이 운영체제 차원에서 차단됩니다. 이는 개발자의 약속이 아니라 macOS가 강제하는 구조입니다.

| 항목 | 상태 |
|---|---|
| 입력 모니터링 권한 | 요구하지 않음 |
| 손쉬운 사용 권한 | 요구하지 않음 |
| 네트워크 접속 | 하지 않음 (런타임 네트워크 코드 없음) |
| 문서·데스크탑·다운로드 접근 | 하지 않음 |
| 외부 라이브러리 | 없음 (Apple 시스템 프레임워크만 사용) |
| 원격 분석·사용 통계 | 없음 |

**보안 입력 모드** — 비밀번호 입력란 등에서 `IsSecureEventInputEnabled()`가 활성화되면 한타는 조합을 시도하지 않고 즉시 물러납니다.

**기기에 저장되는 것** — 앱 컨테이너(`~/Library/Containers/io.github.emotionq.inputmethod.HanTa/`)의 설정과 한자 변환 기록(사용 빈도, 이어서 변환한 단어)뿐입니다. 변환하지 않은 글이나 문장은 저장되지 않으며, 변환 기록은 환경설정에서 지울 수 있습니다. 저장된 내용은 어떤 형태로도 기기 밖으로 나가지 않습니다.

## 직접 검증하는 방법

한타는 외부 의존성이 없으므로 누구나 소스에서 빌드해 배포본과 대조할 수 있습니다.

```bash
# 배포본의 서명과 entitlements 확인
# App Sandbox와, 입력기 연결 이름 하나를 등록하는 mach-register 예외만 보여야 합니다
codesign -dvvv --entitlements - ~/Library/Input\ Methods/HanTa.app

# 공증 확인
spctl --assess --type install -vv HanTa-x.y.z.pkg

# 네트워크 연결이 없음을 확인 (한타 사용 중 실행)
nettop -p HanTa
```

CI는 매 PR마다 소스 전체에서 권한 관련 API(`CGEventTap`, `AXIsProcessTrusted`, `URLSession` 등)를 검사하고, 발견되면 빌드를 실패시킵니다. 검사 스크립트는 `Tools/check-permissions.sh`에 있습니다.

## 취약점 제보

**공개 이슈로 올리지 말아 주세요.**

GitHub의 [Security Advisory](https://github.com/EmotionQ-Labs/HanTa-IME-macOS/security/advisories/new) 기능으로 비공개 제보해 주시면 됩니다.

| 단계 | 목표 시간 |
|---|---|
| 접수 확인 | 72시간 이내 |
| 초기 평가 회신 | 7일 이내 |
| 수정 및 릴리스 | 심각도에 따라 협의 |

수정 후 공개 시 제보자를 릴리스 노트에 기재합니다(원하지 않으시면 익명 처리).

**특히 관심 있는 제보**

- 한타가 입력 내용을 의도치 않게 기록·노출하는 경로
- 샌드박스 우회 또는 권한 상승
- 보안 입력 모드에서 한타가 물러나지 않는 상황
- 배포 파이프라인의 공급망 문제 (서명·공증·사전 데이터 생성)

## 지원 버전

한타와 HanTa Global 각각의 최신 릴리스와 그 직전 마이너 버전에 보안 수정을 제공합니다.

## 배포 채널

공식 배포는 **GitHub Releases**와 **Homebrew Cask** 두 곳뿐입니다. Mac App Store에서는 배포하지 않습니다(Apple 정책상 입력기는 App Store 배포가 불가능합니다). 다른 경로에서 배포되는 "한타"는 공식 빌드가 아닙니다.

모든 릴리스에는 SHA-256 체크섬이 함께 게시됩니다.

```bash
shasum -a 256 HanTa-x.y.z.pkg
```
