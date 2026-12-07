# Flutter wrapper & plugin keep rules for R8 release shrinking
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep GearLab MainActivity & native method channels
-keep class com.gearlab.gearlab.** { *; }

# Keep AndroidX / third-party plugin entry points (gal, file_picker, share_plus;
# Media3 AARs ship their own consumer keep rules so no blanket keep is needed)
-keep class com.mr.flutter.plugin.filepicker.** { *; }
-keep class dev.fluttercommunity.plus.share.** { *; }
-keep class studio.midoridesign.gal.** { *; }

-dontwarn io.flutter.embedding.**
-dontwarn androidx.**
