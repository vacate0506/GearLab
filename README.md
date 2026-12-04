# GearLab 器材研究所

> 把照片装进相机里，把 EXIF 印在光影下，把故事拼成画册。

GearLab 是一款本地运行的摄影作品排版工具，提供 **Windows** 与 **Android** 双端版本。所有照片读取、排版渲染与导出均在设备本地离线完成，不上传原片、无需注册账号（仅在手动点击「检查更新」时访问 GitHub Releases 获取最新版本信息）。

如果觉得 GearLab 不错，欢迎到 GitHub 点个 ⭐ **Star** 支持一下：https://github.com/vacate0506/GearLab

---

## 三大创作模式一览

- **机身排版（数码 + 胶片）**：内置 **49 款透明底机身模板**（41 款数码背部机身 + 8 款经典 35mm 胶片正面机身），生成上下严格 1:1 的「器材 + 成片」海报——数码机身自动把照片嵌进后背屏幕，胶片机身纯净呈现经典正面外观，下方完整保留原片不裁切、不拉伸。
- **照片水印（印框 / EXIF）**：自动解析照片 EXIF（机身型号、镜头、焦距、光圈、快门、ISO、拍摄日期），支持 5 项字段独立开关与自由排序、自定义字体颜色与色号显示、毛玻璃模糊与纯色画廊印框、8 种画幅比例、圆角与阴影调节，横竖图均可优雅成片。
- **多图拼图**：内置 **9 套精选模板**（九宫格白底默认、编号九宫格、四宫格、六宫格、电影三联、竖拼/横拼长图、左右/上下对比），支持拖拽调整照片顺序、画幅/外边距/图距/圆角/背景色与顶部标题自定义，横竖混排不裁切长图。

---

## 软件界面预览

### Windows 桌面端（三栏工作台）

<table>
  <tr>
    <td width="33%" align="center"><img src="docs/examples/ui-windows-camera.jpg" alt="Windows 机身模式界面" /><br /><sub><b>机身模式</b>（横图 + Nikon Z5II）</sub></td>
    <td width="33%" align="center"><img src="docs/examples/ui-windows-watermark.jpg" alt="Windows 水印模式界面" /><br /><sub><b>水印模式</b>（毛玻璃模糊 + EXIF 字段排序）</sub></td>
    <td width="33%" align="center"><img src="docs/examples/ui-windows-collage.jpg" alt="Windows 拼图模式界面" /><br /><sub><b>拼图模式</b>（九宫格 + 左侧拖拽调序）</sub></td>
  </tr>
</table>

### Android 移动端（全屏舞台 + 底部抽屉）

<table>
  <tr>
    <td width="33%" align="center"><img src="docs/examples/ui-android-camera.jpg" alt="Android 机身模式界面" /><br /><sub><b>机身模式</b>（横图 + Leica M6 胶片）</sub></td>
    <td width="33%" align="center"><img src="docs/examples/ui-android-watermark.jpg" alt="Android 水印模式界面" /><br /><sub><b>水印模式</b>（竖图毛玻璃 + 背景抽屉）</sub></td>
    <td width="33%" align="center"><img src="docs/examples/ui-android-collage.jpg" alt="Android 拼图模式界面" /><br /><sub><b>拼图模式</b>（九宫格 + 底部横滑拖拽条）</sub></td>
  </tr>
</table>

---

## 作品示例

### 1. 机身排版（数码背部 + 胶片正面）

<table>
  <tr>
    <td width="25%" align="center"><img src="docs/examples/camera-digital-GRIV.jpg" alt="Lumix S1M2 数码机身示例" /><br /><sub><b>RICOH GRIV</b></sub></td>
    <td width="25%" align="center"><img src="docs/examples/camera-digital-nikon-z5ii.jpg" alt="Nikon Z5II 数码机身示例" /><br /><sub><b>Nikon Z5II</b></sub></td>
    <td width="25%" align="center"><img src="docs/examples/camera-film-nikon-fm2.jpg" alt="Nikon FM2 胶片机身示例" /><br /><sub><b>Nikon FM2</b></sub></td>
  </tr>
</table>

### 2. 照片水印（横竖图 · 毛玻璃模糊 / 纯色画廊印框）

<table>
  <tr>
    <td width="40%" align="center"><img src="docs/examples/watermark-landscape-blur.jpg" alt="横图毛玻璃水印示例" /><br /><sub><b>横图 · 毛玻璃模糊 + EXIF</b></sub></td>
    <td width="30%" align="center"><img src="docs/examples/watermark-portrait-blur.jpg" alt="竖图毛玻璃水印示例" /><br /><sub><b>竖图 · 毛玻璃模糊</b></sub></td>
    <td width="30%" align="center"><img src="docs/examples/watermark-portrait-solid.jpg" alt="竖图纯色印框示例" /><br /><sub><b>竖图 · 暖白画廊印框</b></sub></td>
  </tr>
</table>

### 3. 多图拼图（横竖混排 · 网格 / 三联 / 横拼长图）

<table>
  <tr>
    <td width="33%" align="center"><img src="docs/examples/collage-grid9.jpg" alt="九宫格拼图示例" /><br /><sub><b>九宫格（默认白底）</b></sub></td>
    <td width="33%" align="center"><img src="docs/examples/collage-grid9-numbered.jpg" alt="编号九宫格示例" /><br /><sub><b>编号九宫格（01–09 + 标题）</b></sub></td>
    <td width="33%" align="center"><img src="docs/examples/collage-triptych.jpg" alt="电影三联拼图示例" /><br /><sub><b>电影三联</b></sub></td>
  </tr>
  <tr>
    <td colspan="3" align="center"><img src="docs/examples/collage-long-horizontal.jpg" alt="横拼长图示例" /><br /><sub><b>横拼长图（横竖混排完整零裁切）</b></sub></td>
  </tr>
</table>

### 4. 48 款内置相机模板阵容

![48 款内置相机模板阵容](docs/examples/camera-lineup.jpg)

---

## 下载安装

前往 [GitHub Releases](https://github.com/vacate0506/GearLab/releases) 获取最新安装包，或直接在应用内 **偏好设置 → 检查更新** 一键检测新版本：

- **Windows**：`GearLab-Windows-<version>.zip` — 解压即用（`gearlab.exe` 位于根目录），无需安装。
- **Android**：`GearLab-Android-<version>.apk` — 支持 Android 7.0（API 24）及以上。

---

## 核心功能详解

### 机身排版模式（49 款模板）
- **41 款数码背部机身**：覆盖 Ricoh（GR IV）、Fujifilm（X100VI / X-M5 / X-T5 / X-T50 / X-E5 / X-H2 / X-H2S / X-S10 / X-S20 / X-T30 III / GFX100 II / GFX100RF）、Nikon（Z5II / Z5II C / Z6III / Z8 / Z9 / ZR / Z30 / Z50II / Zf / Zfc）、Sony（α7C II 黑/银 / ZV-E10 / α7 IV / α6700）、Lumix（S9 黑/银 / S5 / S5II / S1R2 / S1M2）、Canon（EOS 6D / R5 / R5 Mark II / R6 Mark III / R6 V / R8 / R8 Mark II）。
- **8 款经典 35mm 胶片正面机身**：Canon AE-1、Contax T2、Nikon F3 HP、Leica M6、Nikon FM2、Olympus OM-1、Nikon FE、Nikon F80。
- **高效选机体验**：支持数码 / 胶片分类筛选、品牌分组、中英文模糊搜索、收藏与最近使用；Android 端采用「左品牌竖栏 + 右侧 2 列大图网格」底部抽屉，大拇指直达不截断。

### 照片水印模式
- **EXIF 自动识别与排序**：导入 JPG / TIFF 自动读取机型、拍摄参数、镜头与日期；支持独立开关、上下排序与自定义文字。
- **精致视觉控制**：毛玻璃模糊强度、纯色印框色板 + HSV 拾色器、字体颜色/等效 35mm 焦距/字号/粗斜体、主图占比（72%–96%）、圆角与阴影均可实时预览。

### 多图拼图模式
- **9 套杂志感模板**：九宫格（白底 1:1 默认）、编号九宫格（01–09）、四宫格、六宫格、电影三联、竖拼长图、横拼长图、左右对比、上下对比（Before / After 角标默认关闭，可按需开启）。
- **直观拖拽排序与缩放预览**：Windows 左侧照片库支持 `⋮⋮` 六点抓手直接拖拽调序；Android 底部「照片」抽屉采用紧凑横滑大图条拖拽排序，释放上方九宫格视野；预览舞台支持滚轮 / 双指缩放拖动查看长图细节。

### 极速原生导出与稳定性
- **流式原生 JPG 编码**：输出尺寸支持 `1440`（2K）、`2160`（超清，默认）与 `4096`（4K），默认 JPG 画质 90，自动记忆上次导出选项。
  - Windows 采用原生 WIC 64 行流式编码，Android 采用原生 `Bitmap.compress`（libjpeg-turbo）64 行流式编码，大幅降低内存峰值与导出耗时。
- **串行队列 + 中断导出**：批量导出严格逐张串行处理并即时释放 GPU 纹理与缓冲区，支持导出过程中随时点击「中断导出」并保留已完成的作品。
- **Android 秒开启动**：先渲染主界面、优先解码当前机型，其余机身素材与历史照片库在后台渐进加载，消除冷启动白屏等待。
- **应用内更新与开源支持**：偏好设置内提供当前版本显示、GitHub 仓库直达与一键「检查更新」。

---

## 源码构建与一键打包

Flutter 工程位于 [`flutter_app/`](flutter_app/)。

环境要求：

- Flutter 3.50+ / Dart 3.14+
- Windows：Visual Studio 2022（C++ 桌面开发工具链）
- Android：Android SDK 36、JDK 17+

### 一键打包（推荐）

在仓库根目录执行 [`scripts/package.ps1`](scripts/package.ps1)，自动完成 `flutter pub get`、静态检查、全量测试、Windows + Android Release 构建，并输出到根目录 `dist/` 及生成 `SHA256SUMS.txt`：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\package.ps1
```

常用参数：

- `-Only windows` / `-Only android`：仅构建指定平台（保留另一平台的已打包产物并更新 `SHA256SUMS.txt`）
- `-NoAnalyze` / `-NoTest`：跳过静态检查或单元测试
- `-Clean`：构建前执行 `flutter clean`
- `-RequireReleaseSigning`：Android 正式发版时强制校验签名配置，防止误打 debug 签名包
- `-RequireCleanGit`：要求 Git 工作区无未提交改动才允许打包
- `-CheckOnly`：仅执行前置环境、版本号与签名校验，不触发实际构建
- `-Out <目录>`：自定义产物输出目录（默认为根目录 `dist/`）

### 手动构建

```powershell
cd flutter_app
flutter pub get
flutter build windows --release
flutter build apk --release
```

## 目录结构

```text
GearLab/
  flutter_app/          Flutter 双端源码、49 款相机模板（41 数码 + 8 胶片）、水印/拼图与测试
  scripts/              一键打包脚本 (package.ps1)
  docs/examples/        双端界面截图、示例作品图与 48 款机身阵容图
  dist/                 构建产物（Windows ZIP、Android APK、SHA256SUMS.txt）
  README.md
  LICENSES.md
```

## 开源与授权

- 项目地址：https://github.com/vacate0506/GearLab
- 如果 GearLab 对你有帮助，欢迎点一个 ⭐ **Star** 或提交 Issue / PR 一起完善！
- 相机模板来自公开/用户素材，相关品牌商标归各自权利人所有。应用代码与图标授权说明见 [`LICENSES.md`](LICENSES.md)。
