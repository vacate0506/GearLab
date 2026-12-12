// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'GearLab 器材研究所';

  @override
  String get brandSubtitle => '器材研究所';

  @override
  String get localOnlyNote => '本地处理 · 照片不离开设备';

  @override
  String get importPhotos => '导入照片';

  @override
  String get exportWork => '导出作品';

  @override
  String exportAll(Object count) {
    return '导出 $count 张作品';
  }

  @override
  String get exportAllOne => '导出 1 张作品';

  @override
  String get exportCurrent => '导出当前';

  @override
  String get library => '照片库';

  @override
  String get preview => '预览';

  @override
  String get layoutSettings => '版面设置';

  @override
  String get syncAll => '同步全部';

  @override
  String get reset => '重置';

  @override
  String get emptyLibraryTitle => '还没有照片';

  @override
  String get emptyLibraryBody => '导入照片后，它们会在这里排成胶片条。';

  @override
  String get emptyStageTitle => '把照片装进相机里';

  @override
  String get emptyStageBody => '导入照片，选一台机身，1:1 排版后导出。';

  @override
  String get sectionCamera => '相机模板';

  @override
  String get sectionText => '标题与文字';

  @override
  String get sectionLayout => '版面';

  @override
  String get sectionBackground => '相机背景';

  @override
  String get sectionScreen => '相机屏幕';

  @override
  String get tabCamera => '相机';

  @override
  String get tabText => '文字';

  @override
  String get tabLayout => '版面';

  @override
  String get tabBackground => '背景';

  @override
  String get cameraHint => '左右滑动浏览';

  @override
  String browseAllCameras(Object count) {
    return '全部 $count 款';
  }

  @override
  String get cameraPanelNote => '点选机身立即套用到当前照片。';

  @override
  String get cameraSearchHint => '搜索品牌或型号';

  @override
  String get cameraAliasFujifilm => '富士 富士胶片';

  @override
  String get cameraAliasNikon => '尼康';

  @override
  String get cameraAliasCanon => '佳能';

  @override
  String get cameraAliasSony => '索尼';

  @override
  String get cameraAliasLumix => '松下';

  @override
  String get cameraAliasRicoh => '理光';

  @override
  String get cameraAliasOlympus => '奥林巴斯 奥巴 喵兔';

  @override
  String get cameraAliasOmSystem => '奥之心 奥林巴斯 奥巴 om olympus';

  @override
  String get cameraAliasContax => '康泰时';

  @override
  String get cameraAliasLeica => '徕卡';

  @override
  String get cameraAliasPentax => '宾得';

  @override
  String get cameraAliasRollei => '禄来 禄莱';

  @override
  String get cameraAliasHasselblad => '哈苏';

  @override
  String get cameraAliasMinolta => '美能达';

  @override
  String get filterAll => '全部';

  @override
  String get filterRecent => '最近';

  @override
  String get filterFavorites => '收藏';

  @override
  String get favoriteCamera => '收藏';

  @override
  String get unfavoriteCamera => '取消收藏';

  @override
  String get cameraFinishBlack => '黑';

  @override
  String get cameraFinishSilver => '银';

  @override
  String get cameraFinishGreen => '绿';

  @override
  String get cameraFinishWhite => '白';

  @override
  String get cameraFinishOrange => '橙';

  @override
  String get noCameraMatch => '没有匹配的机身';

  @override
  String get previousPhoto => '上一张';

  @override
  String get nextPhoto => '下一张';

  @override
  String get titleLabel => '标题';

  @override
  String get showTitle => '显示标题';

  @override
  String get titleHint => '留空则使用相机型号';

  @override
  String get subtitleLabel => '副标题';

  @override
  String get showSubtitle => '显示副标题';

  @override
  String get subtitleHint => '留空则自动显示拍摄参数';

  @override
  String get photoRatio => '照片比例';

  @override
  String get photoRatioValue => '跟随原图';

  @override
  String get split => '版面分配';

  @override
  String get splitValue => '上下 1:1';

  @override
  String get cameraSize => '相机大小';

  @override
  String get layoutNote => '照片完整不裁切，隐藏文字仍保持当前版面比例。';

  @override
  String get backgroundLabel => '相机背景';

  @override
  String get fill => '填满';

  @override
  String get fit => '完整';

  @override
  String get glare => '反光';

  @override
  String get screenNote => '填满时照片铺满屏幕，完整时保留屏幕黑边。';

  @override
  String get exportTitle => '导出作品';

  @override
  String get exportSubtitle => '使用每张照片自己的设置，生成本地作品。';

  @override
  String get scope => '导出范围';

  @override
  String get scopeCurrent => '当前单张';

  @override
  String scopeAll(Object count) {
    return '全部 $count 张';
  }

  @override
  String get scopeAllOne => '全部 1 张';

  @override
  String get outputSize => '输出尺寸';

  @override
  String get size1440 => '2K';

  @override
  String get size2160 => '超清';

  @override
  String get size4096 => '4K';

  @override
  String get quality => 'JPG 画质';

  @override
  String get qualityHint => '默认 90：兼顾高画质与文件体积。';

  @override
  String get saveTo => '保存到';

  @override
  String get exportChangeFolder => '更改';

  @override
  String get exportPickFolderTitle => '选择导出文件夹';

  @override
  String get saveToGallery => '保存到相册';

  @override
  String get galleryFolder => '系统相册 · GearLab';

  @override
  String get galleryNote => '默认保存到系统相册 GearLab，可在相册中直接查看。';

  @override
  String get cancel => '取消';

  @override
  String get startExport => '开始导出';

  @override
  String get exporting => '正在导出';

  @override
  String get preparingExport => '正在准备…';

  @override
  String exportFolderFallback(Object folder) {
    return '所选目录不可写，已改存到 $folder';
  }

  @override
  String exportProgress(Object done, Object total) {
    return '$done / $total';
  }

  @override
  String get exportDone => '导出完成';

  @override
  String exportDoneBody(Object count) {
    return '已生成 $count 张作品。';
  }

  @override
  String get exportDoneBodyOne => '已生成 1 张作品。';

  @override
  String get exportOpenFolder => '打开文件夹';

  @override
  String get exportOpenFolderFailed => '打开文件夹失败，请手动前往该目录';

  @override
  String get exportShare => '分享';

  @override
  String get exportClose => '完成';

  @override
  String exportFailed(Object count) {
    return '导出完成，但有 $count 张失败：';
  }

  @override
  String get exportGallerySaved => '已保存到系统相册 GearLab。';

  @override
  String get resetConfirmTitle => '重置版面？';

  @override
  String get resetConfirmBody => '会把当前照片的模板、文字、颜色和屏幕设置恢复为默认。';

  @override
  String get clearPhotos => '清空';

  @override
  String get clearConfirmTitle => '清空照片库？';

  @override
  String get clearConfirmBody => '照片仍保留在磁盘上，只从编辑区移除。';

  @override
  String get deletePhoto => '移除照片';

  @override
  String get theme => '主题';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get language => '语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get languageZh => '中文';

  @override
  String get languageEn => 'English';

  @override
  String get preferences => '偏好设置';

  @override
  String get done => '完成';

  @override
  String allPhotos(Object count) {
    return '$count 张';
  }

  @override
  String get allPhotosOne => '1 张';

  @override
  String photoMeta(Object camera, Object height, Object width) {
    return '$width × $height · $camera';
  }

  @override
  String get stageFooterFormat => 'JPG';

  @override
  String stageFooterWidth(Object width) {
    return '$width PX';
  }

  @override
  String currentOf(Object index, Object total) {
    return '$index / $total';
  }

  @override
  String get dropHint => '拖入照片或文件夹';

  @override
  String get emptyExport => '没有可导出的照片';

  @override
  String importedCount(Object count) {
    return '$count 张已导入';
  }

  @override
  String get importedCountOne => '1 张已导入';

  @override
  String get preferencesNote => '偏好会保存到本机，并在下次启动时恢复。';

  @override
  String get aboutLocal => '照片处理全部在本机完成，不上传。';

  @override
  String get watermarkSectionText => '水印文字与 EXIF';

  @override
  String get watermarkSectionBackdrop => '背景与画幅';

  @override
  String get watermarkSectionFrame => '照片框样式';

  @override
  String get watermarkTabText => '文字';

  @override
  String get watermarkTabBackdrop => '背景';

  @override
  String get watermarkTabFrame => '样式';

  @override
  String get watermarkUse35mm => '等效 35mm 焦距';

  @override
  String get watermarkTextScale => '字号大小';

  @override
  String get watermarkBold => '加粗';

  @override
  String get watermarkItalic => '斜体';

  @override
  String get watermarkBgBlur => '毛玻璃模糊';

  @override
  String get watermarkBgSolid => '纯色印框';

  @override
  String get watermarkBlurAmount => '模糊强度';

  @override
  String get watermarkAspect => '画幅比例';

  @override
  String get watermarkAspectOriginal => '原图';

  @override
  String get watermarkAspectLandscape => '竖转横';

  @override
  String get watermarkPhotoWidth => '主图占比';

  @override
  String get watermarkRadius => '圆角';

  @override
  String get watermarkShadow => '阴影';

  @override
  String get watermarkFieldModel => '机型';

  @override
  String get watermarkFieldParams => '拍摄参数';

  @override
  String get watermarkFieldLens => '镜头';

  @override
  String get watermarkFieldDate => '拍摄日期';

  @override
  String get watermarkFieldCustom => '自定义文字';

  @override
  String get watermarkCustomHint => '输入签名、地点或一句话（支持同步全部）';

  @override
  String get watermarkMoveUp => '上移';

  @override
  String get watermarkMoveDown => '下移';

  @override
  String get watermarkEditCustom => '编辑自定义文字';

  @override
  String get watermarkFieldEmpty => '未识别到 EXIF';

  @override
  String get watermarkTextColor => '字体颜色';

  @override
  String get watermarkTextColorAuto => '自动';

  @override
  String get watermarkTextColorNote => '自动随背景明暗反色，或点选色板/色号自定义字体颜色。';

  @override
  String get stageFooterWatermark => '印框水印';

  @override
  String get modeCameraShort => '机身';

  @override
  String get modeWatermarkShort => '水印';

  @override
  String get modeCollage => '拼图';

  @override
  String get cameraCategoryDigital => '数码相机';

  @override
  String get cameraCategoryFilm => '胶片相机';

  @override
  String get collageSectionTemplate => '拼图模板';

  @override
  String get collageSectionLayout => '画幅与间距';

  @override
  String get collageSectionStyle => '背景与标题';

  @override
  String get collageTabTemplate => '模板';

  @override
  String get collageTabLayout => '布局';

  @override
  String get collageTabStyle => '标题';

  @override
  String get collageTplGrid9 => '九宫格';

  @override
  String get collageTplGrid9Numbered => '编号九宫格';

  @override
  String get collageTplGrid4 => '四宫格';

  @override
  String get collageTplGrid6 => '六宫格';

  @override
  String get collageTplTriptych => '电影三联';

  @override
  String get collageTplLongV => '竖拼长图';

  @override
  String get collageTplLongH => '横拼长图';

  @override
  String get collageTplBeforeAfterH => '左右对比';

  @override
  String get collageTplBeforeAfterV => '上下对比';

  @override
  String get collageAspectAuto => '自适应';

  @override
  String get collageOuterPadding => '外边距';

  @override
  String get collageSpacing => '图片间距';

  @override
  String get collageCornerRadius => '圆角';

  @override
  String get collageShowHeader => '顶部标题';

  @override
  String get collageHeaderHint => '例如：Some moments / 这一刻的想法...';

  @override
  String get collageShowNumbers => '显示序号 (01-09)';

  @override
  String get collageShowBaLabels => '显示 Before / After 标识';

  @override
  String collageSelectedCount(Object count) {
    return '已选 $count 张拼图';
  }

  @override
  String get collageExport => '导出拼图';

  @override
  String get stageFooterCollage => '多图拼图';

  @override
  String get dockPhotos => '照片';

  @override
  String get dockCollapse => '收起';

  @override
  String get cancelExport => '中断导出';

  @override
  String get cancellingExport => '正在中断…';

  @override
  String get exportCancelled => '已中断导出';

  @override
  String exportCancelledBody(Object count) {
    return '已中断导出，已完成 $count 张。';
  }

  @override
  String get exportCancelledNone => '已中断导出，未生成文件。';

  @override
  String get collageDragHint => '拖拽调整顺序';

  @override
  String get aboutSection => '关于与更新';

  @override
  String currentVersion(Object version) {
    return '当前版本 v$version';
  }

  @override
  String get checkUpdate => '检查更新';

  @override
  String get checkingUpdate => '正在检查…';

  @override
  String updateAvailable(Object version) {
    return '发现新版本 v$version';
  }

  @override
  String get updateDownload => '前往下载';

  @override
  String get updateUpToDate => '当前已是最新版本';

  @override
  String get updateCheckFailed => '检查更新失败，可前往 GitHub 查看';

  @override
  String get githubStarPrompt => '如果觉得 GearLab 不错，欢迎到 GitHub 点个 Star 支持一下';

  @override
  String get openGitHub => '访问 GitHub';

  @override
  String get watermarkEditField => '编辑文字';

  @override
  String get watermarkResetExif => '恢复原图 EXIF';

  @override
  String get watermarkModelHint => '例如：Nikon Z5II / Leica M6';

  @override
  String get watermarkParamsHint => '例如：35mm  f/2.0  1/500s  ISO 100';

  @override
  String get watermarkLensHint => '例如：NIKKOR Z 35mm f/1.8 S';

  @override
  String get watermarkDateHint => '例如：2026.12.01 18:30';

  @override
  String get watermarkExifEdited => '已编辑';

  @override
  String get watermarkLayoutCentered => '居中排版';

  @override
  String get watermarkLayoutSplit => '左右分栏';

  @override
  String get watermarkSplitHint => '左侧显示机型与日期，右侧显示拍摄参数与镜头';

  @override
  String get watermarkSlotLeft => '左';

  @override
  String get watermarkSlotRight => '右';

  @override
  String get watermarkFont => '精选字体';

  @override
  String get watermarkFontSystem => '系统';

  @override
  String get watermarkFontSans => '无衬线';

  @override
  String get watermarkFontSerif => '衬线';

  @override
  String get watermarkFontMono => '等宽';

  @override
  String get watermarkFontTypewriter => '打字机';

  @override
  String get watermarkFontEditorial => '复古画册';

  @override
  String get watermarkFontScript => '手写签名';

  @override
  String get watermarkFontRetroMono => '机械等宽';

  @override
  String get watermarkFontImport => '导入字体';

  @override
  String get watermarkFontRemove => '移除字体';

  @override
  String get collageSectionSlice => '单图社交切图';

  @override
  String get collageTplSlice9 => '九宫格切图';

  @override
  String get collageTplSlice3 => '三联横切';

  @override
  String get collageTplSlice4 => '四宫格切图';

  @override
  String collageSliceCount(Object count) {
    return '导出 $count 张切图';
  }

  @override
  String collageSliceBadge(Object count) {
    return '$count 张切图';
  }

  @override
  String collageSliceNote(Object count) {
    return '使用当前选中照片无缝切分为 $count 张独立图片';
  }

  @override
  String get collagePanHint => '画布内拖动单格可微调构图，双击复位';

  @override
  String get collageResetCrop => '复位构图';

  @override
  String get collageResetLayout => '恢复默认';

  @override
  String get collageBeforeHint => '左侧/上方（默认 Before）';

  @override
  String get collageAfterHint => '右侧/下方（默认 After）';

  @override
  String get stageFooterSlice => '社交切图';

  @override
  String get undo => '撤销';

  @override
  String photoRemoved(Object name) {
    return '已移除 $name';
  }

  @override
  String get importFailed => '导入照片失败，请检查文件格式或访问权限。';

  @override
  String get exportErrorCreateFolder => '无法创建导出目录';

  @override
  String get exportErrorGallerySave => '保存到系统相册失败';

  @override
  String get exportErrorInProgress => '已有导出任务正在进行';

  @override
  String get collageStartBadge => '起点';

  @override
  String get collageStartHint => '点击图片设为起点 · 拖拽调序';

  @override
  String collageWindowCount(Object count, Object max) {
    return '已拼 $count/$max';
  }

  @override
  String get colorHue => '色相';

  @override
  String get colorOpacity => '透明度';

  @override
  String get colorPickerPlane => '饱和度与明度';

  @override
  String get previousCamera => '上一组相机';

  @override
  String get nextCamera => '下一组相机';

  @override
  String get motionLiveBadge => '实况';

  @override
  String get motionExportToggle => '保留实况动效';

  @override
  String get motionKeepAudio => '保留首张实况原声';

  @override
  String get motionAudioHint => '默认静音，开启后仅保留第一张实况照片的原声';

  @override
  String get motionLongStripNote => '超长拼图将自动导出为静态高清图';

  @override
  String get motionPreviewPlay => '预览实况';

  @override
  String get motionPreviewStop => '停止实况';

  @override
  String get collageImportShort => '导入';

  @override
  String get collageManage => '管理';

  @override
  String get collageDirectHint => '轻点加入或移出拼图 · 长按拖拽调序';

  @override
  String get collageManageHint => '点击右上 × 从照片库移除照片';

  @override
  String collageStageLiveCount(Object count) {
    return '$count 实况';
  }

  @override
  String get galleryPickerAllPhotos => '全部照片';

  @override
  String get galleryPickerMotionOnly => '仅看实况';

  @override
  String get galleryPickerAddMore => '管理授权';

  @override
  String galleryPickerImportCount(Object count) {
    return '导入 ($count)';
  }

  @override
  String galleryPickerSelectedCount(Object count) {
    return '已选 $count 张';
  }

  @override
  String get galleryPickerEmpty => '当前相册暂无照片';

  @override
  String get galleryPickerEmptyMotion => '当前相册暂无实况照片';

  @override
  String get galleryPickerSelectAlbum => '选择相册';

  @override
  String get galleryPickerFilter => '筛选';

  @override
  String get galleryPickerSortSection => '排序方式';

  @override
  String get galleryPickerSortAdded => '添加日期';

  @override
  String get galleryPickerSortTaken => '拍摄日期';

  @override
  String galleryPickerLimitReached(Object count) {
    return '最多一次导入 $count 张照片';
  }

  @override
  String get galleryPickerSelectMode => '选择';

  @override
  String get galleryPickerSelectHint => '轻点单选 · 横滑或长按连选';

  @override
  String get galleryPickerImportSingle => '导入这张';

  @override
  String get galleryPickerAddToSelection => '加入多选';

  @override
  String get galleryPickerSelectPhoto => '选择照片';

  @override
  String get galleryPickerPreviewPhoto => '全屏预览';

  @override
  String get galleryPickerLimitedNotice => '仅授权访问部分照片';

  @override
  String get galleryPickerRemoveFromSelection => '移出已选';

  @override
  String get importReadingTitle => '正在读取原图';

  @override
  String get importReadingSubtitle => '保留拍摄参数与实况信息';

  @override
  String get importProcessingTitle => '正在导入照片';

  @override
  String importProcessingFile(Object file) {
    return '$file · 读取 EXIF 信息';
  }

  @override
  String get importCancellingTitle => '正在取消导入';

  @override
  String get importCancellingSubtitle => '正在清理临时文件，不会影响已有照片';

  @override
  String get importCancellingAction => '正在取消';

  @override
  String importCountTotal(Object count) {
    return '共 $count 张';
  }

  @override
  String importProgressCount(Object done, Object total) {
    return '$done / $total 张';
  }

  @override
  String get importCancelled => '已取消导入';

  @override
  String get watermarkLayoutFilm => '胶卷';

  @override
  String get filmSectionEdge => '胶卷片边';

  @override
  String get filmSectionDateBack => '日期后背';

  @override
  String get filmSectionCraft => '暗房质感';

  @override
  String get filmTabEdge => '片边';

  @override
  String get filmTabDateBack => '日期';

  @override
  String get filmTabCraft => '质感';

  @override
  String get filmStockLabel => '选择胶卷';

  @override
  String get filmFormatLabel => '画幅';

  @override
  String get filmFormat135 => '135';

  @override
  String get filmFormat135Half => '半格';

  @override
  String get filmFormat135Xpan => 'XPan';

  @override
  String get filmFormat120 => '120';

  @override
  String get filmViewLabel => '视图';

  @override
  String get filmViewStrip => '片条';

  @override
  String get filmViewFrame => '片窗';

  @override
  String get filmSprocketBgLabel => '齿孔底色';

  @override
  String get filmSprocketWhite => '白底';

  @override
  String get filmSprocketBlack => '黑底';

  @override
  String get filmFrameNumberLabel => '帧号';

  @override
  String get filmFrameAuto => '自动';

  @override
  String get dateBackEnable => '开启日期后背';

  @override
  String get dateBackStyleLabel => '字体样式';

  @override
  String get dateBackStyleLcd => 'LCD';

  @override
  String get dateBackStyleDot => '点阵';

  @override
  String get dateBackShootingData => '拍摄数据';

  @override
  String get dateBackShootingDataHint => '固定印在左侧片间，片间日期自动移至右侧';

  @override
  String get dateBackOrderLabel => '日期顺序';

  @override
  String get dateBackOrderYmd => '年月日';

  @override
  String get dateBackOrderMdy => '月日年';

  @override
  String get dateBackPositionLabel => '印字位置';

  @override
  String get dateBackScaleLabel => '字号大小';

  @override
  String get dateBackIntensityLabel => '溢光亮度';

  @override
  String get dateBackCustomLabel => '自定义印字';

  @override
  String get dateBackCustomHint => '留空默认读取 EXIF';

  @override
  String get filmEdgeFogLabel => '边缘灰雾';

  @override
  String get filmLightLeakLabel => '片轴漏光';

  @override
  String get filmBodyAndRollLabel => '机身与过片';

  @override
  String get filmSwapCamera => '换一台机身';

  @override
  String get filmAdvanceFrame => '再过一格';

  @override
  String get filmCustomEdgeLabel => '自定义片边字';

  @override
  String get filmCustomEdgeHint => '留空使用预设原厂字样';

  @override
  String get filmCropHint => '可在片窗内拖拽取景，双击居中';

  @override
  String get filmCropReset => '居中复位';

  @override
  String get filmCategorySlide => '正片';

  @override
  String get filmCategoryNegative => '负片';

  @override
  String get filmCategoryBw => '黑白';

  @override
  String get filmCategoryAll => '全部';

  @override
  String get filmPickStockTitle => '选择胶卷';

  @override
  String get filmFrameDecrement => '上一帧';

  @override
  String get filmFrameIncrement => '下一帧';

  @override
  String get dateBackPlacementInFrameTL => '画面内 · 左上';

  @override
  String get dateBackPlacementInFrameTR => '画面内 · 右上';

  @override
  String get dateBackPlacementInFrameBL => '画面内 · 左下';

  @override
  String get dateBackPlacementInFrameBR => '画面内 · 右下';

  @override
  String get dateBackPlacementInterFrame => '片间';

  @override
  String get cameraBgSolid => '纯色';

  @override
  String get cameraBgBlur => '毛玻璃';

  @override
  String get cameraBgImage => '图片';

  @override
  String get cameraBgBlurAmount => '模糊强度';

  @override
  String get cameraBgPickImage => '选择背景图';

  @override
  String get cameraBgChangeImage => '更换';

  @override
  String get cameraBgClearImage => '清除';

  @override
  String get cameraBgImageHint => '自动按画幅裁剪填充相机背景区';

  @override
  String get cameraEyedropper => '吸管取色';

  @override
  String get cameraEyedropperHint => '点击或拖动照片吸取背景色';

  @override
  String get cameraTitleScale => '标题字号';

  @override
  String get cameraSubtitleScale => '副标题字号';

  @override
  String get cameraLandscapeLayout => '横版版式';

  @override
  String get cameraLandscapeLayoutBalanced => '上下对半';

  @override
  String get cameraLandscapeLayoutCompact => '上下紧凑';

  @override
  String get cameraLandscapeLayoutSquare => '1:1 方图';

  @override
  String get cameraLandscapeLayoutPortrait45 => '4:5 竖图';

  @override
  String get splitStackCompactValue => '上下 38:62';

  @override
  String get cameraPortraitLayout => '竖版版式';

  @override
  String get cameraPortraitLayoutBalanced => '左右对半';

  @override
  String get cameraPortraitLayoutCompact => '左右紧凑';

  @override
  String get cameraPortraitLayoutSquare => '1:1 方图';

  @override
  String get cameraPortraitLayoutWide169 => '16:9 宽屏';

  @override
  String get cameraPortraitOrder => '左右顺序';

  @override
  String get cameraPortraitPhotoLeft => '左图右机';

  @override
  String get cameraPortraitCameraLeft => '左机右图';

  @override
  String get cameraPortraitOrientation => '机身方向';

  @override
  String get cameraPortraitCw90 => '顺时针 90°';

  @override
  String get cameraPortraitCcw90 => '逆时针 90°';

  @override
  String get cameraPortraitHorizontal => '横向';

  @override
  String get splitSideCompactValue => '左右 62:38';

  @override
  String get splitSideBySideValue => '左右 1:1';

  @override
  String get releaseNotesTag => '更新手记';

  @override
  String releaseNotesTitle(String version) {
    return 'GearLab 已更新至 v$version';
  }

  @override
  String get releaseHighlight1 => '新增多款相机机身模板，机身库达 119 款';

  @override
  String get releaseHighlight2 => '机身背景支持毛玻璃模糊、吸管取色与自定义背景图';

  @override
  String get releaseHighlight3 => '新增 4 款复古精选字体，并支持导入本地字体文件';

  @override
  String get releaseStarNote =>
      'GearLab 免费开源，如果它帮到了你的作品，欢迎在 GitHub 点一颗 Star 支持。';

  @override
  String get releaseGoStar => '前往 GitHub 点 Star';

  @override
  String get releaseStartUsing => '开始使用';

  @override
  String updateDialogTitle(String version) {
    return '发现新版本 v$version';
  }

  @override
  String get updateDialogBody => 'GitHub Releases 已发布新版本，可前往下载最新安装包。';

  @override
  String get updateIgnoreVersion => '忽略此版本';

  @override
  String get updateRemindLater => '稍后提醒';

  @override
  String get fontPickerTitle => '选择字体';

  @override
  String get fontGroupBasic => '基础字体';

  @override
  String get fontGroupVintage => '复古精选';

  @override
  String get fontGroupCustom => '我的字体';

  @override
  String get fontImportLocal => '导入本地字体 (.ttf / .otf)';

  @override
  String get fontFamilySystemSubtitle => '跟随系统';

  @override
  String get fontPreviewHint => '悬停或按 ↑↓ 键实时预览';
}
