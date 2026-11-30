# GearLab 器材研究所

> 把照片，装进相机里；也把 EXIF，印在画面下。

GearLab 是一个本地运行的摄影作品排版与印框水印工具，提供 **Windows** 与 **Android** 两个平台。所有处理均在本机离线完成，不联网、不上传、不需要账号。

- **机身排版**：选择数码或经典胶片相机模板、导入照片，生成上下严格 1:1 的「器材 + 成片」海报——数码机型展示背部机身与屏幕内成片，经典胶片机型展示正面机身与胶卷副标题，下方完整呈现原片，不裁切、不拉伸、不留白边。
- **照片水印**：自动读取照片 EXIF（机身型号、镜头、焦距、光圈、快门、ISO、拍摄日期），支持 5 项参数独立开关与上下排序、自定义字体颜色与色号显示、毛玻璃模糊背景与纯色印框、多画幅比例、圆角阴影与原图高画质导出。
- **多图拼图**：内置 9 套杂志风与对比拼图模板（九宫格、编号九宫格、四宫格、六宫格、电影三联、竖拼/横拼长图、左右/上下 Before & After 对比），支持画幅、边距/间距/圆角、背景色板与顶部标题定制。

![GearLab 概览](docs/examples/00_contact_sheet_wide.png)

## 示例展示

<table>
  <tr>
    <td width="33%" align="center"><img src="docs/examples/fujifilm-x-m5.jpg" alt="Fujifilm X-M5 示例" /><br /><sub><b>Fujifilm X-M5</b></sub></td>
    <td width="33%" align="center"><img src="docs/examples/nikon-z5ii.jpg" alt="Nikon Z5II 示例" /><br /><sub><b>Nikon Z5II</b></sub></td>
    <td width="33%" align="center"><img src="docs/examples/lumix-s9.jpg" alt="Lumix S9 示例" /><br /><sub><b>Lumix S9</b></sub></td>
  </tr>
</table>

## 下载

前往 [GitHub Releases](https://github.com/vacate0506/GearLab/releases) 获取最新安装包：

- **Windows**：`GearLab-Windows-<version>.zip` — 压缩包解压即用（`gearlab.exe` 位于最外层），解压到任意目录后运行即可。
- **Android**：`GearLab-Android-<version>.apk` — 支持 Android 7.0（API 24）及以上；如需上架分发请配置正式发布签名。

## 核心功能

### 1. 机身排版模式（数码 + 胶片）

- **48 款内置机身模板**：含 40 款数码背部机身（Ricoh、Fujifilm、Nikon、Canon、Sony、Lumix，覆盖 S5 / S5II / S1R2 / S1M2 等）与 8 款经典 35mm 胶片正面机身（Canon AE-1、Contax T2、Nikon F3 HP、Leica M6、Nikon FM2、Olympus OM-1、Nikon FE、Nikon F80），支持「数码相机 / 胶片相机」分类筛选、品牌分组、模糊搜索、收藏与最近使用；Android 端采用「左品牌竖栏 + 右侧 2 列大图网格」抽屉式选机体验。
- **上下 1:1 构图**：上方器材区与下方照片区严格 1:1；下方照片完整呈现，不裁切、不拉伸。
- **屏幕与背景定制**：数码机型支持屏幕「填满 / 完整」与反光开关；胶片机型自动隐藏屏幕设置，支持自定义标题与副标题；背景内置色板 + HSV 自定义拾色器，文字自动反色。

![相机模板展示](docs/examples/camera-lineup.jpg)

### 2. 照片水印（印框 / EXIF）模式

- **EXIF 开关列表与自由排序**：导入 JPEG / TIFF 照片时自动解析每张照片的机型、拍摄参数、镜头与拍摄日期；支持独立 Switch 开关与 `↑ / ↓` 上下拖拽排序，按列表顺序在照片上显示；EXIF 字段按图独立读取，仅「自定义文字」支持编辑并同步全部。
- **字体样式与取色**：支持自定义字体颜色（自动明暗反色 / 7 种预设色 / HSV 拾色器，实时显示 `#HEX` 色号）、等效 35mm 焦距切换、字号缩放、加粗与斜体。
- **背景与画幅**：支持「毛玻璃模糊」（模糊强度可调）与「纯色印框」（预设色板 + 自定义拾色器）；内置 `原图`、`竖转横`、`9:16`、`16:9`、`4:3`、`3:2`、`1:1`、`4:5` 共 8 种画幅比例。
- **照片框样式**：主图占比（72%–96%）、圆角与阴影均可独立开关并精细调节。

### 3. 多图拼图模式

- **9 套拼图模板**：九宫格（白底默认）、编号九宫格（01–09）、四宫格、六宫格、电影三联、竖拼长图、横拼长图、左右对比（Before / After）、上下对比。
- **多图挑选与排序**：支持勾选参与拼图的照片并自由调整先后顺序，实时调节画幅（自适应 / 3:4 / 4:5 / 1:1 / 9:16 / 16:9）、外边距、图片间距、圆角、背景色与顶部标题。

### 4. 批量管理与高画质导出

- **照片库**：支持 JPG / PNG / BMP / TIF / TIFF；Windows 支持直接拖拽单图或整个文件夹导入。
- **同步与逐张编辑**：「同步全部」默认开启，可一键统一全部照片的模式与版式；关闭后可逐张独立保存设置。重启应用后自动恢复上次编辑状态。
- **高画质串行导出**：输出尺寸支持 `1440`（2K）、`2160`（超清，默认）与 `4096`（4K），统一导出 JPG（默认画质 90，4:4:4 全色度）；批量导出采用严格串行队列，每张处理完毕立即释放离屏画布与图像缓冲区，避免多图并发撑爆内存。
  - **Windows**：默认导出至应用目录 `exports/`，支持在导出窗口更改任意目标文件夹，导出完成后可点击「打开文件夹」直接定位。
  - **Android**：自动写入系统相册 `Pictures/GearLab`。

## 平台特性

- **Windows**：三栏桌面工作室布局，启动时自动适配屏幕工作区尺寸并居中显示；右侧顶栏一键切换「机身 / 水印 / 拼图」；支持键盘快捷键（`Ctrl+O` 导入、`Ctrl+E` 导出、`← / →` 切换照片、`Delete` 移除）；状态保存在应用目录 `userdata/`。
- **Android**：全屏沉浸式预览舞台 + 顶部三模式分段切换与主导出按钮 + 底部固定工具坞与可收起调节抽屉，小屏竖屏下操作空间充裕不截断；状态保存在应用私有目录。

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

- `-Only windows` / `-Only android`：仅构建指定平台
- `-NoAnalyze` / `-NoTest`：跳过静态检查或单元测试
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
  flutter_app/          Flutter 双端源码、45 款相机模板（数码+胶片）、水印/拼图与测试
  scripts/              一键打包脚本 (package.ps1)
  docs/examples/        示例作品图
  dist/                 构建产物（Windows ZIP、Android APK、SHA256SUMS.txt）
  README.md
  LICENSES.md
```

## 授权

相机模板来自用户提供的素材，相关品牌商标归各自权利人所有。应用代码与图标授权说明见 [`LICENSES.md`](LICENSES.md)。
