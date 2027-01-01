# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

HanTa (한타) is a Korean/Hanja input method for macOS 13+, written in Swift on InputMethodKit (IMK). One input source
handles Hangul, Latin and Hanja conversion.

## Status: design only, no code yet

The repository holds documents and GitHub workflows. `HanTaEngine/`, `HanTa.xcodeproj`, `Tools/`, `docs/SETUP.md`,
`docs/COMPATIBILITY.md` and `CODE_OF_CONDUCT.md` are referenced by the docs but do not exist. README describes the
intended product, not the current state. Update this section as milestones land.

- `docs/PLAN.md`: the design. Read the relevant section before implementing; §6.2 is the target layout, §7 the milestones
  (M0 bootstrap → M1 Latin + mode switch → M2 Hangul automaton → M3 Hanja → M4 stabilization → M5 HanTa release → M6 HanTa Global), §10 next actions.
- `docs/RELEASE.md`: signing, notarization, pkg build, and the manual checks that block a release.

## Commands

These work once the engine package and the Xcode project exist:

```bash
swift test --package-path HanTaEngine                                      # all engine tests; needs no installed IME
swift test --package-path HanTaEngine --filter <TestClass>/<testMethod>    # a single test
open HanTa.xcodeproj    # ⌘B builds; a Run Script phase is planned to deploy to ~/Library/Input Methods/
```

The system launches an input method, so Xcode's Run button cannot debug it: use Debug → Attach to Process → HanTa, or
`os_log` (subsystem `io.github.emotionq.HanTa`).

A bug in the installed IME can block typing in every app. Keep Apple's Korean input source enabled before deploying a
build. The planned recovery switch passes every key through:

```bash
defaults write io.github.emotionq.inputmethod.HanTa HanTaSafeMode -bool YES && killall HanTa
```

## Zero-permission rule (blocks releases)

HanTa must never trigger a system permission dialog. This is the product's core promise (PLAN §5), so do not work around it:

- Forbidden anywhere in the source: `CGEvent`, `CGEventTap`, `AXIsProcessTrusted`, `AXUIElement`, `IOHIDRequestAccess`,
  `URLSession`, `NSURLConnection`, `SMAppService`, `UNUserNotificationCenter`.
- No `NS…UsageDescription` key in `Info.plist`. App Sandbox and Hardened Runtime are on, with no other entitlement.
- No third-party dependencies, only Apple system frameworks.
- Global hotkeys, key remapping, text expansion, clipboard history and usage statistics are permanent non-goals (§5.3).

`Tools/check-permissions.sh` is meant to enforce this in CI but is not written yet, so nothing checks it automatically.

## Architecture

- **`HanTaEngine`** (local Swift package): Hangul composition and Hanja lookup. It never imports AppKit or
  InputMethodKit. Composition is a pure function: `(state, key) → (new state, text to commit)`.
- **`HanTa`** (app target): the IMK bridge. It owns the composition buffer and the Hangul/Latin mode; the engine only
  computes transitions.

Decisions that span several files:

- `handle(_:client:)` returns `true` when it consumes a key and `false` to pass it through. Latin mode always returns
  `false`, so the system layout produces the text (dead keys, Option characters, Dvorak). Safe mode and secure input
  (`IsSecureEventInputEnabled()`) pass keys through too.
- Map Hangul by physical `keyCode`, not by `characters`; otherwise Dvorak and Colemak users get a broken layout.
- Two products from one codebase (PLAN §2.1): `HanTa` has Hangul, Hanja and Latin only; `HanTaGlobal` adds input languages and is
  released separately (`release/global-X.Y.Z`, tag `global-vX.Y.Z`, never marked Latest). Global-only files live in
  `HanTaGlobal/` and must not join the `HanTa` target; do not hide them behind a runtime flag. There is no global branch.
- In HanTa Global, languages are modes inside one input source (PLAN §4.8). Layout languages (French, Russian) pass keys through
  after `overrideKeyboard(withKeyboardNamed:)`; restore the base layout when returning to Hangul or entering safe mode.
  Composed languages implement `Composer` in `HanTaEngine`; only Hangul exists in v1.0.
- UI text lives in String Catalogs: ko, en, zh-Hans, zh-Hant, ja (PLAN §4.9). Never hard-code it or return it from the engine.
- Detect mode-switch keys only from events IMK delivers, by adding `flagsChanged` to `recognizedEvents`. Commit any
  composition before switching modes.
- Commit and clear the buffer in both `deactivateServer(_:)` and `commitComposition(_:)`; missing either loses text.
- Call `IMKTextInput` only through the `TextClient` protocol, which isolates OS changes and allows mocks. Per-app
  workarounds go in `ClientProfile`, keyed by bundle ID. Use `NSRange(location: NSNotFound, length: 0)` as the default
  `replacementRange`.
- IMK finds the controller by name: annotate it `@objc(HanTaInputController)`. Read `InputMethodConnectionName` from
  `Info.plist` instead of repeating the string; a mismatch keeps the input source from appearing or receiving keys.
- Hanja data (PLAN §8.3): readings come from Unihan; glosses (훈) are written by hand in `Resources/hanja_hun.tsv`. Never
  import libhangul's `hanja.txt` or another dictionary, and v1.0 ships no word dictionary.
- `hanja_dict.db` is generated at build time from both (Unihan is SHA-256 verified) and never committed. Network access exists
  only in that build step.

## Workflow

- Git flow, described in `CONTRIBUTING.md`: work on `feature/*` or `bugfix/*` and open PRs into `develop`. `main` and
  `develop` reject direct pushes, and other branch prefixes fail the `branch-policy` check.
- Required checks are `test (macos-15)` and `branch-policy`. Renaming the CI job or changing its OS blocks every merge.
  The `test` job passes without running anything while `HanTaEngine/Package.swift` is missing.
- Every commit needs `Signed-off-by` (`git commit -s`); the DCO workflow checks it.
- The license is `MIT OR Apache-2.0`, the same as MasterQ and LyricQ. Source files need no license header. Third-party
  data must be recorded in `NOTICE`.
- Documentation is in Korean.
