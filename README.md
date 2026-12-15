# GearLab 器材研究所

**中文** | [English](README_EN.md)

> 把照片装进相机里，把 EXIF 印在光影下，把故事拼成画册。

GearLab 是一款本地运行的摄影作品排版工具，提供 **Windows**、**macOS** 与 **Android** 多端版本。所有照片读取、排版渲染与导出均在设备本地离线完成，不上传原片、无需注册账号（仅在手动检查更新或每天首次打开应用时的轻量版本检测访问 GitHub Releases）。

如果觉得 GearLab 不错，欢迎到 GitHub 点个 ⭐ **Star** 支持一下：https://github.com/vacate0506/GearLab

---

## 四大创作模式一览

- **机身排版（数码 + 胶片 + 自定义）**：内置 **164 款高清透明底机身模板**（148 款数码机身 + 16 款经典胶片正面机身），并支持**上传自定义相机/无人机模板**（含规格提示、可选自动去白底与可视化 8 手柄屏幕框选）及「图文拼排」/「仅显示相机」（自动沿用当前图文拼排的横/竖机身方向）；横图与竖图各支持 **4 档预设版面**，标题/拍摄参数/镜头/拍摄时间/地点支持拖拽排序与加粗/斜体排版，支持纯色/吸管取色、毛玻璃模糊与自定义背景图，成片完整不裁切、不拉伸。
- **印框水印（居中 / 左右分栏）**：自动解析照片 EXIF 并支持**逐项在线编辑、拖拽排序与一键还原**，提供毛玻璃模糊与纯色画廊印框、精选复古字体与本地 TTF/OTF 字体导入。
- **胶卷片边 & 日期后背**：独立顶级模式，遵循 ISO 1007/732 比例与双轨 DX 条码，内置 **25 款经典正片/负片/黑白胶卷**、4 种画幅（135 / 半格 / XPan / 120）、片窗内拖拽取景、暗房灰雾/漏光调节，以及**石英日期后背**（LCD / LED 点阵 + 独立拍摄数据片间印字）。
- **多图拼图 & 社交切图**：内置 **9 套多图拼图模板**（九宫格、编号九宫格、四宫格、六宫格、电影三联、竖拼/横拼长图、左右/上下对比，支持自定义 Before/After 标识）与 **3 套单图社交切图模板**（九宫格切图 3×3、三联横切 1×3、四宫格切图 2×2，无缝导出多张独立 JPG），支持**画布内单格构图拖拽微调与双击复位**、切换模板智能保留自定义样式与一键恢复默认；**Android 端原生支持实况图（Motion Photo / Live Photo）拼图与动态社交切图**。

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
    <td width="33%" align="center"><img src="docs/examples/ui-android-collage.jpg" alt="Android 拼图模式界面" /><br /><sub><b>拼图模式</b>（九宫格 + 3 列印样网格）</sub></td>
  </tr>
</table>

---

## 作品示例

### 1. 机身排版（数码背部 + 竖图分栏 + 胶片正面）

<table>
  <tr>
    <td width="25%" align="center"><img src="docs/examples/camera-digital-GRIV.jpg" alt="Ricoh GR IV 毛玻璃数码机身示例" /><br /><sub><b>RICOH GR IV</b>（毛玻璃 + EXIF）</sub></td>
    <td width="25%" align="center"><img src="docs/examples/camera-digital-nikon-z5ii.jpg" alt="Nikon Z5II 数码机身示例" /><br /><sub><b>Nikon Z5II</b>（纯色 + EXIF）</sub></td>
    <td width="25%" align="center"><img src="docs/examples/camera-digital-portrait.jpg" alt="Lumix GM1 橙色竖图左右分栏示例" /><br /><sub><b>LUMIX GM1 橙</b>（竖图左右分栏）</sub></td>
    <td width="25%" align="center"><img src="docs/examples/camera-film-nikon-fm2.jpg" alt="Nikon FM2 胶片机身示例" /><br /><sub><b>Nikon FM2</b>（胶片 + 复古衬线）</sub></td>
  </tr>
</table>

### 2. 照片水印（毛玻璃模糊 / 画廊印框 / 胶卷片边 + 日期后背）

<table>
  <tr>
    <td width="28%" align="center"><img src="docs/examples/watermark-landscape-blur.jpg" alt="横图毛玻璃水印示例" /><br /><sub><b>横图 · 毛玻璃模糊 + EXIF</b></sub></td>
    <td width="22%" align="center"><img src="docs/examples/watermark-portrait-blur.jpg" alt="竖图毛玻璃水印示例" /><br /><sub><b>竖图 · 毛玻璃模糊</b></sub></td>
    <td width="22%" align="center"><img src="docs/examples/watermark-portrait-solid.jpg" alt="竖图纯色印框示例" /><br /><sub><b>竖图 · 暖白画廊印框</b></sub></td>
    <td width="28%" align="center"><img src="docs/examples/watermark-film-edge.jpg" alt="CineStill 800T 胶卷片边与日期后背示例" /><br /><sub><b>胶卷片边 · CineStill 800T + 日期后背</b></sub></td>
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

### 4. 内置相机模板阵容（164 款 · 148 数码 + 16 经典胶片）

![内置相机模板阵容（164 款）](docs/examples/camera-lineup.jpg)

---

## 下载安装

前往 [GitHub Releases](https://github.com/vacate0506/GearLab/releases) 获取最新安装包，或直接在应用内 **偏好设置 → 检查更新** 一键检测新版本：

- **Windows**：`GearLab-Windows-<version>.zip` — 解压即用（`gearlab.exe` 位于根目录），无需安装。
- **macOS**：`GearLab-macOS-<version>.dmg` — Apple Silicon / Universal 原生应用安装包。
- **Android**：`GearLab-Android-<version>.apk` — 支持 Android 7.0（API 24）及以上。

---

## 核心功能详解

### 机身排版模式（164 款模板 + 自定义上传）
- **148 款数码机身**：覆盖 Ricoh（GR IV / GR IIIx / GX100）、Fujifilm（X100VI / X-M5 / X-T3 / X-T4 黑/银 / X-T5 黑/银 / X-T6 黑/银 / X-T50 / X-E1 / X-E5 / X-H2 / X-H2S / X-S10 / X-S20 / X-T30 III 黑/银 / GFX100 II / GFX100RF）、Nikon（Z5 / Z5II / Z5IIC / Z6 / Z6II / Z6III / Z7II / Z8 / Z9 / ZR / Z30 / Z50 / Z50II / Z70 / Zf 银/黑 / Zfc / D3 / D80 / D90 / D610 / D700 / D7000 / D7100 / D7200 / D750 / D800 / D810 / D850）、Sony（α1 II / α7 / α7 II / α7C / α7C II 黑/银 / ZV-E10 黑/白 / ZV-E10 II / α7 IV / α7 V / α7R / α7R II / α7R III / α7R IV / α7R V / α7R VI / α6000 / α6400 / α6700 / NEX-7 / FX30 / DSC-RX100M7）、Lumix（S9 黑/银/绿 / S5 / S5M2 / S5M2X / S1RM2 / S1M2 / S1H / G9II / GH5 / GH5S / GH5II / GH6 / GH7 / GM1 黑/银/橙）、Canon（EOS-1D X Mark III / 5D Mark II / 5D Mark III / 5D Mark IV / 6D / 7D / 60D / 90D / M6 / R5 / R5 Mark II / R5 C / R6 / R6 Mark II / R6 Mark III / R6 V / R7 / R8 / R8 Mark II / R10 / R50 V 黑/白 / R100 / RP / PowerShot V1 / PowerShot SX220 HS）、Leica（CL / D-Lux 8 黑/银 / D-Lux Typ 109 / M Typ 240 黑/银 / M11 / Q3 / T / TL）、Hasselblad（907X / X1D II 50C / X2D 100C / X2D II 100C）、Olympus（OM-D E-M1 Mark II / E-M1 Mark III / E-M1X / E-M5 Mark II 银/黑）、OM System（OM-1 / OM-3 / OM-5 / Tough TG-7 黑/红）、Sigma（fp / fp II）、DJI（Osmo Pocket 3 / Osmo Pocket 4 / Osmo Pocket 4 Pro）。
- **16 款经典胶片正面机身**：Canon AE-1、Canon EOS 3、Contax G1、Contax T2、Nikon F3 HP、Leica M6、Nikon FM2、Olympus OM-1、Olympus 35 RC、Olympus μ[mju:]-II、Nikon FE、Nikon F80、Pentax 17、Rollei 35AF、Hasselblad 500C/M、Minolta X-700。
- **自定义模板与横/竖版零裁切构图**：支持在「自定义」分类中上传个人相机/无人机模板图片（附规格提示、可选自动去除纯白背景、可视化 8 手柄屏幕框选与 `2×` 放大微调、无屏模式切换）；横图与竖图各提供 4 档零裁切版面预设，切入「仅显示相机」时自动保持与当前图文拼排一致的横/竖屏机身方向，竖长机身（如 Osmo Pocket）竖图分栏自动保持直立；相机背景支持纯色（桌面端悬停/点选吸管，Android/触控端配备**全舞台防遮挡虚拟触控板 + 7×7 光学像素放大镜 + 方向键微调**）、可调强度**毛玻璃模糊**以及**自定义背景图片**。
- **高效选机体验**：支持数码 / 胶片 / 自定义（后续有无人机入库时自动显示无人机分类）短标签筛选、品牌分组、中英文及型号别名模糊搜索、多配色徽标（黑/银/白/绿/橙/红）、收藏与最近使用；Android 端采用「左品牌竖栏 + 右侧 2 列大图网格」底部抽屉。

### 印框水印模式（居中 / 左右分栏）
- **EXIF 自动识别与在线编辑**：导入 JPG / TIFF 自动读取机型、拍摄参数、镜头与日期；支持逐项在线修改、单键恢复原图 EXIF、独立开关与拖拽排序，以及跨照片同步的自定义签名文字。
- **居中 / 左右分栏与精选字体**：内置 8 套字体（系统、Montserrat、Lora、JetBrains Mono，以及打字机 Courier Prime、复古画册 Playfair Display、手写签名 Caveat、机械等宽 Space Mono）并支持**导入本地 TTF/OTF 字体**，桌面端支持右侧锚定悬停实时预览，移动端采用原生底部抽屉。

### 胶卷片边 & 日期后背模式
- **25 款经典胶卷与 4 种画幅**：独立顶级模式，遵循 ISO 1007/732 比例与双轨 DX 条码，内置 **25 款正片/负片/黑白胶卷**、135 / 半格 / XPan / 120 四种画幅、白底/黑底齿孔、片窗内拖拽取景与边缘灰雾/片轴漏光暗房质感。
- **石英日期后背**：支持经典 7 段数码管（LCD）与 LED 点阵字形、画面内四角或片间印字、以及独立的「拍摄数据」片间印字开关。

### 多图拼图 & 社交切图模式
- **9 套多图拼图模板**：九宫格（白底 1:1 默认，紧凑边距 `1%` / 间距 `0.5%`）、编号九宫格（01–09）、四宫格、六宫格、电影三联、竖拼长图、横拼长图、左右对比、上下对比（支持开关并自定义 Before / After 标识文案）；切换同类模板自动保留用户调整过的底色、圆角与间距，并提供「恢复默认」一键还原。
- **3 套单图社交切图模板**：九宫格切图（3×3）、三联横切（1×3）、四宫格切图（2×2），舞台自带光学切线与 `01–09` 编号预览，一键无缝导出多张独立 JPG。
- **Android 实况图拼图与动态切图（Motion Photo / Live Photo）**：支持导入手机实况照片进行多图动静混排拼图及单图 3×3 / 1×3 / 2×2 动态社交切图；舞台内置「预览实况」按钮（首帧就绪后同步单次播放），导出默认静音并支持开启保留首张实况原声，基于 AndroidX Media3 硬件 GPU 分批合成并封装为标准 Google Motion Photo 1.0（`MVIMG_*.jpg`）。
- **单格构图拖拽微调 & 排序预览**：网格拼图与社交切图支持直接在画布内拖动调整构图焦点、双击复位或一键复位全部；照片库张数超过模板槽位时点击任意照片即从该张顺取拼图；长图模式支持滚轮 / 双指缩放拖动查看细节；桌面端与 Android 端均支持直观拖拽调整拼图顺序。
- **桌面端键盘快捷键**：`Ctrl/Cmd+O` 导入照片、`Ctrl/Cmd+E` 打开导出、`Ctrl/Cmd+S` 立即保存、`Ctrl/Cmd+Z` 撤销样式/EXIF/删除/重置/同步全部、`Ctrl+Y` / `Ctrl/Cmd+Shift+Z` 重做、`Cmd+,`（macOS）偏好设置、`←` / `→` 切换照片或移动拼图起点、`Delete` / `Backspace` 移除当前照片（5 秒撤销窗口）。

### 极速原生导出与低内存稳定性
- **流式原生 JPG 编码**：输出尺寸支持 `1440`（2K）、`2160`（超清，默认）与 `4096`（4K），默认 JPG 画质 90，自动记忆上次导出选项。
  - Windows 采用原生 WIC 64 行流式编码，macOS 采用原生 ImageIO 编码，Android 采用 64 行分条载入 + 原生 `Bitmap.compress`（libjpeg-turbo）编码，有效降低导出耗时与中间拷贝开销。
- **按需解码与 LRU 显存控制**：相机机身与高分辨率照片均采用轻量缩略图 + LRU 按需全分辨率解码机制，冷启动秒开且长时间使用显存占用受控；机身素材采用高画质透明 WebP（`q95` + 无损 Alpha，`≤960px`）打包，内置字体按摄影常用字符集子集化，兼顾高保真与精简包体。
- **串行队列 + 中断导出**：批量导出与多张切图严格逐张串行处理并即时释放 GPU 纹理与缓冲区，支持导出过程中随时点击「中断导出」并保留已完成的作品。
- **应用内更新与开源支持**：偏好设置内提供当前版本显示、GitHub 仓库直达与一键「检查更新」。

---

## 源码构建与一键打包

Flutter 工程位于 [`flutter_app/`](flutter_app/)。

环境要求：

- Flutter 3.50+ / Dart 3.14+
- Windows：Visual Studio 2022（C++ 桌面开发工具链）
- macOS：Xcode 15+（CocoaPods / Command Line Tools）
- Android：Android SDK 36、JDK 17+

### 一键打包（推荐）

在仓库根目录执行 [`scripts/package.ps1`](scripts/package.ps1)，自动完成 `flutter pub get`、静态检查、全量测试、Windows + Android Release 构建，并输出到根目录 `dist/` 及生成 `SHA256SUMS.txt`：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\package.ps1
```

常用参数：

- `-Only windows` / `-Only android`：仅构建指定平台（保留另一平台的已打包产物并更新 `SHA256SUMS.txt`）
- `-AndroidAbi arm64|universal|split`：Android ABI 打包策略（默认 `arm64` 精简 64 位单包；可选 `universal` 或 `split` 分包）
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
  flutter_app/          Flutter 多端源码（Windows / macOS / Android）、164 款相机模板（148 数码 + 16 胶片，共 162 个透明 WebP）+ 自定义模板、印框/胶卷/拼图与测试
  scripts/              一键打包脚本 (package.ps1)
  docs/examples/        双端界面截图、示例作品图与机身阵容图
  dist/                 构建产物（Windows ZIP、Android APK、SHA256SUMS.txt）
  README.md             中文说明文档
  README_EN.md          English documentation
  LICENSES.md
```

## 开源与授权

- 项目地址：https://github.com/vacate0506/GearLab
- 如果 GearLab 对你有帮助，欢迎点一个 ⭐ **Star** 或提交 Issue / PR 一起完善！
- 相机模板来自公开/用户素材，相关品牌商标归各自权利人所有。应用代码与图标授权说明见 [`LICENSES.md`](LICENSES.md)。
