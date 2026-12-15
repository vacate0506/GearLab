import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In zh, this message translates to:
  /// **'GearLab 器材研究所'**
  String get appTitle;

  /// No description provided for @importPhotos.
  ///
  /// In zh, this message translates to:
  /// **'导入照片'**
  String get importPhotos;

  /// No description provided for @exportWork.
  ///
  /// In zh, this message translates to:
  /// **'导出作品'**
  String get exportWork;

  /// No description provided for @exportShort.
  ///
  /// In zh, this message translates to:
  /// **'导出'**
  String get exportShort;

  /// No description provided for @exportAll.
  ///
  /// In zh, this message translates to:
  /// **'导出 {count} 张作品'**
  String exportAll(Object count);

  /// No description provided for @exportCurrent.
  ///
  /// In zh, this message translates to:
  /// **'导出当前'**
  String get exportCurrent;

  /// No description provided for @library.
  ///
  /// In zh, this message translates to:
  /// **'照片库'**
  String get library;

  /// No description provided for @syncAll.
  ///
  /// In zh, this message translates to:
  /// **'同步全部'**
  String get syncAll;

  /// No description provided for @reset.
  ///
  /// In zh, this message translates to:
  /// **'重置'**
  String get reset;

  /// No description provided for @emptyLibraryTitle.
  ///
  /// In zh, this message translates to:
  /// **'还没有照片'**
  String get emptyLibraryTitle;

  /// No description provided for @emptyLibraryBody.
  ///
  /// In zh, this message translates to:
  /// **'导入照片后，它们会在这里排成胶片条'**
  String get emptyLibraryBody;

  /// No description provided for @emptyStageTitle.
  ///
  /// In zh, this message translates to:
  /// **'把照片装进相机里'**
  String get emptyStageTitle;

  /// No description provided for @emptyStageBody.
  ///
  /// In zh, this message translates to:
  /// **'导入照片，套入真实机身屏幕，自由调整图文比例后导出'**
  String get emptyStageBody;

  /// No description provided for @sectionCamera.
  ///
  /// In zh, this message translates to:
  /// **'相机模板'**
  String get sectionCamera;

  /// No description provided for @sectionText.
  ///
  /// In zh, this message translates to:
  /// **'标题与文字'**
  String get sectionText;

  /// No description provided for @sectionLayout.
  ///
  /// In zh, this message translates to:
  /// **'版面'**
  String get sectionLayout;

  /// No description provided for @sectionBackground.
  ///
  /// In zh, this message translates to:
  /// **'相机背景'**
  String get sectionBackground;

  /// No description provided for @sectionScreen.
  ///
  /// In zh, this message translates to:
  /// **'相机屏幕'**
  String get sectionScreen;

  /// No description provided for @tabCamera.
  ///
  /// In zh, this message translates to:
  /// **'相机'**
  String get tabCamera;

  /// No description provided for @tabText.
  ///
  /// In zh, this message translates to:
  /// **'文字'**
  String get tabText;

  /// No description provided for @tabLayout.
  ///
  /// In zh, this message translates to:
  /// **'版面'**
  String get tabLayout;

  /// No description provided for @tabBackground.
  ///
  /// In zh, this message translates to:
  /// **'背景'**
  String get tabBackground;

  /// No description provided for @browseAllCameras.
  ///
  /// In zh, this message translates to:
  /// **'全部 {count} 款'**
  String browseAllCameras(Object count);

  /// No description provided for @cameraPanelNote.
  ///
  /// In zh, this message translates to:
  /// **'点选机身立即套用到当前照片'**
  String get cameraPanelNote;

  /// No description provided for @cameraSearchHint.
  ///
  /// In zh, this message translates to:
  /// **'搜索品牌或型号'**
  String get cameraSearchHint;

  /// No description provided for @cameraAliasFujifilm.
  ///
  /// In zh, this message translates to:
  /// **'富士 富士胶片'**
  String get cameraAliasFujifilm;

  /// No description provided for @cameraAliasNikon.
  ///
  /// In zh, this message translates to:
  /// **'尼康'**
  String get cameraAliasNikon;

  /// No description provided for @cameraAliasCanon.
  ///
  /// In zh, this message translates to:
  /// **'佳能'**
  String get cameraAliasCanon;

  /// No description provided for @cameraAliasSony.
  ///
  /// In zh, this message translates to:
  /// **'索尼'**
  String get cameraAliasSony;

  /// No description provided for @cameraAliasLumix.
  ///
  /// In zh, this message translates to:
  /// **'松下'**
  String get cameraAliasLumix;

  /// No description provided for @cameraAliasRicoh.
  ///
  /// In zh, this message translates to:
  /// **'理光'**
  String get cameraAliasRicoh;

  /// No description provided for @cameraAliasOlympus.
  ///
  /// In zh, this message translates to:
  /// **'奥林巴斯 奥巴 喵兔'**
  String get cameraAliasOlympus;

  /// No description provided for @cameraAliasOmSystem.
  ///
  /// In zh, this message translates to:
  /// **'奥之心 奥林巴斯 奥巴 om olympus'**
  String get cameraAliasOmSystem;

  /// No description provided for @cameraAliasContax.
  ///
  /// In zh, this message translates to:
  /// **'康泰时'**
  String get cameraAliasContax;

  /// No description provided for @cameraAliasLeica.
  ///
  /// In zh, this message translates to:
  /// **'徕卡'**
  String get cameraAliasLeica;

  /// No description provided for @cameraAliasPentax.
  ///
  /// In zh, this message translates to:
  /// **'宾得'**
  String get cameraAliasPentax;

  /// No description provided for @cameraAliasRollei.
  ///
  /// In zh, this message translates to:
  /// **'禄来 禄莱'**
  String get cameraAliasRollei;

  /// No description provided for @cameraAliasHasselblad.
  ///
  /// In zh, this message translates to:
  /// **'哈苏'**
  String get cameraAliasHasselblad;

  /// No description provided for @cameraAliasMinolta.
  ///
  /// In zh, this message translates to:
  /// **'美能达'**
  String get cameraAliasMinolta;

  /// No description provided for @cameraAliasSigma.
  ///
  /// In zh, this message translates to:
  /// **'适马'**
  String get cameraAliasSigma;

  /// No description provided for @cameraAliasDji.
  ///
  /// In zh, this message translates to:
  /// **'大疆 灵眸 pocket 御 晓 悟'**
  String get cameraAliasDji;

  /// No description provided for @filterAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get filterAll;

  /// No description provided for @filterRecent.
  ///
  /// In zh, this message translates to:
  /// **'最近'**
  String get filterRecent;

  /// No description provided for @filterFavorites.
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get filterFavorites;

  /// No description provided for @favoriteCamera.
  ///
  /// In zh, this message translates to:
  /// **'收藏'**
  String get favoriteCamera;

  /// No description provided for @unfavoriteCamera.
  ///
  /// In zh, this message translates to:
  /// **'取消收藏'**
  String get unfavoriteCamera;

  /// No description provided for @cameraFinishBlack.
  ///
  /// In zh, this message translates to:
  /// **'黑'**
  String get cameraFinishBlack;

  /// No description provided for @cameraFinishSilver.
  ///
  /// In zh, this message translates to:
  /// **'银'**
  String get cameraFinishSilver;

  /// No description provided for @cameraFinishGreen.
  ///
  /// In zh, this message translates to:
  /// **'绿'**
  String get cameraFinishGreen;

  /// No description provided for @cameraFinishWhite.
  ///
  /// In zh, this message translates to:
  /// **'白'**
  String get cameraFinishWhite;

  /// No description provided for @cameraFinishOrange.
  ///
  /// In zh, this message translates to:
  /// **'橙'**
  String get cameraFinishOrange;

  /// No description provided for @cameraFinishRed.
  ///
  /// In zh, this message translates to:
  /// **'红'**
  String get cameraFinishRed;

  /// No description provided for @noCameraMatch.
  ///
  /// In zh, this message translates to:
  /// **'没有匹配的机身'**
  String get noCameraMatch;

  /// No description provided for @previousPhoto.
  ///
  /// In zh, this message translates to:
  /// **'上一张'**
  String get previousPhoto;

  /// No description provided for @nextPhoto.
  ///
  /// In zh, this message translates to:
  /// **'下一张'**
  String get nextPhoto;

  /// No description provided for @titleLabel.
  ///
  /// In zh, this message translates to:
  /// **'标题'**
  String get titleLabel;

  /// No description provided for @titleHint.
  ///
  /// In zh, this message translates to:
  /// **'留空则使用相机型号'**
  String get titleHint;

  /// No description provided for @cameraFieldDate.
  ///
  /// In zh, this message translates to:
  /// **'拍摄时间'**
  String get cameraFieldDate;

  /// No description provided for @cameraFieldLocation.
  ///
  /// In zh, this message translates to:
  /// **'地点'**
  String get cameraFieldLocation;

  /// No description provided for @cameraLocationHint.
  ///
  /// In zh, this message translates to:
  /// **'输入拍摄地点'**
  String get cameraLocationHint;

  /// No description provided for @cameraLocationSyncNote.
  ///
  /// In zh, this message translates to:
  /// **'地点支持同步应用到全部照片'**
  String get cameraLocationSyncNote;

  /// No description provided for @cameraTitleSyncNote.
  ///
  /// In zh, this message translates to:
  /// **'留空则自动显示当前相机型号'**
  String get cameraTitleSyncNote;

  /// No description provided for @splitValue.
  ///
  /// In zh, this message translates to:
  /// **'上下 1:1'**
  String get splitValue;

  /// No description provided for @cameraSize.
  ///
  /// In zh, this message translates to:
  /// **'相机大小'**
  String get cameraSize;

  /// No description provided for @layoutNote.
  ///
  /// In zh, this message translates to:
  /// **'照片完整不裁切，隐藏文字仍保持当前版面比例'**
  String get layoutNote;

  /// No description provided for @backgroundLabel.
  ///
  /// In zh, this message translates to:
  /// **'相机背景'**
  String get backgroundLabel;

  /// No description provided for @backdropColorLabel.
  ///
  /// In zh, this message translates to:
  /// **'背景颜色'**
  String get backdropColorLabel;

  /// No description provided for @fill.
  ///
  /// In zh, this message translates to:
  /// **'填满'**
  String get fill;

  /// No description provided for @fit.
  ///
  /// In zh, this message translates to:
  /// **'完整'**
  String get fit;

  /// No description provided for @glare.
  ///
  /// In zh, this message translates to:
  /// **'反光'**
  String get glare;

  /// No description provided for @screenNote.
  ///
  /// In zh, this message translates to:
  /// **'填满时照片铺满屏幕，完整时保留屏幕黑边'**
  String get screenNote;

  /// No description provided for @exportTitle.
  ///
  /// In zh, this message translates to:
  /// **'导出作品'**
  String get exportTitle;

  /// No description provided for @exportSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'使用每张照片各自的设置，生成本地作品'**
  String get exportSubtitle;

  /// No description provided for @exportSubtitleSingle.
  ///
  /// In zh, this message translates to:
  /// **'按当前排版设置生成本地作品'**
  String get exportSubtitleSingle;

  /// No description provided for @exportSubtitleCollage.
  ///
  /// In zh, this message translates to:
  /// **'将已选 {count} 张照片合成为本地拼图作品'**
  String exportSubtitleCollage(int count);

  /// No description provided for @exportSubtitleSlice.
  ///
  /// In zh, this message translates to:
  /// **'按光学切线无损导出 {count} 张独立切片 JPG'**
  String exportSubtitleSlice(int count);

  /// No description provided for @exportOutputSliceDims.
  ///
  /// In zh, this message translates to:
  /// **'{count} 张 · 单张 {width} × {height} px'**
  String exportOutputSliceDims(int count, int width, int height);

  /// No description provided for @exportOutputBatchWidth.
  ///
  /// In zh, this message translates to:
  /// **'输出宽 {width} px · 按各图比例自适应高度'**
  String exportOutputBatchWidth(int width);

  /// No description provided for @scope.
  ///
  /// In zh, this message translates to:
  /// **'导出范围'**
  String get scope;

  /// No description provided for @scopeCurrent.
  ///
  /// In zh, this message translates to:
  /// **'当前单张'**
  String get scopeCurrent;

  /// No description provided for @scopeAll.
  ///
  /// In zh, this message translates to:
  /// **'全部 {count} 张'**
  String scopeAll(Object count);

  /// No description provided for @outputSize.
  ///
  /// In zh, this message translates to:
  /// **'输出尺寸'**
  String get outputSize;

  /// No description provided for @size1440.
  ///
  /// In zh, this message translates to:
  /// **'2K'**
  String get size1440;

  /// No description provided for @size2160.
  ///
  /// In zh, this message translates to:
  /// **'超清'**
  String get size2160;

  /// No description provided for @size4096.
  ///
  /// In zh, this message translates to:
  /// **'4K'**
  String get size4096;

  /// No description provided for @quality.
  ///
  /// In zh, this message translates to:
  /// **'JPG 画质'**
  String get quality;

  /// No description provided for @qualityHint.
  ///
  /// In zh, this message translates to:
  /// **'默认 90：兼顾高画质与文件体积'**
  String get qualityHint;

  /// No description provided for @saveTo.
  ///
  /// In zh, this message translates to:
  /// **'保存到'**
  String get saveTo;

  /// No description provided for @exportChangeFolder.
  ///
  /// In zh, this message translates to:
  /// **'更改'**
  String get exportChangeFolder;

  /// No description provided for @exportPickFolderTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择导出文件夹'**
  String get exportPickFolderTitle;

  /// No description provided for @galleryFolder.
  ///
  /// In zh, this message translates to:
  /// **'系统相册 · GearLab'**
  String get galleryFolder;

  /// No description provided for @galleryNote.
  ///
  /// In zh, this message translates to:
  /// **'默认保存到系统相册 GearLab，可在相册中直接查看'**
  String get galleryNote;

  /// No description provided for @cancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get cancel;

  /// No description provided for @startExport.
  ///
  /// In zh, this message translates to:
  /// **'开始导出'**
  String get startExport;

  /// No description provided for @exporting.
  ///
  /// In zh, this message translates to:
  /// **'正在导出'**
  String get exporting;

  /// No description provided for @preparingExport.
  ///
  /// In zh, this message translates to:
  /// **'正在准备…'**
  String get preparingExport;

  /// No description provided for @exportFolderFallback.
  ///
  /// In zh, this message translates to:
  /// **'所选目录不可写，已改存到 {folder}'**
  String exportFolderFallback(Object folder);

  /// No description provided for @exportProgress.
  ///
  /// In zh, this message translates to:
  /// **'{done} / {total}'**
  String exportProgress(Object done, Object total);

  /// No description provided for @exportDone.
  ///
  /// In zh, this message translates to:
  /// **'导出完成'**
  String get exportDone;

  /// No description provided for @exportDoneBody.
  ///
  /// In zh, this message translates to:
  /// **'已生成 {count} 张作品'**
  String exportDoneBody(Object count);

  /// No description provided for @exportDoneBodyOne.
  ///
  /// In zh, this message translates to:
  /// **'已生成 1 张作品'**
  String get exportDoneBodyOne;

  /// No description provided for @exportOpenFolder.
  ///
  /// In zh, this message translates to:
  /// **'打开文件夹'**
  String get exportOpenFolder;

  /// No description provided for @exportOpenFolderFailed.
  ///
  /// In zh, this message translates to:
  /// **'打开文件夹失败，请手动前往该目录'**
  String get exportOpenFolderFailed;

  /// No description provided for @exportShare.
  ///
  /// In zh, this message translates to:
  /// **'分享'**
  String get exportShare;

  /// No description provided for @exportClose.
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get exportClose;

  /// No description provided for @exportFailedTitle.
  ///
  /// In zh, this message translates to:
  /// **'导出失败'**
  String get exportFailedTitle;

  /// No description provided for @exportPartialTitle.
  ///
  /// In zh, this message translates to:
  /// **'部分导出失败'**
  String get exportPartialTitle;

  /// No description provided for @exportPartialBody.
  ///
  /// In zh, this message translates to:
  /// **'已生成 {ok} 张，{failed} 张失败'**
  String exportPartialBody(int ok, int failed);

  /// No description provided for @exportAllFailedBody.
  ///
  /// In zh, this message translates to:
  /// **'{count} 张导出失败'**
  String exportAllFailedBody(int count);

  /// No description provided for @exportMoreErrors.
  ///
  /// In zh, this message translates to:
  /// **'另有 {count} 条错误'**
  String exportMoreErrors(int count);

  /// No description provided for @exportErrorUnknown.
  ///
  /// In zh, this message translates to:
  /// **'导出失败，请重试或尝试较低输出尺寸'**
  String get exportErrorUnknown;

  /// No description provided for @exportGallerySaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存到系统相册 GearLab'**
  String get exportGallerySaved;

  /// No description provided for @clearPhotos.
  ///
  /// In zh, this message translates to:
  /// **'清空'**
  String get clearPhotos;

  /// No description provided for @clearConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'清空照片库？'**
  String get clearConfirmTitle;

  /// No description provided for @clearConfirmBody.
  ///
  /// In zh, this message translates to:
  /// **'将移除全部 {count} 张照片及其当前排版与撤销记录，且无法撤销（磁盘原图不受影响）。'**
  String clearConfirmBody(int count);

  /// No description provided for @deletePhoto.
  ///
  /// In zh, this message translates to:
  /// **'移除照片'**
  String get deletePhoto;

  /// No description provided for @theme.
  ///
  /// In zh, this message translates to:
  /// **'主题'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get themeDark;

  /// No description provided for @language.
  ///
  /// In zh, this message translates to:
  /// **'语言'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get languageSystem;

  /// No description provided for @languageZh.
  ///
  /// In zh, this message translates to:
  /// **'中文'**
  String get languageZh;

  /// No description provided for @languageEn.
  ///
  /// In zh, this message translates to:
  /// **'English'**
  String get languageEn;

  /// No description provided for @preferences.
  ///
  /// In zh, this message translates to:
  /// **'偏好设置'**
  String get preferences;

  /// No description provided for @done.
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get done;

  /// No description provided for @allPhotos.
  ///
  /// In zh, this message translates to:
  /// **'{count} 张'**
  String allPhotos(Object count);

  /// No description provided for @allPhotosOne.
  ///
  /// In zh, this message translates to:
  /// **'1 张'**
  String get allPhotosOne;

  /// No description provided for @photoMeta.
  ///
  /// In zh, this message translates to:
  /// **'{width} × {height} · {camera}'**
  String photoMeta(Object camera, Object height, Object width);

  /// No description provided for @stageFooterFormat.
  ///
  /// In zh, this message translates to:
  /// **'JPG'**
  String get stageFooterFormat;

  /// No description provided for @stageFooterWidth.
  ///
  /// In zh, this message translates to:
  /// **'{width} px'**
  String stageFooterWidth(Object width);

  /// No description provided for @currentOf.
  ///
  /// In zh, this message translates to:
  /// **'{index} / {total}'**
  String currentOf(Object index, Object total);

  /// No description provided for @dropHint.
  ///
  /// In zh, this message translates to:
  /// **'拖入照片或文件夹'**
  String get dropHint;

  /// No description provided for @emptyExport.
  ///
  /// In zh, this message translates to:
  /// **'没有可导出的照片'**
  String get emptyExport;

  /// No description provided for @importedCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 张已导入'**
  String importedCount(Object count);

  /// No description provided for @importedCountOne.
  ///
  /// In zh, this message translates to:
  /// **'1 张已导入'**
  String get importedCountOne;

  /// No description provided for @preferencesNote.
  ///
  /// In zh, this message translates to:
  /// **'偏好会保存到本机，并在下次启动时恢复'**
  String get preferencesNote;

  /// No description provided for @aboutLocal.
  ///
  /// In zh, this message translates to:
  /// **'照片处理全部在本机完成，不上传'**
  String get aboutLocal;

  /// No description provided for @watermarkSectionText.
  ///
  /// In zh, this message translates to:
  /// **'文字与 EXIF'**
  String get watermarkSectionText;

  /// No description provided for @watermarkSectionBackdrop.
  ///
  /// In zh, this message translates to:
  /// **'背景与画幅'**
  String get watermarkSectionBackdrop;

  /// No description provided for @watermarkSectionFrame.
  ///
  /// In zh, this message translates to:
  /// **'照片框样式'**
  String get watermarkSectionFrame;

  /// No description provided for @watermarkTabText.
  ///
  /// In zh, this message translates to:
  /// **'文字'**
  String get watermarkTabText;

  /// No description provided for @watermarkTabBackdrop.
  ///
  /// In zh, this message translates to:
  /// **'背景'**
  String get watermarkTabBackdrop;

  /// No description provided for @watermarkTabFrame.
  ///
  /// In zh, this message translates to:
  /// **'样式'**
  String get watermarkTabFrame;

  /// No description provided for @watermarkUse35mm.
  ///
  /// In zh, this message translates to:
  /// **'等效 35mm 焦距'**
  String get watermarkUse35mm;

  /// No description provided for @watermarkTextScale.
  ///
  /// In zh, this message translates to:
  /// **'字号大小'**
  String get watermarkTextScale;

  /// No description provided for @watermarkBold.
  ///
  /// In zh, this message translates to:
  /// **'加粗'**
  String get watermarkBold;

  /// No description provided for @watermarkItalic.
  ///
  /// In zh, this message translates to:
  /// **'斜体'**
  String get watermarkItalic;

  /// No description provided for @watermarkBgBlur.
  ///
  /// In zh, this message translates to:
  /// **'毛玻璃'**
  String get watermarkBgBlur;

  /// No description provided for @watermarkBgSolid.
  ///
  /// In zh, this message translates to:
  /// **'纯色印框'**
  String get watermarkBgSolid;

  /// No description provided for @watermarkBlurAmount.
  ///
  /// In zh, this message translates to:
  /// **'模糊强度'**
  String get watermarkBlurAmount;

  /// No description provided for @watermarkAspect.
  ///
  /// In zh, this message translates to:
  /// **'画幅比例'**
  String get watermarkAspect;

  /// No description provided for @watermarkAspectOriginal.
  ///
  /// In zh, this message translates to:
  /// **'原图'**
  String get watermarkAspectOriginal;

  /// No description provided for @watermarkAspectLandscape.
  ///
  /// In zh, this message translates to:
  /// **'竖转横'**
  String get watermarkAspectLandscape;

  /// No description provided for @watermarkPhotoWidth.
  ///
  /// In zh, this message translates to:
  /// **'主图占比'**
  String get watermarkPhotoWidth;

  /// No description provided for @watermarkRadius.
  ///
  /// In zh, this message translates to:
  /// **'圆角'**
  String get watermarkRadius;

  /// No description provided for @watermarkShadow.
  ///
  /// In zh, this message translates to:
  /// **'阴影'**
  String get watermarkShadow;

  /// No description provided for @watermarkFieldModel.
  ///
  /// In zh, this message translates to:
  /// **'机型'**
  String get watermarkFieldModel;

  /// No description provided for @watermarkFieldParams.
  ///
  /// In zh, this message translates to:
  /// **'拍摄参数'**
  String get watermarkFieldParams;

  /// No description provided for @watermarkFieldLens.
  ///
  /// In zh, this message translates to:
  /// **'镜头'**
  String get watermarkFieldLens;

  /// No description provided for @watermarkFieldDate.
  ///
  /// In zh, this message translates to:
  /// **'拍摄时间'**
  String get watermarkFieldDate;

  /// No description provided for @watermarkFieldCustom.
  ///
  /// In zh, this message translates to:
  /// **'自定义文字'**
  String get watermarkFieldCustom;

  /// No description provided for @watermarkCustomHint.
  ///
  /// In zh, this message translates to:
  /// **'添加签名、地点或一句话'**
  String get watermarkCustomHint;

  /// No description provided for @watermarkMoveUp.
  ///
  /// In zh, this message translates to:
  /// **'上移'**
  String get watermarkMoveUp;

  /// No description provided for @watermarkMoveDown.
  ///
  /// In zh, this message translates to:
  /// **'下移'**
  String get watermarkMoveDown;

  /// No description provided for @watermarkEditCustom.
  ///
  /// In zh, this message translates to:
  /// **'编辑自定义文字'**
  String get watermarkEditCustom;

  /// No description provided for @watermarkFieldEmpty.
  ///
  /// In zh, this message translates to:
  /// **'未识别到 EXIF'**
  String get watermarkFieldEmpty;

  /// No description provided for @watermarkTextColor.
  ///
  /// In zh, this message translates to:
  /// **'字体颜色'**
  String get watermarkTextColor;

  /// No description provided for @watermarkTextColorAuto.
  ///
  /// In zh, this message translates to:
  /// **'自动'**
  String get watermarkTextColorAuto;

  /// No description provided for @stageFooterWatermark.
  ///
  /// In zh, this message translates to:
  /// **'印框水印'**
  String get stageFooterWatermark;

  /// No description provided for @modeCameraShort.
  ///
  /// In zh, this message translates to:
  /// **'机身'**
  String get modeCameraShort;

  /// No description provided for @modeWatermarkShort.
  ///
  /// In zh, this message translates to:
  /// **'印框'**
  String get modeWatermarkShort;

  /// No description provided for @modeFilmShort.
  ///
  /// In zh, this message translates to:
  /// **'胶卷'**
  String get modeFilmShort;

  /// No description provided for @modeCollage.
  ///
  /// In zh, this message translates to:
  /// **'拼图'**
  String get modeCollage;

  /// No description provided for @cameraCategoryDigital.
  ///
  /// In zh, this message translates to:
  /// **'数码'**
  String get cameraCategoryDigital;

  /// No description provided for @cameraCategoryFilm.
  ///
  /// In zh, this message translates to:
  /// **'胶片'**
  String get cameraCategoryFilm;

  /// No description provided for @cameraCategoryDrone.
  ///
  /// In zh, this message translates to:
  /// **'无人机'**
  String get cameraCategoryDrone;

  /// No description provided for @cameraCategoryCustom.
  ///
  /// In zh, this message translates to:
  /// **'自定义'**
  String get cameraCategoryCustom;

  /// No description provided for @collageSectionTemplate.
  ///
  /// In zh, this message translates to:
  /// **'拼图模板'**
  String get collageSectionTemplate;

  /// No description provided for @collageSectionLayout.
  ///
  /// In zh, this message translates to:
  /// **'画幅与间距'**
  String get collageSectionLayout;

  /// No description provided for @collageSectionStyle.
  ///
  /// In zh, this message translates to:
  /// **'背景与标题'**
  String get collageSectionStyle;

  /// No description provided for @collageTabTemplate.
  ///
  /// In zh, this message translates to:
  /// **'模板'**
  String get collageTabTemplate;

  /// No description provided for @collageTabLayout.
  ///
  /// In zh, this message translates to:
  /// **'布局'**
  String get collageTabLayout;

  /// No description provided for @collageTabStyle.
  ///
  /// In zh, this message translates to:
  /// **'样式'**
  String get collageTabStyle;

  /// No description provided for @collageTplGrid9.
  ///
  /// In zh, this message translates to:
  /// **'九宫格'**
  String get collageTplGrid9;

  /// No description provided for @collageTplGrid9Numbered.
  ///
  /// In zh, this message translates to:
  /// **'编号九宫格'**
  String get collageTplGrid9Numbered;

  /// No description provided for @collageTplGrid4.
  ///
  /// In zh, this message translates to:
  /// **'四宫格'**
  String get collageTplGrid4;

  /// No description provided for @collageTplGrid6.
  ///
  /// In zh, this message translates to:
  /// **'六宫格'**
  String get collageTplGrid6;

  /// No description provided for @collageTplTriptych.
  ///
  /// In zh, this message translates to:
  /// **'电影三联'**
  String get collageTplTriptych;

  /// No description provided for @collageTplLongV.
  ///
  /// In zh, this message translates to:
  /// **'竖拼长图'**
  String get collageTplLongV;

  /// No description provided for @collageTplLongH.
  ///
  /// In zh, this message translates to:
  /// **'横拼长图'**
  String get collageTplLongH;

  /// No description provided for @collageTplBeforeAfterH.
  ///
  /// In zh, this message translates to:
  /// **'左右对比'**
  String get collageTplBeforeAfterH;

  /// No description provided for @collageTplBeforeAfterV.
  ///
  /// In zh, this message translates to:
  /// **'上下对比'**
  String get collageTplBeforeAfterV;

  /// No description provided for @collageAspectAuto.
  ///
  /// In zh, this message translates to:
  /// **'自适应'**
  String get collageAspectAuto;

  /// No description provided for @collageOuterPadding.
  ///
  /// In zh, this message translates to:
  /// **'外边距'**
  String get collageOuterPadding;

  /// No description provided for @collageSpacing.
  ///
  /// In zh, this message translates to:
  /// **'图片间距'**
  String get collageSpacing;

  /// No description provided for @collageCornerRadius.
  ///
  /// In zh, this message translates to:
  /// **'圆角'**
  String get collageCornerRadius;

  /// No description provided for @collageShowHeader.
  ///
  /// In zh, this message translates to:
  /// **'顶部标题'**
  String get collageShowHeader;

  /// No description provided for @collageHeaderHint.
  ///
  /// In zh, this message translates to:
  /// **'例如：秋日散步'**
  String get collageHeaderHint;

  /// No description provided for @collageShowNumbers.
  ///
  /// In zh, this message translates to:
  /// **'显示序号'**
  String get collageShowNumbers;

  /// No description provided for @collageShowBaLabels.
  ///
  /// In zh, this message translates to:
  /// **'显示 Before / After 标识'**
  String get collageShowBaLabels;

  /// No description provided for @collageSelectedCount.
  ///
  /// In zh, this message translates to:
  /// **'已选 {count} 张拼图'**
  String collageSelectedCount(Object count);

  /// No description provided for @collageExport.
  ///
  /// In zh, this message translates to:
  /// **'导出拼图'**
  String get collageExport;

  /// No description provided for @stageFooterCollage.
  ///
  /// In zh, this message translates to:
  /// **'多图拼图'**
  String get stageFooterCollage;

  /// No description provided for @dockPhotos.
  ///
  /// In zh, this message translates to:
  /// **'照片'**
  String get dockPhotos;

  /// No description provided for @dockCollapse.
  ///
  /// In zh, this message translates to:
  /// **'收起'**
  String get dockCollapse;

  /// No description provided for @sheetExpand.
  ///
  /// In zh, this message translates to:
  /// **'展开面板'**
  String get sheetExpand;

  /// No description provided for @cancelExport.
  ///
  /// In zh, this message translates to:
  /// **'中断导出'**
  String get cancelExport;

  /// No description provided for @cancellingExport.
  ///
  /// In zh, this message translates to:
  /// **'正在中断…'**
  String get cancellingExport;

  /// No description provided for @exportCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已中断导出'**
  String get exportCancelled;

  /// No description provided for @exportCancelledBody.
  ///
  /// In zh, this message translates to:
  /// **'已中断导出，已完成 {count} 张'**
  String exportCancelledBody(Object count);

  /// No description provided for @exportCancelledNone.
  ///
  /// In zh, this message translates to:
  /// **'已中断导出，未生成文件'**
  String get exportCancelledNone;

  /// No description provided for @collageDragHint.
  ///
  /// In zh, this message translates to:
  /// **'拖拽调整顺序'**
  String get collageDragHint;

  /// No description provided for @aboutSection.
  ///
  /// In zh, this message translates to:
  /// **'关于与更新'**
  String get aboutSection;

  /// No description provided for @currentVersion.
  ///
  /// In zh, this message translates to:
  /// **'当前版本 v{version}'**
  String currentVersion(Object version);

  /// No description provided for @checkUpdate.
  ///
  /// In zh, this message translates to:
  /// **'检查更新'**
  String get checkUpdate;

  /// No description provided for @checkingUpdate.
  ///
  /// In zh, this message translates to:
  /// **'正在检查…'**
  String get checkingUpdate;

  /// No description provided for @updateAvailable.
  ///
  /// In zh, this message translates to:
  /// **'发现新版本 v{version}'**
  String updateAvailable(Object version);

  /// No description provided for @updateDownload.
  ///
  /// In zh, this message translates to:
  /// **'前往下载'**
  String get updateDownload;

  /// No description provided for @updateUpToDate.
  ///
  /// In zh, this message translates to:
  /// **'当前已是最新版本'**
  String get updateUpToDate;

  /// No description provided for @updateCheckFailed.
  ///
  /// In zh, this message translates to:
  /// **'检查更新失败，可前往 GitHub 查看'**
  String get updateCheckFailed;

  /// No description provided for @githubStarPrompt.
  ///
  /// In zh, this message translates to:
  /// **'如果觉得 GearLab 不错，欢迎到 GitHub 点个 Star 支持一下'**
  String get githubStarPrompt;

  /// No description provided for @openGitHub.
  ///
  /// In zh, this message translates to:
  /// **'访问 GitHub'**
  String get openGitHub;

  /// No description provided for @watermarkEditField.
  ///
  /// In zh, this message translates to:
  /// **'编辑文字'**
  String get watermarkEditField;

  /// No description provided for @watermarkResetExif.
  ///
  /// In zh, this message translates to:
  /// **'恢复原图 EXIF'**
  String get watermarkResetExif;

  /// No description provided for @watermarkModelHint.
  ///
  /// In zh, this message translates to:
  /// **'例如：Nikon Z5II / Leica M6'**
  String get watermarkModelHint;

  /// No description provided for @watermarkParamsHint.
  ///
  /// In zh, this message translates to:
  /// **'例如：35mm f/2.0 1/500s ISO 100'**
  String get watermarkParamsHint;

  /// No description provided for @watermarkLensHint.
  ///
  /// In zh, this message translates to:
  /// **'例如：NIKKOR Z 35mm f/1.8 S'**
  String get watermarkLensHint;

  /// No description provided for @watermarkDateHint.
  ///
  /// In zh, this message translates to:
  /// **'例如：2026.12.01 18:30'**
  String get watermarkDateHint;

  /// No description provided for @watermarkExifEdited.
  ///
  /// In zh, this message translates to:
  /// **'已编辑'**
  String get watermarkExifEdited;

  /// No description provided for @watermarkLayoutCentered.
  ///
  /// In zh, this message translates to:
  /// **'居中排版'**
  String get watermarkLayoutCentered;

  /// No description provided for @watermarkLayoutSplit.
  ///
  /// In zh, this message translates to:
  /// **'左右分栏'**
  String get watermarkLayoutSplit;

  /// No description provided for @watermarkFont.
  ///
  /// In zh, this message translates to:
  /// **'字体'**
  String get watermarkFont;

  /// No description provided for @watermarkFontSystem.
  ///
  /// In zh, this message translates to:
  /// **'系统'**
  String get watermarkFontSystem;

  /// No description provided for @watermarkFontSans.
  ///
  /// In zh, this message translates to:
  /// **'无衬线'**
  String get watermarkFontSans;

  /// No description provided for @watermarkFontSerif.
  ///
  /// In zh, this message translates to:
  /// **'衬线'**
  String get watermarkFontSerif;

  /// No description provided for @watermarkFontMono.
  ///
  /// In zh, this message translates to:
  /// **'等宽'**
  String get watermarkFontMono;

  /// No description provided for @watermarkFontTypewriter.
  ///
  /// In zh, this message translates to:
  /// **'打字机'**
  String get watermarkFontTypewriter;

  /// No description provided for @watermarkFontEditorial.
  ///
  /// In zh, this message translates to:
  /// **'复古画册'**
  String get watermarkFontEditorial;

  /// No description provided for @watermarkFontScript.
  ///
  /// In zh, this message translates to:
  /// **'手写签名'**
  String get watermarkFontScript;

  /// No description provided for @watermarkFontRetroMono.
  ///
  /// In zh, this message translates to:
  /// **'机械等宽'**
  String get watermarkFontRetroMono;

  /// No description provided for @watermarkFontImport.
  ///
  /// In zh, this message translates to:
  /// **'导入字体'**
  String get watermarkFontImport;

  /// No description provided for @watermarkFontRemove.
  ///
  /// In zh, this message translates to:
  /// **'移除字体'**
  String get watermarkFontRemove;

  /// No description provided for @collageSectionSlice.
  ///
  /// In zh, this message translates to:
  /// **'单图社交切图'**
  String get collageSectionSlice;

  /// No description provided for @collageTplSlice9.
  ///
  /// In zh, this message translates to:
  /// **'九宫格切图'**
  String get collageTplSlice9;

  /// No description provided for @collageTplSlice3.
  ///
  /// In zh, this message translates to:
  /// **'三联横切'**
  String get collageTplSlice3;

  /// No description provided for @collageTplSlice4.
  ///
  /// In zh, this message translates to:
  /// **'四宫格切图'**
  String get collageTplSlice4;

  /// No description provided for @collageSliceCount.
  ///
  /// In zh, this message translates to:
  /// **'导出 {count} 张切图'**
  String collageSliceCount(Object count);

  /// No description provided for @collageSliceBadge.
  ///
  /// In zh, this message translates to:
  /// **'{count} 张切图'**
  String collageSliceBadge(Object count);

  /// No description provided for @collageSliceNote.
  ///
  /// In zh, this message translates to:
  /// **'将当前选中照片切分为 {count} 张独立图片'**
  String collageSliceNote(Object count);

  /// No description provided for @collagePanHint.
  ///
  /// In zh, this message translates to:
  /// **'画布内拖动单格可微调构图，双击复位'**
  String get collagePanHint;

  /// No description provided for @collageResetCrop.
  ///
  /// In zh, this message translates to:
  /// **'复位构图'**
  String get collageResetCrop;

  /// No description provided for @collageResetLayout.
  ///
  /// In zh, this message translates to:
  /// **'恢复默认'**
  String get collageResetLayout;

  /// No description provided for @collageBeforeHint.
  ///
  /// In zh, this message translates to:
  /// **'左侧/上方（默认 Before）'**
  String get collageBeforeHint;

  /// No description provided for @collageAfterHint.
  ///
  /// In zh, this message translates to:
  /// **'右侧/下方（默认 After）'**
  String get collageAfterHint;

  /// No description provided for @stageFooterSlice.
  ///
  /// In zh, this message translates to:
  /// **'社交切图'**
  String get stageFooterSlice;

  /// No description provided for @undo.
  ///
  /// In zh, this message translates to:
  /// **'撤销'**
  String get undo;

  /// No description provided for @photoRemoved.
  ///
  /// In zh, this message translates to:
  /// **'已移除 {name}'**
  String photoRemoved(Object name);

  /// No description provided for @importFailed.
  ///
  /// In zh, this message translates to:
  /// **'导入照片失败，请检查文件格式或访问权限'**
  String get importFailed;

  /// No description provided for @exportErrorCreateFolder.
  ///
  /// In zh, this message translates to:
  /// **'无法创建导出目录'**
  String get exportErrorCreateFolder;

  /// No description provided for @exportErrorGallerySave.
  ///
  /// In zh, this message translates to:
  /// **'保存到系统相册失败'**
  String get exportErrorGallerySave;

  /// No description provided for @exportErrorInProgress.
  ///
  /// In zh, this message translates to:
  /// **'已有导出任务正在进行'**
  String get exportErrorInProgress;

  /// No description provided for @collageStartBadge.
  ///
  /// In zh, this message translates to:
  /// **'起点'**
  String get collageStartBadge;

  /// No description provided for @collageStartHint.
  ///
  /// In zh, this message translates to:
  /// **'点击图片设为起点 · 拖拽调序'**
  String get collageStartHint;

  /// No description provided for @collageWindowCount.
  ///
  /// In zh, this message translates to:
  /// **'已拼 {count}/{max}'**
  String collageWindowCount(Object count, Object max);

  /// No description provided for @colorHue.
  ///
  /// In zh, this message translates to:
  /// **'色相'**
  String get colorHue;

  /// No description provided for @colorOpacity.
  ///
  /// In zh, this message translates to:
  /// **'透明度'**
  String get colorOpacity;

  /// No description provided for @colorPickerPlane.
  ///
  /// In zh, this message translates to:
  /// **'饱和度与明度'**
  String get colorPickerPlane;

  /// No description provided for @colorHexInvalid.
  ///
  /// In zh, this message translates to:
  /// **'请输入 6 位十六进制色值，如 #FFFFFF'**
  String get colorHexInvalid;

  /// No description provided for @colorHexInvalidAlpha.
  ///
  /// In zh, this message translates to:
  /// **'请输入 6 或 8 位十六进制色值，如 #80FFFFFF'**
  String get colorHexInvalidAlpha;

  /// No description provided for @colorSaturationIncrease.
  ///
  /// In zh, this message translates to:
  /// **'提高饱和度'**
  String get colorSaturationIncrease;

  /// No description provided for @colorSaturationDecrease.
  ///
  /// In zh, this message translates to:
  /// **'降低饱和度'**
  String get colorSaturationDecrease;

  /// No description provided for @previousCamera.
  ///
  /// In zh, this message translates to:
  /// **'上一组相机'**
  String get previousCamera;

  /// No description provided for @nextCamera.
  ///
  /// In zh, this message translates to:
  /// **'下一组相机'**
  String get nextCamera;

  /// No description provided for @motionLiveBadge.
  ///
  /// In zh, this message translates to:
  /// **'实况'**
  String get motionLiveBadge;

  /// No description provided for @motionExportToggle.
  ///
  /// In zh, this message translates to:
  /// **'保留实况动效'**
  String get motionExportToggle;

  /// No description provided for @motionKeepAudio.
  ///
  /// In zh, this message translates to:
  /// **'保留首张实况原声'**
  String get motionKeepAudio;

  /// No description provided for @motionAudioHint.
  ///
  /// In zh, this message translates to:
  /// **'默认静音，开启后仅保留第一张实况照片的原声'**
  String get motionAudioHint;

  /// No description provided for @motionLongStripNote.
  ///
  /// In zh, this message translates to:
  /// **'超长拼图将自动导出为静态高清图'**
  String get motionLongStripNote;

  /// No description provided for @motionPreviewPlay.
  ///
  /// In zh, this message translates to:
  /// **'预览实况'**
  String get motionPreviewPlay;

  /// No description provided for @motionPreviewStop.
  ///
  /// In zh, this message translates to:
  /// **'停止实况'**
  String get motionPreviewStop;

  /// No description provided for @collageImportShort.
  ///
  /// In zh, this message translates to:
  /// **'导入'**
  String get collageImportShort;

  /// No description provided for @collageManage.
  ///
  /// In zh, this message translates to:
  /// **'管理'**
  String get collageManage;

  /// No description provided for @collageDirectHint.
  ///
  /// In zh, this message translates to:
  /// **'轻点加入或移出拼图 · 长按拖拽调序'**
  String get collageDirectHint;

  /// No description provided for @collageManageHint.
  ///
  /// In zh, this message translates to:
  /// **'点击右上 × 从照片库移除照片'**
  String get collageManageHint;

  /// No description provided for @collageStageLiveCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 实况'**
  String collageStageLiveCount(Object count);

  /// No description provided for @galleryPickerAllPhotos.
  ///
  /// In zh, this message translates to:
  /// **'全部照片'**
  String get galleryPickerAllPhotos;

  /// No description provided for @galleryPickerMotionOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅看实况'**
  String get galleryPickerMotionOnly;

  /// No description provided for @galleryPickerAddMore.
  ///
  /// In zh, this message translates to:
  /// **'管理授权'**
  String get galleryPickerAddMore;

  /// No description provided for @galleryPickerImportCount.
  ///
  /// In zh, this message translates to:
  /// **'导入 ({count})'**
  String galleryPickerImportCount(Object count);

  /// No description provided for @galleryPickerSelectedCount.
  ///
  /// In zh, this message translates to:
  /// **'已选 {count} 张'**
  String galleryPickerSelectedCount(Object count);

  /// No description provided for @galleryPickerEmpty.
  ///
  /// In zh, this message translates to:
  /// **'当前相册暂无照片'**
  String get galleryPickerEmpty;

  /// No description provided for @galleryPickerEmptyMotion.
  ///
  /// In zh, this message translates to:
  /// **'当前相册暂无实况照片'**
  String get galleryPickerEmptyMotion;

  /// No description provided for @galleryPickerSelectAlbum.
  ///
  /// In zh, this message translates to:
  /// **'选择相册'**
  String get galleryPickerSelectAlbum;

  /// No description provided for @galleryPickerFilter.
  ///
  /// In zh, this message translates to:
  /// **'筛选'**
  String get galleryPickerFilter;

  /// No description provided for @galleryPickerSortSection.
  ///
  /// In zh, this message translates to:
  /// **'排序方式'**
  String get galleryPickerSortSection;

  /// No description provided for @galleryPickerSortAdded.
  ///
  /// In zh, this message translates to:
  /// **'添加日期'**
  String get galleryPickerSortAdded;

  /// No description provided for @galleryPickerSortTaken.
  ///
  /// In zh, this message translates to:
  /// **'拍摄日期'**
  String get galleryPickerSortTaken;

  /// No description provided for @galleryPickerLimitReached.
  ///
  /// In zh, this message translates to:
  /// **'最多一次导入 {count} 张照片'**
  String galleryPickerLimitReached(Object count);

  /// No description provided for @galleryPickerSelectMode.
  ///
  /// In zh, this message translates to:
  /// **'选择'**
  String get galleryPickerSelectMode;

  /// No description provided for @galleryPickerSelectHint.
  ///
  /// In zh, this message translates to:
  /// **'轻点单选 · 横滑或长按连选'**
  String get galleryPickerSelectHint;

  /// No description provided for @galleryPickerImportSingle.
  ///
  /// In zh, this message translates to:
  /// **'导入这张'**
  String get galleryPickerImportSingle;

  /// No description provided for @galleryPickerAddToSelection.
  ///
  /// In zh, this message translates to:
  /// **'加入多选'**
  String get galleryPickerAddToSelection;

  /// No description provided for @galleryPickerSelectPhoto.
  ///
  /// In zh, this message translates to:
  /// **'选择照片'**
  String get galleryPickerSelectPhoto;

  /// No description provided for @galleryPickerPreviewPhoto.
  ///
  /// In zh, this message translates to:
  /// **'全屏预览'**
  String get galleryPickerPreviewPhoto;

  /// No description provided for @galleryPickerLimitedNotice.
  ///
  /// In zh, this message translates to:
  /// **'仅授权访问部分照片'**
  String get galleryPickerLimitedNotice;

  /// No description provided for @galleryPickerRemoveFromSelection.
  ///
  /// In zh, this message translates to:
  /// **'移出已选'**
  String get galleryPickerRemoveFromSelection;

  /// No description provided for @importReadingTitle.
  ///
  /// In zh, this message translates to:
  /// **'正在读取原图'**
  String get importReadingTitle;

  /// No description provided for @importReadingSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'保留拍摄参数与实况信息'**
  String get importReadingSubtitle;

  /// No description provided for @importProcessingTitle.
  ///
  /// In zh, this message translates to:
  /// **'正在导入照片'**
  String get importProcessingTitle;

  /// No description provided for @importProcessingFile.
  ///
  /// In zh, this message translates to:
  /// **'{file} · 读取 EXIF 信息'**
  String importProcessingFile(Object file);

  /// No description provided for @importCancellingTitle.
  ///
  /// In zh, this message translates to:
  /// **'正在取消导入'**
  String get importCancellingTitle;

  /// No description provided for @importCancellingSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'正在清理临时文件，不会影响已有照片'**
  String get importCancellingSubtitle;

  /// No description provided for @importCancellingAction.
  ///
  /// In zh, this message translates to:
  /// **'正在取消'**
  String get importCancellingAction;

  /// No description provided for @importCountTotal.
  ///
  /// In zh, this message translates to:
  /// **'共 {count} 张'**
  String importCountTotal(Object count);

  /// No description provided for @importProgressCount.
  ///
  /// In zh, this message translates to:
  /// **'{done} / {total} 张'**
  String importProgressCount(Object done, Object total);

  /// No description provided for @importCancelled.
  ///
  /// In zh, this message translates to:
  /// **'已取消导入'**
  String get importCancelled;

  /// No description provided for @filmSectionEdge.
  ///
  /// In zh, this message translates to:
  /// **'胶卷片边'**
  String get filmSectionEdge;

  /// No description provided for @filmSectionDateBack.
  ///
  /// In zh, this message translates to:
  /// **'日期后背'**
  String get filmSectionDateBack;

  /// No description provided for @filmSectionCraft.
  ///
  /// In zh, this message translates to:
  /// **'暗房质感'**
  String get filmSectionCraft;

  /// No description provided for @filmTabEdge.
  ///
  /// In zh, this message translates to:
  /// **'片边'**
  String get filmTabEdge;

  /// No description provided for @filmTabDateBack.
  ///
  /// In zh, this message translates to:
  /// **'日期'**
  String get filmTabDateBack;

  /// No description provided for @filmTabCraft.
  ///
  /// In zh, this message translates to:
  /// **'质感'**
  String get filmTabCraft;

  /// No description provided for @filmStockLabel.
  ///
  /// In zh, this message translates to:
  /// **'选择胶卷'**
  String get filmStockLabel;

  /// No description provided for @filmFormatLabel.
  ///
  /// In zh, this message translates to:
  /// **'画幅'**
  String get filmFormatLabel;

  /// No description provided for @filmFormat135.
  ///
  /// In zh, this message translates to:
  /// **'135'**
  String get filmFormat135;

  /// No description provided for @filmFormat135Half.
  ///
  /// In zh, this message translates to:
  /// **'半格'**
  String get filmFormat135Half;

  /// No description provided for @filmFormat135Xpan.
  ///
  /// In zh, this message translates to:
  /// **'XPan'**
  String get filmFormat135Xpan;

  /// No description provided for @filmFormat120.
  ///
  /// In zh, this message translates to:
  /// **'120'**
  String get filmFormat120;

  /// No description provided for @filmViewLabel.
  ///
  /// In zh, this message translates to:
  /// **'视图'**
  String get filmViewLabel;

  /// No description provided for @filmViewStrip.
  ///
  /// In zh, this message translates to:
  /// **'片条'**
  String get filmViewStrip;

  /// No description provided for @filmViewFrame.
  ///
  /// In zh, this message translates to:
  /// **'片窗'**
  String get filmViewFrame;

  /// No description provided for @filmSprocketBgLabel.
  ///
  /// In zh, this message translates to:
  /// **'齿孔底色'**
  String get filmSprocketBgLabel;

  /// No description provided for @filmSprocketWhite.
  ///
  /// In zh, this message translates to:
  /// **'白底'**
  String get filmSprocketWhite;

  /// No description provided for @filmSprocketBlack.
  ///
  /// In zh, this message translates to:
  /// **'黑底'**
  String get filmSprocketBlack;

  /// No description provided for @filmFrameNumberLabel.
  ///
  /// In zh, this message translates to:
  /// **'帧号'**
  String get filmFrameNumberLabel;

  /// No description provided for @filmFrameAuto.
  ///
  /// In zh, this message translates to:
  /// **'自动'**
  String get filmFrameAuto;

  /// No description provided for @dateBackEnable.
  ///
  /// In zh, this message translates to:
  /// **'开启日期后背'**
  String get dateBackEnable;

  /// No description provided for @dateBackStyleLabel.
  ///
  /// In zh, this message translates to:
  /// **'字体样式'**
  String get dateBackStyleLabel;

  /// No description provided for @dateBackStyleLcd.
  ///
  /// In zh, this message translates to:
  /// **'LCD'**
  String get dateBackStyleLcd;

  /// No description provided for @dateBackStyleDot.
  ///
  /// In zh, this message translates to:
  /// **'点阵'**
  String get dateBackStyleDot;

  /// No description provided for @dateBackShootingData.
  ///
  /// In zh, this message translates to:
  /// **'拍摄数据'**
  String get dateBackShootingData;

  /// No description provided for @dateBackShootingDataHint.
  ///
  /// In zh, this message translates to:
  /// **'固定印在左侧片间，片间日期自动移至右侧'**
  String get dateBackShootingDataHint;

  /// No description provided for @dateBackOrderLabel.
  ///
  /// In zh, this message translates to:
  /// **'日期顺序'**
  String get dateBackOrderLabel;

  /// No description provided for @dateBackOrderYmd.
  ///
  /// In zh, this message translates to:
  /// **'年月日'**
  String get dateBackOrderYmd;

  /// No description provided for @dateBackOrderMdy.
  ///
  /// In zh, this message translates to:
  /// **'月日年'**
  String get dateBackOrderMdy;

  /// No description provided for @dateBackPositionLabel.
  ///
  /// In zh, this message translates to:
  /// **'印字位置'**
  String get dateBackPositionLabel;

  /// No description provided for @dateBackScaleLabel.
  ///
  /// In zh, this message translates to:
  /// **'字号大小'**
  String get dateBackScaleLabel;

  /// No description provided for @dateBackIntensityLabel.
  ///
  /// In zh, this message translates to:
  /// **'溢光亮度'**
  String get dateBackIntensityLabel;

  /// No description provided for @dateBackCustomLabel.
  ///
  /// In zh, this message translates to:
  /// **'自定义印字'**
  String get dateBackCustomLabel;

  /// No description provided for @dateBackCustomHint.
  ///
  /// In zh, this message translates to:
  /// **'留空默认读取 EXIF'**
  String get dateBackCustomHint;

  /// No description provided for @filmEdgeFogLabel.
  ///
  /// In zh, this message translates to:
  /// **'边缘灰雾'**
  String get filmEdgeFogLabel;

  /// No description provided for @filmLightLeakLabel.
  ///
  /// In zh, this message translates to:
  /// **'片轴漏光'**
  String get filmLightLeakLabel;

  /// No description provided for @filmBodyAndRollLabel.
  ///
  /// In zh, this message translates to:
  /// **'片门与编号'**
  String get filmBodyAndRollLabel;

  /// No description provided for @filmSwapCamera.
  ///
  /// In zh, this message translates to:
  /// **'随机片门质感'**
  String get filmSwapCamera;

  /// No description provided for @filmAdvanceFrame.
  ///
  /// In zh, this message translates to:
  /// **'切换齿孔/编号'**
  String get filmAdvanceFrame;

  /// No description provided for @filmCustomEdgeLabel.
  ///
  /// In zh, this message translates to:
  /// **'自定义片边字'**
  String get filmCustomEdgeLabel;

  /// No description provided for @filmCustomEdgeHint.
  ///
  /// In zh, this message translates to:
  /// **'留空使用预设原厂字样'**
  String get filmCustomEdgeHint;

  /// No description provided for @filmCropHint.
  ///
  /// In zh, this message translates to:
  /// **'可在片窗内拖拽取景，双击居中'**
  String get filmCropHint;

  /// No description provided for @filmCropReset.
  ///
  /// In zh, this message translates to:
  /// **'居中复位'**
  String get filmCropReset;

  /// No description provided for @filmCategorySlide.
  ///
  /// In zh, this message translates to:
  /// **'正片'**
  String get filmCategorySlide;

  /// No description provided for @filmCategoryNegative.
  ///
  /// In zh, this message translates to:
  /// **'负片'**
  String get filmCategoryNegative;

  /// No description provided for @filmCategoryBw.
  ///
  /// In zh, this message translates to:
  /// **'黑白'**
  String get filmCategoryBw;

  /// No description provided for @filmCategoryAll.
  ///
  /// In zh, this message translates to:
  /// **'全部'**
  String get filmCategoryAll;

  /// No description provided for @filmPickStockTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择胶卷'**
  String get filmPickStockTitle;

  /// No description provided for @filmFrameDecrement.
  ///
  /// In zh, this message translates to:
  /// **'上一帧'**
  String get filmFrameDecrement;

  /// No description provided for @filmFrameIncrement.
  ///
  /// In zh, this message translates to:
  /// **'下一帧'**
  String get filmFrameIncrement;

  /// No description provided for @dateBackPlacementInFrameTL.
  ///
  /// In zh, this message translates to:
  /// **'画面内 · 左上'**
  String get dateBackPlacementInFrameTL;

  /// No description provided for @dateBackPlacementInFrameTR.
  ///
  /// In zh, this message translates to:
  /// **'画面内 · 右上'**
  String get dateBackPlacementInFrameTR;

  /// No description provided for @dateBackPlacementInFrameBL.
  ///
  /// In zh, this message translates to:
  /// **'画面内 · 左下'**
  String get dateBackPlacementInFrameBL;

  /// No description provided for @dateBackPlacementInFrameBR.
  ///
  /// In zh, this message translates to:
  /// **'画面内 · 右下'**
  String get dateBackPlacementInFrameBR;

  /// No description provided for @dateBackPlacementInterFrame.
  ///
  /// In zh, this message translates to:
  /// **'片间'**
  String get dateBackPlacementInterFrame;

  /// No description provided for @cameraBgSolid.
  ///
  /// In zh, this message translates to:
  /// **'纯色'**
  String get cameraBgSolid;

  /// No description provided for @cameraBgBlur.
  ///
  /// In zh, this message translates to:
  /// **'毛玻璃'**
  String get cameraBgBlur;

  /// No description provided for @cameraBgImage.
  ///
  /// In zh, this message translates to:
  /// **'图片'**
  String get cameraBgImage;

  /// No description provided for @cameraBgBlurAmount.
  ///
  /// In zh, this message translates to:
  /// **'模糊强度'**
  String get cameraBgBlurAmount;

  /// No description provided for @cameraBgPickImage.
  ///
  /// In zh, this message translates to:
  /// **'选择背景图'**
  String get cameraBgPickImage;

  /// No description provided for @cameraBgChangeImage.
  ///
  /// In zh, this message translates to:
  /// **'更换'**
  String get cameraBgChangeImage;

  /// No description provided for @cameraBgClearImage.
  ///
  /// In zh, this message translates to:
  /// **'清除'**
  String get cameraBgClearImage;

  /// No description provided for @cameraBgImageHint.
  ///
  /// In zh, this message translates to:
  /// **'自动按画幅裁剪填充相机背景区'**
  String get cameraBgImageHint;

  /// No description provided for @cameraBgInvalidImage.
  ///
  /// In zh, this message translates to:
  /// **'无法读取所选背景图，请改选 PNG / JPG / WebP 图片'**
  String get cameraBgInvalidImage;

  /// No description provided for @cameraEyedropper.
  ///
  /// In zh, this message translates to:
  /// **'吸管取色'**
  String get cameraEyedropper;

  /// No description provided for @cameraEyedropperHint.
  ///
  /// In zh, this message translates to:
  /// **'点击或拖动照片吸取背景色'**
  String get cameraEyedropperHint;

  /// No description provided for @cameraEyedropperTouchHint.
  ///
  /// In zh, this message translates to:
  /// **'任意处滑动移准星，点方向键微调'**
  String get cameraEyedropperTouchHint;

  /// No description provided for @cameraEyedropperApply.
  ///
  /// In zh, this message translates to:
  /// **'应用'**
  String get cameraEyedropperApply;

  /// No description provided for @cameraEyedropperNudgeUp.
  ///
  /// In zh, this message translates to:
  /// **'上移取色点'**
  String get cameraEyedropperNudgeUp;

  /// No description provided for @cameraEyedropperNudgeDown.
  ///
  /// In zh, this message translates to:
  /// **'下移取色点'**
  String get cameraEyedropperNudgeDown;

  /// No description provided for @cameraEyedropperNudgeLeft.
  ///
  /// In zh, this message translates to:
  /// **'左移取色点'**
  String get cameraEyedropperNudgeLeft;

  /// No description provided for @cameraEyedropperNudgeRight.
  ///
  /// In zh, this message translates to:
  /// **'右移取色点'**
  String get cameraEyedropperNudgeRight;

  /// No description provided for @cameraTitleScale.
  ///
  /// In zh, this message translates to:
  /// **'标题字号'**
  String get cameraTitleScale;

  /// No description provided for @cameraSubtitleScale.
  ///
  /// In zh, this message translates to:
  /// **'信息字号'**
  String get cameraSubtitleScale;

  /// No description provided for @cameraLandscapeLayout.
  ///
  /// In zh, this message translates to:
  /// **'横版版式'**
  String get cameraLandscapeLayout;

  /// No description provided for @cameraLandscapeLayoutBalanced.
  ///
  /// In zh, this message translates to:
  /// **'上下对半'**
  String get cameraLandscapeLayoutBalanced;

  /// No description provided for @cameraLandscapeLayoutCompact.
  ///
  /// In zh, this message translates to:
  /// **'上下紧凑'**
  String get cameraLandscapeLayoutCompact;

  /// No description provided for @cameraLandscapeLayoutSquare.
  ///
  /// In zh, this message translates to:
  /// **'1:1 方图'**
  String get cameraLandscapeLayoutSquare;

  /// No description provided for @cameraLandscapeLayoutPortrait45.
  ///
  /// In zh, this message translates to:
  /// **'4:5 竖图'**
  String get cameraLandscapeLayoutPortrait45;

  /// No description provided for @splitStackCompactValue.
  ///
  /// In zh, this message translates to:
  /// **'上下 38:62'**
  String get splitStackCompactValue;

  /// No description provided for @cameraPortraitLayout.
  ///
  /// In zh, this message translates to:
  /// **'竖版版式'**
  String get cameraPortraitLayout;

  /// No description provided for @cameraPortraitLayoutBalanced.
  ///
  /// In zh, this message translates to:
  /// **'左右对半'**
  String get cameraPortraitLayoutBalanced;

  /// No description provided for @cameraPortraitLayoutCompact.
  ///
  /// In zh, this message translates to:
  /// **'左右紧凑'**
  String get cameraPortraitLayoutCompact;

  /// No description provided for @cameraPortraitLayoutSquare.
  ///
  /// In zh, this message translates to:
  /// **'1:1 方图'**
  String get cameraPortraitLayoutSquare;

  /// No description provided for @cameraPortraitLayoutWide169.
  ///
  /// In zh, this message translates to:
  /// **'16:9 宽屏'**
  String get cameraPortraitLayoutWide169;

  /// No description provided for @cameraPortraitOrder.
  ///
  /// In zh, this message translates to:
  /// **'左右顺序'**
  String get cameraPortraitOrder;

  /// No description provided for @cameraPortraitPhotoLeft.
  ///
  /// In zh, this message translates to:
  /// **'左图右机'**
  String get cameraPortraitPhotoLeft;

  /// No description provided for @cameraPortraitCameraLeft.
  ///
  /// In zh, this message translates to:
  /// **'左机右图'**
  String get cameraPortraitCameraLeft;

  /// No description provided for @cameraPortraitOrientation.
  ///
  /// In zh, this message translates to:
  /// **'机身方向'**
  String get cameraPortraitOrientation;

  /// No description provided for @cameraPortraitCw90.
  ///
  /// In zh, this message translates to:
  /// **'顺时针 90°'**
  String get cameraPortraitCw90;

  /// No description provided for @cameraPortraitCcw90.
  ///
  /// In zh, this message translates to:
  /// **'逆时针 90°'**
  String get cameraPortraitCcw90;

  /// No description provided for @cameraPortraitHorizontal.
  ///
  /// In zh, this message translates to:
  /// **'横向'**
  String get cameraPortraitHorizontal;

  /// No description provided for @splitSideCompactValue.
  ///
  /// In zh, this message translates to:
  /// **'左右 62:38'**
  String get splitSideCompactValue;

  /// No description provided for @splitSideBySideValue.
  ///
  /// In zh, this message translates to:
  /// **'左右 1:1'**
  String get splitSideBySideValue;

  /// No description provided for @cameraLayoutPhotoAndBody.
  ///
  /// In zh, this message translates to:
  /// **'图文拼排'**
  String get cameraLayoutPhotoAndBody;

  /// No description provided for @cameraLayoutBodyOnly.
  ///
  /// In zh, this message translates to:
  /// **'仅显示相机'**
  String get cameraLayoutBodyOnly;

  /// No description provided for @cameraSoloFooterValue.
  ///
  /// In zh, this message translates to:
  /// **'仅相机 {aspect}'**
  String cameraSoloFooterValue(String aspect);

  /// No description provided for @cameraSoloLayoutNote.
  ///
  /// In zh, this message translates to:
  /// **'照片继续嵌入相机屏幕，可搭配纯色、毛玻璃或图片背景'**
  String get cameraSoloLayoutNote;

  /// No description provided for @cameraSoloFilmLayoutNote.
  ///
  /// In zh, this message translates to:
  /// **'无屏机身展示正视图，可搭配纯色、毛玻璃或图片背景'**
  String get cameraSoloFilmLayoutNote;

  /// No description provided for @releaseNotesTag.
  ///
  /// In zh, this message translates to:
  /// **'更新手记'**
  String get releaseNotesTag;

  /// No description provided for @releaseNotesTitle.
  ///
  /// In zh, this message translates to:
  /// **'GearLab 已更新至 v{version}'**
  String releaseNotesTitle(String version);

  /// No description provided for @releaseHighlight1.
  ///
  /// In zh, this message translates to:
  /// **'机身库扩充至 {count} 款并支持 EXIF 自动匹配，新增「自定义相机模板」（含实时去白底与 2× 屏幕框选）'**
  String releaseHighlight1(int count);

  /// No description provided for @releaseHighlight2.
  ///
  /// In zh, this message translates to:
  /// **'胶卷升级为独立顶级模式；机身模式新增「仅显示相机」、加粗/斜体与 EXIF 拖拽排序'**
  String get releaseHighlight2;

  /// No description provided for @releaseHighlight3.
  ///
  /// In zh, this message translates to:
  /// **'新增 20 步样式与 EXIF 撤销/重做、局部重置与同步全部可撤销'**
  String get releaseHighlight3;

  /// No description provided for @releaseHighlight4.
  ///
  /// In zh, this message translates to:
  /// **'新增触控吸管 7×7 放大镜与方向微调、跨模式 35mm 等效焦距、macOS 原生体验与每日首次打开更新检测'**
  String get releaseHighlight4;

  /// No description provided for @releaseStarNote.
  ///
  /// In zh, this message translates to:
  /// **'GearLab 免费开源，如果它帮到了你的作品，欢迎在 GitHub 点一颗 Star 支持。'**
  String get releaseStarNote;

  /// No description provided for @releaseGoStar.
  ///
  /// In zh, this message translates to:
  /// **'前往 GitHub 点 Star'**
  String get releaseGoStar;

  /// No description provided for @releaseStartUsing.
  ///
  /// In zh, this message translates to:
  /// **'开始使用'**
  String get releaseStartUsing;

  /// No description provided for @updateDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'发现新版本 v{version}'**
  String updateDialogTitle(String version);

  /// No description provided for @updateDialogBody.
  ///
  /// In zh, this message translates to:
  /// **'GitHub Releases 已发布新版本，可前往下载最新安装包'**
  String get updateDialogBody;

  /// No description provided for @updateIgnoreVersion.
  ///
  /// In zh, this message translates to:
  /// **'忽略此版本'**
  String get updateIgnoreVersion;

  /// No description provided for @updateRemindLater.
  ///
  /// In zh, this message translates to:
  /// **'稍后提醒'**
  String get updateRemindLater;

  /// No description provided for @fontPickerTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择字体'**
  String get fontPickerTitle;

  /// No description provided for @fontGroupBasic.
  ///
  /// In zh, this message translates to:
  /// **'基础字体'**
  String get fontGroupBasic;

  /// No description provided for @fontGroupVintage.
  ///
  /// In zh, this message translates to:
  /// **'复古风格'**
  String get fontGroupVintage;

  /// No description provided for @fontGroupCustom.
  ///
  /// In zh, this message translates to:
  /// **'我的字体'**
  String get fontGroupCustom;

  /// No description provided for @fontImportLocal.
  ///
  /// In zh, this message translates to:
  /// **'导入本地字体 (.ttf / .otf)'**
  String get fontImportLocal;

  /// No description provided for @fontFamilySystemSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get fontFamilySystemSubtitle;

  /// No description provided for @fontPreviewHint.
  ///
  /// In zh, this message translates to:
  /// **'悬停或按 ↑↓ 键实时预览'**
  String get fontPreviewHint;

  /// No description provided for @watermarkGroupLeft.
  ///
  /// In zh, this message translates to:
  /// **'左栏内容'**
  String get watermarkGroupLeft;

  /// No description provided for @watermarkGroupRight.
  ///
  /// In zh, this message translates to:
  /// **'右栏内容'**
  String get watermarkGroupRight;

  /// No description provided for @watermarkGroupOrder.
  ///
  /// In zh, this message translates to:
  /// **'显示顺序 · 拖拽调整'**
  String get watermarkGroupOrder;

  /// No description provided for @watermarkGroupStyle.
  ///
  /// In zh, this message translates to:
  /// **'字体与样式'**
  String get watermarkGroupStyle;

  /// No description provided for @watermarkTapToEditHint.
  ///
  /// In zh, this message translates to:
  /// **'点击填写'**
  String get watermarkTapToEditHint;

  /// No description provided for @watermarkEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑{field}'**
  String watermarkEditTitle(String field);

  /// No description provided for @watermarkExifOriginalNote.
  ///
  /// In zh, this message translates to:
  /// **'原图 EXIF：{value}'**
  String watermarkExifOriginalNote(String value);

  /// No description provided for @watermarkExifManualNote.
  ///
  /// In zh, this message translates to:
  /// **'未读取到 EXIF，手动填写仅作用于当前照片'**
  String get watermarkExifManualNote;

  /// No description provided for @watermarkCustomSyncNote.
  ///
  /// In zh, this message translates to:
  /// **'自定义文字支持同步应用到全部照片'**
  String get watermarkCustomSyncNote;

  /// No description provided for @watermarkClearText.
  ///
  /// In zh, this message translates to:
  /// **'清空文字'**
  String get watermarkClearText;

  /// No description provided for @watermarkDragHandle.
  ///
  /// In zh, this message translates to:
  /// **'拖拽排序'**
  String get watermarkDragHandle;

  /// No description provided for @emptyStageWatermarkTitle.
  ///
  /// In zh, this message translates to:
  /// **'给照片加上画廊印框'**
  String get emptyStageWatermarkTitle;

  /// No description provided for @emptyStageWatermarkBody.
  ///
  /// In zh, this message translates to:
  /// **'自动读取机型、镜头与拍摄参数，支持毛玻璃或纯色画廊印框'**
  String get emptyStageWatermarkBody;

  /// No description provided for @emptyStageFilmTitle.
  ///
  /// In zh, this message translates to:
  /// **'把照片装进经典胶卷片边'**
  String get emptyStageFilmTitle;

  /// No description provided for @emptyStageFilmBody.
  ///
  /// In zh, this message translates to:
  /// **'内置 25 款正片/负片/黑白胶卷与石英日期后背，还原暗房片边质感'**
  String get emptyStageFilmBody;

  /// No description provided for @emptyStageCollageTitle.
  ///
  /// In zh, this message translates to:
  /// **'把多张照片拼成画册'**
  String get emptyStageCollageTitle;

  /// No description provided for @emptyStageCollageBody.
  ///
  /// In zh, this message translates to:
  /// **'支持九宫格、长图、前后对比与社交切图，画布内可拖动微调构图'**
  String get emptyStageCollageBody;

  /// No description provided for @exifPendingImport.
  ///
  /// In zh, this message translates to:
  /// **'导入照片后自动读取'**
  String get exifPendingImport;

  /// No description provided for @resetConfirmTitleMode.
  ///
  /// In zh, this message translates to:
  /// **'重置「{mode}」设置？'**
  String resetConfirmTitleMode(String mode);

  /// No description provided for @resetConfirmBodyScoped.
  ///
  /// In zh, this message translates to:
  /// **'仅将「{mode}」恢复默认（{scope}），不影响其他模式，重置后可撤销。'**
  String resetConfirmBodyScoped(String mode, String scope);

  /// No description provided for @resetScopeCurrent.
  ///
  /// In zh, this message translates to:
  /// **'仅当前照片'**
  String get resetScopeCurrent;

  /// No description provided for @resetScopeAll.
  ///
  /// In zh, this message translates to:
  /// **'全部 {count} 张照片'**
  String resetScopeAll(int count);

  /// No description provided for @resetDone.
  ///
  /// In zh, this message translates to:
  /// **'已重置「{mode}」设置'**
  String resetDone(String mode);

  /// No description provided for @syncAllApplied.
  ///
  /// In zh, this message translates to:
  /// **'已开启同步全部，并应用到 {count} 张照片'**
  String syncAllApplied(int count);

  /// No description provided for @workspaceSaved.
  ///
  /// In zh, this message translates to:
  /// **'已保存工作区'**
  String get workspaceSaved;

  /// No description provided for @watermarkFontImportFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法导入字体，请选择有效的 TTF 或 OTF 文件'**
  String get watermarkFontImportFailed;

  /// No description provided for @galleryPickerLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'读取相册失败'**
  String get galleryPickerLoadFailed;

  /// No description provided for @galleryPickerLoadFailedHint.
  ///
  /// In zh, this message translates to:
  /// **'请检查存储权限后重试'**
  String get galleryPickerLoadFailedHint;

  /// No description provided for @retry.
  ///
  /// In zh, this message translates to:
  /// **'重试'**
  String get retry;

  /// No description provided for @exportErrorTimeout.
  ///
  /// In zh, this message translates to:
  /// **'渲染超时，请尝试较低输出尺寸后重试'**
  String get exportErrorTimeout;

  /// No description provided for @exportErrorStorage.
  ///
  /// In zh, this message translates to:
  /// **'写入文件失败，请检查存储空间或目录权限'**
  String get exportErrorStorage;

  /// No description provided for @menuFile.
  ///
  /// In zh, this message translates to:
  /// **'文件'**
  String get menuFile;

  /// No description provided for @menuEdit.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get menuEdit;

  /// No description provided for @menuWindow.
  ///
  /// In zh, this message translates to:
  /// **'窗口'**
  String get menuWindow;

  /// No description provided for @menuSaveWorkspace.
  ///
  /// In zh, this message translates to:
  /// **'保存工作区'**
  String get menuSaveWorkspace;

  /// No description provided for @customCameraAdd.
  ///
  /// In zh, this message translates to:
  /// **'添加自定义模板'**
  String get customCameraAdd;

  /// No description provided for @customCameraAddShort.
  ///
  /// In zh, this message translates to:
  /// **'新增模板'**
  String get customCameraAddShort;

  /// No description provided for @customCameraEditTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑自定义模板'**
  String get customCameraEditTitle;

  /// No description provided for @customCameraCreateTitle.
  ///
  /// In zh, this message translates to:
  /// **'添加自定义相机模板'**
  String get customCameraCreateTitle;

  /// No description provided for @customCameraSpecTitle.
  ///
  /// In zh, this message translates to:
  /// **'模板图片规格建议'**
  String get customCameraSpecTitle;

  /// No description provided for @customCameraSpecBody.
  ///
  /// In zh, this message translates to:
  /// **'推荐透明底 PNG / WebP（也兼容白底 JPG），建议长边 600–1200 px，导入自动等比缩至 ≤960 px 本地托管。'**
  String get customCameraSpecBody;

  /// No description provided for @customCameraPickImage.
  ///
  /// In zh, this message translates to:
  /// **'选择模板图片'**
  String get customCameraPickImage;

  /// No description provided for @customCameraReplaceImage.
  ///
  /// In zh, this message translates to:
  /// **'更换图片'**
  String get customCameraReplaceImage;

  /// No description provided for @customCameraInvalidImage.
  ///
  /// In zh, this message translates to:
  /// **'无法读取该图片，请选择有效的 PNG / WebP / JPG（≥32 px）'**
  String get customCameraInvalidImage;

  /// No description provided for @customCameraImageInfo.
  ///
  /// In zh, this message translates to:
  /// **'{width} × {height} · {alpha}'**
  String customCameraImageInfo(int width, int height, String alpha);

  /// No description provided for @customCameraAlphaTransparent.
  ///
  /// In zh, this message translates to:
  /// **'透明底'**
  String get customCameraAlphaTransparent;

  /// No description provided for @customCameraAlphaOpaque.
  ///
  /// In zh, this message translates to:
  /// **'不透明底'**
  String get customCameraAlphaOpaque;

  /// No description provided for @customCameraRemoveWhiteBg.
  ///
  /// In zh, this message translates to:
  /// **'自动去除纯白背景'**
  String get customCameraRemoveWhiteBg;

  /// No description provided for @customCameraRemoveWhiteBgHint.
  ///
  /// In zh, this message translates to:
  /// **'适用于白底产品图，导入时自动抠去外围纯白底色'**
  String get customCameraRemoveWhiteBgHint;

  /// No description provided for @customCameraModelLabel.
  ///
  /// In zh, this message translates to:
  /// **'机型名称'**
  String get customCameraModelLabel;

  /// No description provided for @customCameraModelHint.
  ///
  /// In zh, this message translates to:
  /// **'例如：Mavic 3 Pro / GR III'**
  String get customCameraModelHint;

  /// No description provided for @customCameraBrandLabel.
  ///
  /// In zh, this message translates to:
  /// **'品牌（选填）'**
  String get customCameraBrandLabel;

  /// No description provided for @customCameraBrandHint.
  ///
  /// In zh, this message translates to:
  /// **'例如：DJI / RICOH（留空归为 CUSTOM）'**
  String get customCameraBrandHint;

  /// No description provided for @customCameraHasScreen.
  ///
  /// In zh, this message translates to:
  /// **'含机内屏幕'**
  String get customCameraHasScreen;

  /// No description provided for @customCameraHasScreenHint.
  ///
  /// In zh, this message translates to:
  /// **'开启后在下方框选屏幕区域；胶片机、无人机等无屏器材请关闭'**
  String get customCameraHasScreenHint;

  /// No description provided for @customCameraScreenDragHint.
  ///
  /// In zh, this message translates to:
  /// **'拖动框内移动，拖边角缩放；放大 2× 后可拖动画面微调'**
  String get customCameraScreenDragHint;

  /// No description provided for @customCameraScreenDragHintDesktop.
  ///
  /// In zh, this message translates to:
  /// **'拖动框内移位、边角缩放；支持 2× 放大平移与方向键（Shift/Alt）微调'**
  String get customCameraScreenDragHintDesktop;

  /// No description provided for @customCameraDiscardConfirm.
  ///
  /// In zh, this message translates to:
  /// **'当前自定义模板有未保存修改，确定要放弃吗？'**
  String get customCameraDiscardConfirm;

  /// No description provided for @customCameraKeepEditing.
  ///
  /// In zh, this message translates to:
  /// **'继续编辑'**
  String get customCameraKeepEditing;

  /// No description provided for @customCameraDiscard.
  ///
  /// In zh, this message translates to:
  /// **'放弃修改'**
  String get customCameraDiscard;

  /// No description provided for @customCameraNeedImage.
  ///
  /// In zh, this message translates to:
  /// **'请先选择一张机身图片'**
  String get customCameraNeedImage;

  /// No description provided for @customCameraNeedModel.
  ///
  /// In zh, this message translates to:
  /// **'请填写机型名称后保存'**
  String get customCameraNeedModel;

  /// No description provided for @customCameraZoomIn.
  ///
  /// In zh, this message translates to:
  /// **'放大 2×'**
  String get customCameraZoomIn;

  /// No description provided for @customCameraZoomReset.
  ///
  /// In zh, this message translates to:
  /// **'还原 1×'**
  String get customCameraZoomReset;

  /// No description provided for @customCameraResetScreen.
  ///
  /// In zh, this message translates to:
  /// **'居中重置'**
  String get customCameraResetScreen;

  /// No description provided for @customCameraSave.
  ///
  /// In zh, this message translates to:
  /// **'保存模板'**
  String get customCameraSave;

  /// No description provided for @customCameraDelete.
  ///
  /// In zh, this message translates to:
  /// **'删除模板'**
  String get customCameraDelete;

  /// No description provided for @customCameraDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'删除「{name}」？使用该模板的照片将自动切回默认机身。'**
  String customCameraDeleteConfirm(String name);

  /// No description provided for @customCameraEmptyTitle.
  ///
  /// In zh, this message translates to:
  /// **'还没有自定义模板'**
  String get customCameraEmptyTitle;

  /// No description provided for @customCameraEmptyHint.
  ///
  /// In zh, this message translates to:
  /// **'上传透明底或白底相机/无人机图片，自由框选屏幕区域并长期保存'**
  String get customCameraEmptyHint;

  /// No description provided for @customCameraEditTooltip.
  ///
  /// In zh, this message translates to:
  /// **'编辑模板'**
  String get customCameraEditTooltip;

  /// No description provided for @collageSlotLimitReached.
  ///
  /// In zh, this message translates to:
  /// **'当前模板最多 {max} 张，请先取消一张'**
  String collageSlotLimitReached(int max);

  /// No description provided for @collageMinOnePhoto.
  ///
  /// In zh, this message translates to:
  /// **'拼图至少需要保留 1 张照片'**
  String get collageMinOnePhoto;

  /// No description provided for @redo.
  ///
  /// In zh, this message translates to:
  /// **'重做'**
  String get redo;

  /// No description provided for @undoApplied.
  ///
  /// In zh, this message translates to:
  /// **'已撤销'**
  String get undoApplied;

  /// No description provided for @redoApplied.
  ///
  /// In zh, this message translates to:
  /// **'已重做'**
  String get redoApplied;

  /// No description provided for @menuCut.
  ///
  /// In zh, this message translates to:
  /// **'剪切'**
  String get menuCut;

  /// No description provided for @menuCopy.
  ///
  /// In zh, this message translates to:
  /// **'复制'**
  String get menuCopy;

  /// No description provided for @menuPaste.
  ///
  /// In zh, this message translates to:
  /// **'粘贴'**
  String get menuPaste;

  /// No description provided for @menuSelectAll.
  ///
  /// In zh, this message translates to:
  /// **'全选'**
  String get menuSelectAll;

  /// No description provided for @watermarkFontDeleteConfirm.
  ///
  /// In zh, this message translates to:
  /// **'删除自定义字体「{name}」？使用该字体的排版将恢复为默认字体。'**
  String watermarkFontDeleteConfirm(String name);

  /// No description provided for @exifCameraSuggestionLabel.
  ///
  /// In zh, this message translates to:
  /// **'检测到 EXIF：{camera}'**
  String exifCameraSuggestionLabel(String camera);

  /// No description provided for @exifCameraSuggestionApply.
  ///
  /// In zh, this message translates to:
  /// **'切换机身'**
  String get exifCameraSuggestionApply;

  /// No description provided for @collageSelectReorder.
  ///
  /// In zh, this message translates to:
  /// **'选图与排序'**
  String get collageSelectReorder;

  /// No description provided for @customCameraCutoutPreviewing.
  ///
  /// In zh, this message translates to:
  /// **'正在预览去白底…'**
  String get customCameraCutoutPreviewing;

  /// No description provided for @customCameraScreenSemantics.
  ///
  /// In zh, this message translates to:
  /// **'位置 {x}%，{y}%，尺寸 {w}% × {h}%'**
  String customCameraScreenSemantics(int x, int y, int w, int h);

  /// No description provided for @customCameraActionMoveLeft.
  ///
  /// In zh, this message translates to:
  /// **'左移屏幕框'**
  String get customCameraActionMoveLeft;

  /// No description provided for @customCameraActionMoveRight.
  ///
  /// In zh, this message translates to:
  /// **'右移屏幕框'**
  String get customCameraActionMoveRight;

  /// No description provided for @customCameraActionMoveUp.
  ///
  /// In zh, this message translates to:
  /// **'上移屏幕框'**
  String get customCameraActionMoveUp;

  /// No description provided for @customCameraActionMoveDown.
  ///
  /// In zh, this message translates to:
  /// **'下移屏幕框'**
  String get customCameraActionMoveDown;

  /// No description provided for @clearSearch.
  ///
  /// In zh, this message translates to:
  /// **'清空搜索'**
  String get clearSearch;

  /// No description provided for @sectionLayoutAndScreen.
  ///
  /// In zh, this message translates to:
  /// **'版面与屏幕'**
  String get sectionLayoutAndScreen;

  /// No description provided for @syncAllTooltip.
  ///
  /// In zh, this message translates to:
  /// **'开启后，立即将当前排版应用到全部照片并保持后续同步'**
  String get syncAllTooltip;

  /// No description provided for @releaseNotesWelcomeTitle.
  ///
  /// In zh, this message translates to:
  /// **'欢迎使用 GearLab v{version}'**
  String releaseNotesWelcomeTitle(String version);

  /// No description provided for @shortcutsTitle.
  ///
  /// In zh, this message translates to:
  /// **'快捷键'**
  String get shortcutsTitle;

  /// No description provided for @shortcutsPrevNext.
  ///
  /// In zh, this message translates to:
  /// **'切换上一张 / 下一张照片'**
  String get shortcutsPrevNext;

  /// No description provided for @shortcutsRemoveSelected.
  ///
  /// In zh, this message translates to:
  /// **'移除当前照片'**
  String get shortcutsRemoveSelected;

  /// No description provided for @shortcutsExitTool.
  ///
  /// In zh, this message translates to:
  /// **'退出吸管或关闭弹窗'**
  String get shortcutsExitTool;

  /// No description provided for @colorRevertOriginal.
  ///
  /// In zh, this message translates to:
  /// **'恢复原色'**
  String get colorRevertOriginal;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
