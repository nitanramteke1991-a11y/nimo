# Razorpay ProGuard rules
-keepattributes *Annotation*
-dontwarn com.razorpay.**
-keep class com.razorpay.** {*;}
-optimizations !method/inlining/*
-keepclasseswithmembers class * {
  public void onPayment*(...);
}

# Keep annotation classes
-keep class proguard.annotation.Keep
-keep class proguard.annotation.KeepClassMembers

# Additional Razorpay rules
-keep class com.google.gson.** { *; }
-keep class org.json.** { *; }
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}