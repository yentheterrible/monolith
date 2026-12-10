\# Monolith UI — Core Experience, Customization \& Topbar Overhaul



\## 1. Project context



Repository: https://github.com/yentheterrible/monolith



Documentation: https://monolith.yentheterrible.workers.dev/docs/



Local repository: `.local/monolith`



Development branch: `codex/core-experience`



Recovery checkpoint: `e268df5`



Monolith is a standalone Luau runtime UI framework distributed as a single bundled script. It is not a Roblox Studio plugin.



Continue from the existing implementation. Do not restart the project, discard existing work, or unnecessarily replace working architecture.



Read RECOVERY.md and AGENTS.md before proceeding.



The following requirements originate from direct testing and feedback from the project owner.



\## 2. Research and design resources



Utilize the installed design skills:



\- Impeccable

\- Anthropic Frontend Design

\- UI/UX Pro Max

\- Better Design

\- Frontend Codex Skills



Study the existing local reference repositories, particularly:



\- WindUI

\- TopbarPlus

\- Fusion

\- React Luau

\- Vide

\- LinoriaLib

\- Iris

\- FluentPlus



Use Raycast, Linear, macOS, and Apple's Human Interface Guidelines as visual references.



Study actual source implementations rather than relying exclusively on documentation.



Do not introduce unnecessary dependencies. Adapt useful architectural and interaction principles into Monolith.



\## 3. Roblox topbar integration



Implement an optional topbar-integrated launcher that visually sits beside Roblox's existing menu and chat controls.



Study TopbarPlus for positioning, themes, responsive behavior, overflow, and selection states.



Investigate supported Roblox APIs, including:



\- GuiService.TopbarInset

\- GuiService:GetInsetArea()

\- Enum.ScreenInsets.TopbarSafeInsets

\- ScreenGui inset configuration

\- Viewport and safe-area change signals



Monolith must own its interface without modifying, replacing, impersonating, or interfering with Roblox's internal Core UI controls.



Default appearance:



\- Monolith stone logo.

\- Proportions consistent with native topbar controls.

\- Appropriate icon padding.

\- Restrained background.

\- Smooth hover, pressed, and selected states.

\- Visible indication of whether the associated window is open.



Developer customization:



\- Custom icon images.

\- Built-in icon catalog identifiers.

\- Optional text labels.

\- Captions and tooltips.

\- Left or right alignment where space permits.

\- Ordering and margins.

\- Button dimensions.

\- Icon dimensions.

\- Background colors and transparency.

\- Corner radii.

\- Interaction colors.

\- Runtime appearance changes.

\- Multiple independent window launchers.

\- Custom activation callbacks.

\- Reliable destruction and cleanup.



Handle topbar layout changes, safe areas, available space, and overflow.



Do not rely on hardcoded screen coordinates.



Provide an optional floating fallback when reliable topbar placement is unavailable.



Do not claim universal compatibility without actual client testing.



\## 4. Desktop and mobile visibility



Remove the floating "Show Monolith" button from the default desktop experience.



Desktop users should toggle window visibility with a configurable keyboard shortcut.



Default keybind: K.



Support:



\- Initialization configuration.

\- Runtime keybind replacement.

\- Modifier combinations.

\- Disabling the visibility shortcut.

\- Restoration while hidden or minimized.

\- Text-field input protection.

\- Processed input handling.

\- Multiple independent windows.

\- Reliable connection cleanup.



Mobile users should receive the topbar launcher by default.



Desktop topbar launchers should be optional and disabled by default.



Support independent desktop, mobile, and hybrid-device configuration.



Prevent accidental situations where minimized windows become permanently inaccessible.



Preserve existing launcher APIs where reasonably possible.



\## 5. Animation and motion system



The existing interface feels abrupt and choppy because visual state changes occur immediately.



Introduce a centralized, lightweight animation system inspired by professionally designed desktop applications.



Implement animations for:



\- Window opening and closing.

\- Minimizing and restoring.

\- Maximizing and returning to normal geometry.

\- Tab switching.

\- Navigation selection.

\- Sidebar transitions.

\- Section expansion and collapse.

\- Dropdown opening and dismissal.

\- Dialogs.

\- Notifications.

\- Context menus.

\- Tooltips.

\- Toggle movement.

\- Checkbox and radio selection.

\- Segmented controls.

\- Hover and pressed states.

\- Mobile navigation.

\- Topbar launcher selection.

\- Progress updates.

\- Theme transitions where appropriate.



Suggested starting durations:



\- Press feedback: 60–100 ms.

\- Hover: 100–140 ms.

\- Toggles: 120–180 ms.

\- Navigation: 140–200 ms.

\- Dropdowns: 120–180 ms.

\- Window transitions: 180–250 ms.



Adjust these durations based on actual visual testing.



Developer customization must include:



\- Global animation enablement.

\- Individual animation categories.

\- Animation speed.

\- Animation duration.

\- Easing styles and directions.

\- Window transition styles.

\- Navigation transition styles.

\- Reduced-motion support.



Use native TweenService where appropriate.



Handle interrupted animations, rapid repeated input, obsolete tweens, and destruction during transitions.



Avoid permanent frame-update loops, excessive allocations, and unnecessary descendant-level animations.



Animations must not introduce noticeable input latency or layout instability.



\## 6. Remove unnecessary command palette functionality



The command palette is unnecessary for Monolith's default experience.



Remove it from the default window and eliminate unnecessary initialization overhead.



Preserve:



\- Sidebar search.

\- Component search.

\- Keyboard shortcuts.

\- Practical navigation functionality.



If backward compatibility requires retaining the command palette, isolate it as an explicitly enabled optional module.



When disabled, it must not create interfaces, input connections, timers, or unnecessary runtime state.



Update examples, tests, and documentation accordingly.



Do not replace it with another unnecessarily complicated command system.



\## 7. Comprehensive theme and accent overhaul



The existing accent system is visually inadequate. Changing the accent should create a coherent interface rather than merely recoloring text.



Implement comprehensive semantic theme tokens.



Surface customization:



\- Window background.

\- Sidebar background.

\- Main content background.

\- Section and group backgrounds.

\- Popup and dialog backgrounds.

\- Dropdown backgrounds.

\- Input and control backgrounds.

\- Titlebar background.

\- Tooltip background.

\- Notification background.

\- Topbar launcher background.



Foreground customization:



\- Primary text.

\- Secondary text.

\- Muted text.

\- Placeholder text.

\- Disabled text.

\- Selected text.

\- Icon colors.

\- Accent foreground.

\- Inverted foreground.



Interaction customization:



\- Hover.

\- Pressed.

\- Selected.

\- Focused.

\- Disabled.

\- Active.

\- Inactive.

\- Checked.

\- Unchecked.

\- Primary actions.

\- Destructive actions.



Additional tokens:



\- Accent.

\- Muted accent.

\- Accent surface.

\- Accent border.

\- Accent foreground.

\- Borders.

\- Separators.

\- Shadows.

\- Success.

\- Warning.

\- Error.

\- Information.



Accent colors should appropriately influence:



\- Active toggles.

\- Slider fills and handles.

\- Selected navigation surfaces.

\- Selected dropdown options.

\- Checkboxes.

\- Radio selections.

\- Segmented controls.

\- Focus indicators.

\- Progress indicators.

\- Charts.

\- Primary action buttons.

\- Optional material tinting.



Do not indiscriminately recolor every component.



Generate sensible derived colors for hover, pressed, muted accent, accent surfaces, borders, and foreground contrast.



Allow developers to override derived values explicitly.



Remove unnecessary hardcoded colors.



Theme updates must propagate to existing components without reconstructing entire windows.



\## 8. Developer customization beyond WindUI



Monolith should provide greater practical customization freedom than WindUI while maintaining exceptional defaults.



Implement predictable layered customization:



1\. Library-wide defaults.

2\. Window-level appearance.

3\. Component-family styling.

4\. Individual component overrides.

5\. Runtime appearance updates.



Developers should be able to override individual properties without redefining an entire theme.



Global customization:



\- Fonts.

\- Font weights.

\- Font sizes.

\- Corner radii.

\- Border thickness.

\- Border transparency.

\- Surface transparency.

\- Layout spacing.

\- Padding.

\- Control heights.

\- Interface density.

\- Sidebar width.

\- Icon sizes.

\- Shadows.

\- Materials.

\- Animation settings.

\- Interface scaling.



Component-specific customization:



\- Buttons.

\- Toggles.

\- Sliders.

\- Dropdowns.

\- Inputs.

\- Checkboxes.

\- Radio groups.

\- Segmented controls.

\- Keybind controls.

\- Color pickers.

\- Charts.

\- Progress indicators.

\- Tables.

\- Tree views.

\- Tooltips.

\- Notifications.

\- Dialogs.

\- Context menus.

\- Navigation entries.



Use consistent styling contracts rather than incompatible property names across components.



Investigate advanced customization through:



\- Custom component renderers.

\- Custom content containers.

\- Custom navigation content.

\- Custom titlebar actions.

\- Custom window chrome.

\- Custom launcher renderers.

\- Custom theme presets.

\- Component variants.

\- Styling inheritance.

\- Optional extension modules.



Extensions must have documented ownership and cleanup contracts.



Do not expose unstable internal GUI objects as the primary customization mechanism.



A developer should be capable of creating an interface that looks entirely different from Monolith's default appearance without modifying the library source.



\## 9. Optional branding



Monolith branding must never be forced on developers.



Support:



\- Default Monolith stone logo.

\- Custom catalog icons.

\- Custom Roblox image assets.

\- Completely disabled branding.

\- Custom logo colors.

\- Custom logo dimensions.

\- Custom logo backgrounds.

\- Runtime logo replacement.

\- Runtime logo removal.



When branding is disabled, remove unused layout space and correctly realign titles and subtitles.



Window branding and launcher branding must be independently configurable.



A developer should be able to disable the window logo while retaining the Monolith topbar icon.



Never automatically restore branding after it has been explicitly disabled.



\## 10. Customizable window controls



Preserve the existing macOS traffic-light appearance as an available option, but do not force it.



Provide built-in styles:



\- macOS traffic lights.

\- Minimal monochrome icons.

\- Windows-inspired caption controls.

\- Custom controls.

\- No window controls.



Support independent customization of:



\- Close icon.

\- Minimize icon.

\- Maximize icon.

\- Restore icon.

\- Icon pack.

\- Icon color.

\- Icon size.

\- Button size.

\- Button shape.

\- Button background.

\- Hover appearance.

\- Pressed appearance.

\- Disabled appearance.

\- Corner radius.

\- Spacing.

\- Position.

\- Alignment.

\- Ordering.

\- Individual control visibility.



All visual styles must share the same underlying window management behavior.



Ensure maximize and restore states display correctly.



Preserve reliable close, hide, minimize, restore, maximize, resize, and destruction behavior.



\## 11. Landscape-first mobile support



Monolith's primary mobile experience should be designed for landscape usage.



Do not simply scale down the desktop interface.



Requirements:



\- Horizontal screen optimization.

\- Responsive sidebar widths.

\- Optional horizontal navigation.

\- Compact navigation alternatives.

\- Appropriate touch targets.

\- Efficient use of vertical space.

\- Touch-friendly sliders.

\- Touch-friendly color editors.

\- Accessible dropdowns.

\- Compact dialogs.

\- Responsive notifications.

\- Topbar launcher integration.

\- Safe-area awareness.

\- Virtual keyboard handling.

\- Orientation change handling.



Navigation options:



\- Automatic.

\- Horizontal tabs.

\- Compact sidebar.

\- Full sidebar.

\- Custom navigation.



Consider touch capability, preferred input, viewport aspect ratio, available dimensions, and safe areas.



Do not determine mobile behavior exclusively through viewport width.



Do not force the host application's orientation.



Maintain a usable portrait fallback.



Required landscape verification:



\- 667 × 375

\- 844 × 390

\- 852 × 393

\- 932 × 430

\- 1024 × 768



Portrait fallback:



\- 390 × 844

\- 320 × 568



Desktop:



\- 1120 × 760

\- 1440 × 900

\- 1920 × 1080



\## 12. Existing component refinement



Review every existing component against the improved design system.



Components should provide:



\- Consistent styling.

\- Appropriate customization.

\- Smooth interaction feedback.

\- Responsive layouts.

\- Validated values.

\- Predictable callbacks.

\- Reliable cleanup.

\- Keyboard support where appropriate.

\- Touch support where appropriate.

\- Live theme updates.

\- Efficient rendering.



Verify that previous functionality has not regressed.



Prioritize the quality of existing components over adding more components.



\## 13. Competitive customization audit



Compare Monolith against the latest available WindUI source and relevant reference libraries.



Evaluate:



\- Theme property coverage.

\- Custom theme creation.

\- Runtime theme updates.

\- Typography.

\- Window styling.

\- Component styling.

\- Window controls.

\- Icon customization.

\- Launcher customization.

\- Topbar integration.

\- Mobile behavior.

\- Animation customization.

\- Surface transparency.

\- Layout density.

\- Custom content.

\- Configuration persistence.

\- API consistency.

\- Developer documentation.



Classify each capability as:



\- Implemented and verified.

\- Implemented but unverified.

\- Partially implemented.

\- Missing.

\- Intentionally excluded.



Identify meaningful areas where WindUI provides greater developer freedom.



Improve those areas where they align with Monolith's goals.



Do not blindly copy competing libraries or claim superiority without supporting evidence.



\## 14. Performance requirements



Customization and animation must not compromise Monolith's lightweight architecture.



Preserve:



\- Scoped resource ownership.

\- Event-driven controls.

\- Shared value abstractions.

\- Independent window state.

\- Lazy icon catalog loading.

\- Efficient collection rendering.

\- Reproducible bundling.



Investigate:



\- Excessive GUI instance creation.

\- Excessive event connections.

\- Unnecessary animation allocations.

\- Repeated theme recalculations.

\- Hidden interface updates.

\- Repeated layout recalculations.

\- Memory retention.

\- Topbar launcher overhead.

\- Initialization overhead from disabled features.



Benchmark before and after significant architectural changes.



Optional features must genuinely incur minimal or no runtime overhead when disabled.



Do not fabricate memory, FPS, CPU, or latency improvements.



\## 15. Visual verification



Use the installed native Roblox UI renderer, engine emulator, and design skills.



Do not substitute HTML mockups for actual Luau implementations.



Capture and inspect:



\- Default desktop window.

\- All built-in window-control styles.

\- Custom window controls.

\- Default mobile landscape window.

\- Mobile topbar launcher.

\- Optional desktop topbar launcher.

\- Topbar overflow and fallback behavior.

\- Custom launcher icons.

\- Disabled branding.

\- Custom branding.

\- Multiple accent colors.

\- Custom window and sidebar backgrounds.

\- Light and dark themes.

\- Custom typography.

\- Compact and comfortable density.

\- Dropdowns.

\- Color pickers.

\- Tooltips.

\- Notifications.

\- Dialogs.

\- Context menus.



Critique the actual rendered results for:



\- Alignment.

\- Typography.

\- Icon placement.

\- Color consistency.

\- Interaction states.

\- Spacing.

\- Clipping.

\- Contrast.

\- Responsive behavior.

\- Overall visual coherence.



Correct identified problems and regenerate captures.



Static screenshots alone cannot establish animation quality. Verify animation sequences or intermediate states where supported.



\## 16. Engineering verification



Run all applicable checks:



\- Luau compilation.

\- Luau LSP analysis.

\- Strict type checking.

\- StyLua.

\- Selene.

\- Source runtime tests.

\- Bundle runtime tests.

\- Component regression tests.

\- Lifecycle tests.

\- Native rendering checks.

\- Performance fixtures.

\- Distribution consistency checks.



Add regression tests for:



\- Default K visibility shortcut.

\- Configurable visibility keybinds.

\- Hidden-window restoration.

\- Text-field input protection.

\- Mobile launcher detection.

\- Topbar positioning changes.

\- Topbar launcher destruction.

\- Multiple independent launchers.

\- Disabled branding.

\- Runtime logo replacement.

\- Custom window-control icons.

\- Theme inheritance.

\- Runtime accent changes.

\- Component appearance overrides.

\- Interrupted animations.

\- Rapid tab switching.

\- Repeated minimize and restore operations.

\- Destruction during active animations.

\- Reduced-motion behavior.

\- Landscape layout changes.

\- Portrait fallback behavior.



Distinguish emulator verification from actual client verification.



Document unsupported tests and environment limitations accurately.



\## 17. Working constraints



\- Preserve checkpoint e268df5.

\- Continue from codex/core-experience.

\- Inspect existing implementation before making changes.

\- Do not repeat completed work.

\- Do not reinstall existing tooling unnecessarily.

\- Do not clone the repository again.

\- Do not discard existing work.

\- Preserve existing working functionality.

\- Maintain standalone Luau distribution.

\- Do not introduce unnecessary dependencies.

\- Do not force Monolith branding.

\- Do not force developer appearance choices.

\- Do not modify Roblox's internal Core UI controls.

\- Do not market Monolith as a Roblox Studio plugin.

\- Do not fabricate benchmarks or test results.

\- Do not prioritize feature count over quality.

\- Do not expose incomplete functionality as finished APIs.

\- Rebuild the standalone distribution.

\- Update affected examples and documentation.

\- Do not push changes to main without explicit approval.



Maintain PROGRESS.md throughout development.



After every major milestone, record:



\- Completed requirements.

\- Remaining requirements.

\- Modified modules.

\- Tests executed.

\- Test results.

\- Known defects.

\- Environment limitations.

\- The next implementation step.



Create meaningful local Git checkpoints after verified milestones.



Future coding sessions must be capable of continuing without access to previous conversations.



\## 18. Final deliverables



Provide:



1\. Updated native Luau implementation.

2\. Configurable topbar launcher.

3\. Desktop visibility keybind system.

4\. Centralized animation system.

5\. Improved theme and accent architecture.

6\. Comprehensive developer appearance customization.

7\. Optional branding.

8\. Customizable window controls.

9\. Landscape-first mobile layouts.

10\. Updated standalone distribution.

11\. Updated examples and documentation.

12\. Native visual captures.

13\. Regression test results.

14\. Before-and-after performance measurements.

15\. WindUI customization comparison.

16\. Remaining limitations.



Begin by reconstructing the implementation status from checkpoint e268df5 and comparing it against these requirements.



The previous session already modified 26 files, adding 4,091 lines and removing 462 lines. These changes are preserved locally but must not be assumed complete or verified.



Continue systematically from the first unfinished requirement.



Monolith should provide exceptional defaults while giving developers the freedom to create their own visual identity.



The objective is not merely to match WindUI's feature count. The objective is to surpass it in practical customization, visual consistency, responsiveness, maintainability, performance, and interface quality.
## 19. Existing development environment and installed resources

The workspace has already been provisioned. Do not unnecessarily reinstall or redownload existing resources.

Workspace structure:

- `.agents/` — installed agent design skills.
- `.local/monolith/` — actual Monolith source repository.
- `references/` — downloaded reference repositories.
- `tooling/` — development and verification tooling.
- `AGENTS.md` — environment instructions and resource mapping.
- `RECOVERY.md` — interrupted session recovery instructions.

Inspect and utilize all 24 existing reference repositories:

- anthropic-skills
- better-design
- flipbook
- fluentplus
- frontend-codex-skills
- fusion
- impeccable
- iris
- linorialib
- luau
- luau-lsp
- OpenRoblox
- react-luau
- roblox-engine-emulator
- roblox-ui-renderer
- rojo
- selene
- StyLua
- sypse-ui
- topbarplus
- ui-labs
- ui-ux-pro-max-skills
- vide
- windui

Discover exact directory names from the filesystem.

Use the five installed design skill collections for interface design, visual refinement, accessibility, interaction quality, and design-system consistency.

Use Context7 for current technical documentation when available.

Verify that account-specific integrations remain accessible. If unavailable, continue using the existing local repositories and documentation where possible.

The previous session successfully verified Luau compilation, type checking, StyLua, Selene, Wally package installation, Rojo builds, engine emulation, and native rendering.

Repeat the environment verification using:

`pwsh -File tooling/verify.ps1`

Inspect the existing verification script before executing it.

Use these resources throughout implementation, not merely during initial research. Reference repositories should inform architectural decisions, component behavior, visual quality, and competitive comparisons.

Do not bundle development tools or reference repositories into Monolith's public distribution.
