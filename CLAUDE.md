# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

HanTa (한타) is a Korean/Hanja input method for macOS 13+, written in Swift on InputMethodKit (IMK). One input source
handles Hangul, Latin and Hanja conversion.

## Status: M4 in progress

`0.1.0-beta.1` is a source-only prerelease: there are no signing certificates yet, and an unsigned package is never published.

M0 to M3 are in the source (app shell, mode switching, Hangul automaton, Hanja conversion), and from M4 per-app modes, the input
menu, the settings window, the notice after automatic safe mode and remembering converted words. `ClientProfile` and `HanTaGlobal` are not.
App checks go in `docs/COMPATIBILITY.md`: all ten apps are done once with a development build and must be repeated for a
release. README describes the intended product. Update this section as milestones land.

- `docs/PLAN.md`: the design. Read the relevant section before implementing; §6.2 is the target layout, §7 the milestones
  (M0 bootstrap → M1 Latin + mode switch → M2 Hangul automaton → M3 Hanja → M4 stabilization → M5 HanTa release → M6 HanTa Global), §10 next actions.
- `docs/RELEASE.md`: signing, notarization, pkg build, and the manual checks that block a release.

## Commands

```bash
swift test --package-path HanTaEngine                                      # all engine tests; needs no installed IME
swift test --package-path HanTaEngine --filter <TestClass>/<testMethod>    # a single test
xcodebuild test -project HanTa.xcodeproj -scheme HanTa -derivedDataPath build HANTA_DEPLOY=NO     # the IMK bridge against a fake app
xcodebuild -project HanTa.xcodeproj -scheme HanTa -derivedDataPath build HANTA_DEPLOY=NO build    # build without installing
Tools/check-permissions.sh [path/to/HanTa.app]                             # the zero-permission rule, also run by CI
Tools/check-strings.py                                                     # missing translations and unused keys, also run by CI
Tools/build-pkg.sh                                                         # unsigned installer in build/pkg; --release signs and notarizes
```

**A Debug build installs itself** to `~/Library/Input Methods/` and restarts HanTa (`Tools/deploy.sh`, a scheme post-build action),
unless `HANTA_DEPLOY=NO` is passed. Files added under `HanTa/`, `HanTaTests/` and `Resources/` join the target without editing the project.

The system launches an input method, so Xcode's Run button cannot debug it: use Debug → Attach to Process → HanTa, or
`os_log` (subsystem `io.github.emotionq.HanTa`).

A bug in the installed IME can block typing in every app. Keep Apple's Korean input source enabled before deploying a
build. Safe mode passes every key through; it also turns on by itself after three crashes in a minute:

```bash
defaults write io.github.emotionq.inputmethod.HanTa HanTaSafeMode -bool YES && killall HanTa
```

`HanTaTests` compiles the app source into the test bundle instead of using HanTa as a host: a hosted test would start a second HanTa with the
bundle ID and settings of the installed one. Add a case there when text gets lost or doubled between HanTa and an app.

## Zero-permission rule (blocks releases)

HanTa must never trigger a system permission dialog. This is the product's core promise (PLAN §5), so do not work around it:

- Forbidden anywhere in the source: `CGEvent`, `CGEventTap`, `AXIsProcessTrusted`, `AXUIElement`, `IOHIDRequestAccess`,
  `URLSession`, `NSURLConnection`, `SMAppService`, `UNUserNotificationCenter`.
- No `NS…UsageDescription` key in `Info.plist`. App Sandbox and Hardened Runtime are on. The only other
  entitlement lets IMKServer register `<bundle ID>_Connection`; without it no key arrives (§7.2).
- No third-party dependencies, only Apple system frameworks.
- Global hotkeys, key remapping, text expansion, clipboard history and usage statistics are permanent non-goals (§5.3).

`Tools/check-permissions.sh` enforces this in CI.

## Architecture

- **`HanTaEngine`** (local Swift package): Hangul composition and Hanja lookup. It never imports AppKit or
  InputMethodKit. Composition is a pure function: `(state, key) → (new state, text to commit)`.
- **`HanTa`** (app target): the IMK bridge. It owns the composition buffer and the Hangul/Latin mode; the engine only
  computes transitions.

Decisions that span several files:

- `InputRouter` in the engine holds the key rules as a pure function, so add key behavior there with a test, not in the controller.
- `handle(_:client:)` returns `true` when it consumes a key and `false` to pass it through. Latin mode returns
  `false`, so the system layout produces the text (Option characters, Dvorak). Dead keys are the exception: macOS drops the accent of a
  passed key, so `DeadKeys` combines it with the current layout. Safe mode and secure input
  (`IsSecureEventInputEnabled()`) pass keys through too.
- Map Hangul by physical `keyCode`, not by `characters`; otherwise Dvorak and Colemak users get a broken layout.
- Two products from one codebase (PLAN §2.1): `HanTa` has Hangul, Hanja and Latin only; `HanTaGlobal` adds input languages and is
  released separately (`release/global-X.Y.Z`, tag `global-vX.Y.Z`, never marked Latest). Global-only files live in
  `HanTaGlobal/` and must not join the `HanTa` target; do not hide them behind a runtime flag. There is no global branch.
- In HanTa Global, languages are modes inside one input source (PLAN §4.8). Layout languages (French, Russian) pass keys through
  after `overrideKeyboard(withKeyboardNamed:)`; restore the base layout when returning to Hangul or entering safe mode.
  Composed languages implement `Composer` in `HanTaEngine`; only Hangul exists in v1.0.
- UI text lives in String Catalogs: ko, en, zh-Hans, zh-Hant, ja (PLAN §4.9). Never hard-code it or return it from the engine.
  Keys are dotted, such as `settings.general`; `Tools/check-strings.py` finds them by that form.
- Preference keys live in `Preferences.swift`. The settings window shows only what works; add a control with its feature.
- Detect mode-switch keys only from events IMK delivers, by adding `flagsChanged` to `recognizedEvents`. Commit any
  composition before switching modes.
- Commit before the app acts: on mouse down, and when Command or Control goes down, because menus take shortcuts before HanTa sees them.
- Commit and clear the buffer in both `deactivateServer(_:)` and `commitComposition(_:)`; missing either loses text.
- Call `IMKTextInput` only through the `TextClient` protocol, which isolates OS changes and allows mocks. Per-app
  workarounds go in `ClientProfile`, keyed by bundle ID. Use `NSRange(location: NSNotFound, length: 0)` as the default
  `replacementRange`. The one exception is replacing Hangul with a remembered word: only after `isPreceded(by:)` has read the same
  text back from the app, otherwise another text could be overwritten. Commit the composition first and wait until `handle` has returned;
  Safari and Chrome replace the wrong characters otherwise.
- IMK finds the controller by name: annotate it `@objc(HanTaInputController)`. Read `InputMethodConnectionName` from
  `Info.plist` instead of repeating the string. macOS always registers `<bundle ID>_Connection`, whatever the plist says.
- Hanja data (PLAN §8.3): readings come from Unihan; glosses (훈) are written by hand in `Resources/hanja_hun.tsv`. Never
  import libhangul's `hanja.txt` or another dictionary, and v1.0 ships no word dictionary.
- `hanja_dict.db` is generated by an Xcode build phase (`Tools/build-hanja-db.swift`) from both and never committed. Unihan is
  SHA-256 verified and cached in `$OBJROOT/unihan`, so only the first build needs the network; the app itself never does.
- The order of lines in `hanja_hun.tsv` is the default candidate order within a reading.

## Workflow

- Git flow, described in `CONTRIBUTING.md`: work on `feature/*` or `bugfix/*` and open PRs into `develop`. `main` and
  `develop` reject direct pushes, and other branch prefixes fail the `branch-policy` check.
- Required checks are `test (macos-15)` and `branch-policy`. Renaming the CI job or changing its OS blocks every merge.
- Every commit needs `Signed-off-by` (`git commit -s`); the DCO workflow checks it.
- The license is `MIT OR Apache-2.0`, the same as MasterQ and LyricQ. Source files need no license header. Third-party
  data must be recorded in `NOTICE`.
- Documentation is in Korean. Changes users notice go under `[Unreleased]` in `CHANGELOG.md`, in the same PR as the code.
