# 릴리스 절차 — 서명 · 공증 · pkg 빌드

> 대상: 릴리스 권한이 있는 메인테이너
> 배포 채널: GitHub Releases (`.pkg`) + Homebrew Cask
> 관련 문서: [`0.1.0` 할 일](RELEASE-0.1.0.md) · [기획서](PLAN.md) · [설치 방법(사용자용)](../README.md#설치)

---

## 0. 배포 채널 결정 근거

### Mac App Store — 배포 불가 (확정)

macOS 입력기는 **Mac App Store로 배포할 수 없다.** Apple Developer Relations의 공식 답변이다.

> "The iOS mechanism, keyboard extensions, is not supported on macOS. […] your only option is to distribute outside of the Mac App Store."
> — Quinn "The Eskimo!", Apple DTS ([Developer Forums #134115](https://developer.apple.com/forums/thread/134115))

근본 원인은 설치 위치다. 입력기는 `Library/Input Methods/`에 있어야 시스템이 입력 소스로 인식하는데, App Store 앱은 `/Applications`에만 설치되고 다른 위치에 파일을 넣을 수 없다. 입력기를 헬퍼 앱으로 끼워 넣어 첫 실행 때 설치하는 방식도 허용되지 않는다.

**대응**
1. GitHub Releases(`.pkg`)를 1차 채널로 한다.
2. Homebrew Cask를 2차 채널로 추가한다 (v1.0 이후).
3. App Store 관련 문의·요청 이슈는 이 절을 링크해 닫는다.

### App Sandbox — 켠다

입력기도 샌드박스 상태로 동작할 수 있다. `~/Library/Input Methods/`에 설치되는 입력기가 샌드박스로 출시된 선례가 있다(vChewing 2.3.0+).

샌드박스를 켜는 것은 제약이 아니라 **[무권한 원칙](PLAN.md#5-권한-정책--무권한zero-permission-원칙)의 증명**이다. 샌드박스가 켜진 입력기는 시스템 전역 키보드 접근이 OS 차원에서 봉쇄되므로, "키로거가 아니다"를 코드 리뷰가 아니라 운영체제가 보증한다. README의 핵심 셀링포인트가 여기서 나온다.

**주의 (M1 검증 항목)**
- Apple이 샌드박스 입력기에 필요한 entitlement를 명확히 문서화하지 않았다 (FB13392624). 실험으로 확인한 최소 조합은 **App Sandbox + `com.apple.security.temporary-exception.mach-register.global-name`(`<Bundle ID>_Connection` 하나)** 이다 (2027-01-01, macOS 27.2).
- `SecureEventInput` 활성 상태에서 샌드박스 입력기의 동작에 제약이 보고되어 있다 (FB13392636). 한타는 보안 입력 시 어차피 패스스루하므로 영향이 없어야 하지만, 확인 후 결과를 적는다.
- 샌드박스로 인해 입력 소스 전환이나 후보 창에 문제가 생기면, **샌드박스를 끄고 Hardened Runtime만 유지하는 폴백**을 택한다. 이 경우 README의 관련 문구도 함께 수정해야 한다.

---

## 1. 필요한 인증서

Apple Developer Program 멤버십이 필요하며, **서로 다른 두 종류의 인증서**를 쓴다. 흔한 실수가 여기서 나온다.

| 용도 | 인증서 | 도구 |
|---|---|---|
| 앱 번들 서명 | **Developer ID Application** | `codesign` (Xcode 자동 서명) |
| `.pkg` 서명 | **Developer ID Installer** | `productsign` / `productbuild --sign` |

두 인증서를 모두 발급해 키체인에 넣는다. 확인:

```bash
security find-identity -v -p codesigning   # Developer ID Application
security find-identity -v                  # Developer ID Installer 포함
```

공증용 자격 증명은 앱 암호로 키체인 프로파일에 저장해 둔다. 앱 암호는 명령에 적지 않고, 물어볼 때 입력한다 (명령에 적으면 셸 기록에 남는다).

```bash
xcrun notarytool store-credentials "HanTa-Notary" \
  --apple-id "<APPLE_ID>" \
  --team-id "<TEAM_ID>"
```

---

## 2. pkg 설치 방식 — 사용자 홈 도메인

`.pkg`는 기본적으로 root 권한으로 시스템 전역에 설치되지만, 한타는 **사용자 홈에 설치해 관리자 암호를 요구하지 않는다.**

| 방식 | 설치 위치 | 관리자 암호 | 채택 |
|---|---|---|---|
| **사용자 홈 도메인** | `~/Library/Input Methods/` | **불필요** | ✅ |
| 시스템 도메인 | `/Library/Input Methods/` | 필요 | 폴백 |

사용자 홈 도메인을 택하는 이유는 무권한 원칙과 같은 방향이기 때문이다. 설치 단계에서부터 관리자 권한을 요구하지 않는다.

Distribution XML에 다음을 넣는다.

```xml
<domains enable_anywhere="false"
         enable_currentUserHome="true"
         enable_localSystem="false"/>
```

> ⚠️ **Catalina 이후 제약**: 설치 관리자는 사용자 홈의 **최상위** 디렉터리를 새로 만들지 못한다. 한타의 대상은 `~/Library/Input Methods/`이고 `~/Library`는 항상 존재하므로 정상 동작해야 하지만, 새 사용자 계정에서 반드시 실기 검증한다. 실패 시 preinstall 스크립트에서 `mkdir -p`로 만든다.

---

## 3. 릴리스 파이프라인

```
① 버전 결정 → ② 아카이브·앱 서명 → ③ pkg 빌드 → ④ pkg 서명
                                                      ↓
   ⑧ Homebrew Cask ← ⑦ GitHub Release ← ⑥ 검증 ← ⑤ 공증·스테이플
```

### ① 버전 결정
`MARKETING_VERSION`(예: `1.0.0`)과 `CURRENT_PROJECT_VERSION`(빌드 번호)을 올린다. 유의적 버전(SemVer)을 따른다. 두 제품의 버전은 각각 `Config/HanTa.xcconfig`와 `Config/HanTaGlobal.xcconfig`에서 따로 올린다. 기본 앱은 `CHANGELOG.md`의 `[Unreleased]`도 새 버전과 날짜로 바꾼다.

**어느 제품을 릴리스하는지 먼저 정한다.** 아래 명령은 기본 앱 기준이고, Global은 다음 값으로 바꾼다.

| 항목 | HanTa | HanTa Global |
|---|---|---|
| Xcode scheme · 앱 번들 | `HanTa` · `HanTa.app` | `HanTaGlobal` · `HanTaGlobal.app` |
| pkg identifier | `io.github.emotionq.inputmethod.HanTa` | `io.github.emotionq.inputmethod.HanTaGlobal` |
| pkg 파일 | `HanTa-X.Y.Z.pkg` | `HanTa-Global-X.Y.Z.pkg` |
| 브랜치 | `release/X.Y.Z` | `release/global-X.Y.Z` |
| 태그 | `vX.Y.Z` | `global-vX.Y.Z` |
| GitHub Release | Latest로 표시 | **Latest로 표시하지 않음** (`--latest=false`) |
| Homebrew Cask | `hanta` | `hanta-global` |

공용 코드의 보안 수정은 두 제품을 모두 릴리스한다.

### ②~⑤ 빌드 · 서명 · 공증

`Tools/build-pkg.sh`가 한 번에 처리한다. 릴리스할 커밋을 체크아웃하고 실행한다.

```bash
Tools/build-pkg.sh             # 서명 없음. 이 Mac에서 구성을 시험할 때만 쓰고 배포하지 않는다
Tools/build-pkg.sh --release   # 서명 · 공증 · 스테이플. 결과는 build/pkg/
```

| 단계 | 하는 일 |
|---|---|
| 준비 (`--release`) | 커밋하지 않은 변경이 없는지, 두 인증서와 공증 프로파일을 쓸 수 있는지 먼저 확인 |
| ② 앱 | 유니버설(arm64 · x86_64)로 아카이브. Hardened Runtime을 켜고 타임스탬프를 넣어 서명 |
| 검사 | 서명, 버전, 아키텍처, 라이선스 파일, `Tools/check-permissions.sh` |
| ③ pkg | `pkgbuild`와 `productbuild`. 설치 화면 문구는 `Packaging/resources/`에 5개 언어로 있다 |
| ④ pkg 서명 | `productsign` |
| ⑤ 공증 | `notarytool submit --wait`의 결과가 `Accepted`인지 확인한 뒤 `stapler`로 티켓을 붙이고 SHA-256 파일을 만든다 |

- 공증 프로파일 이름이 `HanTa-Notary`가 아니면 `HANTA_NOTARY_PROFILE`로, 키체인에 여러 팀의 인증서가 있으면 `HANTA_TEAM_ID`로 지정한다.
- `--install-location`은 `/`로 둔다. 설치할 때 사용자의 홈 폴더로 바뀐다. `$HOME`을 쓰면 **빌드한 사람의 경로**가 pkg에 들어간다.
- `Packaging/component.plist`에서 `BundleIsRelocatable`을 끈다. 켜 두면 설치 관리자가 빌드 폴더 같은 다른 위치의 한타를 대신 바꿀 수 있다.
- 서명 없는 pkg를 `installer -pkg … -target CurrentUserHomeDirectory`로 설치해 관리자 암호 없이 `~/Library/Input Methods/`에 설치되는 것을 확인했다 (2027-01-02, macOS 27.2.1, 한타가 이미 있던 계정). `--release`는 인증서가 없어 아직 끝까지 실행해 보지 못했다.

### ⑥ 검증 — 릴리스 차단 조건

```bash
pkgutil --check-signature build/pkg/HanTa-$VERSION.pkg
xcrun stapler validate build/pkg/HanTa-$VERSION.pkg
spctl --assess --type install -vv build/pkg/HanTa-$VERSION.pkg
codesign -dvvv --entitlements - build/pkg/payload/Library/Input\ Methods/HanTa.app
```

**깨끗한 사용자 계정**에서 다음을 모두 확인한다.

- [ ] `.pkg` 실행 시 **관리자 암호를 묻지 않음**
- [ ] Gatekeeper 경고 없음
- [ ] 로그아웃/로그인 후 입력 소스 목록에 한타가 나타남
- [ ] 한글 입력 정상
- [ ] 영문 입력 정상 (데드 키 `⌥E` → `é` 포함)
- [ ] (Global만) 프랑스어·러시아어를 추가해 입력한 뒤, 한글로 돌아왔을 때 `⌘C`·`⌘V` 위치가 정상
- [ ] 앱 언어를 한국어·영어·중국어(간체·번체)·일본어로 바꿨을 때 번역 누락과 잘린 문구 없음 (설치 화면 포함)
- [ ] 한자 변환 정상
- [ ] **시스템 권한 대화상자 0회** ← 최우선 확인
- [ ] `Tools/check-permissions.sh <HanTa.app>` 통과 — App Sandbox와 연결 이름 예외 외에 추가 entitlement 없음
- [ ] README의 제거 절차대로 완전히 제거됨
- [ ] 기본 앱과 Global을 함께 설치해도 각각 입력되고, 하나를 제거해도 다른 하나가 정상

### ⑦ GitHub Release
- 태그 `vX.Y.Z` — `release/X.Y.Z`(또는 `hotfix/X.Y.Z`)를 `main`에 병합한 merge commit에 annotated tag로 단다. Global은 `release/global-X.Y.Z`와 `global-vX.Y.Z`를 쓴다
- **Global 릴리스는 `gh release create … --latest=false`로 만든다.** README의 내려받기 링크가 `releases/latest`라서, Global이 Latest가 되면 기본 앱 사용자가 다른 제품을 받게 된다
- 첨부: `HanTa-X.Y.Z.pkg`, `HanTa-X.Y.Z.pkg.sha256`
- 릴리스 노트: 변경 사항(`CHANGELOG.md`에서 가져옴) / 알려진 문제 / 검증한 macOS 버전
- **권한 0개 유지**를 릴리스 노트에 매번 명시한다

**소스만 공개하는 프리릴리스** — 버전에 `-beta.1`처럼 `-`를 붙인다. 브랜치, 태그, 백머지는 똑같이 하되 ②~⑥과 첨부 파일은 건너뛰고, `gh release create … --prerelease`로 만들어 Latest로 표시되지 않게 한다. 설치 파일이 없다는 점을 릴리스 노트에 적는다. 서명하지 않은 `.pkg`는 첨부하지 않는다.

### ⑧ Homebrew Cask (v1.0 이후)
`homebrew-cask`에 PR을 올리거나, 초기에는 자체 탭(`EmotionQ-Labs/homebrew-tap`)으로 시작한다. Cask에는 `.pkg`의 SHA-256과 `uninstall pkgutil` 항목을 정확히 기재한다.

---

## 4. CI 자동화 (GitHub Actions)

| 시점 | 작업 |
|---|---|
| 매 PR | 빌드 + `HanTaEngine` 테스트 + **권한 검사**(`Tools/check-permissions.sh`) + `hanja_dict.db` 미커밋 확인 |
| 태그 푸시 | `v*`는 기본 앱, `global-v*`는 Global을 대상으로 ②~⑦ 자동 실행 후 Release **초안** 생성 |

인증서와 공증 자격 증명은 GitHub Secrets(base64 `.p12` + 암호)로 주입하고, 워크플로 로그에 절대 출력하지 않는다. **⑥의 수동 검증 체크리스트를 통과하기 전에는 초안을 공개하지 않는다.**

---

## 5. 오픈소스 저장소 준비물

| 파일 | 상태 | 비고 |
|---|---|---|
| `README.md` | ✅ | 설치·사용·권한 정책 |
| `LICENSE-MIT` · `LICENSE-APACHE` | ✅ | MIT OR Apache-2.0 이중 라이선스 전문 |
| `NOTICE` | ✅ | Unihan 출처·Unicode 라이선스 고지, 훈 데이터는 직접 작성 |
| `CONTRIBUTING.md` | ✅ | 두 가지 원칙 · 브랜치 규칙 · DCO |
| `SECURITY.md` | ✅ | 한타가 할 수 없는 일 · 직접 검증법 · 비공개 제보 경로 |
| `.github/workflows/dco.yml` | ✅ | 모든 커밋의 `Signed-off-by` 검사 |
| `.github/PULL_REQUEST_TEMPLATE.md` | ✅ | DCO·권한 원칙·엔진 분리 체크박스 |
| `.github/ISSUE_TEMPLATE/bug_report.yml` | ✅ | macOS 버전·앱 번들 ID·키 순서 필수 |
| `CODE_OF_CONDUCT.md` | ✅ | Contributor Covenant v2.1. 신고는 GitHub 이슈로 받음 |
| `.github/workflows/branch-policy.yml` | ✅ | Git flow 브랜치 검사 |
| `.github/workflows/ci.yml` | 🚧 | 엔진 테스트 · 빌드 · 권한 검사. 릴리스 자동화는 위 4절 |
| `docs/COMPATIBILITY.md` | ✅ | 앱별 호환성 매트릭스. 개발판으로 10종 확인, 릴리스마다 다시 확인 |

### 배포 시 지켜야 할 것

- **정확한 태그** — 릴리스마다 태그를 남겨 누구나 그 버전의 소스와 `.pkg`를 대조할 수 있게 한다. 태그 없이 바이너리만 올리지 않는다.
- **라이선스 고지 동봉** — 앱 번들 리소스에 `LICENSE-MIT`, `LICENSE-APACHE`, `NOTICE`를 포함하고(`build-pkg.sh`가 확인), 환경설정 "정보" 화면에서 확인할 수 있게 한다.

> **`SECURITY.md`를 특히 신경 쓸 것.** 입력기는 모든 키 입력을 보는 위치에 있으므로, 사용자가 "이 프로젝트가 보안 문제를 어떻게 다루는가"를 가장 먼저 확인한다. 무권한·샌드박스 정책과 제보 경로를 함께 적는다.

---

## 참고

- [Apple Developer Forums #134115 — How to distribute an Input Method Engine](https://developer.apple.com/forums/thread/134115)
- [Apple Developer Forums #698323 — Placing a directory tree under the installer's home directory](https://developer.apple.com/forums/thread/698323)
- [Let's talk about what InputMethodKit needs to improve (Shiki Suen)](https://gist.github.com/ShikiSuen/73b7a55526c9fadd2da2a16d94ec5b49)
