# GearLab Review Checklist

Answer every item with concrete evidence (command output, file/line, or verified run), not opinion.

1. **End-to-end path verified?** Did the actual user flow run (widget/integration test or real Windows/Android run), not just isolated unit tests?
2. **Dead code & speculative fallbacks removed?** Any uncalled helpers, unused getters, stale branches, or compat shims for unreleased features?
3. **Reuse over duplication?** Were `GlPalette`, `GlDensity`, `GlBreakpoint`, `GlChoicePill`, `GlColorFormat`, and `AppPlatform` reused instead of hand-rolling duplicates?
4. **No magic numbers or token bypasses?** Any raw hex colors in UI widgets, hardcoded breakpoints (`720`/`1100`/`1440`), or desktop-only fixed heights (`32`/`56`/`64`) that clip on Android touch or `1.5×` font scale?
5. **Android & Desktop conformance?**
   - Android Back (`PopScope`) closes open sheets before exiting; sheets survive soft keyboard (`viewInsets.bottom`) and landscape; `SafeArea` covers cutouts; touch targets meet density guidelines; no iOS-only icons on Android.
   - Desktop shortcuts do not hijack `TextField` editing (`Backspace`/`Delete`/`Arrow`); `GlTextField` stays `32 px` at 1.0× scale.
   - Animations honor `context.glDuration(...)` (Reduce Motion).
6. **L10n & copy clean?** Zero hardcoded CJK in `lib/`; `app_zh.arb` & `app_en.arb` in sync; user-facing errors localized and actionable; `flutter gen-l10n` up to date.
7. **State & performance disciplined?** High-frequency interactions (drag/pan/progress) avoid full-screen root rebuilds and unnecessary `state.json` disk writes; `ui.Image` textures and controllers are properly disposed.
8. **Tests proportional & meaningful?** Regression test added for every fixed bug; no tautological assertions; `flutter analyze --no-pub` (strict mode) = 0 issues; `flutter test` passes.
9. **Docs reconciled?** `README.md`, `README_EN.md`, and `AGENTS.md` still match the actual template count, features, and version.
10. **Failure & recovery paths safe?** Destructive actions offer confirmation or Undo; corrupt `state.json` or unwritable export folders degrade gracefully without crashing.
