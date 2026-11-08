# 液态玻璃效果说明

## 结论

eul 的菜单使用 `NSMenu`。macOS 26+ 的系统菜单窗口本身已经是一个 `NSGlassEffectView`，因此**不能在菜单项里再嵌套 `NSVisualEffectView` 或 `.glassEffect`**：

- 嵌套的模糊/玻璃层无法采样到有意义的背景；
- 实测会退化成平灰、平白块，甚至盖住文字；
- 这相当于 Apple 设计规范里禁止的「glass on glass」。

当前提供两种菜单块样式：

- **通透（clear）**：macOS 26+ 默认。几乎不填充，只保留极细高光边、外轮廓和轻微阴影，让系统菜单自己的 Liquid Glass 直接透出来，最接近原生控件。
- **卡片（card）**：保留半透明底色、顶部 sheen、内侧阴影和更明显的投影，边界更清楚，但透明度会低一些。

两种样式都只使用纯 SwiftUI 覆盖层，不嵌套 `NSVisualEffectView` 或 `.glassEffect`。

## 文件与职责

- `eul/Components/LiquidGlassBackground.swift`
  - `LiquidGlassStyle`：`clear` / `card`，以及按系统版本选择默认值。
  - `LiquidGlassCardBackground`：单张卡片的玻璃外观（两种样式）。
  - `LiquidGlassBackdrop`：菜单内容背后的极淡色调渐变（`clear` 样式下不绘制）。
  - `LiquidGlassPreview`：设置页的实时预览。
  - `.liquidGlassBlock()` / `.liquidGlassBlockWithPreference()`：菜单块使用的入口。
- `eul/Views/Menu/StatusMenuView.swift`
  - 在整个菜单内容后面加 `LiquidGlassBackdrop(style:)`。
- `eul/Store/PreferenceStore.swift`
  - `liquidGlassStyle`：默认在 macOS 26+ 为 `clear`，旧系统为 `card`。
  - `liquidGlassIntensity`：0.2–1.0，默认 0.8。
  - 旧字段 `liquidGlassOpacity` 会自动迁移（旧值是反的）。
- `eul/Views/Preference/PreferenceDisplayView.swift`
  - 「菜单玻璃样式」分段选择、「液态玻璃强度」滑块和实时预览。
- `Resource/*.lproj/Localizable.strings`
  - `ui.liquid_glass_style*`、`ui.liquid_glass_intensity`。

## 调整方法

所有视觉参数集中在 `LiquidGlassCardBackground`：

| 参数 | 位置 | 作用 |
| --- | --- | --- |
| `style` | `.clear` / `.card` | 通透模式或卡片模式 |
| `strength` | `min(max(intensity, 0.2), 1)` | 滑块映射，保证最低也有可见玻璃 |
| clear 高光边 | `clearBody` 的 `AngularGradient` | 通透模式几乎唯一的轮廓线索 |
| clear 外轮廓 | `Color.black.opacity(...)` | 浅色菜单上保证有边界 |
| clear 阴影 | 单个 `.shadow(radius: 8)` | 轻微分离，不压暗背景 |
| card 基础填充 | `glassBody` 的 `LinearGradient` | 透明度越低，系统菜单玻璃越明显 |
| card 顶部 sheen | 第二个 `shape.fill` | 上亮下暗的体积感 |
| card 高光边 | `AngularGradient` + `plusLighter` | 玻璃轮廓最重要的线索 |
| card 内侧阴影 | 最后一个 `shape.stroke` | 卡片厚度 |
| card 外阴影 | 两个 `.shadow(...)` | 与菜单背景分离 |

`clear` 模式不要加填充或内侧阴影，否则会立刻退回「磨砂卡片」的观感。`card` 模式不要加整体 `.blur()`，会把高光边和文字一起糊掉。

## 为什么不用 NSGlassEffectView / glassEffect

- `NSMenu` 的 content view 已经是系统玻璃，嵌套玻璃不会产生第二层折射。
- 菜单项尺寸有限，原生玻璃的 tint/圆角/内容视图约束反而更难控制。
- 纯 SwiftUI 覆盖层在 macOS 12–27 上表现一致，不依赖私有 API。

## 参考

- [metneo/LiquidGlass](https://github.com/metneo/LiquidGlass)：macOS 12+ 的纯 SwiftUI 玻璃 fallback，高光边/阴影配方。
- [SohrabZ/swiftui-macos-app](https://github.com/SohrabZ/swiftui-macos-app)：原生玻璃只放在有背景的窗口层级，并用渐变 backdrop 衬托。
- [cmux WindowGlassEffect.swift](https://github.com/manaflow-ai/cmux/blob/3350c9e24fc2c6394e584f167631944cd5476f2f/Sources/Windowing/WindowGlassEffect.swift)：`NSGlassEffectView` 的窗口级封装与旧系统回退。
- [OskarGroth/MaterialView](https://github.com/OskarGroth/MaterialView)：可调模糊的替代方案，但依赖私有 `CABackdropLayer`/`CAFilter`，不采用。
- Apple：[NSGlassEffectView](https://developer.apple.com/documentation/AppKit/NSGlassEffectView)、[glassEffect(in:)](https://developer.apple.com/documentation/SwiftUI/View/glassEffect(_:in:))。

## 验证

1. 构建并运行，切换浅色/深色，打开菜单检查每个块。
2. 在设置页切换「通透 / 卡片」，确认菜单立即使用对应样式。
3. 拖动「液态玻璃强度」滑块，确认高光边和阴影强度变化。
4. 开启系统「减少透明度」，卡片应变为不透明、无高光。
5. 重启应用，确认样式和强度保留；旧版本设置能迁移。

如果以后需要真正的透镜/折射效果，必须把菜单从 `NSMenu` 换成自定义 `NSPopover` 或 `NSPanel`，让整个面板成为唯一的玻璃表面；这属于单独的架构改动，不在当前实现范围内。
