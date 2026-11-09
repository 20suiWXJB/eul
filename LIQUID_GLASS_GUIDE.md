# 液态玻璃菜单说明

## 架构

状态栏菜单已经从 `NSMenu` 换成自定义 `NSPanel`，整个面板是一层真正的系统玻璃：

- `StatusBarMenuPanel`：无边框面板，`canBecomeKey`。
- `LiquidGlassPanelView`：面板内容容器。
  - macOS 26+：`NSGlassEffectView` 作为面板背景，SwiftUI 菜单放在它的 `contentView` 里。
  - macOS 12–25：`NSVisualEffectView`（`.popover` + `.behindWindow`）作为真实背景模糊。
  - 开启「减少透明度」时：不透明窗口背景。
- 菜单内容本身保持透明，不再自己绘制一层“假玻璃”；面板只有一个玻璃表面，所以能看到桌面/窗口的真实模糊和折射。
- 面板圆角 16，使用 `NSPanel.hasShadow` 提供系统投影。

## 交互

- 点击状态栏图标：打开/关闭面板。
- 点击面板外部、按 Esc、切换到其他 App：关闭面板。
- 设置页/退出/结束进程等动作：通过 `.StatusBarMenuShouldClose` 通知关闭面板。
- `SharedStore.ui.menuOpened` 在打开/关闭时更新，CPU/内存/网络 Top 列表的加载逻辑不变。

## 菜单块样式

面板是玻璃，菜单块只是玻璃上的内容。设置页仍可切换：

- **通透（clear）**：macOS 26+ 默认。几乎不填充，只留高光边、细轮廓和轻阴影。
- **卡片（card）**：半透明填色、顶部 sheen、内侧阴影和更明显投影。

参数集中在 `LiquidGlassCardBackground`：`clearBody` / `glassBody`。

## 文件

- `eul/StatusBar/StatusBarItem.swift`：状态栏项、面板创建/定位/关闭、事件处理。
- `eul/StatusBar/StatusBarMenuHostingView.swift`：`StatusBarMenuPanel`、`LiquidGlassPanelView`、状态栏点击 hosting view。
- `eul/Components/LiquidGlassBackground.swift`：菜单块样式、预览。
- `eul/Views/Menu/StatusMenuView.swift`：菜单内容；`LiquidGlassBackdrop` 在通透样式下不绘制。
- `eul/Store/PreferenceStore.swift`：`liquidGlassStyle` / `liquidGlassIntensity`。
- `eul/Views/Preference/PreferenceDisplayView.swift`：样式选择、强度滑块和预览。

## 验证

1. 退出旧版 eul，运行 Debug 构建；点击状态栏图标应打开/关闭面板。
2. 点击面板外部、按 Esc，面板应关闭。
3. 在面板中点 Preferences，面板关闭并打开设置窗口。
4. 切换浅色/深色，观察面板背景是否跟随桌面模糊；切换「通透 / 卡片」。
5. 开启系统「减少透明度」，面板应变成不透明背景。
6. 重启应用，确认样式和强度保留。

## 参考

- [metneo/LiquidGlass](https://github.com/metneo/LiquidGlass)：纯 SwiftUI 玻璃 fallback 的高光边/阴影配方。
- [SohrabZ/swiftui-macos-app](https://github.com/SohrabZ/swiftui-macos-app)：窗口级原生玻璃 + 渐变背景衬托。
- [cmux WindowGlassEffect.swift](https://github.com/manaflow-ai/cmux/blob/3350c9e24fc2c6394e584f167631944cd5476f2f/Sources/Windowing/WindowGlassEffect.swift)：`NSGlassEffectView` 的窗口级封装与旧系统回退。
- [OskarGroth/MaterialView](https://github.com/OskarGroth/MaterialView)：可调模糊的替代方案，但依赖私有 `CABackdropLayer`/`CAFilter`，不采用。
- Apple：[NSGlassEffectView](https://developer.apple.com/documentation/AppKit/NSGlassEffectView)、[glassEffect(in:)](https://developer.apple.com/documentation/SwiftUI/View/glassEffect(_:in:))。
