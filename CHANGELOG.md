# Changelog

## 1.6.8 — 2026-12-14

- Rebuild the menu with a fixed toolbar, scrollable sections, expandable details and collapsible process rankings. Use native Liquid Glass on macOS 26+, a blur on earlier systems and an opaque background when Reduce Transparency is enabled.
- Replace the rectangular window shadow with a shadow that follows the panel's rounded corners, removing the outlines at the bottom corners.
- Set panel density independently of the status bar layout. Adjust contrast and motion, and retain existing preferences when upgrading.
- Keep collecting data for desktop widgets when a configuration query fails or temporarily omits a widget. Show the sample time after 60 seconds and mark readings as expired after five minutes.
- Check that the app and all four widget extensions have matching versions when packaging the DMG.

This release includes the previously unpublished 1.6.7 changes. Requires macOS 12.0 or later. The universal DMG uses ad-hoc signing and is not notarized.

## 1.6.6 — 2026-12-14

- Sample hardware on demand in the background, keeping CPU and GPU chart history and the selected 1/3/5-second update interval. Refresh disk and battery data on relevant system events.
- Reduce idle memory use by loading the menu and preferences on demand. Batch status bar updates and stop ranking processes when the menu closes.
- Calculate network rates from 64-bit counters and elapsed time. Reset the baseline after a network change or wake instead of displaying a misleading rate.
- Limit routine Widget writes and reload requests to once per kind every 15 seconds, retaining the 60-second expiry and immediate updates on power and availability changes.
- Improve version checks and distinguish failed checks from an up-to-date installation.

This release also includes the previously unpublished 1.6.5 changes below. Requires macOS 12.0 or later. The universal DMG uses ad-hoc signing and is not notarized.

## 1.6.5 — 2026-11-09

- Rework the menu's liquid glass cards: use a translucent SwiftUI surface with a specular rim, sheen and shadow instead of nesting blur views inside `NSMenu`, where they rendered as flat cards.
- Add an adjustable Liquid Glass intensity setting with a live preview and migrate the previous inverted opacity preference.
- Add a clear menu-glass style that lets the system Liquid Glass show through, and make it the default on macOS 26+; keep the card style as an option.
- Replace the NSMenu-based popup with a custom glass panel: native `NSGlassEffectView` on macOS 26+, `NSVisualEffectView` on older systems, with outside-click, Esc, and status-item toggle handling.
- Fix battery health showing `N/A` and the mAh values being wrong on macOS 26+ Apple Silicon: read the design/full-charge/remaining capacities from the `AppleSmartBattery` `BatteryData` dictionaries (keeping the legacy Intel top-level keys as fallbacks) and show the real capacity ratio as the health percentage.

Requires macOS 12.0 or later. The universal DMG uses ad-hoc signing and is not notarized. Verified on Apple M4 Pro running macOS 27.0.1; the custom menu panel and battery readings are not verified on other hardware.

## 1.6.4 — 2026-11-06

- Fix the container background API warning in CPU, memory, battery, and network widgets on macOS 14 and later, while retaining macOS 12 compatibility and existing widget padding.
- Restore local Widget data sharing in Debug and Release builds using a dedicated preference domain and read-only sandbox access for widgets.
- Keep the last valid reading for up to 60 seconds and report unavailable or outdated data without incorrectly claiming that eul is not running.
- Add isolated cross-process storage and timeline-expiry regression checks.

Requires macOS 12.0 or later. The universal DMG uses ad-hoc signing and is not notarized. Local Widget sharing was tested on Apple M4 Pro. After upgrading, remove and re-add existing widgets if they retain a placeholder or old content.

## 1.6.3 — 2026-11-06

First independent release maintained by 20suiWXJB, based on gao-sun/eul.

- Improve Apple Silicon sensor decoding and GPU detection, tested on Apple M4 Pro.
- Populate CPU and memory process lists when opening their menus.
- Add a setting to show or hide units in status bar readings.
- Check this fork's releases and use manual DMG updates. Migrate legacy automatic-update preferences to status bar notifications.
- Provide a universal DMG, SHA256 checksum, and CI regression/build workflow.

Requires macOS 12.0 or later. The app uses ad-hoc signing and is not notarized. It retains the original app identifier and replaces an existing eul installation. Hardware verification is limited to Apple M4 Pro; Widget data sharing is disabled in local Debug builds and has not been verified in Release builds.
