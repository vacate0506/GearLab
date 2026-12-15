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
  String get importPhotos => '导入照片';

  @override
  String get exportWork => '导出作品';

  @override
  String get exportShort => '导出';

  @override
  String exportAll(Object count) {
    return '导出 $count 张作品';
  }

  @override
  String get exportCurrent => '导出当前';

  @override
  String get library => '照片库';

  @override
  String get syncAll => '同步全部';

  @override
  String get reset => '重置';

  @override
  String get emptyLibraryTitle => '还没有照片';

  @override
  String get emptyLibraryBody => '导入照片后，它们会在这里排成胶片条';

  @override
  String get emptyStageTitle => '把照片装进相机里';

  @override
  String get emptyStageBody => '导入照片，套入真实机身屏幕，自由调整图文比例后导出';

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
  String browseAllCameras(Object count) {
    return '全部 $count 款';
  }

  @override
  String get cameraPanelNote => '点选机身立即套用到当前照片';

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
  String get cameraAliasSigma => '适马';

  @override
  String get cameraAliasDji => '大疆 灵眸 pocket 御 晓 悟';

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
  String get cameraFinishRed => '红';

  @override
  String get noCameraMatch => '没有匹配的机身';

  @override
  String get previousPhoto => '上一张';

  @override
  String get nextPhoto => '下一张';

  @override
  String get titleLabel => '标题';

  @override
  String get titleHint => '留空则使用相机型号';

  @override
  String get cameraFieldDate => '拍摄时间';

  @override
  String get cameraFieldLocation => '地点';

  @override
  String get cameraLocationHint => '输入拍摄地点';

  @override
  String get cameraLocationSyncNote => '地点支持同步应用到全部照片';

  @override
  String get cameraTitleSyncNote => '留空则自动显示当前相机型号';

  @override
  String get splitValue => '上下 1:1';

  @override
  String get cameraSize => '相机大小';

  @override
  String get layoutNote => '照片完整不裁切，隐藏文字仍保持当前版面比例';

  @override
  String get backgroundLabel => '相机背景';

  @override
  String get backdropColorLabel => '背景颜色';

  @override
  String get fill => '填满';

  @override
  String get fit => '完整';

  @override
  String get glare => '反光';

  @override
  String get screenNote => '填满时照片铺满屏幕，完整时保留屏幕黑边';

  @override
  String get exportTitle => '导出作品';

  @override
  String get exportSubtitle => '使用每张照片各自的设置，生成本地作品';

  @override
  String get exportSubtitleSingle => '按当前排版设置生成本地作品';

  @override
  String exportSubtitleCollage(int count) {
    return '将已选 $count 张照片合成为本地拼图作品';
  }

  @override
  String exportSubtitleSlice(int count) {
    return '按光学切线无损导出 $count 张独立切片 JPG';
  }

  @override
  String exportOutputSliceDims(int count, int width, int height) {
    return '$count 张 · 单张 $width × $height px';
  }

  @override
  String exportOutputBatchWidth(int width) {
    return '输出宽 $width px · 按各图比例自适应高度';
  }

  @override
  String get scope => '导出范围';

  @override
  String get scopeCurrent => '当前单张';

  @override
  String scopeAll(Object count) {
    return '全部 $count 张';
  }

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
  String get qualityHint => '默认 90：兼顾高画质与文件体积';

  @override
  String get saveTo => '保存到';

  @override
  String get exportChangeFolder => '更改';

  @override
  String get exportPickFolderTitle => '选择导出文件夹';

  @override
  String get galleryFolder => '系统相册 · GearLab';

  @override
  String get galleryNote => '默认保存到系统相册 GearLab，可在相册中直接查看';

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
    return '已生成 $count 张作品';
  }

  @override
  String get exportDoneBodyOne => '已生成 1 张作品';

  @override
  String get exportOpenFolder => '打开文件夹';

  @override
  String get exportOpenFolderFailed => '打开文件夹失败，请手动前往该目录';

  @override
  String get exportShare => '分享';

  @override
  String get exportClose => '完成';

  @override
  String get exportFailedTitle => '导出失败';

  @override
  String get exportPartialTitle => '部分导出失败';

  @override
  String exportPartialBody(int ok, int failed) {
    return '已生成 $ok 张，$failed 张失败';
  }

  @override
  String exportAllFailedBody(int count) {
    return '$count 张导出失败';
  }

  @override
  String exportMoreErrors(int count) {
    return '另有 $count 条错误';
  }

  @override
  String get exportErrorUnknown => '导出失败，请重试或尝试较低输出尺寸';

  @override
  String get exportGallerySaved => '已保存到系统相册 GearLab';

  @override
  String get clearPhotos => '清空';

  @override
  String get clearConfirmTitle => '清空照片库？';

  @override
  String clearConfirmBody(int count) {
    return '将移除全部 $count 张照片及其当前排版与撤销记录，且无法撤销（磁盘原图不受影响）。';
  }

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
    return '$width px';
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
  String get preferencesNote => '偏好会保存到本机，并在下次启动时恢复';

  @override
  String get aboutLocal => '照片处理全部在本机完成，不上传';

  @override
  String get watermarkSectionText => '文字与 EXIF';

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
  String get watermarkBgBlur => '毛玻璃';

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
  String get watermarkFieldDate => '拍摄时间';

  @override
  String get watermarkFieldCustom => '自定义文字';

  @override
  String get watermarkCustomHint => '添加签名、地点或一句话';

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
  String get stageFooterWatermark => '印框水印';

  @override
  String get modeCameraShort => '机身';

  @override
  String get modeWatermarkShort => '印框';

  @override
  String get modeFilmShort => '胶卷';

  @override
  String get modeCollage => '拼图';

  @override
  String get cameraCategoryDigital => '数码';

  @override
  String get cameraCategoryFilm => '胶片';

  @override
  String get cameraCategoryDrone => '无人机';

  @override
  String get cameraCategoryCustom => '自定义';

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
  String get collageTabStyle => '样式';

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
  String get collageHeaderHint => '例如：秋日散步';

  @override
  String get collageShowNumbers => '显示序号';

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
  String get sheetExpand => '展开面板';

  @override
  String get cancelExport => '中断导出';

  @override
  String get cancellingExport => '正在中断…';

  @override
  String get exportCancelled => '已中断导出';

  @override
  String exportCancelledBody(Object count) {
    return '已中断导出，已完成 $count 张';
  }

  @override
  String get exportCancelledNone => '已中断导出，未生成文件';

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
  String get watermarkParamsHint => '例如：35mm f/2.0 1/500s ISO 100';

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
  String get watermarkFont => '字体';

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
    return '将当前选中照片切分为 $count 张独立图片';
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
  String get importFailed => '导入照片失败，请检查文件格式或访问权限';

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
  String get colorHexInvalid => '请输入 6 位十六进制色值，如 #FFFFFF';

  @override
  String get colorHexInvalidAlpha => '请输入 6 或 8 位十六进制色值，如 #80FFFFFF';

  @override
  String get colorSaturationIncrease => '提高饱和度';

  @override
  String get colorSaturationDecrease => '降低饱和度';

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
  String get filmBodyAndRollLabel => '片门与编号';

  @override
  String get filmSwapCamera => '随机片门质感';

  @override
  String get filmAdvanceFrame => '切换齿孔/编号';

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
  String get cameraBgInvalidImage => '无法读取所选背景图，请改选 PNG / JPG / WebP 图片';

  @override
  String get cameraEyedropper => '吸管取色';

  @override
  String get cameraEyedropperHint => '点击或拖动照片吸取背景色';

  @override
  String get cameraEyedropperTouchHint => '任意处滑动移准星，点方向键微调';

  @override
  String get cameraEyedropperApply => '应用';

  @override
  String get cameraEyedropperNudgeUp => '上移取色点';

  @override
  String get cameraEyedropperNudgeDown => '下移取色点';

  @override
  String get cameraEyedropperNudgeLeft => '左移取色点';

  @override
  String get cameraEyedropperNudgeRight => '右移取色点';

  @override
  String get cameraTitleScale => '标题字号';

  @override
  String get cameraSubtitleScale => '信息字号';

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
  String get cameraLayoutPhotoAndBody => '图文拼排';

  @override
  String get cameraLayoutBodyOnly => '仅显示相机';

  @override
  String cameraSoloFooterValue(String aspect) {
    return '仅相机 $aspect';
  }

  @override
  String get cameraSoloLayoutNote => '照片继续嵌入相机屏幕，可搭配纯色、毛玻璃或图片背景';

  @override
  String get cameraSoloFilmLayoutNote => '无屏机身展示正视图，可搭配纯色、毛玻璃或图片背景';

  @override
  String get releaseNotesTag => '更新手记';

  @override
  String releaseNotesTitle(String version) {
    return 'GearLab 已更新至 v$version';
  }

  @override
  String releaseHighlight1(int count) {
    return '机身库扩充至 $count 款并支持 EXIF 自动匹配，新增「自定义相机模板」（含实时去白底与 2× 屏幕框选）';
  }

  @override
  String get releaseHighlight2 => '胶卷升级为独立顶级模式；机身模式新增「仅显示相机」、加粗/斜体与 EXIF 拖拽排序';

  @override
  String get releaseHighlight3 => '新增 20 步样式与 EXIF 撤销/重做、局部重置与同步全部可撤销';

  @override
  String get releaseHighlight4 =>
      '新增触控吸管 7×7 放大镜与方向微调、跨模式 35mm 等效焦距、macOS 原生体验与每日首次打开更新检测';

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
  String get updateDialogBody => 'GitHub Releases 已发布新版本，可前往下载最新安装包';

  @override
  String get updateIgnoreVersion => '忽略此版本';

  @override
  String get updateRemindLater => '稍后提醒';

  @override
  String get fontPickerTitle => '选择字体';

  @override
  String get fontGroupBasic => '基础字体';

  @override
  String get fontGroupVintage => '复古风格';

  @override
  String get fontGroupCustom => '我的字体';

  @override
  String get fontImportLocal => '导入本地字体 (.ttf / .otf)';

  @override
  String get fontFamilySystemSubtitle => '跟随系统';

  @override
  String get fontPreviewHint => '悬停或按 ↑↓ 键实时预览';

  @override
  String get watermarkGroupLeft => '左栏内容';

  @override
  String get watermarkGroupRight => '右栏内容';

  @override
  String get watermarkGroupOrder => '显示顺序 · 拖拽调整';

  @override
  String get watermarkGroupStyle => '字体与样式';

  @override
  String get watermarkTapToEditHint => '点击填写';

  @override
  String watermarkEditTitle(String field) {
    return '编辑$field';
  }

  @override
  String watermarkExifOriginalNote(String value) {
    return '原图 EXIF：$value';
  }

  @override
  String get watermarkExifManualNote => '未读取到 EXIF，手动填写仅作用于当前照片';

  @override
  String get watermarkCustomSyncNote => '自定义文字支持同步应用到全部照片';

  @override
  String get watermarkClearText => '清空文字';

  @override
  String get watermarkDragHandle => '拖拽排序';

  @override
  String get emptyStageWatermarkTitle => '给照片加上画廊印框';

  @override
  String get emptyStageWatermarkBody => '自动读取机型、镜头与拍摄参数，支持毛玻璃或纯色画廊印框';

  @override
  String get emptyStageFilmTitle => '把照片装进经典胶卷片边';

  @override
  String get emptyStageFilmBody => '内置 25 款正片/负片/黑白胶卷与石英日期后背，还原暗房片边质感';

  @override
  String get emptyStageCollageTitle => '把多张照片拼成画册';

  @override
  String get emptyStageCollageBody => '支持九宫格、长图、前后对比与社交切图，画布内可拖动微调构图';

  @override
  String get exifPendingImport => '导入照片后自动读取';

  @override
  String resetConfirmTitleMode(String mode) {
    return '重置「$mode」设置？';
  }

  @override
  String resetConfirmBodyScoped(String mode, String scope) {
    return '仅将「$mode」恢复默认（$scope），不影响其他模式，重置后可撤销。';
  }

  @override
  String get resetScopeCurrent => '仅当前照片';

  @override
  String resetScopeAll(int count) {
    return '全部 $count 张照片';
  }

  @override
  String resetDone(String mode) {
    return '已重置「$mode」设置';
  }

  @override
  String syncAllApplied(int count) {
    return '已开启同步全部，并应用到 $count 张照片';
  }

  @override
  String get workspaceSaved => '已保存工作区';

  @override
  String get watermarkFontImportFailed => '无法导入字体，请选择有效的 TTF 或 OTF 文件';

  @override
  String get galleryPickerLoadFailed => '读取相册失败';

  @override
  String get galleryPickerLoadFailedHint => '请检查存储权限后重试';

  @override
  String get retry => '重试';

  @override
  String get exportErrorTimeout => '渲染超时，请尝试较低输出尺寸后重试';

  @override
  String get exportErrorStorage => '写入文件失败，请检查存储空间或目录权限';

  @override
  String get menuFile => '文件';

  @override
  String get menuEdit => '编辑';

  @override
  String get menuWindow => '窗口';

  @override
  String get menuSaveWorkspace => '保存工作区';

  @override
  String get customCameraAdd => '添加自定义模板';

  @override
  String get customCameraAddShort => '新增模板';

  @override
  String get customCameraEditTitle => '编辑自定义模板';

  @override
  String get customCameraCreateTitle => '添加自定义相机模板';

  @override
  String get customCameraSpecTitle => '模板图片规格建议';

  @override
  String get customCameraSpecBody =>
      '推荐透明底 PNG / WebP（也兼容白底 JPG），建议长边 600–1200 px，导入自动等比缩至 ≤960 px 本地托管。';

  @override
  String get customCameraPickImage => '选择模板图片';

  @override
  String get customCameraReplaceImage => '更换图片';

  @override
  String get customCameraInvalidImage =>
      '无法读取该图片，请选择有效的 PNG / WebP / JPG（≥32 px）';

  @override
  String customCameraImageInfo(int width, int height, String alpha) {
    return '$width × $height · $alpha';
  }

  @override
  String get customCameraAlphaTransparent => '透明底';

  @override
  String get customCameraAlphaOpaque => '不透明底';

  @override
  String get customCameraRemoveWhiteBg => '自动去除纯白背景';

  @override
  String get customCameraRemoveWhiteBgHint => '适用于白底产品图，导入时自动抠去外围纯白底色';

  @override
  String get customCameraModelLabel => '机型名称';

  @override
  String get customCameraModelHint => '例如：Mavic 3 Pro / GR III';

  @override
  String get customCameraBrandLabel => '品牌（选填）';

  @override
  String get customCameraBrandHint => '例如：DJI / RICOH（留空归为 CUSTOM）';

  @override
  String get customCameraHasScreen => '含机内屏幕';

  @override
  String get customCameraHasScreenHint => '开启后在下方框选屏幕区域；胶片机、无人机等无屏器材请关闭';

  @override
  String get customCameraScreenDragHint => '拖动框内移动，拖边角缩放；放大 2× 后可拖动画面微调';

  @override
  String get customCameraScreenDragHintDesktop =>
      '拖动框内移位、边角缩放；支持 2× 放大平移与方向键（Shift/Alt）微调';

  @override
  String get customCameraDiscardConfirm => '当前自定义模板有未保存修改，确定要放弃吗？';

  @override
  String get customCameraKeepEditing => '继续编辑';

  @override
  String get customCameraDiscard => '放弃修改';

  @override
  String get customCameraNeedImage => '请先选择一张机身图片';

  @override
  String get customCameraNeedModel => '请填写机型名称后保存';

  @override
  String get customCameraZoomIn => '放大 2×';

  @override
  String get customCameraZoomReset => '还原 1×';

  @override
  String get customCameraResetScreen => '居中重置';

  @override
  String get customCameraSave => '保存模板';

  @override
  String get customCameraDelete => '删除模板';

  @override
  String customCameraDeleteConfirm(String name) {
    return '删除「$name」？使用该模板的照片将自动切回默认机身。';
  }

  @override
  String get customCameraEmptyTitle => '还没有自定义模板';

  @override
  String get customCameraEmptyHint => '上传透明底或白底相机/无人机图片，自由框选屏幕区域并长期保存';

  @override
  String get customCameraEditTooltip => '编辑模板';

  @override
  String collageSlotLimitReached(int max) {
    return '当前模板最多 $max 张，请先取消一张';
  }

  @override
  String get collageMinOnePhoto => '拼图至少需要保留 1 张照片';

  @override
  String get redo => '重做';

  @override
  String get undoApplied => '已撤销';

  @override
  String get redoApplied => '已重做';

  @override
  String get menuCut => '剪切';

  @override
  String get menuCopy => '复制';

  @override
  String get menuPaste => '粘贴';

  @override
  String get menuSelectAll => '全选';

  @override
  String watermarkFontDeleteConfirm(String name) {
    return '删除自定义字体「$name」？使用该字体的排版将恢复为默认字体。';
  }

  @override
  String exifCameraSuggestionLabel(String camera) {
    return '检测到 EXIF：$camera';
  }

  @override
  String get exifCameraSuggestionApply => '切换机身';

  @override
  String get collageSelectReorder => '选图与排序';

  @override
  String get customCameraCutoutPreviewing => '正在预览去白底…';

  @override
  String customCameraScreenSemantics(int x, int y, int w, int h) {
    return '位置 $x%，$y%，尺寸 $w% × $h%';
  }

  @override
  String get customCameraActionMoveLeft => '左移屏幕框';

  @override
  String get customCameraActionMoveRight => '右移屏幕框';

  @override
  String get customCameraActionMoveUp => '上移屏幕框';

  @override
  String get customCameraActionMoveDown => '下移屏幕框';

  @override
  String get clearSearch => '清空搜索';

  @override
  String get sectionLayoutAndScreen => '版面与屏幕';

  @override
  String get syncAllTooltip => '开启后，立即将当前排版应用到全部照片并保持后续同步';

  @override
  String releaseNotesWelcomeTitle(String version) {
    return '欢迎使用 GearLab v$version';
  }

  @override
  String get shortcutsTitle => '快捷键';

  @override
  String get shortcutsPrevNext => '切换上一张 / 下一张照片';

  @override
  String get shortcutsRemoveSelected => '移除当前照片';

  @override
  String get shortcutsExitTool => '退出吸管或关闭弹窗';

  @override
  String get colorRevertOriginal => '恢复原色';
}
