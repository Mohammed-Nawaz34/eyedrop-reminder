#!/bin/bash
set -e

echo "========================================================"
echo " Setting up Eye Drop Reminder - Part 1: Project & Config"
echo "========================================================"

# 1. settings.gradle
cat << 'EOF' > settings.gradle
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)
    repositories {
        google()
        mavenCentral()
    }
}
rootProject.name = "EyeDropReminder"
include ':app'
EOF

# 2. Project build.gradle
cat << 'EOF' > build.gradle
buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath 'com.android.tools.build:gradle:8.2.0'
    }
}
allprojects {
    repositories {
        google()
        mavenCentral()
    }
}
EOF

# 3. Create Persistent Release Keystore if not present
if [ ! -f release.keystore ]; then
    echo "Creating persistent release keystore..."
    keytool -genkeypair -v \
        -keystore release.keystore \
        -alias eyedropkey \
        -keyalg RSA \
        -keysize 2048 \
        -validity 10000 \
        -storepass EyeDropSafeKey2025 \
        -keypass EyeDropSafeKey2025 \
        -dname "CN=EyeDropReminder, OU=Healthcare, O=RecoveryApp, L=Austin, ST=Texas, C=US"
fi

# 4. App build.gradle (explicit androidx.core and appcompat dependencies)
mkdir -p app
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
        versionCode 3
        versionName "1.2.0"
        testInstrumentationRunner "androidx.test.runner.AndroidJUnitRunner"
    }

    signingConfigs {
        release {
            storeFile file("${rootDir}/release.keystore")
            storePassword "EyeDropSafeKey2025"
            keyAlias "eyedropkey"
            keyPassword "EyeDropSafeKey2025"
            v1SigningEnabled true
            v2SigningEnabled true
        }
    }

    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled false
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
        }
        debug {
            signingConfig signingConfigs.release
        }
    }

    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }
}

dependencies {
    implementation 'androidx.appcompat:appcompat:1.6.1'
    implementation 'androidx.core:core:1.12.0'
    implementation 'com.google.android.material:material:1.11.0'
}
EOF

# 5. AndroidManifest.xml
mkdir -p app/src/main
cat << 'EOF' > app/src/main/AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />
    <uses-permission android:name="android.permission.VIBRATE" />
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
    <uses-permission android:name="android.permission.USE_EXACT_ALARM" />
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />

    <application
        android:allowBackup="true"
        android:icon="@mipmap/ic_launcher"
        android:label="Eye Drop Reminder"
        android:roundIcon="@mipmap/ic_launcher"
        android:supportsRtl="true"
        android:theme="@style/Theme.AppCompat.DayNight.NoActionBar">

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:screenOrientation="portrait"
            android:windowSoftInputMode="adjustPan">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <receiver
            android:name=".AlarmReceiver"
            android:exported="true">
            <intent-filter>
                <action android:name="com.example.eyedropreminder.ACTION_ALARM_TRIGGER" />
            </intent-filter>
        </receiver>

        <receiver
            android:name=".NotificationActionReceiver"
            android:exported="true">
            <intent-filter>
                <action android:name="com.example.eyedropreminder.ACTION_MARK_TAKEN" />
                <action android:name="com.example.eyedropreminder.ACTION_SILENCE" />
                <action android:name="com.example.eyedropreminder.ACTION_DISMISS" />
            </intent-filter>
        </receiver>

        <receiver
            android:name=".BootReceiver"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
                <action android:name="android.intent.action.TIME_SET" />
                <action android:name="android.intent.action.TIMEZONE_CHANGED" />
            </intent-filter>
        </receiver>

    </application>
</manifest>
EOF

# 6. Ensure default launcher resources exist
mkdir -p app/src/main/res/values
cat << 'EOF' > app/src/main/res/values/strings.xml
<resources>
    <string name="app_name">Eye Drop Reminder</string>
</resources>
EOF

echo "========================================================"
echo " Part 1 Setup Complete! Gradle & Manifest Synchronized. "
echo "========================================================"