# GearLab 器材研究所

> 把照片，装进相机里

GearLab 是一个本地运行的相机排版工具。选择相机模板、导入照片，它会生成一张「器材 + 成片」的作品图：上方是相机与屏幕里的照片，下方是完整成片。上下严格 1:1，照片不裁切、不拉伸、不留白边。

当前版本 **1.1**，提供 **Windows** 与 **Android** 两个平台。所有处理都在本机完成，不联网、不上传、不需要账号。

![Windows](docs/examples/00_contact_sheet_wide.png)

## 示例展示

以下四张作品均由 GearLab 生成：

<table>
  <tr>
    <td width="50%" align="center"><img src="docs/examples/ricoh-gr-iv.jpg" alt="Ricoh GR IV 示例" /><br /><sub><b>Ricoh GR IV</b></sub></td>
    <td width="50%" align="center"><img src="docs/examples/fujifilm-x-m5.jpg" alt="Fujifilm X-M5 示例" /><br /><sub><b>Fujifilm X-M5</b></sub></td>
  </tr>
</table>

![Windows](flutter_app/docs/windows.png)



## [下载](https://github.com/vacate0506/GearLab/releases)

| 平台 | 安装包 |
|---|---|
| Windows | [GearLab-Flutter-Windows-1.1.zip](https://github.com/vacate0506/GearLab/releases/download/v1.1/GearLab-Flutter-Windows-1.1.zip) |
| Android | [GearLab-Android-1.1.apk](https://github.com/vacate0506/GearLab/releases/download/v1.1/GearLab-Android-1.1.apk)（Android 7.0 / API 24+） ||

- Windows：压缩包解开就是应用文件本身（`GearLab.exe` 在最外层，没有多余的一层文件夹），解压到任意目录后运行 `GearLab.exe` 即可。
- Android：APK 为 release 构建、调试签名，可直接安装测试；正式分发前请替换为正式签名。
- 版本号：`pubspec.yaml` 里是 `1.1.0+1001000`。前面的 `1.1.0` 是显示用的版本，后面的 `1001000` 是 Android 的 versionCode，规则 `1000000 + 次版本×1000 + 修订号`。Android 只允许「新包 versionCode 大于已装包」才覆盖安装，所以号段刻意起得很高（线上 v1.0 包是 1）。下次发 1.1.1 用 `1.1.1+1001001`。

## 功能


## 相机模板

内置 **38 款**机身模板，涵盖 Ricoh、Fujifilm、Nikon、Canon、Sony 与 Lumix；支持「填充 / 完整」两种显示方式，屏幕照片默认四周保留统一内边距（Sony α7C II、Lumix S9、Nikon Z9 保持原屏幕满幅显示），屏幕反光默认关闭。相机大小可调，默认 50%

![相机模板示例](docs/examples/camera-lineup.jpg)

### 版式与文字

- 上方器材区与下方照片区严格 1:1。
- 下方照片完整展开，不裁切、不拉伸。
- 标题、副标题可编辑，标题可隐藏；隐藏后版面仍保持上下 1:1。
- 标题颜色根据背景自动选择深色或浅色。

### 背景颜色

- 8 个常用背景色预设。
- 浅色 HSV 颜色选择器：色相、饱和度、明度、不透明度、HEX。
- HEX 色块直接显示当前颜色，例如 `#FFFFFF` 显示为白色。

### 照片库

- 支持 JPG / PNG / BMP / TIF / TIFF
- Windows 支持拖拽照片或文件夹导入

### 同步与逐张编辑

- 「同步全部」默认开启：相机模板、标题文字、版面、背景、屏幕设置作用于全部照片。
- 关闭后，每张照片可保存自己的相机与版式设置。
- 关闭应用重新打开，自动恢复上次编辑状态：照片库、选中照片、相机模板、标题、颜色、屏幕设置和同步开关

### 导出

- 默认导出 **全部照片**，可手动切换为当前单张
- 默认 2160 超清、JPG 画质 100
- 可选 1080 / 1440 / PNG
- Windows：固定导出到应用目录的 `exports/`，对话框只显示目标路径，不能更改，完成后也不提供「打开文件夹」
- Android：固定保存到系统相册 `Pictures/GearLab`

## 平台说明

### Windows

- 主窗口每次启动自动居中。
- 相机模板条支持左右箭头、鼠标滚轮和拖动浏览。
- 支持拖拽文件/文件夹导入。
- 导出目录固定为 `GearLab.exe` 同级的 `exports/`（首次导出时自动创建），不提供更改目录或打开目录的入口。
- 编辑状态保存在应用目录的 `userdata/`。

### Android

- 竖屏自适应布局。
- 预览标题只保留「预览」。
- 导出面板默认「全部照片」，不显示多余说明文字。
- 导出到系统相册，可在相册的 GearLab 相簿中查看。
- 编辑状态保存在应用私有目录。

## 使用流程

1. 打开 GearLab。
2. 点击「导入照片」，Windows 也可直接拖入照片或文件夹。
3. 选择相机模板，调整标题、背景、版面和相机大小。
4. 点击「导出作品」，选择范围与尺寸。
5. Windows 在 `exports/` 查看结果；Android 在系统相册的 `GearLab` 相簿查看。

## 源码与构建

Flutter 工程位于 [`flutter_app/`](flutter_app/README.md)。

```powershell
cd flutter_app
flutter pub get
flutter build windows --release
flutter build apk --release
```

一键打包脚本 `scripts/package.ps1` 把上面两步连同静态检查、单元测试、SHA-256 一起做掉：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\package.ps1
```

- `-Only windows` / `-Only android`：只打一个平台
- `-NoTest` / `-NoAnalyze`：跳过单元测试或静态检查
- `-Out <目录>`：换产物目录（默认 `dist/`，每次打包前清空）
- 版本号取自 `pubspec.yaml` 的 `version:`，文件名用前两段（`1.1.0+1001000` → `1.1`）；`build.gradle.kts` 里的 `versionName` 与它对不上时脚本会直接报错

环境要求：

- Flutter 3.50+ / Dart 3.14+
- Windows：Visual Studio 2022 C++ 桌面开发工具链
- Android：Android SDK 36、JDK 17+

## 目录结构

```text
GearLab/
  flutter_app/          Flutter 源码、相机模板与构建配置
  scripts/              一键打包脚本
  docs/examples/        示例作品图
  dist/                 Windows ZIP、Android APK、SHA-256
  README.md
  LICENSES.md
```

## 授权

相机模板来自用户提供的素材，商标归各自权利人所有。应用代码与图标授权说明见 [`LICENSES.md`](LICENSES.md)。

当前项目只维护 Flutter 实现。
