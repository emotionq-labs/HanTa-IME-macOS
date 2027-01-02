# HanTa (한타) — macOS 한글·한자 입력기 프로젝트 기획서

> **한타 (HanTa)** — Mac을 위한 한글·한자 입력기
> Repository: `EmotionQ-Labs/HanTa-IME-macOS` (MIT OR Apache-2.0, 오픈소스) · Platform: macOS 13+ · Language: Swift 5.9+ (Xcode)
> 작성일: 2026-09-01 · 개정: v0.4 (오픈소스 배포 전략 확정 — App Store 불가, pkg 배포, 샌드박스 ON)

---

## 1. 프로젝트 개요

### 1.1 한 줄 정의
macOS의 InputMethodKit(IMK) 기반으로 만드는, 가볍고 예측 가능한 **한글·영문·한자 입력기**.
**macOS 전용 · Xcode · 100% Swift · 시스템 권한 요구 없음.**

### 1.2 배경
macOS 기본 한글 입력기는 안정적이지만 한자 변환 UX, 조합 규칙 커스터마이징, 단축키 매핑 측면에서 선택지가 좁다. 기존 오픈소스 대안(구름/바람/하늘)은 각각의 철학이 뚜렷하지만, 최신 macOS 대응·한자 사전 품질·유지보수 지속성 면에서 편차가 있다. HanTa는 **한자 변환 경험**, **조합 엔진의 투명성**, 그리고 **권한을 전혀 요구하지 않는 결백함**에 초점을 맞춘 새로운 선택지를 목표로 한다.

### 1.3 목표 (Goals)
- macOS 시스템 입력 소스로 정식 등록되어 모든 앱에서 안정 동작
- **하나의 입력 소스에서 한글과 영문을 모두 입력** — 입력 소스를 바꿔 가며 쓰지 않아도 된다
- **제품을 둘로 나눈다** — 기본 앱 **HanTa**는 한글·한자·영문 입력만 담고, 다른 입력 언어는 별도로 릴리스하는 **HanTa Global**에 담는다 (§2.1, §4.8)
- **앱 화면의 다국어 지원** — 두 제품 모두 v1.0은 한국어·영어·중국어(간체·번체)·일본어, 이후 언어를 더 추가할 수 있다 (§4.9)
- 두벌식 기준 한글 오토마타를 100% 자체 구현 (외부 IME 엔진 의존 없음)
- 한글 → 한자 변환을 **빠르고 방해되지 않는** 후보 창 UX로 제공
- **어떤 시스템 권한도 요구하지 않는다** — 설치 후 TCC 권한 대화상자가 단 한 번도 뜨지 않는 것을 릴리스 조건으로 삼는다 (§5)
- 조합 로직을 순수 Swift 라이브러리로 분리해 XCTest로 전수 검증

### 1.4 비목표 (Non-Goals) — v1.0 기준
- 일본어·중국어 등 **변환 엔진과 사전이 필요한 언어**의 입력 — HanTa Global에 구조는 열어 두되(§4.8) 두 제품의 v1.0에는 넣지 않는다
- **기본 앱의 입력 언어 추가** — 기본 앱은 한글·한자·영문으로 고정한다. 다른 언어는 HanTa Global에서만 제공한다 (§2.1)
- 예측 입력 / AI 자동완성
- iOS·iPadOS 키보드 확장 (**macOS 전용 프로젝트**)
- 세벌식(390/최종) 전면 지원 — v1.1 이후 검토
- 크로스플랫폼 추상화 레이어 — macOS API를 직접, 얇게 쓴다
- **전역 단축키, 키 리매핑, 텍스트 확장, 클립보드 기능** — 모두 추가 권한을 요구하게 되므로 영구 제외 (§5.3)

---

## 2. 네이밍 & 브랜딩

| 항목 | 값 |
|---|---|
| 프로젝트명 | HanTa (한타) |
| 서브타이틀 | 한타 — Mac을 위한 한글·한자 입력기 |
| GitHub Org | `EmotionQ-Labs` (Display: EmotionQ Labs) |
| Repository | `HanTa-IME-macOS` |
| Bundle ID | `io.github.emotionq.inputmethod.HanTa` |
| Connection Name | `io.github.emotionq.inputmethod.HanTa_Connection` (§6.4) |

### 2.1 제품 구성 — HanTa와 HanTa Global

| | **HanTa** (기본) | **HanTa Global** |
|---|---|---|
| 입력 | 한글, 한자, 영문 | 기본 앱의 모든 입력 + 사용자가 추가하는 언어 (§4.8) |
| 앱 화면 언어 | 한국어·영어·중국어(간체·번체)·일본어 (§4.9) | 같음 |
| 표시 이름 | 한타 / HanTa | 한타 Global / HanTa Global |
| Bundle ID | `io.github.emotionq.inputmethod.HanTa` | `io.github.emotionq.inputmethod.HanTaGlobal` |
| Connection Name | `<Bundle ID>_Connection` (§6.4) | 같은 규칙 |
| 배포 파일 | `HanTa-X.Y.Z.pkg` | `HanTa-Global-X.Y.Z.pkg` |
| 버전 · 태그 | `vX.Y.Z` | `global-vX.Y.Z` (버전 번호는 따로 올린다) |
| Homebrew Cask | `hanta` | `hanta-global` |
| 첫 릴리스 | M5 | M6 |

- **저장소와 소스는 하나다.** 글로벌용 브랜치나 포크를 두지 않고 Xcode 타깃만 나눈다 (§6.2). 한글 엔진의 버그를 한 번만 고치기 위해서다.
- **기본 앱에는 글로벌 전용 코드가 들어가지 않는다.** 실행 중에 기능을 숨기는 방식이 아니라, 해당 파일을 기본 타깃에 넣지 않는다.
- 두 앱은 서로 다른 입력 소스라 함께 설치할 수 있다. 다만 **설정과 한자 변환 기록은 공유하지 않는다.** 샌드박스에서 공유하려면 App Group entitlement가 필요하고, 이는 §5.4에 어긋난다.
- 무권한 원칙(§5)과 릴리스 차단 조건은 두 제품에 똑같이 적용한다.

### 네이밍 중복 검증 결과
- **macOS 입력기/IME 분야: 중복 없음.** 기존 프로젝트는 구름(Gureum), 바람(Baram), 하늘(Haneul), 닥스환(Dachshwan) 계열.
- App Store에 해외 개발자의 스마트홈 IoT 앱 `Hanta`가 존재하나 카테고리·타깃이 완전히 다름.
- GitHub에 독일어 형태소 분석 Python 패키지 `HanTa`(The Hanover Tagger) 존재 — 영역 상이.
- 국내에서 "한타"는 타자 연습·게임 용어로도 통용되므로, **표기 시 항상 `HanTa IME` 또는 서브타이틀을 병기**해 정체성을 명확히 한다.

---

## 3. 타깃 사용자

| 세그먼트 | 니즈 | HanTa의 답 |
|---|---|---|
| 한자를 자주 쓰는 실무자 (법률·학술·언론) | 빠른 한자 변환, 음/훈 확인 | 후보 창 + 음훈 표시(훈이 있는 글자만, §8.3), 키보드만으로 완결 |
| 개발자 / 파워 유저 | 한·영 전환이 잦음, 오픈소스 신뢰성 | 단일 입력 소스에서 한·영 전환, 전 과정 공개 |
| 보안에 민감한 사용자 / 기업 환경 | 입력기가 무엇을 훔쳐볼 수 있는가 | 권한 0개, 네트워크 0, 검증 가능한 빌드 |
| 기본 입력기에 불편을 느끼는 일반 사용자 | 예측 가능한 조합, 가벼운 동작 | 백그라운드 데몬, 명시적 조합 규칙 |

---

## 4. 핵심 기능 명세

### 4.1 입력 모드 구조 (P0)

HanTa는 **하나의 입력 소스** 안에 두 개의 모드를 가진다. HanTa Global에서는 사용자가 언어를 추가해 모드를 늘릴 수 있다 (§4.8). 사용자는 시스템 입력 소스 목록에서 HanTa 하나만 선택해 두고, 입력기 내부에서 한·영을 오간다.

```
                 ┌──────────── HanTa 입력 소스 ────────────┐
   키 입력  ───►  │  [한글 모드]  ◄── 전환 키 ──►  [영문 모드]  │  ───► 대상 앱
                 │      │                                   │
                 │      └── 한자 변환 (후보 창)              │
                 └─────────────────────────────────────────┘
```

### 4.2 한글 입력 (P0)
- 두벌식 자판 매핑 — **물리 키코드(`keyCode`) 기준**으로 매핑한다. 문자(`characters`) 기준으로 매핑하면 Dvorak·Colemak 사용자의 한글 배열이 뒤틀린다.
- 초성·중성·종성 오토마타 (겹받침 조합/분해 포함)
- Marked text(밑줄) 실시간 갱신, Backspace 시 자소 단위 역조합
- Enter / Space / 방향키 / Esc 등 제어키 시 조합 확정(commit) 규칙 정의

### 4.3 영문 입력 (P0)

영문 모드는 **키 이벤트를 가공하지 않고 그대로 통과시킨다.** `handle(_:client:)`에서 `false`를 반환하면 시스템의 키보드 레이아웃이 문자를 만들어 대상 앱에 전달한다.

이 방식을 택하는 이유:
- `Option`/`Shift` 조합 문자, 자동 대문자 등 **시스템 동작을 그대로 물려받는다.** (데드 키는 예외로 한타가 조합한다, §6.3-3) 직접 문자를 만들어 `insertText`하면 이 동작들을 하나씩 재구현해야 하고, 반드시 빠뜨린다.
- 조합 상태가 없으므로 §8.1의 marked text 호환성 문제가 영문 모드에서는 아예 발생하지 않는다.
- QWERTY / Dvorak / Colemak 등 사용자가 쓰는 배열이 자동으로 적용된다.

| 항목 | 사양 |
|---|---|
| 기본 동작 | 패스스루 (`handle` → `false`) |
| 대상 자판 | 시스템 키보드 레이아웃을 따름 (별도 설정 불필요) |
| 폴백 | 패스스루가 동작하지 않는 클라이언트가 발견되면 `UCKeyTranslate`로 명시 변환 후 `insertText` (앱별 프로파일로 지정, §8.1) |
| 모드 전환 시 | 한글 조합 중이면 먼저 확정(commit)한 뒤 모드를 바꾼다 |

> **검증 항목 (M1)**: 영문 모드 패스스루 시 실제로 적용되는 키보드 레이아웃이 무엇인지 앱별로 확인한다. 입력 소스에 연결된 ASCII 레이아웃이 기대와 다르면 폴백 경로를 기본으로 승격한다.

### 4.4 한·영 전환 (P0)

전환 키는 **IMK가 정식으로 전달해 주는 이벤트만으로 감지**해야 한다. 전역 이벤트 탭(`CGEventTap`)을 쓰면 그 즉시 "입력 모니터링" 권한이 필요해지고, 이 프로젝트의 핵심 약속(§5)이 깨진다.

`IMKInputController`에서 수식키 변화까지 받도록 인식 범위를 넓히면, 권한 없이 우측 Command 같은 키도 감지할 수 있다.

```swift
override func recognizedEvents(_ sender: Any!) -> Int {
    Int(NSEvent.EventTypeMask.keyDown.rawValue
      | NSEvent.EventTypeMask.flagsChanged.rawValue)
}
```

| 전환 키 | 지원 | 비고 |
|---|---|---|
| `Shift + Space` | ✅ 기본값 | `keyDown`으로 확실히 전달됨. 가장 안전한 기본값 |
| 우측 `Command` | ✅ 선택 | `flagsChanged`로 감지. "눌렀다 뗄 때까지 다른 키가 없었을 것" 판정 필요 |
| 한/영 키 (Apple 한국어 키보드) | ✅ 선택 | 전용 keyCode로 전달됨 — **실기에서 값 확정 필요 (M1 검증 항목)** |
| `Caps Lock` | ⚠️ 실험 | 시스템이 선점하는 경우가 있고 LED 상태와 어긋나기 쉬움. v1.0 기본 제공에서 제외 |

**앱별 모드 기억 (P1)** — IMK가 클라이언트의 번들 ID를 알려주므로, 앱마다 마지막 한·영 상태를 기억해 복원할 수 있다. 추가 권한 없이 프로세스 내부 상태만으로 구현된다. (터미널·Xcode는 영문, 메신저는 한글로 자동 복귀) 글자를 입력한 앱만 번들 ID와 마지막 모드를 `UserDefaults`에 저장한다. 기록이 없는 앱은 직전 모드를 이어 쓴다.

### 4.5 한자 변환 (P0)
- 한글 모드에서만 동작. 조합 완료 또는 조합 중 상태에서 변환 트리거 (기본: `Option + Return`, 한자 키)
- 목록형 후보 창 — 한 쪽에 9개, 글자마다 훈음 표시. `IMKCandidates` 대신 직접 그린 패널(`CandidateWindow`)을 쓴다 (훈음 배치와 다크 모드를 시안대로 맞추기 위해)
- 숫자 키(1~9) 직접 선택, ↑↓ 이동, ←→ 쪽 넘김, Return 또는 클릭으로 선택, Esc 취소
- 기본 순서: `hanja_hun.tsv`에 적힌 순서 → 두음법칙으로 음이 바뀐 글자 → 훈이 없는 KS X 1001 → KS X 1002
- 사용 빈도 학습 기반 후보 정렬 (로컬 저장, 네트워크 전송 없음)
- 후보에 음과 훈을 함께 표시한다. 훈 데이터가 없는 글자는 음만 표시한다 (§8.3)
- **v1.0은 글자 단위 변환이다.** 단어 사전은 넣지 않는다 (§8.3)
- 단어 학습 — 사용자가 이어서 변환해 확정한 글자들(예: "대한민국" → 大韓民國)을 단어로 기억해 다음부터 후보로 제시한다. 기기 안에만 저장하고, 환경설정에서 지울 수 있다
  - 다른 글자나 키가 이어지면 단어가 끝난 것으로 본다. 2~8글자만 기억한다
  - 앞 글자는 이미 확정되어 있으므로, 앱에서 읽은 글자가 한타가 방금 입력한 글자와 같을 때만 단어를 제시하고 고를 때 다시 확인한다. 읽을 수 없는 앱에서는 글자 단위로만 변환한다

### 4.6 환경설정 (P1)
- 입력 메뉴의 "한타 설정…"으로 여는 창. 설정은 `UserDefaults`에 저장한다
- **구현됨**: 전환 키(`Shift+Space`·우측 `Command`), 전환 표시, 안전 모드, 앱 언어, 빈도순 정렬과 기록 삭제, 앱별 모드와 기록 삭제. 아래 나머지 항목은 기능을 만들 때 화면에 넣는다
- 한·영 전환 키 선택, 변환 단축키, 후보 창 스타일(행/열, 폰트 크기)
- 앱별 모드 기억 on/off, 한자 변환 기록(사용 빈도·단어) 초기화
- 앱 언어 선택 (§4.9)
- HanTa Global만: 입력 언어 추가·삭제·순서 변경 (§4.8)

### 4.7 향후 (P2)
- 세벌식 390 / 최종
- 한자 사전 사용자 확장 (개인 단어 등록)
- 단어 사전 번들 — 재배포 조건이 확인된 데이터를 확보한 경우에만 (§8.3)
- HanTa Global의 조합형 입력 언어 (§4.8)
- 앱 언어가 한국어가 아닐 때 한자 뜻을 Unihan의 영어 풀이(`kDefinition`)로 표시

### 4.8 입력 언어 추가 — HanTa Global 전용 (M6)

> 이 절의 기능은 모두 HanTa Global에만 있다. 기본 앱은 한글·한자·영문으로 고정한다 (§2.1).

언어 모드를 두 종류로 나눈다. 둘의 구현 비용이 전혀 다르기 때문이다.

| 종류 | 예 | 동작 | 제공 |
|---|---|---|---|
| **배열형** | 영어, 프랑스어, 독일어, 스페인어, 러시아어, 그리스어 | macOS에 들어 있는 키보드 레이아웃을 고르고 키를 그대로 통과시킨다 (§4.3과 같은 경로) | Global v1.0 |
| **조합형** | 한국어 | 엔진이 키를 받아 글자를 조합한다 | Global v1.0은 한국어만 |
| | 일본어, 중국어, 베트남어(Telex) | 언어별 조합 엔진이 필요하고, 일본어·중국어는 사전도 필요하다 | 이후 검토 |

**배열형의 구현**
- 레이아웃 목록은 `TISCreateInputSourceList`로 읽고, 각 레이아웃의 언어는 `kTISPropertyInputSourceLanguages`로 얻는다. 한타가 배열 데이터를 직접 갖지 않는다.
- 모드를 바꿀 때 `IMKTextInput`의 `overrideKeyboard(withKeyboardNamed:)`로 레이아웃을 지정한다. vChewing이 샌드박스 상태에서 같은 API를 쓴다.
- **한국어 모드로 돌아오거나 안전 모드에 들어갈 때는 기본 레이아웃으로 되돌린다.** 그러지 않으면 `⌘` 단축키의 위치가 이전 언어의 배열을 따라간다.
- 이 경로는 입력 모니터링 권한이 필요 없고 §5.4의 금지 심볼도 쓰지 않는다.

**조합형의 확장 지점**
- M6에서 `HanTaEngine`에 `Composer` 프로토콜을 둔다 (기본 앱만 있는 동안은 한글 오토마타를 직접 부른다): `(상태, 키) → (새 상태, 커밋할 문자열)`. 한글 오토마타가 첫 구현이며, 두 제품이 함께 쓴다.
- 새 조합형 언어는 세 조건을 모두 채워야 받는다: 재배포 조건이 확인된 데이터(§8.3 기준), 외부 의존성과 네트워크 없음(§5), 해당 언어 사용자의 유지보수 참여.
- 두 번째 조합형 언어가 실제로 들어오기 전에는 프로토콜을 더 일반화하지 않는다.

**전환**
- 전환 키를 한 번 누르면 **최근에 쓴 두 언어**를 오간다. 언어가 둘이면 지금까지의 한·영 전환과 똑같다.
- 언어가 셋 이상이면 `Shift`를 누른 채 `Space`를 다시 눌러 목록에서 다음 언어로 옮기고, `Shift`를 떼면 확정한다. 입력 메뉴에서 바로 고를 수도 있다.
- 커서 옆 표시와 메뉴 막대 아이콘은 `한`, `A`, `FR`처럼 언어를 나타낸다.
- 한자 변환은 한국어 모드에서만 동작한다. 앱별 모드 기억은 언어 단위로 동작한다.

**기본값** — 처음에는 한국어와 영문 두 가지만 있다. 언어를 추가하지 않으면 기본 앱과 똑같이 동작한다.

> **검증 항목 (M6 시작 시)**: ① 레이아웃 지정이 앱별로(특히 Electron·터미널) 적용되는가 ② 입력 소스가 한국어(`TISIntendedLanguage: ko`)로 등록된 상태에서 다른 문자(키릴·그리스)도 정상 입력되는가, repertoire에 문자를 더 넣어야 하는가 ③ `Shift`를 떼는 이벤트가 IMK로 빠짐없이 오는가. ③이 불안정하면 세 번째 언어부터는 메뉴에서만 고르게 한다.

### 4.9 앱 언어 (다국어 UI, P1)

입력 언어와 앱 화면의 언어는 별개다. 영어 화면을 쓰면서 한국어를 입력할 수 있어야 한다.

| 항목 | 결정 |
|---|---|
| v1.0 언어 | 한국어(`ko`), 영어(`en`), 중국어 간체(`zh-Hans`)·번체(`zh-Hant`), 일본어(`ja`) |
| 이후 추가 | String Catalog에 언어를 더하면 된다. "앱 언어" 목록은 번들에 든 언어(`Bundle.main.localizations`)에서 만들어 코드를 고치지 않는다 |
| 기본 동작 | macOS의 언어 설정을 따른다. 지원하지 않는 언어면 영어로 표시 |
| 직접 선택 | 환경설정의 "앱 언어". 한타 자신의 `AppleLanguages` 기본값에만 쓰고, 한타를 다시 시작하면 적용된다 |
| 문자열 관리 | String Catalog — `Localizable.xcstrings`, 입력 소스 이름은 `InfoPlist.xcstrings` |
| 적용 제품 | HanTa, HanTa Global 모두. 번역 파일을 함께 쓴다 |
| 대상 | 환경설정, 입력 메뉴, 후보 창 안내, 안전 모드 안내, `.pkg` 설치 화면 |
| 대상 아님 | 한자의 훈음(한국어 데이터), `os_log` 메시지(영어), 저장소 문서(한국어) |

- 소스에 화면 문구를 직접 쓰지 않는다. `HanTaEngine`은 문구를 반환하지 않고 상태나 오류 값만 반환한다.
- 언어 이름은 그 언어로 적는다 (`Français`, `Русский`). 읽을 수 없는 화면 언어로 바뀌어도 되돌릴 수 있게 하기 위해서다.
- 문구 길이가 늘어도 잘리지 않도록 폭과 창 높이를 고정하지 않는다. 영어와 일본어는 한국어보다 줄이 늘어난다.
- 번역은 해당 언어 사용자가 검토하고, **번역이 빠진 문구가 없는 언어만** 릴리스에 넣는다. v1.0의 다섯 번역(중국어는 간체·번체 따로)에서 누락된 문구는 CI에서 막는다.
- 간체와 번체는 글자만 바꾼 자동 변환으로 만들지 않고 따로 번역한다. 쓰는 용어가 다르다 (예: 설정 `设置` / `設定`).
- 한자가 섞인 화면에는 언어를 명시한다. 같은 코드의 한자라도 한국어·중국어·일본어 글꼴의 모양이 다르므로, **후보 창의 한자는 앱 언어와 관계없이 한국어 글꼴**로 표시한다.

---

## 5. 권한 정책 — 무권한(Zero-Permission) 원칙

> **HanTa는 키보드 입력을 받는 것 외에 어떤 시스템 권한도 요구하지 않는다.**
> 이것은 기능 제약이 아니라 **제품의 핵심 약속**이며, 아래 항목은 전부 릴리스 차단 조건이다.

### 5.1 왜 이것이 가능한가

입력기가 키를 받는 경로는 두 가지이고, 둘의 권한 요구가 전혀 다르다.

| 경로 | 권한 | HanTa |
|---|---|---|
| **InputMethodKit — 텍스트 입력 시스템이 이벤트를 전달** | **불필요** | ✅ 이 경로만 사용 |
| `CGEventTap` / IOHID — 전역 이벤트를 가로챔 | 입력 모니터링 필요 | ❌ 사용 금지 |

IMK 입력기는 시스템이 정식 입력 소스로 인정한 컴포넌트이므로, 사용자가 입력 소스를 선택하는 행위 자체가 동의에 해당한다. 별도의 TCC 권한 대화상자가 없다. 키 리매핑 유틸리티(Karabiner 등)가 권한을 요구하는 것은 IMK가 아니라 이벤트 탭을 쓰기 때문이다.

### 5.2 요구하지 않는 권한 목록

| 권한 | 요구 여부 | 근거 |
|---|---|---|
| 입력 모니터링 (Input Monitoring) | ❌ | `CGEventTap`·IOHID 미사용. IMK 콜백만 사용 |
| 손쉬운 사용 (Accessibility) | ❌ | `AXIsProcessTrusted`·AX API 미사용 |
| 네트워크 | ❌ | 런타임 통신 없음. 사전은 빌드 타임에만 생성 (§8.3) |
| 파일·폴더 접근 (문서/데스크탑/다운로드) | ❌ | 설정과 학습 데이터는 앱 컨테이너(`~/Library/Containers/<Bundle ID>/`)에만 기록 |
| 화면 기록 | ❌ | 미사용 |
| 마이크 · 카메라 | ❌ | 미사용 |
| 연락처 · 캘린더 · 사진 | ❌ | 미사용 |
| 알림 | ❌ | 오류는 `os_log`로만 기록. 사용자 알림 없음 |
| 로그인 항목 / 백그라운드 실행 | ❌ | 입력기는 시스템이 필요할 때 실행한다. `SMAppService` 미사용 |
| 자동 업데이트 | ❌ | Sparkle 등 미도입. 업데이트는 사용자가 릴리스 페이지에서 직접 |

### 5.3 이 원칙이 배제하는 기능

무권한 원칙을 지키기 위해 다음 기능은 **영구적으로 비목표**다. 요청이 들어와도 거절하고, 그 근거로 이 절을 링크한다.

- 전역 단축키 / 앱 무관 핫키 (→ 이벤트 탭 필요)
- 키 리매핑, 조합 키 커스터마이징 (→ 이벤트 탭 필요)
- 텍스트 확장·스니펫, 클립보드 히스토리 (→ 접근성 또는 파일 권한 필요)
- 사용 통계 수집, 원격 사전 갱신 (→ 네트워크 필요)
- 입력 내용의 앱 밖 저장 (→ 신뢰 훼손)

### 5.4 코드·빌드 차원의 강제

원칙은 문서로만 두면 언젠가 깨진다. 다음을 CI 검사로 자동화한다.

1. **금지 심볼 검사** — 소스 전체에서 아래 심볼이 등장하면 빌드 실패
   `CGEvent`, `CGEventTap`, `AXIsProcessTrusted`, `AXUIElement`, `IOHIDRequestAccess`, `URLSession`, `NSURLConnection`, `SMAppService`, `UNUserNotificationCenter`
2. **Info.plist 검사** — `NS...UsageDescription`으로 끝나는 키가 **하나도 없어야** 통과. 권한 요청 문구가 없다는 것은 권한을 요청할 수 없다는 뜻이다.
3. **Entitlements 검사** — Hardened Runtime과 **App Sandbox를 켜되**, 추가 entitlement는 입력기 연결 이름을 등록하는 `mach-register` 예외 하나만 허용한다 (§7.2). `com.apple.security.network.client`를 포함해 그 밖의 항목이 있으면 실패.
   > **App Sandbox는 무권한 원칙의 증명이다.** 샌드박스가 켜진 입력기는 시스템 전역 키보드 접근이 OS 차원에서 봉쇄된다. "키로거가 아니다"를 코드 리뷰가 아니라 운영체제가 보증하게 만드는 장치이므로, 켤 수 있다면 반드시 켠다 (§7.2).
4. **제품 경계 검사** — 기본 앱의 바이너리에 글로벌 전용 코드(`LayoutCatalog`)가 없어야 통과. 1~3번 검사는 두 앱에 모두 실행한다.
5. **설치 후 검증** — 릴리스 체크리스트에 "새 사용자 계정에서 설치 → 한글·영문·한자 입력 → 권한 대화상자 0회"를 포함한다.

### 5.5 보안 입력 필드 처리

`IsSecureEventInputEnabled()`가 참이면(비밀번호 필드 등) 조합을 시도하지 않고 즉시 패스스루한다. 이 API는 권한이 필요 없다. 무권한 원칙과 별개로, **비밀번호 입력 중에는 입력기가 아무것도 하지 않는다**는 점을 README에 명시한다.

### 5.6 README에 넣을 문구 (초안)

> HanTa는 시스템 권한을 요구하지 않습니다. 입력 모니터링·손쉬운 사용 권한을 켤 필요가 없고, 네트워크에 접속하지 않으며, 입력한 내용은 어떤 형태로도 기기 밖으로 나가지 않습니다. 설정과 한자 변환 기록(사용 빈도, 이어서 변환한 단어)만 사용자 폴더에 저장됩니다.

---

## 6. 개발 환경 — Xcode / Swift

### 6.1 언어 및 도구 결정

| 항목 | 결정 | 사유 |
|---|---|---|
| 언어 | **Swift 5.9+ (단일 언어)** | IMK는 Objective-C 프레임워크지만 Swift에서 완전히 사용 가능. C/C++/Rust 혼합은 빌드 복잡도와 브릿지 비용만 늘리고, 한글 오토마타는 성능 병목이 아님 |
| IDE / 빌드 | **Xcode 16+** | IMK 앱 번들 구성, 코드 서명, 공증, Instruments 프로파일링이 모두 통합됨 |
| UI 프레임워크 | **AppKit (Storyboard 최소 사용)** | 입력기는 `LSUIElement` 백그라운드 데몬. SwiftUI는 Preferences 창에만 선택적으로 사용 |
| 동시성 | 메인 스레드 단일 스레드 모델 | IMK 콜백은 메인 스레드에서 온다. 사전 조회만 필요 시 백그라운드 + `@MainActor` 복귀 |
| 의존성 | **외부 의존성 0** | 시스템 프레임워크(InputMethodKit, AppKit, SQLite3)만 사용. 서명·공증·감사 부담 최소화이자 §5 검증 가능성의 전제 |
| 최소 지원 | macOS 13 (Ventura)+ | 시스템 설정 UI가 바뀐 이후 버전으로 통일해 설치 안내를 단순화 |

> **Objective-C가 필요한 지점**: IMK는 컨트롤러 클래스를 문자열로 찾아 런타임에 인스턴스화한다. 따라서 `HanTaInputController`에는 `@objc(HanTaInputController)`를 붙이고, IMK가 호출하는 메서드는 `override`로 정확히 시그니처를 맞춰야 한다. 그 외에는 Objective-C 코드를 작성하지 않는다.

### 6.2 Xcode 프로젝트/타깃 구성

```
HanTa.xcodeproj
├── Target: HanTa                 (macOS App, .app 번들 → 입력기 본체)
│   └── depends on → HanTaEngine
├── Target: HanTaGlobal           (macOS App, .app 번들 → 글로벌 버전, §2.1)
│   └── depends on → HanTaEngine
├── Package: HanTaEngine          (로컬 Swift Package, 순수 로직)
│   ├── Sources/HanTaEngine/
│   └── Tests/HanTaEngineTests/
├── Target: HanTaTests            (가짜 앱에 입력해 조합 유실·중복 검증, CI에서 실행)
└── Target: HanTaUITests          (XCUITest — 실제 앱에 입력해 결과 검증, 미구현)
```

```
HanTa-IME-macOS/
├── HanTa/                        # 두 앱 타깃이 함께 쓰는 IMK 브릿지, AppKit
│   ├── AppDelegate.swift            # IMKServer 기동
│   ├── HanTaInputController.swift   # 키 이벤트 훅 · marked text · commit
│   ├── ModeController.swift         # 언어 모드 상태 · 전환 키 판정 (§4.4, §4.8)
│   ├── Edition.swift                # 제품이 제공하는 언어 모드 목록 (§2.1)
│   ├── CandidateWindow.swift        # 목록형 후보 창 (직접 그린 패널)
│   ├── HanjaStore.swift             # 사전 조회와 사용 빈도 저장
│   ├── SettingsWindow.swift         # 설정 창 (§4.6)
│   ├── SettingsPanes.swift          # 일반·한자·앱별 모드·정보 화면
│   ├── Preferences.swift            # 설정 키와 앱 언어 선택
│   ├── ClientProfile.swift          # 앱별 호환 프로파일 (§8.1)
│   ├── SafetyValve.swift            # 비상 패스스루 스위치 (§8.4)
│   ├── DeadKeys.swift               # 영문 모드의 악센트 조합 (§6.3-3)
│   ├── SafeModeNotice.swift         # 안전 모드가 자동으로 켜졌을 때의 안내 (§8.4)
│   └── Info.plist
├── HanTaGlobal/                  # HanTaGlobal 타깃에만 들어가는 파일
│   ├── LayoutCatalog.swift          # 시스템 키보드 레이아웃 목록 (§4.8)
│   ├── LanguageSettings.swift       # 입력 언어 설정 화면 (§4.8)
│   └── GlobalEdition.swift          # 추가한 언어를 포함한 모드 목록
├── Config/                       # 타깃별 이름·Bundle ID·버전 (.xcconfig)
│   ├── HanTa.xcconfig
│   ├── HanTa-Info.plist
│   ├── HanTa.entitlements
│   └── HanTaGlobal.xcconfig
├── HanTaEngine/                  # 로컬 SPM 패키지 — AppKit/IMK import 금지
│   ├── Sources/HanTaEngine/
│   │   ├── HangulAutomaton.swift    # 두벌식 조합 오토마타 (순수 함수)
│   │   ├── InputRouter.swift        # 키마다 소비·확정·전환을 정하는 규칙표 (§6.3-3)
│   │   ├── CrashLoopDetector.swift  # 연속 비정상 종료 판정 (§8.4)
│   │   ├── Composer.swift           # 조합형 언어의 공통 프로토콜 (M6, §4.8)
│   │   ├── KeyLayout.swift          # keyCode → 자소 매핑 테이블
│   │   ├── HanjaDictionary.swift    # 음-한자 조회
│   │   ├── AppModes.swift           # 앱별 마지막 모드 (§4.4)
│   │   └── FrequencyStore.swift     # 사용 빈도·단어 학습
│   └── Tests/HanTaEngineTests/
├── Resources/
│   ├── Localizable.xcstrings        # 화면 문구 번역 (§4.9)
│   ├── InfoPlist.xcstrings          # 입력 소스 이름 번역 (§4.9)
│   ├── hanta_icon.png
│   ├── hanja_hun.tsv                # 직접 작성한 훈 데이터 (§8.3)
│   └── hanja_dict.db                # 빌드 시 앱 번들 안에만 생성 (§8.3)
├── Tools/
│   ├── build-hanja-db.swift         # Unihan 음 + hanja_hun.tsv → SQLite 변환 스크립트
│   ├── check-strings.py             # 번역 누락·쓰지 않는 문구 검사 (§4.9)
│   ├── build-pkg.sh                 # 설치 pkg 빌드 · 서명 · 공증 (RELEASE.md 3절)
│   └── check-permissions.sh         # 금지 심볼·plist·entitlement 검사 (§5.4)
├── Packaging/                    # 설치 pkg의 구성, 설치 화면 문구, 설치 뒤 스크립트
├── docs/
│   ├── PLAN.md                      # 본 문서
│   ├── SETUP.md                     # 개발 환경 셋업 가이드
│   └── COMPATIBILITY.md             # 앱별 호환성 매트릭스
└── .github/workflows/ci.yml
```

### 6.3 설계 원칙
1. **엔진과 브릿지 분리** — `HanTaEngine`은 `import AppKit` / `import InputMethodKit`을 하지 않는다. `(현재상태, 키입력) → (새 상태, 커밋할 문자열)` 형태의 순수 함수로 유지해 XCTest로 전수 검증한다. Xcode에서 이 규칙은 SPM 패키지 분리 자체로 강제된다.
2. **상태는 컨트롤러가 소유** — 조합 버퍼와 언어 모드는 앱 타깃이 보유하고, 엔진은 상태 전이만 계산한다.
3. **이벤트 소비 규칙 명시** — `handle(_:client:)`의 반환값(`true`=소비, `false`=클라이언트로 통과) 조건을 표로 문서화한다. IME 버그의 대부분이 여기서 발생한다. 영문을 포함한 배열형 언어는 이 표에서 "`false`" 한 줄로 끝난다. 전환 키와 데드 키만 예외로 소비한다 — macOS는 입력기가 통과시킨 데드 키를 조합하지 않아 `⌥N` `N`이 `n`이 된다(macOS 27.2에서 확인). `DeadKeys.swift`가 `UCKeyTranslate`로 현재 배열에 맞게 조합하며 권한은 필요 없다.
4. **IMK 호출은 어댑터를 통해** — `IMKTextInput` 직접 호출 대신 `TextClient` 프로토콜로 한 겹 감싼다. OS 업데이트로 동작이 바뀌어도 수정 지점이 한 파일로 국소화되고, 테스트에서 목(mock) 주입이 가능하다.
5. **권한을 요구하는 API는 존재 자체를 금지** — §5.4의 CI 검사로 강제.

### 6.4 Info.plist 필수 키

| 키 | 값 | 역할 |
|---|---|---|
| `LSUIElement` | `true` | Dock 아이콘 숨김 (백그라운드 에이전트) |
| `InputMethodConnectionName` | `$(PRODUCT_BUNDLE_IDENTIFIER)_Connection` | macOS 27.2는 다른 이름을 넣어도 이 형식으로 등록한다. entitlement의 이름과 **정확히 일치**해야 함 |
| `InputMethodServerControllerClass` | `HanTaInputController` (`@objc` 이름. 모듈 이름을 붙이지 않는다) | 컨트롤러 클래스 지정 |
| `ComponentInputModeDict` | (dict) | 입력 소스 정의 — `tsInputModeScriptKey: smKorean`, repertoire `Hang`/`Hani`/`Latn` |
| `TISIntendedLanguage` | `ko` | TIS 등록 언어 |
| `NS…UsageDescription` | **없음** | 권한 요청 문구가 하나도 없어야 한다 (§5.4) |

> ⚠️ `InputMethodConnectionName` 불일치는 "입력 소스 목록에 안 뜸 / 키가 안 먹힘"의 1순위 원인이다. Swift 코드와 plist 양쪽에 문자열을 중복 작성하지 말고 plist에서 읽어 쓴다.
>
> ⚠️ repertoire에 `Latn`을 포함해야 시스템이 이 입력 소스를 "영문도 입력 가능"으로 인식한다 (§4.3).

### 6.5 빌드 설정 및 배포

- **Build Settings**: `Wrapper Extension = app`, `Deployment Target = macOS 13.0`, `Swift Language Version = 5`
- **Build Phase → Run Script**: 빌드할 때마다 `~/Library/Input Methods/`로 자동 배포하고 기존 프로세스를 종료한다. 관리자 권한이 필요 없는 사용자 경로를 쓴다.
- **디버깅**: 입력기는 시스템이 실행하므로 Xcode Run 버튼으로는 디버깅되지 않는다. `Debug → Attach to Process → HanTa`로 붙거나 `os_log`(subsystem `io.github.emotionq.HanTa`) + Console.app을 쓴다.

---

## 7. 개발 로드맵

| 단계 | 산출물 | 완료 기준 (DoD) |
|---|---|---|
| **M0. 부트스트랩** | Xcode 프로젝트, HanTaEngine 패키지 분리, Info.plist, IMKServer 기동, 자동 배포 스크립트, `SafetyValve` 골격, `check-permissions.sh` | 입력 소스 목록에 HanTa가 뜨고, CI 권한 검사가 통과 |
| **M1. 영문 입력 + 모드 전환** | 패스스루 영문 입력, `ModeController`, `Shift+Space` 전환, `TextClient` 어댑터 | HanTa만 선택한 상태로 영문 문서를 끝까지 작성 가능. 한/영 키 keyCode 확정 |
| **M2. 한글 오토마타** | `HangulAutomaton` + XCTest 스위트 | 두벌식 전 조합·겹받침·역조합 테스트 100% 통과 |
| **M3. 한자 변환** | SQLite 사전 빌드 파이프라인 + 목록형 후보 창 | 글자 단위 변환이 Safari·Xcode·Pages에서 동작 |
| **M4. 안정화** | 호환성 매트릭스, 앱별 모드 기억, 다국어 UI(§4.9), 크래시 로깅, XCUITest 회귀 스위트 | 주요 앱 10종에서 조합 유실·중복 입력 0건. 한국어·영어·중국어(간체·번체)·일본어 문구 누락 0건 |
| **M5. HanTa v1.0 릴리스** | 코드 서명·공증, README, 설치 가이드 | Gatekeeper 경고 없이 설치되고, **권한 대화상자 0회** |
| **M6. HanTa Global v1.0** | `HanTaGlobal` 타깃, 입력 언어 추가(§4.8 배열형), 글로벌 아이콘, 별도 pkg | §4.8 검증 항목 통과. 프랑스어·러시아어 배열로 입력 가능. 기본 앱과 함께 설치해도 서로 간섭하지 않음. M5의 완료 기준도 모두 충족 |

> M1을 한글보다 먼저 두는 이유: 영문 패스스루가 되면 그때부터 **HanTa 하나만 켜 둔 채로 개발할 수 있다.** 자기 자신을 실사용하며 만드는 상태(dogfooding)에 가장 빨리 도달하는 순서다.

### 7.1 배포 채널 — Mac App Store는 불가능

**macOS 입력기는 Mac App Store로 배포할 수 없다.** Apple Developer Relations의 공식 답변이며, 원인은 설치 위치다. 입력기는 `Library/Input Methods/`에 있어야 시스템이 입력 소스로 인식하는데 App Store 앱은 `/Applications` 밖에 파일을 놓을 수 없다. 입력기를 헬퍼로 끼워 넣어 첫 실행 때 설치하는 우회도 허용되지 않는다.

| 채널 | 형식 | 상태 |
|---|---|---|
| **GitHub Releases** | `.pkg` (Developer ID Installer 서명 + 공증) | ✅ 1차 채널 |
| **Homebrew Cask** | `.pkg` 참조 | ✅ 2차 채널 (v1.0 이후) |
| Mac App Store | — | ❌ 정책상 불가 |

`.pkg`는 **사용자 홈 도메인**(`enable_currentUserHome`)으로 만들어 `~/Library/Input Methods/`에 설치한다. **관리자 암호를 요구하지 않는다** — 설치 단계에서부터 권한을 요구하지 않는다는 점에서 §5와 같은 방향이다.

상세 절차는 [`docs/RELEASE.md`](RELEASE.md).

**두 제품은 따로 릴리스한다.** 태그와 릴리스 브랜치의 접두사로 구분하고, 버전 번호는 서로 맞추지 않는다. 기본 릴리스 정책은 저장소 하나에 `vX.Y.Z` 태그 하나지만, 한글 입력기의 안정성과 언어 추가 기능의 주기를 분리하려고 예외를 둔다. 공용 코드의 보안 수정은 **두 제품을 모두** 릴리스한다.

### 7.2 App Sandbox — 켠다 (v0.3에서 정정)

이전 개정에서 "샌드박스를 끈다"고 적었으나 이는 사실과 다르다. `~/Library/Input Methods/`에 설치되는 입력기가 **샌드박스 상태로 출시된 선례가 있다**(vChewing 2.3.0+).

샌드박스는 제약이 아니라 §5 무권한 원칙의 **증명 수단**이다. 샌드박스가 켜지는 순간 입력기는 시스템 전역 키보드 접근이 원천적으로 불가능해지므로, 사용자는 코드를 읽지 않고도 한타가 키로거가 아님을 확인할 수 있다. README의 핵심 셀링포인트가 여기서 나온다.

**검증 결과 (2027-01-01, macOS 27.2)** — 샌드박스만 켜면 `IMKServer`가 연결을 등록하지 못해 키가 오지 않는다(`deny mach-register`). `com.apple.security.temporary-exception.mach-register.global-name`에 `<Bundle ID>_Connection` **하나만** 허용하면 등록된다. 이 예외는 자기 연결 이름을 등록하게 할 뿐, 네트워크·파일·다른 앱에 접근하게 하지 않으며 권한 대화상자와도 관계없다. `Tools/check-permissions.sh`는 이 이름 하나만 허용하고 나머지는 모두 실패로 처리한다.

남은 검증 항목은 입력 소스로 설치한 상태에서의 후보 창과 `SecureEventInput` 동작이다(FB13392636). 문제가 생기면 **샌드박스만 끄고 Hardened Runtime은 유지하는 폴백**을 택하며, 이 경우 README 문구도 함께 수정한다.

### 7.3 오픈소스 운영

**라이선스: MIT OR Apache-2.0** (전체 저장소, 엔진 포함)

MasterQ·LyricQ와 같은 이중 라이선스다. 처음에는 GPLv3로 정했으나 2027-01-01에 바꿨다.

- **감수하는 비용** — 한타를 포크해 소스를 공개하지 않고 배포하는 것을 라이선스로 막을 수 없다. 사용자의 신뢰는 공식 배포본의 검증 가능성(권한 0개, 샌드박스, 외부 의존성 0, 공개 소스)과 공식 배포 채널 안내로 지킨다.
- **얻는 것** — `HanTaEngine`의 두벌식 오토마타를 다른 프로젝트가 자유롭게 재사용할 수 있다.
- **기여자 정책: DCO** — CLA를 요구하지 않는다. 모든 커밋에 `Signed-off-by`(`git commit -s`)를 요구하고 CI가 검사한다. 기여 마찰을 최소화하기 위해서다.
- 필수 문서: `README.md`(설치·권한 정책), `LICENSE-MIT`·`LICENSE-APACHE`, `NOTICE`(Unihan·훈 데이터 출처), `CONTRIBUTING.md`(DCO·원칙), `CODE_OF_CONDUCT.md`, **`SECURITY.md`**, 이슈/PR 템플릿.
- **`SECURITY.md`를 특히 중요하게 다룬다.** 입력기는 모든 키 입력을 보는 위치에 있으므로 사용자가 가장 먼저 확인하는 문서다. 무권한·샌드박스 정책과 취약점 제보 경로를 함께 적는다.
- 재현 가능한 빌드 지향 — 외부 의존성 0(§6.1)이므로 누구나 소스에서 빌드해 배포본과 대조할 수 있다. 이것이 입력기 프로젝트의 신뢰 기반이다.

### 배포 준비 체크리스트
- [ ] Developer ID Application 인증서로 코드 서명 (Hardened Runtime 켬, 추가 entitlement는 §7.2의 연결 이름 예외뿐)
- [ ] `notarytool submit --wait` 공증 및 `stapler staple`
- [ ] 사용자 설치 경로 `~/Library/Input Methods/` 기준 배포 (관리자 권한 불필요)
- [ ] 새 사용자 계정에서 설치 → 한글·영문·한자 입력 → **권한 대화상자 0회 확인**
- [ ] 캐시 이슈 대응 안내 (`killall -9 cfprefsd`, 로그아웃/로그인)
- [ ] **App Sandbox 켬** — 무권한 원칙의 증명 (§7.2). 실기 검증 실패 시에만 폴백으로 끈다

---

## 8. 리스크와 해결 방안

각 리스크는 **징후 → 원인 → 해결책 → 검증 방법** 순으로 정리한다.

### 8.1 특정 앱에서 marked text가 깨진다 (최우선 리스크)

**징후** — Electron 앱(VS Code, Slack, Discord), 터미널(Terminal, iTerm2), 일부 Java/게임 앱에서 조합 중인 글자가 사라지거나, 중복 입력되거나, 커서가 튄다.

**원인** — `IMKTextInput` 구현 수준이 앱마다 다르다. `setMarkedText`의 `replacementRange`를 무시하거나, `selectedRange()`가 엉뚱한 값을 돌려주거나, 포커스 전환 시 `deactivateServer`가 호출되기 전에 조합이 유실된다.

**해결책**
1. **앱별 호환 프로파일** — `ClientProfile.swift`에 클라이언트 `bundleIdentifier`별 정책 테이블을 둔다. 번들 내 JSON으로 두어 사용자가 문제 앱을 직접 추가할 수 있게 한다.
   ```swift
   struct ClientProfile {
       var useDirectCommit: Bool      // marked text 없이 즉시 확정
       var forceNotFoundRange: Bool   // replacementRange를 항상 NSNotFound로
       var commitOnFocusLoss: Bool
       var useExplicitLatin: Bool     // 영문 패스스루 대신 명시 변환 (§4.3)
   }
   ```
2. **direct commit 폴백** — 조합 중에도 `insertText`로 즉시 확정하고, 다음 자소가 오면 이전 글자를 대체한다. 조합 미리보기는 포기하지만 글자 유실은 없다.
3. **안전한 기본값** — `replacementRange`는 항상 `NSRange(location: NSNotFound, length: 0)`을 사용한다.
4. **포커스 전환 시 강제 확정** — `deactivateServer(_:)`와 `commitComposition(_:)`에서 반드시 버퍼를 비우고 커밋한다. 이 두 콜백 미구현이 조합 유실의 단일 최대 원인이다.
5. **영문 모드는 무조건 안전** — 조합 상태가 없으므로 이 문제 자체가 발생하지 않는다. 특정 앱이 끝내 호환되지 않으면 그 앱은 영문 전용 프로파일로 두는 최후의 수단이 있다.

**검증** — `docs/COMPATIBILITY.md`에 앱 10종 × 시나리오 9종 매트릭스를 두고, 릴리스마다 수동 체크 + XCUITest 자동 검증(TextEdit·Safari)을 돌린다.

---

### 8.2 무권한 원칙 때문에 한·영 전환 키가 제한된다

**징후** — Caps Lock으로 한·영을 바꾸던 사용자가 "그 기능이 없다"며 이탈한다. 또는 편의를 위해 이벤트 탭을 도입했다가 §5의 약속이 깨진다.

**원인** — 사용자가 가장 익숙한 전환 키(Caps Lock, 전역 핫키)일수록 IMK 바깥에서 가로채야 하는 경우가 많다.

**해결책**
1. **먼저 IMK 안에서 최대한 확보한다** — `recognizedEvents`에 `flagsChanged`를 추가하면 우측 Command, 우측 Option 같은 수식키를 **권한 없이** 감지할 수 있다. 대부분의 사용자는 여기서 만족한다 (§4.4).
2. **Caps Lock은 시스템 기능으로 안내** — macOS 자체가 Caps Lock을 입력 소스 전환에 쓰는 설정을 제공한다. HanTa가 직접 가로채는 대신 시스템 설정 방법을 README에 안내한다. 권한 없이 사용자의 목적을 달성시키는 경로다.
3. **거절의 근거를 문서화** — 전역 핫키 요청 이슈에는 §5.3을 링크해 정중히 닫는다. 근거가 문서에 미리 있으면 매번 논쟁하지 않아도 된다.
4. **약속을 마케팅 자산으로** — "권한 0개"는 제약이 아니라 차별점이다. README 최상단과 릴리스 노트에 배지로 노출한다.

**검증** — 각 전환 키 후보를 실기에서 확인해 §4.4 표의 "지원" 열을 M1에서 확정한다.

---

### 8.3 한자 사전 라이선스 문제

**징후** — 출처가 불명확한 사전 데이터를 커밋했다가, 배포 단계에서 재배포 권한이 없음을 발견한다.

**원인** — 국내에서 유통되는 한자 사전 데이터 상당수가 출처·라이선스가 불명확하다. 파일에 오픈소스 라이선스가 붙어 있어도 원본 데이터의 권리까지 확인된 것은 아니다. 짧은 훈음 하나하나는 저작권 보호를 받기 어렵더라도, 목록을 통째로 옮기면 데이터베이스제작자의 권리가 문제 될 수 있다.

**데이터별 결정 (2027-01-01)**

| 데이터 | 결정 | 근거 |
|---|---|---|
| 한글 음 | Unihan `kHangul` | Unicode License V3. 고지문을 함께 배포하면 재배포 가능 |
| 훈 | **직접 작성** (`Resources/hanja_hun.tsv`) | Unihan의 뜻풀이(`kDefinition`)는 영어이고, 한국어 훈 필드는 확인되지 않았다 |
| 단어 | **v1.0에 넣지 않음** | 재배포 조건이 확인된 데이터를 찾지 못했다 |
| libhangul `hanja.txt` | **쓰지 않음** | 머리말은 BSD-3-Clause지만, 커밋 이력에 국어사전 표제어 목록과 `hanja.pe.kr`에서 추출했다는 기록이 있고 재배포 허락 기록은 찾지 못했다. 일부 훈음(`hanjanatjja.txt`)은 출처가 적혀 있지 않다 |

**해결책**
1. **라이선스가 명확한 원본만 사용** — Unicode Consortium의 **Unihan Database**(한국 한자음 필드 포함, Unicode 라이선스로 재배포 가능)를 음의 소스로 삼는다. 필요 시 KS X 1001 한자 목록으로 범위를 제한한다.
2. **원본을 저장소에 넣지 않는다** — `Tools/build-hanja-db.swift`가 빌드 타임에(Xcode의 Run Script 단계) 원본을 내려받아 SHA-256 체크섬을 검증하고 `hanja_dict.db`를 생성한다. 저장소에는 스크립트와 체크섬만 커밋한다. **네트워크 접근이 빌드 타임에만 존재하고 런타임 앱에는 없다는 점이 §5의 네트워크 무권한과 양립하는 핵심이다.**
3. **출처 문서화** — `NOTICE` 파일에 데이터 출처·라이선스 전문·변환 방식을 기록하고 앱 About에서 링크한다.
4. **훈은 직접 작성한다** — 교육용 기초 한자 1,800자부터 시작하고, 훈이 없는 글자는 음만 표시한다. 작성 규칙은 다음과 같다.
   - 다른 사전이나 데이터 파일을 통째로 또는 기계적으로 옮기지 않는다. `hanja.txt`도 마찬가지다.
   - 널리 통용되는 대표 훈을 한 글자에 하나씩, 짧게 적는다 (예: 漢 → `한수`).
   - 1,800자 목록은 Unihan의 `kKoreanEducationHanja`를 따른다. 훈이 빠진 글자나 Unihan에 없는 음이 있으면 빌드가 실패한다.
   - 참고한 자료를 PR 설명에 적는다. 기여한 훈 데이터도 저장소와 같은 `MIT OR Apache-2.0`이다.
5. **단어 사전은 별도 취급** — v1.0에서는 사용자 학습 데이터만으로 시작하고(§4.5), 외부 단어 사전 번들은 라이선스 확보 후 별도 릴리스로 분리한다.

**검증** — CI에서 `hanja_dict.db`가 저장소에 커밋되지 않았는지 검사하고, `NOTICE` 존재를 릴리스 게이트로 건다. `hanja_hun.tsv`를 바꾸는 PR은 참고 자료가 적혀 있는지 리뷰에서 확인한다.

---

### 8.4 개발 중 크래시로 타이핑 자체가 불가능해진다

**징후** — 입력기에 버그를 넣고 빌드했더니 모든 앱에서 키 입력이 먹지 않는다. 고치려고 Xcode를 열었는데 코드를 칠 수 없다.

**원인** — 입력기는 시스템 전역 컴포넌트다. `handle(_:client:)`에서 크래시하거나 무한 루프에 빠지면 그 세션 전체의 타이핑이 마비된다.

**해결책**
1. **비상 패스스루 스위치 (`SafetyValve.swift`)** — `UserDefaults`의 `HanTaSafeMode`가 참이면 모든 키를 처리 없이 통과시킨다. 타이핑이 안 되는 상태에서도 명령 한 줄로 복구된다:
   ```
   defaults write io.github.emotionq.inputmethod.HanTa HanTaSafeMode -bool YES && killall HanTa
   ```
   **세이프 모드의 동작이 곧 영문 패스스루(§4.3)와 같은 코드 경로**이므로, 이 스위치는 별도 기능이 아니라 이미 검증된 경로를 재사용하는 것이다.
2. **크래시 루프 차단** — 60초 내 3회 이상 비정상 종료가 감지되면 자동으로 세이프 모드에 진입하고, 화면 오른쪽 위에 이유와 되돌리는 버튼을 표시한다. 이 안내는 입력 중인 앱의 키 입력을 가져가지 않는다.
3. **`handle`에 방어선** — 엔진 호출을 감싸 비정상 상태에서는 버퍼를 리셋하고 `false`를 반환한다. "글자 하나가 깨지는 것"이 "타이핑이 전혀 안 되는 것"보다 낫다.
4. **복구 경로 상시 확보** — 시스템 설정에 기본 2벌식 입력기를 항상 함께 등록해 두고 `Ctrl + Space`로 즉시 전환할 수 있게 한다. **개발 시작 전 반드시 설정한다.**
5. **타임아웃 감시** — `handle` 처리가 16ms를 넘으면 `os_signpost`로 기록한다.

**검증** — M4에서 "세이프 모드 진입 → 복구" 시나리오를 릴리스 체크리스트에 포함한다.

---

### 8.5 macOS 메이저 업데이트로 IMK 동작이 바뀐다

**징후** — 새 macOS에서 입력기가 목록에 안 뜨거나, 키가 먹지 않거나, 후보 창이 화면 밖에 그려진다.

**원인** — IMK는 Apple이 거의 문서화하지 않는 오래된 프레임워크다. 시스템 설정 UI 재편, TIS 캐시 방식 변경 전례가 있다.

**해결책**
1. **어댑터로 국소화** — `TextClient` 프로토콜(§6.3-4) 덕분에 IMK 직접 호출이 한 파일에 모인다.
2. **자동 회귀 스위트** — XCUITest로 "TextEdit을 열고 `dkssud`를 입력하면 `안녕`이 있어야 한다" 수준의 E2E를 만든다. 새 베타에서 5분 안에 회귀를 잡는다.
3. **베타 시즌 루틴** — 매년 WWDC 직후 개발자 베타에서 회귀 스위트를 돌리고, 정식 출시 전 대응 릴리스를 준비한다.
4. **버전 게이트** — 미검증 OS에서는 첫 실행 시 1회 경고. 지원 범위는 macOS N-2까지로 고정해 분기 코드 누적을 막는다.

**검증** — GitHub Actions에서 엔진 단위 테스트를 매 PR마다, UI 회귀 스위트를 릴리스 전 실행한다.

---

### 8.6 1인 유지보수의 지속성

**징후** — 초기 개발 후 이슈가 쌓이는데 대응할 시간이 없고, 기여자가 붙지 않아 정체된다.

**원인** — IME는 빌드·설치·시스템 등록 전까지 아무것도 확인할 수 없어 지나가는 기여자가 손대기 어렵다.

**해결책**
1. **엔진만으로 기여 가능한 구조** — `HanTaEngine`은 IMK 없이 `swift test` 한 줄로 돌아간다. 조합 규칙 버그는 입력기를 설치하지 않고도 테스트를 추가해 고칠 수 있다. **§6.3-1 분리 원칙의 실질적 이유다.**
2. **CI 자동화** — PR마다 빌드 + 엔진 테스트 + 권한 검사(§5.4).
3. **이슈 템플릿 표준화** — macOS 버전 / 대상 앱 번들 ID / 입력한 키 시퀀스 / 기대값·실제값을 필수 항목으로.
4. **범위를 지킨다** — §1.4와 §5.3을 README 상단에 명시한다. 거절할 근거를 미리 문서화해 두는 것이 1인 프로젝트의 수명을 늘린다.
5. **릴리스 주기 고정** — 분기 1회 정기 릴리스 + 회귀 시 핫픽스.

**검증** — 신규 기여자가 클론 후 `swift test`까지 5분 내 도달하는지 `CONTRIBUTING.md` 기준으로 확인한다.

---

### 8.7 요약

| 리스크 | 핵심 해결책 | 대응 단계 |
|---|---|---|
| 앱별 marked text 미지원 | 앱별 프로파일 + direct commit 폴백 + 영문 모드는 구조상 안전 | M1 / M4 |
| 무권한 원칙 vs 전환 키 편의 | `flagsChanged`로 IMK 내부 최대 확보 + Caps Lock은 시스템 설정 안내 | M1 |
| 한자 사전 라이선스 | 음은 Unihan(빌드타임 생성, 미커밋), 훈은 직접 작성, 단어 사전 제외 + NOTICE | M3 |
| 개발 중 타이핑 마비 | 세이프 모드(= 영문 패스스루 경로 재사용) + 크래시 루프 차단 | M0 |
| OS 업데이트 시 IMK 변경 | TextClient 어댑터 + XCUITest 회귀 스위트 + N-2 정책 | M1 / M4 |
| 1인 유지보수 지속성 | 엔진 단독 테스트 구조 + CI + 범위 방어 | 전 단계 |

---

## 9. 성공 지표

**v1.0 출시 시점**
- **설치부터 사용까지 시스템 권한 대화상자 0회**
- 주요 앱 10종 호환성 매트릭스 전 항목 통과 (한글·영문·한자 각각)
- HanTa 단독 입력 소스로 하루 종일 작업 가능 (다른 입력기 전환 불필요)
- `HanTaEngine` 테스트 커버리지 80% 이상
- 키 입력 → marked text 갱신 지연 16ms 이하

**출시 후 3개월**
- GitHub Star 100+
- 이슈 첫 응답 평균 48시간 이내
- 크래시 리포트 0건 유지

---

## 10. 다음 액션

1. GitHub Organization `EmotionQ-Labs` 생성 및 `HanTa-IME-macOS` 저장소 초기화
2. **M0 착수** — Xcode 프로젝트 생성, `HanTaEngine` 로컬 SPM 패키지 분리, Info.plist 구성(`Latn` repertoire 포함), 배포 Run Script
3. **개발 시작 전 안전장치 먼저** — 기본 입력기 병행 등록 + `Ctrl+Space` 확인, `SafetyValve` 골격 (§8.4)
4. `Tools/check-permissions.sh` 작성 및 CI 연결 — 원칙이 코드보다 먼저 자리 잡게 한다 (§5.4)
5. 프로젝트를 만들 때 `Config/*.xcconfig`로 이름·Bundle ID·버전을 분리한다. `HanTaGlobal` 타깃 자체는 M6에서 추가한다 (§2.1)
6. **M1** — 영문 패스스루 + `Shift+Space` 전환 구현 후 즉시 dogfooding 시작. 한/영 키 keyCode 실기 확정
7. `Tools/build-hanja-db.swift` 프로토타입과 교육용 기초 한자 1,800자의 훈 작성 시작 (§8.3)
8. ~~`docs/SETUP.md` 작성~~ — 완료. `docs/COMPATIBILITY.md`도 개발판으로 앱 10종을 모두 채웠다. 릴리스 전에 다시 확인한다
9. ~~오픈소스 준비물~~ — `LICENSE-MIT`·`LICENSE-APACHE`, `NOTICE`, `SECURITY.md`, `CONTRIBUTING.md`, 이슈/PR 템플릿, DCO 워크플로 `CODE_OF_CONDUCT.md`(신고는 GitHub 이슈로 받음) **작성 완료**
10. 저작권 표기 확정 — `Copyright (C) 2026 EmotionQ Labs`를 NOTICE·About 화면에 일관되게 적용

---

## 참고

- 원본 논의: Google Docs "맥용 한글/한자 입력기 이름 추천"
- Apple InputMethodKit Framework Reference
- Unicode Unihan Database (한자음 데이터)
- 기존 오픈소스 입력기: Gureum, Baram, vChewing (아키텍처·샌드박스 선례)
- Apple Developer Forums #134115 — 입력기는 Mac App Store 배포 불가 (Apple DTS 공식 답변)
- 배포 상세 절차: [`docs/RELEASE.md`](RELEASE.md)
