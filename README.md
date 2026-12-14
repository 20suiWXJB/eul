<p align="center">
  <img src="Resource/Assets.xcassets/AppIcon.appiconset/eul@128px.png" width="80" alt="eul icon">
</p>
<h1 align="center">eul</h1>
<p align="center">
  <strong>See your Mac’s stats in the menu bar. Click for trends and active processes.</strong><br>
  macOS 12 or later · Apple Silicon and Intel · SwiftUI
</p>
<p align="center">
  <a href="https://github.com/20suiWXJB/eul/releases/latest"><strong>Download the latest DMG</strong></a> ·
  <a href="https://github.com/20suiWXJB/eul/releases">Release notes</a> ·
  <a href="README.zh-CN.md">简体中文</a>
</p>

![Preview of the dark eul panel and CPU, memory, network and battery widgets with sample data](docs/images/panel-en.webp)

<p align="center"><sub>Menu panel and four widgets · Rendered with sample data</sub></p>

## Installation and updates

1. Open the [latest release](https://github.com/20suiWXJB/eul/releases/latest) and download the `.dmg` under **Assets**. The same file works on Apple Silicon and Intel.
2. Quit eul if it’s running. Open the DMG and drag `eul.app` into **Applications**, replacing the previous copy if prompted.
3. Launch eul from Applications. Click a reading in the menu bar to open the panel, then click the gear in the upper right to open **Preferences**.

**To update**, choose **Preferences → About → Check for updates**. eul can notify you in the menu bar but won’t replace the app automatically. Repeat the installation steps to upgrade.

> Current builds are ad-hoc signed and not notarized by Apple. This fork shares the original app’s identifier, so installing it replaces the original. The original Homebrew cask and App Store listing do not distribute this fork.

<details>
<summary>Verify the downloaded DMG</summary>

Download the matching `.dmg.sha256` from the same release. Put both files in one folder and run this command there, replacing the example version with the one you downloaded:

```sh
shasum -a 256 -c eul-1.6.8.dmg.sha256
```

For version 1.6.8, the expected output is `eul-1.6.8.dmg: OK`.

</details>

## Choose what stays in the menu bar

Keep just CPU usage and transfer speeds in the menu bar and put memory, GPU and battery details in the panel. Want to see which app is downloading files? Turn on **Show network top activities** in **Preferences → Dropdown panel**, then expand **Network → Active processes** in the panel.

| Task | Where to look in Preferences |
| --- | --- |
| Save menu bar space | **Status Bar** → Choose readings, change the text layout or hide units. |
| Find the busiest processes | **Dropdown panel** → Add CPU, memory or network and enable its top activities list. |
| Make the panel easier to read | **Appearance** → Choose Compact, Standard or Spacious, adjust module contrast or turn off animations. Density doesn’t affect the menu bar layout. |
| Change sampling intervals | **Refresh Rate** → Choose 1, 3 or 5 seconds separately for SMC and network readings. |
| Start eul at login | **General** → Enable launch at login. You can also change the language and temperature unit here. |

The panel also shows disk space, fan speeds, battery health and Bluetooth device battery levels. Temperature, fan and battery readings depend on hardware support. Hardware testing has covered Apple M4 Pro, not every supported Mac.

The panel uses native Liquid Glass on macOS 26 and later, and a blurred background on earlier systems. Turning on Reduce Transparency switches to an opaque background.

<details>
<summary>Interface languages</summary>

English, 简体中文, 繁體中文, العربية, Čeština, Deutsch, Español, Français, Magyar, Italiano, 日本語, 한국어, Монгол, မြန်မာဘာသာ, Português, Русский, ไทย, Türkçe, Українська.

</details>

## Missing widget data?

Search for **eul** in the widget gallery to add CPU, memory, network or battery widgets. **Keep eul running** to collect readings. macOS schedules widget refreshes independently of the menu bar sampling interval.

| What you see | What it means |
| --- | --- |
| Waiting for eul data… | No sample has arrived yet. Check that the corresponding menu bar reading works. |
| eul data is unavailable | There is no valid reading. Check the corresponding module in the main app. |
| Dimmed readings with a time below | The last sample is at least 60 seconds old. The time shows when it was collected. |
| eul data has expired | No new sample has arrived for five minutes. The widget stops showing the old reading. |

If the menu bar works after an upgrade but a widget stays blank, check that you launched `/Applications/eul.app` rather than a copy on the DMG or in a build folder.

<details>
<summary>Reload only the affected widget</summary>

In Activity Monitor, double-click the relevant extension: `CpuWidgetExtension`, `MemoryWidgetExtension`, `NetworkWidgetExtension` or `BatteryWidgetExtension`. Under **Open Files and Ports**, verify that the executable is inside `/Applications/eul.app/Contents/PlugIns/`. Quit only that extension and let macOS reload it as needed. There’s no need to reset system caches.

</details>

## Build from source

Follow the [Xcode setup guide](DEVELOPMENT.md), then run the regression checks and build the universal DMG from the repository root:

```sh
/usr/bin/python3 Tests/run-regressions.py
bash Scripts/build-dmg.sh
```

The DMG and its SHA256 file appear in `dist/`. See the [panel design and verification guide](LIQUID_GLASS_GUIDE.md) (Chinese) and the [changelog](CHANGELOG.md).

<details>
<summary>Branches and releases</summary>

Use this fork as `origin` and optionally track `gao-sun/eul` as `upstream`. Develop on feature branches and merge verified changes into `master`. The CI workflow runs regression checks, builds the DMG and uploads artifacts. Keep the app and all four widget extensions on the same version and build number. Tag releases with `v` followed by the app version and attach both the DMG and its SHA256 file.

</details>

## Contributors

[20suiWXJB](https://github.com/20suiWXJB) independently maintains this fork of [gao-sun/eul](https://github.com/gao-sun/eul) under the original [MIT license](LICENSE). Thank you to the original author and everyone who contributed code and translations.

<!-- ALL-CONTRIBUTORS-LIST:START - Do not remove or modify this section -->
<!-- prettier-ignore-start -->
<!-- markdownlint-disable -->
<table>
  <tr>
    <td align="center"><a href="https://github.com/XaoflySho"><img src="https://avatars3.githubusercontent.com/u/13835089?v=4?s=48" width="48px;" alt=""/><br /><sub><b>XaoflySho</b></sub></a><br /><a href="https://github.com/gao-sun/eul/commits?author=XaoflySho" title="Code">💻</a></td>
    <td align="center"><a href="https://github.com/akeschmidi"><img src="https://avatars1.githubusercontent.com/u/10963753?v=4?s=48" width="48px;" alt=""/><br /><sub><b>akeschmidi</b></sub></a><br /><a href="#translation-akeschmidi" title="Translation">🌍</a></td>
    <td align="center"><a href="http://artkost.ru/"><img src="https://avatars2.githubusercontent.com/u/62051?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Nikolay Kostyurin</b></sub></a><br /><a href="#translation-JiLiZART" title="Translation">🌍</a></td>
    <td align="center"><a href="http://jesusm.github.io/"><img src="https://avatars3.githubusercontent.com/u/752469?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Jesus</b></sub></a><br /><a href="#translation-JesusM" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/kant"><img src="https://avatars1.githubusercontent.com/u/32717?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Darío Hereñú</b></sub></a><br /><a href="#translation-kant" title="Translation">🌍</a></td>
    <td align="center"><a href="http://opensource.generali-cloud.net/"><img src="https://avatars2.githubusercontent.com/u/25303664?v=4?s=48" width="48px;" alt=""/><br /><sub><b>R. Fuehrer</b></sub></a><br /><a href="#translation-rfuehrer" title="Translation">🌍</a></td>
  </tr>
  <tr>
    <td align="center"><a href="https://github.com/jorgeclaro"><img src="https://avatars2.githubusercontent.com/u/10659042?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Jorge Claro</b></sub></a><br /><a href="#translation-jorgeclaro" title="Translation">🌍</a></td>
    <td align="center"><a href="https://medium.com/@zorig"><img src="https://avatars0.githubusercontent.com/u/1277672?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Zorig</b></sub></a><br /><a href="#translation-Zorig" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/lill74"><img src="https://avatars2.githubusercontent.com/u/12353597?v=4?s=48" width="48px;" alt=""/><br /><sub><b>lill74</b></sub></a><br /><a href="#translation-lill74" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/strafe"><img src="https://avatars0.githubusercontent.com/u/15663890?v=4?s=48" width="48px;" alt=""/><br /><sub><b>strafe</b></sub></a><br /><a href="#translation-strafe" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/AndyH0ng"><img src="https://avatars0.githubusercontent.com/u/60703412?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Andy Hong</b></sub></a><br /><a href="#translation-AndyH0ng" title="Translation">🌍</a></td>
    <td align="center"><a href="https://treastrain.jp/"><img src="https://avatars2.githubusercontent.com/u/13805382?v=4?s=48" width="48px;" alt=""/><br /><sub><b>treastrain / Tanaka Ryoga</b></sub></a><br /><a href="#translation-treastrain" title="Translation">🌍</a></td>
  </tr>
  <tr>
    <td align="center"><a href="https://github.com/baptistecdr"><img src="https://avatars3.githubusercontent.com/u/11665396?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Baptiste C.</b></sub></a><br /><a href="#translation-baptistecdr" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/b3z"><img src="https://avatars2.githubusercontent.com/u/47346598?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Luca</b></sub></a><br /><a href="#translation-b3z" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/40uf411"><img src="https://avatars0.githubusercontent.com/u/29804103?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Ali AOUF &#124; علي عوف</b></sub></a><br /><a href="#translation-40uf411" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/sboh1214"><img src="https://avatars0.githubusercontent.com/u/30364442?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Seungbin Oh</b></sub></a><br /><a href="#translation-sboh1214" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/nrudnyk"><img src="https://avatars.githubusercontent.com/u/20221382?v=4?s=48" width="48px;" alt=""/><br /><sub><b>nrudnyk</b></sub></a><br /><a href="#translation-nrudnyk" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/kawarimidoll"><img src="https://avatars.githubusercontent.com/u/8146876?v=4?s=48" width="48px;" alt=""/><br /><sub><b>カワリミ人形</b></sub></a><br /><a href="https://github.com/gao-sun/eul/commits?author=kawarimidoll" title="Documentation">📖</a></td>
  </tr>
  <tr>
    <td align="center"><a href="https://github.com/ivyjsgit"><img src="https://avatars.githubusercontent.com/u/34287279?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Ivy Jackson</b></sub></a><br /><a href="https://github.com/gao-sun/eul/commits?author=ivyjsgit" title="Code">💻</a></td>
    <td align="center"><a href="https://github.com/J-rg"><img src="https://avatars.githubusercontent.com/u/4042863?v=4?s=48" width="48px;" alt=""/><br /><sub><b>J-rg</b></sub></a><br /><a href="#translation-J-rg" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/jevonmao"><img src="https://avatars.githubusercontent.com/u/64660730?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Jevon Mao</b></sub></a><br /><a href="https://github.com/gao-sun/eul/commits?author=jevonmao" title="Code">💻</a></td>
    <td align="center"><a href="https://github.com/Tekrific"><img src="https://avatars.githubusercontent.com/u/68393566?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Tekrific</b></sub></a><br /><a href="#translation-Tekrific" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/nebeker"><img src="https://avatars.githubusercontent.com/u/8558191?v=4?s=48" width="48px;" alt=""/><br /><sub><b>nebeker</b></sub></a><br /><a href="#translation-nebeker" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/DMNerd"><img src="https://avatars.githubusercontent.com/u/7889445?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Adam</b></sub></a><br /><a href="#translation-DMNerd" title="Translation">🌍</a></td>
  </tr>
  <tr>
    <td align="center"><a href="https://github.com/stosumarte"><img src="https://avatars.githubusercontent.com/u/64950825?v=4?s=48" width="48px;" alt=""/><br /><sub><b>stosumarte</b></sub></a><br /><a href="#translation-stosumarte" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/gnehs"><img src="https://avatars.githubusercontent.com/u/16719720?v=4?s=48" width="48px;" alt=""/><br /><sub><b>gnehs</b></sub></a><br /><a href="#translation-gnehs" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/Animenosekai"><img src="https://avatars.githubusercontent.com/u/40539549?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Animenosekai</b></sub></a><br /><a href="#translation-Animenosekai" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/soewaiyanmyowin"><img src="https://avatars.githubusercontent.com/u/38293630?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Soe Wai Yan Myo Win</b></sub></a><br /><a href="#translation-soewaiyanmyowin" title="Translation">🌍</a></td>
    <td align="center"><a href="http://www.studio83.cz/"><img src="https://avatars.githubusercontent.com/u/9982805?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Vojtěch Kaizr</b></sub></a><br /><a href="#translation-wojtishek" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/thewqer"><img src="https://avatars.githubusercontent.com/u/64782240?v=4?s=48" width="48px;" alt=""/><br /><sub><b>wqer</b></sub></a><br /><a href="#translation-thewqer" title="Translation">🌍</a></td>
  </tr>
  <tr>
    <td align="center"><a href="https://github.com/sn0wmem0ry"><img src="https://avatars.githubusercontent.com/u/84455611?v=4?s=48" width="48px;" alt=""/><br /><sub><b>sn0wmem0ry</b></sub></a><br /><a href="#translation-sn0wmem0ry" title="Translation">🌍</a></td>
    <td align="center"><a href="https://github.com/daimajia"><img src="https://avatars.githubusercontent.com/u/2503423?v=4?s=48" width="48px;" alt=""/><br /><sub><b>代码家</b></sub></a><br /><a href="https://github.com/gao-sun/eul/commits?author=daimajia" title="Code">💻</a></td>
    <td align="center"><a href="https://github.com/bitigchi"><img src="https://avatars.githubusercontent.com/u/2769571?v=4?s=48" width="48px;" alt=""/><br /><sub><b>Emir Sarı</b></sub></a><br /><a href="#translation-bitigchi" title="Translation">🌍</a></td>
  </tr>
</table>

<!-- markdownlint-restore -->
<!-- prettier-ignore-end -->

<!-- ALL-CONTRIBUTORS-LIST:END -->
