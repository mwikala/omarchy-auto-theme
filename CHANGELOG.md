# Changelog

## 1.3.0

- Theme and background dropdowns are replaced by light and dark cards that show each pair as it will look. Click a card to browse that mode.
- Themes scroll sideways as preview images, with themes made for the mode first. The theme's backgrounds appear as thumbnails underneath.
- The Default background option is gone. A slot with no pinned background uses its theme's first one, so the highlighted thumbnail always matches the screen.
- The theme list picks up installed and removed themes and new backgrounds. It reloads on open, after each change, and every 5 seconds while the panel is open.
- Thumbnails load from each theme's own folder. Switching themes no longer leaves blank or stale images.
- The mode switch and today's day strip now share one card in place of the header. Day is yellow, night is blue, a thin tick marks the current time, and the place and sunrise and sunset times sit underneath. The strip dims when Light or Dark is set by hand.
- The day strip handles daylight that crosses midnight, as happens with a manual location far from your timezone.
- Switches have icons and a selection that slides between options. Arrow keys move within a switch, and Enter or Space applies.
- The warmth slider runs the full width, and its track and knob show the actual colour temperature. Night light lost its heading and readout, and theme cards show only the theme name.
- Double-clicking the warmth slider resets it without first flashing the clicked warmth on screen.
- Opening the location editor with a saved manual location goes straight to the search box, which now has a caret, a search icon and an accent border when focused.
- Hover, scrolling and selection animate, and all motion follows Omarchy's animation setting.
- New `themes-json` command lists each theme's mode, preview and backgrounds. The panel caps and validates its output before showing it.
- New marketplace preview and README screenshot, rendered from the plugin's own components by `tools/render-images`.

## 1.2.3

- Keep city input permanently read-only at the Qt level, including while focused. Bounded keyboard edits never enable Qt's automatic clipboard reads.
- Read clipboard text only on Ctrl+V, Shift+Insert, or middle-click through an isolated helper: 512 raw bytes, 128 characters, a two-second deadline, and a 128 MiB address-space limit.
- Bound IP and city-search downloads to 32 KiB, with HTTPS-only requests, transport deadlines, capped result counts, and validated display strings.
- Own tooltip rendering now explicitly uses plain text on all supported shell versions.
- Preserve unrelated systemd unit symlinks and reject conflicting user-owned units. Bound config, numeric input, state reads, and UI option lists.
- Add actual focused-entry clipboard/keyboard tests, hostile-provider tests, and resource-limit regression checks.
- City typing supports ordinary Unicode key events and bounded explicit paste; IME composition is not supported by the custom input path.

## 1.2.2

- Create the city-search field only during explicit manual editing, and destroy it when saved, cancelled, hidden, or switched to Automatic.
- Keep unfocused input read-only so Qt does not fetch clipboard text for background paste-availability checks.
- Add editor-lifetime, focus, city-selection, and coordinate-save regression checks.

## 1.2.1

- Fix dropdown surfaces and control colours resolving to Qt's `Color` type instead of Omarchy's theme palette.
- Check open-menu palette updates and reopened menus in UI regression tests.

## 1.2.0

- Compact panel with matching mode controls and side-by-side theme/background pickers.
- Saved night light temperature with live preview, from 2500–5500K.
- Friendly warmth names, an optional Kelvin readout, and a quick reset to 4000K.
- Keyboard-operable controls, full-name tooltips, and reduced-motion support.
- Commands pass names as arguments; configuration is parsed as data rather than sourced.
- Automatic location, with city search as a manual override from the sunrise/sunset readout; no fallback city.
- Application theming delegates to Omarchy; no custom Zed or GTK settings edits.
- Scheduler cleanup through `uninstall`, plus recovery for missing dependencies and polar conditions.
- State reconciliation and serialized UI commands prevent stale updates during rapid changes.
- Wider dropdown menus fit long names without widening the panel.

### Updating

Location stays automatic unless you choose Manual in the panel. See the README for
installation, privacy, scheduling, and removal details.
