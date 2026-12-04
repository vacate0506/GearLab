# GearLab 授权与素材说明

## 应用程序代码

GearLab 器材研究所 v1.0 — © 2026 GearLab Studio。

当前版本为 Flutter Windows / Android 实现，位于 `flutter_app/`。

## 运行时与依赖

- Flutter / Dart 及其插件依赖遵循各上游项目许可证（BSD-3-Clause、MIT 等）。构建时由 pub 解析，相关 NOTICES 会随应用一起打包。
- 水印内置 3 套开源精选字体：Montserrat、Lora 与 JetBrains Mono，均遵循 SIL Open Font License 1.1（OFL-1.1），存放于 `flutter_app/assets/fonts/`；界面主体及中文回退使用系统字体。
- 除用户主动点击「检查更新」访问 GitHub Releases 外，应用不上传照片，不包含遥测。

## 相机模板素材

- 38 款模板来自用户提供的模板照片。原始 11 款包括 Ricoh GR IV、Fujifilm X100VI / X-M5、Nikon Z5II / Z6III / Z8 / ZR、Sony α7C II、Lumix S9；新增 27 款为 Canon、Fujifilm、Nikon、Sony 与 Lumix 的背视图（含 Nikon Z30、Z5II C 与 Z9）。
- 处理方式：转换格式、按需抠除白底、裁切透明边界；仅用于本项目的界面合成与本地导出。
- 屏幕区域为逐款标定的合成区域，不包含官方矢量插画或第三方图库素材。

Ricoh、GR、Fujifilm、X100VI、Nikon、Z5II、Z6III、Z8、Z9、ZR、Sony、α7C II、Lumix、S9 等名称与商标属于其各自权利人。GearLab 是独立工具，与上述厂商无关联，也未获得其背书。

## 图标

`flutter_app/assets/app_icon.png` 为项目原创图标，用于窗口、Android 启动图标和应用内品牌展示。

## 截图与示例输出

`docs/` 中的图片由本程序渲染或为界面截图，可随项目一起分发。文档截图中出现的照片仅用于展示排版效果。

## 免责声明

本软件按“现状”提供。导出尺寸、裁切位置与屏幕合成效果以实际渲染为准。使用相机品牌与产品名称仅用于描述器材模板，不构成官方复刻或商业授权。
