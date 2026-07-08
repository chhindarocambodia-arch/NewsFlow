-keep class com.newsflow.newsflow.** { *; }
-keep class com.google.firebase.** { *; }
-keep class io.flutter.** { *; }
-keep class com.dexterous.** { *; }

-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}

-keepattributes *Annotation*
-keepattributes SourceFile,LineNumberTable
-keep class kotlin.Metadata { *; }

-dontwarn com.google.errorprone.annotations.**
-dontwarn io.flutter.embedding.**
-dontwarn org.checkerframework.**
-dontwarn javax.annotation.**
-dontwarn com.google.common.**
