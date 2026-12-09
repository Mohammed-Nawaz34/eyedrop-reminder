#!/usr/bin/env bash
set -e

echo "=== [1/3] Configuring Project, Gradle, Manifest, and SingleTop LaunchMode ==="

# 1. Root settings.gradle
cat << 'EOF' > settings.gradle
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}
rootProject.name = "EyeDropReminder"
include ':app'
EOF

# 2. Root build.gradle
cat << 'EOF' > build.gradle
plugins {
    id 'com.android.application' version '8.2.2' apply false
}
EOF

# 3. gradle.properties
cat << 'EOF' > gradle.properties
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true
android.nonTransitiveRClass=true
EOF

# 4. App directory layout
mkdir -p app/src/main/res/values
mkdir -p app/src/main/res/values-night
mkdir -p app/src/main/java/com/example/eyedropreminder

# 5. app/build.gradle
cat << 'EOF' > app/build.gradle
plugins {
    id 'com.android.application'
}

android {
    namespace 'com.example.eyedropreminder'
    compileSdk 34

    defaultConfig {
        applicationId "com.example.eyedropreminder"
        minSdk 21
        targetSdk 34
        versionCode 1
        versionName "1.0"
    }

    buildTypes {
        release {
            minifyEnabled false
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
        }
    }
    compileOptions {
        sourceCompatibility JavaVersion.VERSION_1_8
        targetCompatibility JavaVersion.VERSION_1_8
    }
}

dependencies {
    // Pure offline native Android SDK
}
EOF

# 6. AndroidManifest.xml (with singleTop launch mode for instant notification response)
cat << 'EOF' > app/src/main/AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />
    <uses-permission android:name="android.permission.VIBRATE" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
    <uses-permission android:name="android.permission.USE_EXACT_ALARM" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK" />

    <application
        android:allowBackup="true"
        android:icon="@android:drawable/ic_popup_reminder"
        android:label="EyeDrop Recovery"
        android:roundIcon="@android:drawable/ic_popup_reminder"
        android:supportsRtl="true"
        android:theme="@style/Theme.EyeDropReminder">

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:configChanges="orientation|screenSize|uiMode">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <service
            android:name=".AlarmSoundService"
            android:enabled="true"
            android:exported="false"
            android:foregroundServiceType="mediaPlayback" />

        <receiver
            android:name=".AlarmReceiver"
            android:enabled="true"
            android:exported="false" />

        <receiver
            android:name=".NotificationActionReceiver"
            android:enabled="true"
            android:exported="false" />

        <receiver
            android:name=".BootReceiver"
            android:enabled="true"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON" />
                <action android:name="android.intent.action.TIME_SET" />
                <action android:name="android.intent.action.TIMEZONE_CHANGED" />
            </intent-filter>
        </receiver>

    </application>
</manifest>
EOF

# 7. Light Theme (styles.xml)
cat << 'EOF' > app/src/main/res/values/styles.xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="Theme.EyeDropReminder" parent="@android:style/Theme.Material.Light.NoActionBar">
        <item name="android:statusBarColor">#D81B60</item>
        <item name="android:windowBackground">#F5F5F7</item>
        <item name="android:navigationBarColor">#FFFFFF</item>
    </style>
</resources>
EOF

# 8. Dark Theme (values-night/styles.xml)
cat << 'EOF' > app/src/main/res/values-night/styles.xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="Theme.EyeDropReminder" parent="@android:style/Theme.Material.NoActionBar">
        <item name="android:statusBarColor">#121212</item>
        <item name="android:windowBackground">#121212</item>
        <item name="android:navigationBarColor">#1E1E1E</item>
    </style>
</resources>
EOF

echo "Step 1 completed successfully."