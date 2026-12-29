# Flutter embedding and plugins reach some members reflectively.
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**
# just_audio / ExoPlayer
-keep class com.ryanheise.** { *; }
-keep class com.google.android.exoplayer2.** { *; }
-dontwarn com.google.android.exoplayer2.**
# share_plus and path_provider
-keep class dev.fluttercommunity.plus.** { *; }
-keep class io.flutter.plugins.pathprovider.** { *; }
# Keep annotations used by generated plugin registrants.
-keepattributes *Annotation*, Signature, InnerClasses, EnclosingMethod
