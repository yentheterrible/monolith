# Release stabilization · 2026-12-13

## Recovery

Started from remote main at 038bc301301fe31ca8bc555fd64ac2351dde44b4. The product branch named in RECOVERY.md was development/core-experience at 3a763f4 (19 commits unique to development and 7 unique to main). Its product changes were already in fd85647 with further navigation refinements. Merge b25dc49 preserves both histories with exactly the checkpoint tree. Read the original brief and logs via `git show 3a763f4:HANDOFF.md`, `PROGRESS.md`, `RECOVERY.md` and `AGENTS.md` at the same revision. Draft PR #3 is separate Linux tooling.

The last five main commits addressed live theme and material repaint (4d8d330), masked icons (5d41111), responsive geometry and populated stories (448f69e), dropdown marker reuse and nested surfaces (19c6930), and gallery publication and CI (038bc30). No laptop state was used.

## Verification recovery

Windows run 49169932749 stopped at Landscape-Long-Dialog. Reproduced without Studio content on Linux. The renderer measured the description as 17 px high and drew no text. With Studio fonts, all 91 scene checks passed including the touch drag. Without BuilderIcons the simulated touch top bar overflowed. Added tools/install-render-assets.ps1, updated tools/check-native.ps1, .github/workflows/native-checks.yml and docs/native-development.md. CI uses scene replay for the large matrix and a separate native PNG comparison for the public gallery. No baselines replaced.
