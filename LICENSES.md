# GearLab 授权与素材说明

## 应用程序代码

GearLab 器材研究所 v1.1.9 — © 2026 GearLab Studio。

当前版本为 Flutter Windows / macOS / Android 实现，位于 `flutter_app/`。

## 运行时与依赖

- Flutter / Dart 及其插件依赖遵循各上游项目许可证（BSD-3-Clause、MIT 等）。构建时由 pub 解析，相关 NOTICES 会随应用一起打包。
- Android 端实况图硬件 GPU 合成依赖 **AndroidX Media3 1.5.1**（`media3-common`、`media3-effect`、`media3-transformer`、`media3-muxer`），遵循 Apache License 2.0。
- 机身、水印与拼图模式共用内置 7 套开源精选字体：Montserrat、Lora、JetBrains Mono、Courier Prime、Playfair Display、Caveat 与 Space Mono，均遵循 SIL Open Font License 1.1（OFL-1.1），存放于 `flutter_app/assets/fonts/`；界面主体及中文回退使用系统字体，并支持用户导入本地 TTF/OTF 自定义字体。
- 应用内照片读取、排版与导出全部本地离线完成，不上传照片、不包含遥测；仅在手动点击「检查更新」或每天首次打开应用的静默版本检查时访问 GitHub Releases 获取最新版本号。

## 相机模板素材

- 当前共收录 **164 款相机模板**（148 款数码机身 + 16 款胶片机正视图），覆盖 16 个品牌：Ricoh、Fujifilm、Nikon、Sony、Lumix、Canon、Leica、Olympus、OM System、Contax、Pentax、Rollei、Hasselblad、Minolta、Sigma、DJI；同时支持用户本地导入自定义相机/无人机模板。
- 处理方式：取自品牌官方产品图及公开器材图库，经透明抠图、高画质透明 WebP（`q95` + 无损 Alpha，`≤960px`）编码与逐款标定屏幕合成区域；仅用于本项目的界面合成与本地导出，不包含第三方商业图库素材。

Ricoh、GR、Fujifilm、X100VI、Nikon、Sony、Lumix、Canon、Leica、Olympus、OM System、Contax、Pentax、Rollei、Hasselblad、Minolta、Sigma、DJI、Osmo Pocket 等名称与商标属于其各自权利人。GearLab 是独立工具，与上述厂商无关联，也未获得其背书。

## 图标

`flutter_app/assets/app_icon.png` 为项目原创图标，用于窗口、Android 启动图标和应用内品牌展示。

## 截图与示例输出

`docs/` 中的图片由本程序渲染或为界面截图，可随项目一起分发。文档截图中出现的照片仅用于展示排版效果。

## 免责声明

本软件按“现状”提供。导出尺寸、裁切位置与屏幕合成效果以实际渲染为准。使用相机品牌与产品名称仅用于描述器材模板，不构成官方复刻或商业授权。

---

## 内置字体版权与 SIL Open Font License 1.1

以下 7 套字体均遵循 **SIL Open Font License, Version 1.1**：

- **Montserrat** — Copyright 2011 The Montserrat Project Authors (https://github.com/JulietaUla/Montserrat)
- **Lora** — Copyright 2019 The Lora Project Authors (https://github.com/cyrealtype/Lora-Cyrillic)
- **JetBrains Mono** — Copyright 2020 The JetBrains Mono Project Authors (https://github.com/JetBrains/JetBrainsMono)
- **Courier Prime** — Copyright 2019 The Courier Prime Project Authors (https://github.com/quoteunquoteapps/CourierPrime)
- **Playfair Display** — Copyright 2017 The Playfair Display Project Authors (https://github.com/clauseggers/Playfair-Display)
- **Caveat** — Copyright 2016 The Caveat Project Authors (https://github.com/googlefonts/caveat)
- **Space Mono** — Copyright 2016 The Space Mono Project Authors (https://github.com/googlefonts/spacemono)

```text
SIL OPEN FONT LICENSE Version 1.1 - 26 February 2007

PREAMBLE
The goals of the Open Font License (OFL) are to stimulate worldwide
development of collaborative font projects, to support the font creation
efforts of academic and linguistic communities, and to provide a free and
open framework in which fonts may be shared and improved in partnership
with others.

The OFL allows the licensed fonts to be used, studied, modified and
redistributed freely as long as they are not sold by themselves. The
fonts, including any derivative works, can be bundled, embedded,
redistributed and/or sold with any software provided that any reserved
names are not used by derivative works. The fonts and derivatives,
however, cannot be released under any other type of license. The
requirement for fonts to remain under this license does not apply
to any document created using the fonts or their derivatives.

DEFINITIONS
"Font Software" refers to the set of files released by the Copyright
Holder(s) under this license and clearly marked as such. This may
include source files, build scripts and documentation.

"Reserved Font Name" refers to any names specified as such after the
copyright statement(s).

"Original Version" refers to the collection of Font Software components as
distributed by the Copyright Holder(s).

"Modified Version" refers to any derivative made by adding to, deleting,
or substituting -- in part or in whole -- any of the components of the
Original Version, by changing formats or by porting the Font Software to a
new environment.

"Author" refers to any designer, engineer, programmer, technical
writer or other person who contributed to the Font Software.

PERMISSION & CONDITIONS
Permission is hereby granted, free of charge, to any person obtaining
a copy of the Font Software, to use, study, copy, merge, embed, modify,
redistribute, and sell modified and unmodified copies of the Font
Software, subject to the following conditions:

1) Neither the Font Software nor any of its individual components,
in Original or Modified Versions, may be sold by itself.

2) Original or Modified Versions of the Font Software may be bundled,
redistributed and/or sold with any software, provided that each copy
contains the above copyright notice and this license. These can be
included either as stand-alone text files, human-readable headers or
in the appropriate machine-readable metadata fields within text or
binary files as long as those fields can be easily viewed by the user.

3) No Modified Version of the Font Software may use the Reserved Font
Name(s) unless explicit written permission is granted by the Copyright
Holder(s). This restriction only applies to the primary font name as
presented to the users.

4) The name(s) of the Copyright Holder(s) or the Author(s) of the Font
Software shall not be used to endorse or promote products derived from
the Font Software without specific prior written permission.

5) The Font Software, modified or unmodified, in part or in whole,
must be distributed entirely under this license, and must not be
distributed under any other license. The requirement for fonts to
remain under this license does not apply to any document created
using the fonts or their derivatives.

TERMINATION
This license becomes null and void if any of the above conditions are
not met.

DISCLAIMER
THE FONT SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO ANY WARRANTIES OF
MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT
OF COPYRIGHT, PATENT, TRADE MARK, OR OTHER RIGHT. IN NO EVENT SHALL THE
COPYRIGHT HOLDER BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY,
INCLUDING ANY GENERAL, SPECIAL, INDIRECT, INCIDENTAL, SPECIAL,
EXEMPLARY, OR CONSEQUENTIAL DAMAGES, WHETHER IN AN ACTION OF CONTRACT,
TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE USE
OR INABILITY TO USE THE FONT SOFTWARE OR FROM OTHER DEALINGS IN THE
FONT SOFTWARE.
```
