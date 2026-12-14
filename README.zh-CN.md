<p align="center">
  <img src="Resource/Assets.xcassets/AppIcon.appiconset/eul@128px.png" width="80" alt="eul 图标">
</p>
<h1 align="center">eul</h1>
<p align="center">
  <strong>在 Mac 菜单栏看读数，点一下看趋势和活跃进程。</strong><br>
  macOS 12 及以上 · Apple Silicon 与 Intel · SwiftUI
</p>
<p align="center">
  <a href="https://github.com/20suiWXJB/eul/releases/latest"><strong>下载最新版 DMG</strong></a> ·
  <a href="https://github.com/20suiWXJB/eul/releases">版本记录</a> ·
  <a href="README.md">English</a>
</p>

![eul 深色下拉面板和 CPU、内存、网络、电池小组件的示例数据预览](docs/images/panel-zh-CN.webp)

<p align="center"><sub>下拉面板与四款小组件 · 使用示例数据渲染</sub></p>

## 安装与更新

1. 打开[最新发布页](https://github.com/20suiWXJB/eul/releases/latest)，在 **Assets** 中下载 `.dmg`。Apple Silicon 和 Intel 使用同一个安装包。
2. 如果 eul 正在运行，先退出。打开 DMG，将 `eul.app` 拖入「应用程序」，升级时选择替换。
3. 从「应用程序」启动 eul。点击菜单栏读数打开面板，再点右上角的齿轮进入「偏好设置」。

**更新方式：** 在「偏好设置 → 关于」中点击「检查更新」。eul 可以在状态栏提示新版本，不会自动替换应用。更新时重复上述安装步骤即可。

> 当前版本采用临时签名（ad-hoc），未经 Apple 公证。本分支沿用原版的应用标识，不能与原版并装。原版的 Homebrew Cask 和 App Store 页面不分发本分支。

<details>
<summary>如何校验下载的 DMG？</summary>

从同一发布页下载配套的 `.dmg.sha256` 文件，与 DMG 放在同一目录。在该目录打开终端，运行以下命令（以 1.6.8 为例，其他版本请替换文件名）：

```sh
shasum -a 256 -c eul-1.6.8.dmg.sha256
```

看到 `eul-1.6.8.dmg: OK` 表示文件校验通过。

</details>

## 把常看的数据留在菜单栏

你可以只在菜单栏显示 CPU 占用和上下行网速，把内存、GPU 和电池留在下拉面板。想知道哪个应用在下载？先在「偏好设置 → 下拉面板」开启「展示网络活跃进程」，再展开面板中的「网络 → 活跃进程」。

| 想做什么 | 在「偏好设置」中操作 |
| --- | --- |
| 给菜单栏腾出空间 | **状态栏** → 选择显示的组件，调整文字排列或隐藏单位。 |
| 查看占用最高的进程 | **下拉面板** → 添加 CPU、内存或网络模块，开启对应的活跃进程列表。 |
| 调整面板大小和可读性 | **外观** → 选择紧凑、标准或宽松，调整模块对比度和动效。信息密度不影响状态栏布局。 |
| 调整采样间隔 | **刷新频率** → 为 SMC 和网络分别选择 1、3 或 5 秒。 |
| 登录后自动运行 | **通用** → 开启登录时启动，也可在这里切换语言和温度单位。 |

面板还可显示磁盘空间、风扇转速、电池健康度和蓝牙设备电量。温度、风扇和电量读数取决于设备支持情况。硬件功能已在 Apple M4 Pro 上实测，其他机型尚未逐一验证。

macOS 26 及以上使用原生液态玻璃，较早系统使用模糊背景。开启系统的「减少透明度」后，面板改用不透明背景。

<details>
<summary>界面语言</summary>

简体中文、繁體中文、English、العربية、Čeština、Deutsch、Español、Français、Magyar、Italiano、日本語、한국어、Монгол、မြန်မာဘာသာ、Português、Русский、ไทย、Türkçe、Українська。

</details>

## 小组件没有数据？

在系统的小组件图库中搜索 **eul**，可添加 CPU、内存、网络和电池小组件。**请保持 eul 主程序运行**，它负责采集数据。小组件何时刷新由 macOS 决定，不跟随菜单栏的秒级采样间隔。

| 小组件显示 | 含义 |
| --- | --- |
| 正在等待 eul 数据… | 尚未收到首次采样结果，先确认菜单栏对应读数正常。 |
| eul 数据不可用 | 当前没有有效读数，先检查主程序中对应模块是否有数据。 |
| 读数变淡，底部出现时间 | 距上次采样已满 60 秒，显示的是上次采样的值和时间。 |
| eul 数据已过期 | 已有 5 分钟没有新样本，旧读数不再显示。 |

如果升级后菜单栏正常、小组件却一直没有数据，先确认运行的是 `/Applications/eul.app`，而不是 DMG 或开发目录里的副本。

<details>
<summary>只重新加载受影响的小组件</summary>

在「活动监视器」中找到对应的 `CpuWidgetExtension`、`MemoryWidgetExtension`、`NetworkWidgetExtension` 或 `BatteryWidgetExtension`。双击进程，在「打开的文件和端口」中确认可执行文件位于 `/Applications/eul.app/Contents/PlugIns/` 下。仅退出已确认的对应扩展，让 macOS 按需重新加载，无需重置系统缓存。

</details>

## 从源码构建

完成 [Xcode 环境配置](DEVELOPMENT.md) 后，在仓库根目录运行回归检查并构建通用安装包：

```sh
/usr/bin/python3 Tests/run-regressions.py
bash Scripts/build-dmg.sh
```

DMG 和 SHA256 校验文件输出到 `dist/`。参阅[面板设计与验证](LIQUID_GLASS_GUIDE.md)和[变更日志](CHANGELOG.md)。

<details>
<summary>分支与发布约定</summary>

`origin` 指向本仓库，`upstream` 可指向 `gao-sun/eul`。在功能分支上开发，验证通过后合并到 `master`。CI 工作流包含回归检查、DMG 构建和产物上传。发布时，主程序与四个小组件的版本号和构建号须一致；使用与应用版本匹配的 `v` 前缀标签，附上 DMG 和 SHA256 文件。

</details>

## 致谢与许可

本分支基于 [gao-sun/eul](https://github.com/gao-sun/eul)，由 [20suiWXJB](https://github.com/20suiWXJB) 独立维护，沿用 [MIT 许可证](LICENSE)。感谢原作者及[所有贡献者](README.md#contributors)。
