# Native iOS Design Contract (`RegentsMobile`)

This document records the canonical native iOS visual system implemented in
`regents-ai/ios` (`RegentsMobile/Sources/DesignSystem.swift`) and mirrored in
`ios_design_tokens.json`. Web sites continue to follow `STYLE.md`, `MOBILE.md`,
and `design_system_tokens.css`.

## Dark Chapter Palette

The iPhone app is dark-only on ground `#1C1C1C` (`regentBg`) with elevated
cards on `#232323` (`regentSurface`). Each tab sets a constant SwiftUI
environment chapter (`@Environment(\.regentChapter)`) so switching tabs never
invalidates inactive tabs:

| Chapter | Tabs | Key | Glow | Resting Glow |
| --- | --- | --- | --- | --- |
| `lilac` | Chat, Requests | `#968EF1` | `#422E8E` | `#2E2454` |
| `lime` | Wallet | `#C9F56C` | `#526527` | `#303621` |
| `coral` | Agents | `#EB7D81` | `#8F3842` | `#382124` |

### Readability & Contrast Rule

- Display titles, Markdown/table headings, eyebrows, numerals, hairlines, and
  accent controls read in the active chapter `key` via `RegentChapterStyle`
  (`.regentText`, `.regentAccent`, `.regentRule`, `.regentKeyMuted`).
- Long-form prose, code blocks, table cells, math expressions, user bubbles,
  and text inputs always use neutral near-white `Color.regentProse`
  (`rgba(255, 255, 255, 0.92)`), never tinted chapter colors.
- Semantic status tones are fixed across chapters: success `#ABFAF2`, warning
  `#E9C572`, error `#E05B8E`, with translucent pill fills via
  `Color.regentTintFill(_:)` (`0.12` opacity).

## Typography

- Headings and eyebrows use open-licence **Archivo** (`Archivo-ExpandedBlack`,
  `Archivo-ExpandedMedium`, `Archivo-NarrowBlack`), scaled by `1.05` for
  cap-height optical parity and bound to SwiftUI Dynamic Type text styles.
- Body, controls, and code use **Geist** (`Geist-Regular`, `Geist-Medium`,
  `Geist-SemiBold`, `GeistMono-Regular`).

## Token Purity & Accessibility

- Zero hardcoded hex colors, magic opacities, raw spacing/padding literals, or
  inline edge insets outside `DesignSystem.swift`.
- All spacing uses `RegentSpacing` (`hairline` 1 pt through `bottomClearance`
  28 pt), radii use `RegentRadius` (12 pt), and list insets use
  `RegentListInsets`.
- Fact rows (`RegentFactRow`) automatically stack vertically at Accessibility
  Dynamic Type sizes (`AX1`–`AX5`) so long addresses and values never wrap
  mid-token.
- Motion uses critically-damped springs (`RegentMotion.standard` `0.22s`,
  `snappy` `0.16s`) and degrades cleanly to a `0.12s` crossfade under
  `accessibilityReduceMotion`.
