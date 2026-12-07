# GearLab 授权与素材说明

## 应用程序代码

GearLab 器材研究所 v1.1.6 — © 2026 GearLab Studio。

当前版本为 Flutter Windows / Android 实现，位于 `flutter_app/`。

## 运行时与依赖

- Flutter / Dart 及其插件依赖遵循各上游项目许可证（BSD-3-Clause、MIT 等）。构建时由 pub 解析，相关 NOTICES 会随应用一起打包。
- Android 端实况图硬件 GPU 合成依赖 **AndroidX Media3 1.5.1**（`media3-common`、`media3-effect`、`media3-transformer`、`media3-muxer`），遵循 Apache License 2.0。
- 水印内置 3 套开源精选字体：Montserrat、Lora 与 JetBrains Mono，均遵循 SIL Open Font License 1.1（OFL-1.1），存放于 `flutter_app/assets/fonts/`；界面主体及中文回退使用系统字体。
- 除用户主动点击「检查更新」访问 GitHub Releases 外，应用不上传照片，不包含遥测。

## 相机模板素材

- 当前共收录 **66 款相机模板**（52 款数码机背视图 + 14 款胶片机正视图），覆盖 14 个品牌：Ricoh、Fujifilm、Nikon、Sony、Lumix、Canon、Leica、Olympus、OM System、Contax、Pentax、Rollei、Hasselblad、Minolta。
- 处理方式：取自品牌官方产品图及公开器材图库，经透明抠图、无损透明 WebP 编码与逐款标定屏幕合成区域；仅用于本项目的界面合成与本地导出，不包含第三方商业图库素材。

Ricoh、GR、Fujifilm、X100VI、Nikon、Sony、Lumix、Canon、Leica、Olympus、OM System、Contax、Pentax、Rollei、Hasselblad、Minolta 等名称与商标属于其各自权利人。GearLab 是独立工具，与上述厂商无关联，也未获得其背书。

## 图标

`flutter_app/assets/app_icon.png` 为项目原创图标，用于窗口、Android 启动图标和应用内品牌展示。

## 截图与示例输出

`docs/` 中的图片由本程序渲染或为界面截图，可随项目一起分发。文档截图中出现的照片仅用于展示排版效果。

## 免责声明

本软件按“现状”提供。导出尺寸、裁切位置与屏幕合成效果以实际渲染为准。使用相机品牌与产品名称仅用于描述器材模板，不构成官方复刻或商业授权。
