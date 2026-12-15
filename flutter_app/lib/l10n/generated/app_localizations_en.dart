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
  String get importPhotos => 'Import photos';

  @override
  String get exportWork => 'Export';

  @override
  String get exportShort => 'Export';

  @override
  String exportAll(Object count) {
    return 'Export $count works';
  }

  @override
  String get exportCurrent => 'Export current';

  @override
  String get library => 'Library';

  @override
  String get syncAll => 'Sync all';

  @override
  String get reset => 'Reset';

  @override
  String get emptyLibraryTitle => 'No photos yet';

  @override
  String get emptyLibraryBody =>
      'Imported photos line up here like a contact sheet';

  @override
  String get emptyStageTitle => 'Put your photos inside a camera';

  @override
  String get emptyStageBody =>
      'Import a photo, frame it inside a camera body, and export at full quality';

  @override
  String get sectionCamera => 'Camera';

  @override
  String get sectionText => 'Title & text';

  @override
  String get sectionLayout => 'Layout';

  @override
  String get sectionBackground => 'Backdrop';

  @override
  String get sectionScreen => 'Screen';

  @override
  String get tabCamera => 'Camera';

  @override
  String get tabText => 'Text';

  @override
  String get tabLayout => 'Layout';

  @override
  String get tabBackground => 'Backdrop';

  @override
  String browseAllCameras(Object count) {
    return 'All $count';
  }

  @override
  String get cameraPanelNote => 'Pick a body to apply it to the current photo';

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
  String get cameraAliasSigma => 'sigma';

  @override
  String get cameraAliasDji => 'dji osmo pocket mavic air mini avata';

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
  String get cameraFinishRed => 'Red';

  @override
  String get noCameraMatch => 'No matching body';

  @override
  String get previousPhoto => 'Previous photo';

  @override
  String get nextPhoto => 'Next photo';

  @override
  String get titleLabel => 'Title';

  @override
  String get titleHint => 'Defaults to the camera model';

  @override
  String get cameraFieldDate => 'Date & time';

  @override
  String get cameraFieldLocation => 'Location';

  @override
  String get cameraLocationHint => 'Add location';

  @override
  String get cameraLocationSyncNote => 'Location syncs across all photos';

  @override
  String get cameraTitleSyncNote => 'Leave blank to use the camera model';

  @override
  String get splitValue => '1:1 top/bottom';

  @override
  String get cameraSize => 'Camera size';

  @override
  String get layoutNote =>
      'Photos are never cropped; hiding text keeps the selected layout split';

  @override
  String get backgroundLabel => 'Backdrop color';

  @override
  String get backdropColorLabel => 'Backdrop color';

  @override
  String get fill => 'Fill';

  @override
  String get fit => 'Fit';

  @override
  String get glare => 'Glare';

  @override
  String get screenNote => 'Fill covers the screen; Fit keeps the black bezel';

  @override
  String get exportTitle => 'Export';

  @override
  String get exportSubtitle =>
      'Each photo uses its own layout and exports locally';

  @override
  String get exportSubtitleSingle =>
      'Exports this photo locally using its current layout';

  @override
  String exportSubtitleCollage(int count) {
    return 'Composes $count selected photos into a local collage';
  }

  @override
  String exportSubtitleSlice(int count) {
    return 'Exports $count seamless individual JPG tiles locally';
  }

  @override
  String exportOutputSliceDims(int count, int width, int height) {
    return '$count tiles · $width × $height px each';
  }

  @override
  String exportOutputBatchWidth(int width) {
    return '$width px wide · height adapts per photo';
  }

  @override
  String get scope => 'Scope';

  @override
  String get scopeCurrent => 'Current photo';

  @override
  String scopeAll(Object count) {
    return 'All $count';
  }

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
  String get qualityHint => 'Default 90: balanced crisp quality and file size';

  @override
  String get saveTo => 'Save to';

  @override
  String get exportChangeFolder => 'Change';

  @override
  String get exportPickFolderTitle => 'Choose export folder';

  @override
  String get galleryFolder => 'Gallery · GearLab';

  @override
  String get galleryNote => 'Saved to the GearLab album in your gallery';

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
    return '$count works exported';
  }

  @override
  String get exportDoneBodyOne => '1 work exported';

  @override
  String get exportOpenFolder => 'Open folder';

  @override
  String get exportOpenFolderFailed => 'Could not open the folder';

  @override
  String get exportShare => 'Share';

  @override
  String get exportClose => 'Done';

  @override
  String get exportFailedTitle => 'Export failed';

  @override
  String get exportPartialTitle => 'Export finished with errors';

  @override
  String exportPartialBody(int ok, int failed) {
    return '$ok exported, $failed failed';
  }

  @override
  String exportAllFailedBody(int count) {
    return '$count exports failed';
  }

  @override
  String exportMoreErrors(int count) {
    return 'and $count more errors';
  }

  @override
  String get exportErrorUnknown =>
      'Export failed. Retry or try a smaller output size';

  @override
  String get exportGallerySaved => 'Saved to the GearLab album';

  @override
  String get clearPhotos => 'Clear';

  @override
  String get clearConfirmTitle => 'Clear the library?';

  @override
  String clearConfirmBody(int count) {
    return 'Removes all $count photos, their layout edits, and undo history. This cannot be undone (original files on disk stay untouched).';
  }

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
    return '$width px';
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
      'Preferences are saved on this device and restored next launch';

  @override
  String get aboutLocal =>
      'All photo processing stays on this device; photos are never uploaded';

  @override
  String get watermarkSectionText => 'Text & EXIF';

  @override
  String get watermarkSectionBackdrop => 'Backdrop & aspect';

  @override
  String get watermarkSectionFrame => 'Photo frame';

  @override
  String get watermarkTabText => 'Text';

  @override
  String get watermarkTabBackdrop => 'Backdrop';

  @override
  String get watermarkTabFrame => 'Style';

  @override
  String get watermarkUse35mm => '35mm equiv. focal';

  @override
  String get watermarkTextScale => 'Text size';

  @override
  String get watermarkBold => 'Bold';

  @override
  String get watermarkItalic => 'Italic';

  @override
  String get watermarkBgBlur => 'Frosted blur';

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
  String get watermarkFieldDate => 'Date & time';

  @override
  String get watermarkFieldCustom => 'Custom text';

  @override
  String get watermarkCustomHint => 'Add signature, place, or note';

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
  String get stageFooterWatermark => 'Frame';

  @override
  String get modeCameraShort => 'Camera';

  @override
  String get modeWatermarkShort => 'Frame';

  @override
  String get modeFilmShort => 'Film';

  @override
  String get modeCollage => 'Collage';

  @override
  String get cameraCategoryDigital => 'Digital';

  @override
  String get cameraCategoryFilm => 'Film';

  @override
  String get cameraCategoryDrone => 'Drone';

  @override
  String get cameraCategoryCustom => 'Custom';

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
  String get collageTabStyle => 'Style';

  @override
  String get collageTplGrid9 => '3×3 grid';

  @override
  String get collageTplGrid9Numbered => 'Numbered 9';

  @override
  String get collageTplGrid4 => '2×2 grid';

  @override
  String get collageTplGrid6 => '2×3 grid';

  @override
  String get collageTplTriptych => 'Triptych';

  @override
  String get collageTplLongV => 'Vertical strip';

  @override
  String get collageTplLongH => 'Horizontal strip';

  @override
  String get collageTplBeforeAfterH => 'Side by side';

  @override
  String get collageTplBeforeAfterV => 'Top / bottom';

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
  String get collageHeaderHint => 'e.g. Autumn walk';

  @override
  String get collageShowNumbers => 'Show numbers';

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
  String get dockCollapse => 'Collapse';

  @override
  String get sheetExpand => 'Expand panel';

  @override
  String get cancelExport => 'Stop export';

  @override
  String get cancellingExport => 'Stopping…';

  @override
  String get exportCancelled => 'Export stopped';

  @override
  String exportCancelledBody(Object count) {
    return 'Export stopped after $count images';
  }

  @override
  String get exportCancelledNone => 'Export stopped before any file was saved';

  @override
  String get collageDragHint => 'Drag to reorder';

  @override
  String get aboutSection => 'About & updates';

  @override
  String currentVersion(Object version) {
    return 'Version $version';
  }

  @override
  String get checkUpdate => 'Check updates';

  @override
  String get checkingUpdate => 'Checking…';

  @override
  String updateAvailable(Object version) {
    return 'New version $version available';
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
  String get watermarkParamsHint => 'e.g. 35mm f/2.0 1/500s ISO 100';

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
  String get collageTplSlice9 => '3×3 slice';

  @override
  String get collageTplSlice3 => '1×3 strip';

  @override
  String get collageTplSlice4 => '2×2 slice';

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
    return 'Slices the active photo into $count separate files';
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
  String get colorHexInvalid => 'Enter a 6-digit hex color, e.g. #FFFFFF';

  @override
  String get colorHexInvalidAlpha =>
      'Enter a 6- or 8-digit hex color, e.g. #80FFFFFF';

  @override
  String get colorSaturationIncrease => 'Increase saturation';

  @override
  String get colorSaturationDecrease => 'Decrease saturation';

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
    return '$count live';
  }

  @override
  String get galleryPickerAllPhotos => 'All photos';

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
  String get galleryPickerEmptyMotion => 'No live photos in this album';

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
  String get filmBodyAndRollLabel => 'Gate & frame';

  @override
  String get filmSwapCamera => 'Randomize gate';

  @override
  String get filmAdvanceFrame => 'Advance frame';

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
  String get cameraBgInvalidImage =>
      'Could not read the selected image. Choose a PNG, JPG, or WebP file.';

  @override
  String get cameraEyedropper => 'Eyedropper';

  @override
  String get cameraEyedropperHint => 'Tap or drag photo to pick';

  @override
  String get cameraEyedropperTouchHint =>
      'Drag anywhere to move reticle, or nudge';

  @override
  String get cameraEyedropperApply => 'Apply';

  @override
  String get cameraEyedropperNudgeUp => 'Move reticle up';

  @override
  String get cameraEyedropperNudgeDown => 'Move reticle down';

  @override
  String get cameraEyedropperNudgeLeft => 'Move reticle left';

  @override
  String get cameraEyedropperNudgeRight => 'Move reticle right';

  @override
  String get cameraTitleScale => 'Title size';

  @override
  String get cameraSubtitleScale => 'Metadata size';

  @override
  String get cameraLandscapeLayout => 'Landscape layout';

  @override
  String get cameraLandscapeLayoutBalanced => '50/50 split';

  @override
  String get cameraLandscapeLayoutCompact => 'Compact split';

  @override
  String get cameraLandscapeLayoutSquare => '1:1 square';

  @override
  String get cameraLandscapeLayoutPortrait45 => '4:5 portrait';

  @override
  String get splitStackCompactValue => '38:62 top/bottom';

  @override
  String get cameraPortraitLayout => 'Portrait layout';

  @override
  String get cameraPortraitLayoutBalanced => '50/50 split';

  @override
  String get cameraPortraitLayoutCompact => 'Compact split';

  @override
  String get cameraPortraitLayoutSquare => '1:1 square';

  @override
  String get cameraPortraitLayoutWide169 => '16:9 wide';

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
  String get cameraLayoutPhotoAndBody => 'Photo & body';

  @override
  String get cameraLayoutBodyOnly => 'Camera only';

  @override
  String cameraSoloFooterValue(String aspect) {
    return 'Camera $aspect';
  }

  @override
  String get cameraSoloLayoutNote =>
      'Photo stays inside the camera screen on your chosen backdrop';

  @override
  String get cameraSoloFilmLayoutNote =>
      'Screenless bodies display front view on your chosen backdrop';

  @override
  String get releaseNotesTag => 'Release notes';

  @override
  String releaseNotesTitle(String version) {
    return 'GearLab updated to v$version';
  }

  @override
  String releaseHighlight1(int count) {
    return 'Expanded to $count camera bodies with EXIF auto-match and Custom Camera templates (live cutout & 2× LCD framing)';
  }

  @override
  String get releaseHighlight2 =>
      'Promoted Film to a top-level mode; added Solo Camera, bold/italic typography, and drag-to-reorder EXIF';

  @override
  String get releaseHighlight3 =>
      'Added 20-step Style & EXIF Undo/Redo, scoped mode reset, and undoable Sync All';

  @override
  String get releaseHighlight4 =>
      'Added touch eyedropper 7×7 loupe & nudge controls, cross-mode 35mm focal toggles, native macOS polish, and daily update checks';

  @override
  String get releaseStarNote =>
      'GearLab is free and open source. If it helps your photography, consider starring it on GitHub.';

  @override
  String get releaseGoStar => 'Star on GitHub';

  @override
  String get releaseStartUsing => 'Get started';

  @override
  String updateDialogTitle(String version) {
    return 'Version $version available';
  }

  @override
  String get updateDialogBody =>
      'A newer build is available on GitHub Releases';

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

  @override
  String get watermarkGroupLeft => 'Left column';

  @override
  String get watermarkGroupRight => 'Right column';

  @override
  String get watermarkGroupOrder => 'Field order · Drag to reorder';

  @override
  String get watermarkGroupStyle => 'Typography & style';

  @override
  String get watermarkTapToEditHint => 'Tap to edit';

  @override
  String watermarkEditTitle(String field) {
    return 'Edit $field';
  }

  @override
  String watermarkExifOriginalNote(String value) {
    return 'Original EXIF: $value';
  }

  @override
  String get watermarkExifManualNote =>
      'Not in EXIF · manual entry applies to this photo';

  @override
  String get watermarkCustomSyncNote => 'Custom text syncs across all photos';

  @override
  String get watermarkClearText => 'Clear text';

  @override
  String get watermarkDragHandle => 'Drag to reorder';

  @override
  String get emptyStageWatermarkTitle => 'Frame your photo with EXIF';

  @override
  String get emptyStageWatermarkBody =>
      'Auto-reads camera, lens, and exposure into a frosted blur or solid gallery frame';

  @override
  String get emptyStageFilmTitle => 'Wrap your photo in classic film rebates';

  @override
  String get emptyStageFilmBody =>
      '25 slide, negative, and B&W film stocks with film rebates and quartz date back';

  @override
  String get emptyStageCollageTitle => 'Bind your photos into a collage';

  @override
  String get emptyStageCollageBody =>
      'Build grids, long strips, before/after pairs, or social slices with per-cell crop pan';

  @override
  String get exifPendingImport => 'Auto-read after importing a photo';

  @override
  String resetConfirmTitleMode(String mode) {
    return 'Reset $mode settings?';
  }

  @override
  String resetConfirmBodyScoped(String mode, String scope) {
    return 'Restores only $mode settings ($scope). Other modes stay intact, and you can undo.';
  }

  @override
  String get resetScopeCurrent => 'current photo only';

  @override
  String resetScopeAll(int count) {
    return 'all $count photos';
  }

  @override
  String resetDone(String mode) {
    return 'Reset $mode settings';
  }

  @override
  String syncAllApplied(int count) {
    return 'Sync all enabled across $count photos';
  }

  @override
  String get workspaceSaved => 'Workspace saved';

  @override
  String get watermarkFontImportFailed =>
      'Could not import font. Choose a valid TTF or OTF file.';

  @override
  String get galleryPickerLoadFailed => 'Could not load gallery';

  @override
  String get galleryPickerLoadFailedHint =>
      'Check gallery permission and try again';

  @override
  String get retry => 'Retry';

  @override
  String get exportErrorTimeout =>
      'Render timed out. Try a smaller export size.';

  @override
  String get exportErrorStorage =>
      'Could not write file. Check storage space or folder permissions.';

  @override
  String get menuFile => 'File';

  @override
  String get menuEdit => 'Edit';

  @override
  String get menuWindow => 'Window';

  @override
  String get menuSaveWorkspace => 'Save Workspace';

  @override
  String get customCameraAdd => 'Add custom body';

  @override
  String get customCameraAddShort => 'Add body';

  @override
  String get customCameraEditTitle => 'Edit custom body';

  @override
  String get customCameraCreateTitle => 'Add custom camera body';

  @override
  String get customCameraSpecTitle => 'Template image guidelines';

  @override
  String get customCameraSpecBody =>
      'Transparent PNG / WebP recommended (white-background JPG also supported). Best at 600–1200 px long edge; imported assets are scaled to ≤960 px locally.';

  @override
  String get customCameraPickImage => 'Choose image';

  @override
  String get customCameraReplaceImage => 'Replace image';

  @override
  String get customCameraInvalidImage =>
      'Could not read image. Pick a valid PNG / WebP / JPG (≥32 px).';

  @override
  String customCameraImageInfo(int width, int height, String alpha) {
    return '$width × $height · $alpha';
  }

  @override
  String get customCameraAlphaTransparent => 'Transparent';

  @override
  String get customCameraAlphaOpaque => 'Opaque';

  @override
  String get customCameraRemoveWhiteBg => 'Remove white background';

  @override
  String get customCameraRemoveWhiteBgHint =>
      'Removes solid white margins around product shots on import';

  @override
  String get customCameraModelLabel => 'Model name';

  @override
  String get customCameraModelHint => 'e.g. Mavic 3 Pro, GR III';

  @override
  String get customCameraBrandLabel => 'Brand (optional)';

  @override
  String get customCameraBrandHint => 'e.g. DJI, RICOH (defaults to CUSTOM)';

  @override
  String get customCameraHasScreen => 'Includes LCD screen';

  @override
  String get customCameraHasScreenHint =>
      'Drag the frame below to place the photo inside the screen; turn off for film bodies or drones';

  @override
  String get customCameraScreenDragHint =>
      'Drag inside to move, edges to resize; pan the view at 2× zoom';

  @override
  String get customCameraScreenDragHintDesktop =>
      'Drag to move or resize; pan at 2× zoom, or nudge with Arrow keys (Shift/Alt)';

  @override
  String get customCameraDiscardConfirm =>
      'Discard unsaved changes to this custom template?';

  @override
  String get customCameraKeepEditing => 'Keep editing';

  @override
  String get customCameraDiscard => 'Discard';

  @override
  String get customCameraNeedImage => 'Choose a camera body image first';

  @override
  String get customCameraNeedModel => 'Enter a model name to save';

  @override
  String get customCameraZoomIn => 'Zoom 2×';

  @override
  String get customCameraZoomReset => 'Reset 1×';

  @override
  String get customCameraResetScreen => 'Center';

  @override
  String get customCameraSave => 'Save template';

  @override
  String get customCameraDelete => 'Delete';

  @override
  String customCameraDeleteConfirm(String name) {
    return 'Delete \"$name\"? Photos using it will switch back to the default body.';
  }

  @override
  String get customCameraEmptyTitle => 'No custom templates yet';

  @override
  String get customCameraEmptyHint =>
      'Upload a transparent or white-background camera or drone photo, frame its LCD if any, and reuse it anytime';

  @override
  String get customCameraEditTooltip => 'Edit template';

  @override
  String collageSlotLimitReached(int max) {
    return 'Up to $max photos for this layout — unselect one first';
  }

  @override
  String get collageMinOnePhoto => 'Keep at least 1 photo in the collage';

  @override
  String get redo => 'Redo';

  @override
  String get undoApplied => 'Undone';

  @override
  String get redoApplied => 'Redone';

  @override
  String get menuCut => 'Cut';

  @override
  String get menuCopy => 'Copy';

  @override
  String get menuPaste => 'Paste';

  @override
  String get menuSelectAll => 'Select All';

  @override
  String watermarkFontDeleteConfirm(String name) {
    return 'Delete custom font \"$name\"? Styles using it will revert to the default font.';
  }

  @override
  String exifCameraSuggestionLabel(String camera) {
    return 'EXIF matched: $camera';
  }

  @override
  String get exifCameraSuggestionApply => 'Switch';

  @override
  String get collageSelectReorder => 'Select & reorder';

  @override
  String get customCameraCutoutPreviewing => 'Previewing cutout…';

  @override
  String customCameraScreenSemantics(int x, int y, int w, int h) {
    return 'Position $x%, $y%, size $w% × $h%';
  }

  @override
  String get customCameraActionMoveLeft => 'Move frame left';

  @override
  String get customCameraActionMoveRight => 'Move frame right';

  @override
  String get customCameraActionMoveUp => 'Move frame up';

  @override
  String get customCameraActionMoveDown => 'Move frame down';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get sectionLayoutAndScreen => 'Layout & screen';

  @override
  String get syncAllTooltip =>
      'Applies the current layout to all photos immediately and keeps future edits in sync';

  @override
  String releaseNotesWelcomeTitle(String version) {
    return 'Welcome to GearLab v$version';
  }

  @override
  String get shortcutsTitle => 'Keyboard shortcuts';

  @override
  String get shortcutsPrevNext => 'Previous / next photo';

  @override
  String get shortcutsRemoveSelected => 'Remove active photo';

  @override
  String get shortcutsExitTool => 'Exit eyedropper or close dialog';

  @override
  String get colorRevertOriginal => 'Revert to original color';
}
