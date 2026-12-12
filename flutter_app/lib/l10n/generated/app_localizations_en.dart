// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'GearLab Camera Lab';

  @override
  String get brandSubtitle => 'CAMERA LAB';

  @override
  String get localOnlyNote => 'Local only · photos stay on this device';

  @override
  String get importPhotos => 'Import photos';

  @override
  String get exportWork => 'Export';

  @override
  String exportAll(Object count) {
    return 'Export $count works';
  }

  @override
  String get exportAllOne => 'Export 1 work';

  @override
  String get exportCurrent => 'Export current';

  @override
  String get library => 'Library';

  @override
  String get preview => 'Preview';

  @override
  String get layoutSettings => 'Layout';

  @override
  String get syncAll => 'Sync all';

  @override
  String get reset => 'Reset';

  @override
  String get emptyLibraryTitle => 'No photos yet';

  @override
  String get emptyLibraryBody =>
      'Imported photos line up here like a contact sheet.';

  @override
  String get emptyStageTitle => 'Put your photos inside a camera';

  @override
  String get emptyStageBody =>
      'Import a photo, choose a camera body, and export a 1:1 composition.';

  @override
  String get sectionCamera => 'Camera';

  @override
  String get sectionText => 'Title & text';

  @override
  String get sectionLayout => 'Layout';

  @override
  String get sectionBackground => 'Camera band';

  @override
  String get sectionScreen => 'Screen';

  @override
  String get tabCamera => 'Camera';

  @override
  String get tabText => 'Text';

  @override
  String get tabLayout => 'Layout';

  @override
  String get tabBackground => 'Background';

  @override
  String get cameraHint => 'Scroll to browse';

  @override
  String browseAllCameras(Object count) {
    return 'All $count';
  }

  @override
  String get cameraPanelNote => 'Pick a body to apply it to the current photo.';

  @override
  String get cameraSearchHint => 'Search brand or model';

  @override
  String get cameraAliasFujifilm => 'fuji';

  @override
  String get cameraAliasNikon => 'nikon';

  @override
  String get cameraAliasCanon => 'canon';

  @override
  String get cameraAliasSony => 'sony';

  @override
  String get cameraAliasLumix => 'panasonic';

  @override
  String get cameraAliasRicoh => 'ricoh';

  @override
  String get cameraAliasOlympus => 'olympus om stylus epic';

  @override
  String get cameraAliasOmSystem => 'om system olympus';

  @override
  String get cameraAliasContax => 'contax';

  @override
  String get cameraAliasLeica => 'leica';

  @override
  String get cameraAliasPentax => 'pentax';

  @override
  String get cameraAliasRollei => 'rollei mint';

  @override
  String get cameraAliasHasselblad => 'hasselblad';

  @override
  String get cameraAliasMinolta => 'minolta';

  @override
  String get filterAll => 'All';

  @override
  String get filterRecent => 'Recent';

  @override
  String get filterFavorites => 'Favorites';

  @override
  String get favoriteCamera => 'Add to favorites';

  @override
  String get unfavoriteCamera => 'Remove from favorites';

  @override
  String get cameraFinishBlack => 'Black';

  @override
  String get cameraFinishSilver => 'Silver';

  @override
  String get cameraFinishGreen => 'Green';

  @override
  String get cameraFinishWhite => 'White';

  @override
  String get cameraFinishOrange => 'Orange';

  @override
  String get noCameraMatch => 'No matching body';

  @override
  String get previousPhoto => 'Previous photo';

  @override
  String get nextPhoto => 'Next photo';

  @override
  String get titleLabel => 'Title';

  @override
  String get showTitle => 'Show title';

  @override
  String get titleHint => 'Defaults to the camera model';

  @override
  String get subtitleLabel => 'Subtitle';

  @override
  String get showSubtitle => 'Show subtitle';

  @override
  String get subtitleHint => 'Defaults to shooting parameters';

  @override
  String get photoRatio => 'Photo ratio';

  @override
  String get photoRatioValue => 'Original';

  @override
  String get split => 'Split';

  @override
  String get splitValue => '1:1 top/bottom';

  @override
  String get cameraSize => 'Camera size';

  @override
  String get layoutNote =>
      'Photos are never cropped; hiding text keeps the selected layout split.';

  @override
  String get backgroundLabel => 'Camera band color';

  @override
  String get fill => 'Fill';

  @override
  String get fit => 'Fit';

  @override
  String get glare => 'Glare';

  @override
  String get screenNote => 'Fill covers the screen; Fit keeps the black bezel.';

  @override
  String get exportTitle => 'Export';

  @override
  String get exportSubtitle =>
      'Each photo uses its own layout and exports locally.';

  @override
  String get scope => 'Scope';

  @override
  String get scopeCurrent => 'Current photo';

  @override
  String scopeAll(Object count) {
    return 'All $count';
  }

  @override
  String get scopeAllOne => 'All 1 photo';

  @override
  String get outputSize => 'Output size';

  @override
  String get size1440 => '2K';

  @override
  String get size2160 => 'Ultra';

  @override
  String get size4096 => '4K';

  @override
  String get quality => 'JPG quality';

  @override
  String get qualityHint => 'Default 90: balanced crisp quality and file size.';

  @override
  String get saveTo => 'Save to';

  @override
  String get exportChangeFolder => 'Change';

  @override
  String get exportPickFolderTitle => 'Choose export folder';

  @override
  String get saveToGallery => 'Save to gallery';

  @override
  String get galleryFolder => 'Gallery · GearLab';

  @override
  String get galleryNote => 'Saved to the GearLab album in your gallery.';

  @override
  String get cancel => 'Cancel';

  @override
  String get startExport => 'Start export';

  @override
  String get exporting => 'Exporting';

  @override
  String get preparingExport => 'Preparing…';

  @override
  String exportFolderFallback(Object folder) {
    return 'That folder was not writable; saved to $folder';
  }

  @override
  String exportProgress(Object done, Object total) {
    return '$done / $total';
  }

  @override
  String get exportDone => 'Export complete';

  @override
  String exportDoneBody(Object count) {
    return '$count works exported.';
  }

  @override
  String get exportDoneBodyOne => '1 work exported.';

  @override
  String get exportOpenFolder => 'Open folder';

  @override
  String get exportOpenFolderFailed => 'Could not open the folder';

  @override
  String get exportShare => 'Share';

  @override
  String get exportClose => 'Done';

  @override
  String exportFailed(Object count) {
    return 'Exported with $count failures:';
  }

  @override
  String get exportGallerySaved => 'Saved to the GearLab album.';

  @override
  String get resetConfirmTitle => 'Reset layout?';

  @override
  String get resetConfirmBody =>
      'Restores the current photo\'s template, text, color, and screen settings.';

  @override
  String get clearPhotos => 'Clear';

  @override
  String get clearConfirmTitle => 'Clear the library?';

  @override
  String get clearConfirmBody =>
      'Files stay on disk; they are only removed from the editor.';

  @override
  String get deletePhoto => 'Remove photo';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get languageZh => '中文';

  @override
  String get languageEn => 'English';

  @override
  String get preferences => 'Preferences';

  @override
  String get done => 'Done';

  @override
  String allPhotos(Object count) {
    return '$count photos';
  }

  @override
  String get allPhotosOne => '1 photo';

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
  String get dropHint => 'Drop photos or a folder';

  @override
  String get emptyExport => 'No photos to export';

  @override
  String importedCount(Object count) {
    return '$count imported';
  }

  @override
  String get importedCountOne => '1 imported';

  @override
  String get preferencesNote =>
      'Preferences are saved on this device and restored next launch.';

  @override
  String get aboutLocal =>
      'All photo processing stays on this device; photos are never uploaded.';

  @override
  String get watermarkSectionText => 'Watermark & EXIF';

  @override
  String get watermarkSectionBackdrop => 'Backdrop & aspect';

  @override
  String get watermarkSectionFrame => 'Photo frame';

  @override
  String get watermarkTabText => 'Text';

  @override
  String get watermarkTabBackdrop => 'Backdrop';

  @override
  String get watermarkTabFrame => 'Frame';

  @override
  String get watermarkUse35mm => '35mm equiv. focal';

  @override
  String get watermarkTextScale => 'Text size';

  @override
  String get watermarkBold => 'Bold';

  @override
  String get watermarkItalic => 'Italic';

  @override
  String get watermarkBgBlur => 'Blur glass';

  @override
  String get watermarkBgSolid => 'Solid border';

  @override
  String get watermarkBlurAmount => 'Blur amount';

  @override
  String get watermarkAspect => 'Canvas aspect';

  @override
  String get watermarkAspectOriginal => 'Original';

  @override
  String get watermarkAspectLandscape => 'Landscape';

  @override
  String get watermarkPhotoWidth => 'Photo width';

  @override
  String get watermarkRadius => 'Corners';

  @override
  String get watermarkShadow => 'Shadow';

  @override
  String get watermarkFieldModel => 'Camera model';

  @override
  String get watermarkFieldParams => 'Exposure';

  @override
  String get watermarkFieldLens => 'Lens';

  @override
  String get watermarkFieldDate => 'Date';

  @override
  String get watermarkFieldCustom => 'Custom text';

  @override
  String get watermarkCustomHint =>
      'Signature, location, or note (syncs across photos)';

  @override
  String get watermarkMoveUp => 'Move up';

  @override
  String get watermarkMoveDown => 'Move down';

  @override
  String get watermarkEditCustom => 'Edit custom text';

  @override
  String get watermarkFieldEmpty => 'Not in EXIF';

  @override
  String get watermarkTextColor => 'Text color';

  @override
  String get watermarkTextColorAuto => 'Auto';

  @override
  String get watermarkTextColorNote =>
      'Auto adapts to backdrop luminance, or pick a custom color.';

  @override
  String get stageFooterWatermark => 'Watermark';

  @override
  String get modeCameraShort => 'Camera';

  @override
  String get modeWatermarkShort => 'Mark';

  @override
  String get modeCollage => 'Collage';

  @override
  String get cameraCategoryDigital => 'Digital';

  @override
  String get cameraCategoryFilm => 'Film';

  @override
  String get collageSectionTemplate => 'Collage templates';

  @override
  String get collageSectionLayout => 'Aspect & spacing';

  @override
  String get collageSectionStyle => 'Backdrop & header';

  @override
  String get collageTabTemplate => 'Templates';

  @override
  String get collageTabLayout => 'Layout';

  @override
  String get collageTabStyle => 'Header';

  @override
  String get collageTplGrid9 => '3×3 Grid';

  @override
  String get collageTplGrid9Numbered => 'Numbered 9';

  @override
  String get collageTplGrid4 => '2×2 Grid';

  @override
  String get collageTplGrid6 => '2×3 Grid';

  @override
  String get collageTplTriptych => 'Triptych';

  @override
  String get collageTplLongV => 'Vertical strip';

  @override
  String get collageTplLongH => 'Horizontal strip';

  @override
  String get collageTplBeforeAfterH => 'Side by side';

  @override
  String get collageTplBeforeAfterV => 'Top / Bottom';

  @override
  String get collageAspectAuto => 'Auto';

  @override
  String get collageOuterPadding => 'Margin';

  @override
  String get collageSpacing => 'Spacing';

  @override
  String get collageCornerRadius => 'Corners';

  @override
  String get collageShowHeader => 'Header title';

  @override
  String get collageHeaderHint => 'e.g. Some moments...';

  @override
  String get collageShowNumbers => 'Show numbers (01-09)';

  @override
  String get collageShowBaLabels => 'Show Before / After badges';

  @override
  String collageSelectedCount(Object count) {
    return '$count in collage';
  }

  @override
  String get collageExport => 'Export collage';

  @override
  String get stageFooterCollage => 'Collage';

  @override
  String get dockPhotos => 'Photos';

  @override
  String get dockCollapse => 'Done';

  @override
  String get cancelExport => 'Stop export';

  @override
  String get cancellingExport => 'Stopping…';

  @override
  String get exportCancelled => 'Export stopped';

  @override
  String exportCancelledBody(Object count) {
    return 'Export stopped after $count images.';
  }

  @override
  String get exportCancelledNone => 'Export stopped before any file was saved.';

  @override
  String get collageDragHint => 'Drag to reorder';

  @override
  String get aboutSection => 'About & Updates';

  @override
  String currentVersion(Object version) {
    return 'Version v$version';
  }

  @override
  String get checkUpdate => 'Check updates';

  @override
  String get checkingUpdate => 'Checking…';

  @override
  String updateAvailable(Object version) {
    return 'New version v$version available';
  }

  @override
  String get updateDownload => 'Download';

  @override
  String get updateUpToDate => 'You are up to date';

  @override
  String get updateCheckFailed => 'Update check failed. Visit GitHub releases.';

  @override
  String get githubStarPrompt =>
      'If you enjoy GearLab, consider starring it on GitHub';

  @override
  String get openGitHub => 'Open GitHub';

  @override
  String get watermarkEditField => 'Edit text';

  @override
  String get watermarkResetExif => 'Restore EXIF';

  @override
  String get watermarkModelHint => 'e.g. Nikon Z5II / Leica M6';

  @override
  String get watermarkParamsHint => 'e.g. 35mm  f/2.0  1/500s  ISO 100';

  @override
  String get watermarkLensHint => 'e.g. NIKKOR Z 35mm f/1.8 S';

  @override
  String get watermarkDateHint => 'e.g. 2026.12.01 18:30';

  @override
  String get watermarkExifEdited => 'Edited';

  @override
  String get watermarkLayoutCentered => 'Centered';

  @override
  String get watermarkLayoutSplit => 'Split bar';

  @override
  String get watermarkSplitHint =>
      'Left: model & date · Right: exposure & lens';

  @override
  String get watermarkSlotLeft => 'L';

  @override
  String get watermarkSlotRight => 'R';

  @override
  String get watermarkFont => 'Typography';

  @override
  String get watermarkFontSystem => 'System';

  @override
  String get watermarkFontSans => 'Sans';

  @override
  String get watermarkFontSerif => 'Serif';

  @override
  String get watermarkFontMono => 'Mono';

  @override
  String get watermarkFontTypewriter => 'Typewriter';

  @override
  String get watermarkFontEditorial => 'Editorial';

  @override
  String get watermarkFontScript => 'Script';

  @override
  String get watermarkFontRetroMono => 'Retro Mono';

  @override
  String get watermarkFontImport => 'Import font';

  @override
  String get watermarkFontRemove => 'Remove font';

  @override
  String get collageSectionSlice => 'Social slice';

  @override
  String get collageTplSlice9 => '3×3 Slice';

  @override
  String get collageTplSlice3 => '1×3 Strip';

  @override
  String get collageTplSlice4 => '2×2 Slice';

  @override
  String collageSliceCount(Object count) {
    return 'Export $count tiles';
  }

  @override
  String collageSliceBadge(Object count) {
    return '$count tiles';
  }

  @override
  String collageSliceNote(Object count) {
    return 'Slices the active photo seamlessly into $count separate files';
  }

  @override
  String get collagePanHint =>
      'Drag any cell to adjust crop focus · double-tap to reset';

  @override
  String get collageResetCrop => 'Reset crop';

  @override
  String get collageResetLayout => 'Reset defaults';

  @override
  String get collageBeforeHint => 'Before label';

  @override
  String get collageAfterHint => 'After label';

  @override
  String get stageFooterSlice => 'Social slice';

  @override
  String get undo => 'Undo';

  @override
  String photoRemoved(Object name) {
    return 'Removed $name';
  }

  @override
  String get importFailed =>
      'Could not import photos. Check file format or permissions.';

  @override
  String get exportErrorCreateFolder => 'Could not create export folder';

  @override
  String get exportErrorGallerySave => 'Could not save to system gallery';

  @override
  String get exportErrorInProgress => 'An export is already in progress';

  @override
  String get collageStartBadge => 'Start';

  @override
  String get collageStartHint => 'Tap photo to start here · drag to reorder';

  @override
  String collageWindowCount(Object count, Object max) {
    return '$count/$max used';
  }

  @override
  String get colorHue => 'Hue';

  @override
  String get colorOpacity => 'Opacity';

  @override
  String get colorPickerPlane => 'Saturation and brightness';

  @override
  String get previousCamera => 'Previous cameras';

  @override
  String get nextCamera => 'Next cameras';

  @override
  String get motionLiveBadge => 'LIVE';

  @override
  String get motionExportToggle => 'Keep live motion';

  @override
  String get motionKeepAudio => 'Keep first photo audio';

  @override
  String get motionAudioHint =>
      'Muted by default; keeps audio from the first live photo only';

  @override
  String get motionLongStripNote =>
      'Long strips export as static high-res images';

  @override
  String get motionPreviewPlay => 'Preview live';

  @override
  String get motionPreviewStop => 'Stop live';

  @override
  String get collageImportShort => 'Import';

  @override
  String get collageManage => 'Manage';

  @override
  String get collageDirectHint =>
      'Tap to include or exclude · Long-press to reorder';

  @override
  String get collageManageHint => 'Tap × to remove photos from library';

  @override
  String collageStageLiveCount(Object count) {
    return '$count Live';
  }

  @override
  String get galleryPickerAllPhotos => 'All Photos';

  @override
  String get galleryPickerMotionOnly => 'Live only';

  @override
  String get galleryPickerAddMore => 'Add more';

  @override
  String galleryPickerImportCount(Object count) {
    return 'Import ($count)';
  }

  @override
  String galleryPickerSelectedCount(Object count) {
    return '$count selected';
  }

  @override
  String get galleryPickerEmpty => 'No photos in this album';

  @override
  String get galleryPickerEmptyMotion => 'No motion photos in this album';

  @override
  String get galleryPickerSelectAlbum => 'Select album';

  @override
  String get galleryPickerFilter => 'Filter';

  @override
  String get galleryPickerSortSection => 'Sort by';

  @override
  String get galleryPickerSortAdded => 'Date added';

  @override
  String get galleryPickerSortTaken => 'Date taken';

  @override
  String galleryPickerLimitReached(Object count) {
    return 'Select up to $count photos at once';
  }

  @override
  String get galleryPickerSelectMode => 'Select';

  @override
  String get galleryPickerSelectHint =>
      'Tap to select · Swipe sideways or hold to range-select';

  @override
  String get galleryPickerImportSingle => 'Import photo';

  @override
  String get galleryPickerAddToSelection => 'Add to selection';

  @override
  String get galleryPickerSelectPhoto => 'Select photo';

  @override
  String get galleryPickerPreviewPhoto => 'Preview photo';

  @override
  String get galleryPickerLimitedNotice => 'Limited photo access';

  @override
  String get galleryPickerRemoveFromSelection => 'Remove from selection';

  @override
  String get importReadingTitle => 'Reading originals';

  @override
  String get importReadingSubtitle => 'Preserving EXIF and motion tracks';

  @override
  String get importProcessingTitle => 'Importing photos';

  @override
  String importProcessingFile(Object file) {
    return '$file · Reading EXIF';
  }

  @override
  String get importCancellingTitle => 'Cancelling import';

  @override
  String get importCancellingSubtitle => 'Cleaning up temporary files';

  @override
  String get importCancellingAction => 'Cancelling';

  @override
  String importCountTotal(Object count) {
    return '$count photos';
  }

  @override
  String importProgressCount(Object done, Object total) {
    return '$done / $total';
  }

  @override
  String get importCancelled => 'Import cancelled';

  @override
  String get watermarkLayoutFilm => 'Film';

  @override
  String get filmSectionEdge => 'Film edge';

  @override
  String get filmSectionDateBack => 'Date back';

  @override
  String get filmSectionCraft => 'Darkroom craft';

  @override
  String get filmTabEdge => 'Film';

  @override
  String get filmTabDateBack => 'Date';

  @override
  String get filmTabCraft => 'Craft';

  @override
  String get filmStockLabel => 'Select film';

  @override
  String get filmFormatLabel => 'Format';

  @override
  String get filmFormat135 => '135';

  @override
  String get filmFormat135Half => 'Half';

  @override
  String get filmFormat135Xpan => 'XPan';

  @override
  String get filmFormat120 => '120';

  @override
  String get filmViewLabel => 'View';

  @override
  String get filmViewStrip => 'Strip';

  @override
  String get filmViewFrame => 'Frame';

  @override
  String get filmSprocketBgLabel => 'Sprocket fill';

  @override
  String get filmSprocketWhite => 'Light';

  @override
  String get filmSprocketBlack => 'Dark';

  @override
  String get filmFrameNumberLabel => 'Frame #';

  @override
  String get filmFrameAuto => 'Auto';

  @override
  String get dateBackEnable => 'Enable date back';

  @override
  String get dateBackStyleLabel => 'Style';

  @override
  String get dateBackStyleLcd => 'LCD';

  @override
  String get dateBackStyleDot => 'LED Dot';

  @override
  String get dateBackShootingData => 'Shooting data';

  @override
  String get dateBackShootingDataHint =>
      'Printed on left gap; inter-frame date shifts right';

  @override
  String get dateBackOrderLabel => 'Date order';

  @override
  String get dateBackOrderYmd => 'Y M D';

  @override
  String get dateBackOrderMdy => 'M D Y';

  @override
  String get dateBackPositionLabel => 'Position';

  @override
  String get dateBackScaleLabel => 'Size';

  @override
  String get dateBackIntensityLabel => 'Glow';

  @override
  String get dateBackCustomLabel => 'Custom stamp';

  @override
  String get dateBackCustomHint => 'Empty uses EXIF';

  @override
  String get filmEdgeFogLabel => 'Edge fog';

  @override
  String get filmLightLeakLabel => 'Light leak';

  @override
  String get filmBodyAndRollLabel => 'Body & advance';

  @override
  String get filmSwapCamera => 'Swap body';

  @override
  String get filmAdvanceFrame => 'Next frame';

  @override
  String get filmCustomEdgeLabel => 'Custom edge text';

  @override
  String get filmCustomEdgeHint => 'Empty uses stock marking';

  @override
  String get filmCropHint => 'Drag inside frame to pan · Double-tap to center';

  @override
  String get filmCropReset => 'Reset crop';

  @override
  String get filmCategorySlide => 'Slide';

  @override
  String get filmCategoryNegative => 'Negative';

  @override
  String get filmCategoryBw => 'B&W';

  @override
  String get filmCategoryAll => 'All';

  @override
  String get filmPickStockTitle => 'Select film stock';

  @override
  String get filmFrameDecrement => 'Previous frame';

  @override
  String get filmFrameIncrement => 'Next frame';

  @override
  String get dateBackPlacementInFrameTL => 'In-frame · TL';

  @override
  String get dateBackPlacementInFrameTR => 'In-frame · TR';

  @override
  String get dateBackPlacementInFrameBL => 'In-frame · BL';

  @override
  String get dateBackPlacementInFrameBR => 'In-frame · BR';

  @override
  String get dateBackPlacementInterFrame => 'Between frames';

  @override
  String get cameraBgSolid => 'Solid';

  @override
  String get cameraBgBlur => 'Frosted';

  @override
  String get cameraBgImage => 'Image';

  @override
  String get cameraBgBlurAmount => 'Blur amount';

  @override
  String get cameraBgPickImage => 'Choose image';

  @override
  String get cameraBgChangeImage => 'Change';

  @override
  String get cameraBgClearImage => 'Clear';

  @override
  String get cameraBgImageHint => 'Cropped to fill the camera panel';

  @override
  String get cameraEyedropper => 'Eyedropper';

  @override
  String get cameraEyedropperHint => 'Tap or drag photo to pick';

  @override
  String get cameraTitleScale => 'Title size';

  @override
  String get cameraSubtitleScale => 'Subtitle size';

  @override
  String get cameraLandscapeLayout => 'Landscape layout';

  @override
  String get cameraLandscapeLayoutBalanced => '50/50 split';

  @override
  String get cameraLandscapeLayoutCompact => 'Compact split';

  @override
  String get cameraLandscapeLayoutSquare => '1:1 Square';

  @override
  String get cameraLandscapeLayoutPortrait45 => '4:5 Portrait';

  @override
  String get splitStackCompactValue => '38:62 top/bottom';

  @override
  String get cameraPortraitLayout => 'Portrait layout';

  @override
  String get cameraPortraitLayoutBalanced => '50/50 split';

  @override
  String get cameraPortraitLayoutCompact => 'Compact split';

  @override
  String get cameraPortraitLayoutSquare => '1:1 Square';

  @override
  String get cameraPortraitLayoutWide169 => '16:9 Wide';

  @override
  String get cameraPortraitOrder => 'Side order';

  @override
  String get cameraPortraitPhotoLeft => 'Photo left';

  @override
  String get cameraPortraitCameraLeft => 'Camera left';

  @override
  String get cameraPortraitOrientation => 'Body orientation';

  @override
  String get cameraPortraitCw90 => 'CW 90°';

  @override
  String get cameraPortraitCcw90 => 'CCW 90°';

  @override
  String get cameraPortraitHorizontal => 'Flat';

  @override
  String get splitSideCompactValue => '62:38 side-by-side';

  @override
  String get splitSideBySideValue => '1:1 side-by-side';

  @override
  String get releaseNotesTag => 'Release notes';

  @override
  String releaseNotesTitle(String version) {
    return 'GearLab updated to v$version';
  }

  @override
  String get releaseHighlight1 => 'Expanded the camera library to 119 bodies';

  @override
  String get releaseHighlight2 =>
      'Frosted blur, photo eyedropper, and custom image backdrops';

  @override
  String get releaseHighlight3 =>
      '4 built-in vintage fonts plus local TTF/OTF font import';

  @override
  String get releaseStarNote =>
      'GearLab is free and open source. If it helps your photography, consider starring it on GitHub.';

  @override
  String get releaseGoStar => 'Star on GitHub';

  @override
  String get releaseStartUsing => 'Get started';

  @override
  String updateDialogTitle(String version) {
    return 'Version v$version available';
  }

  @override
  String get updateDialogBody =>
      'A newer build is available on GitHub Releases.';

  @override
  String get updateIgnoreVersion => 'Skip version';

  @override
  String get updateRemindLater => 'Later';

  @override
  String get fontPickerTitle => 'Select font';

  @override
  String get fontGroupBasic => 'Standard';

  @override
  String get fontGroupVintage => 'Vintage';

  @override
  String get fontGroupCustom => 'My fonts';

  @override
  String get fontImportLocal => 'Import local font (.ttf / .otf)';

  @override
  String get fontFamilySystemSubtitle => 'System default';

  @override
  String get fontPreviewHint => 'Hover or press ↑↓ to preview live';
}
