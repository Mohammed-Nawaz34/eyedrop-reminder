#!/bin/bash
set -e

# Clean old files and create directories
rm -rf app/src/main/java/com/example/eyedropreminder/*
rm -rf app/src/main/res/layout/*
rm -rf app/src/main/res/drawable/*
rm -rf app/src/main/res/values/*
rm -rf app/src/main/res/values-night/*

mkdir -p app/src/main/java/com/example/eyedropreminder
mkdir -p app/src/main/res/layout
mkdir -p app/src/main/res/drawable
mkdir -p app/src/main/res/values
mkdir -p app/src/main/res/values-night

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
    id 'com.android.application' version '8.2.0' apply false
}
EOF

# 3. gradle.properties
cat << 'EOF' > gradle.properties
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
android.useAndroidX=true
android.nonTransitiveRClass=true
EOF

# 4. app/build.gradle
cat << 'EOF' > app/build.gradle
plugins {
    id 'com.android.application'
}

android {
    namespace 'com.example.eyedropreminder'
    compileSdk 34

    defaultConfig {
        applicationId "com.example.eyedropreminder"
        minSdk 24
        targetSdk 33
        versionCode 3
        versionName "3.0"
    }

    buildTypes {
        release {
            minifyEnabled false
        }
    }
    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }
}

dependencies {
    implementation 'androidx.appcompat:appcompat:1.6.1'
    implementation 'com.google.android.material:material:1.11.0'
}
EOF

# 5. AndroidManifest.xml
cat << 'EOF' > app/src/main/AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
    <uses-permission android:name="android.permission.USE_EXACT_ALARM" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />
    <uses-permission android:name="android.permission.VIBRATE" />
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />

    <application
        android:allowBackup="true"
        android:icon="@drawable/ic_app_icon"
        android:roundIcon="@drawable/ic_app_icon"
        android:label="Eye Drop Care"
        android:supportsRtl="true"
        android:theme="@style/Theme.EyeDropReminder">

        <activity
            android:name=".MainActivity"
            android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <service
            android:name=".AlarmSoundService"
            android:enabled="true"
            android:exported="false" />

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
            </intent-filter>
        </receiver>

    </application>
</manifest>
EOF

# 6. App Icon
cat << 'EOF' > app/src/main/res/drawable/ic_app_icon.xml
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path
        android:fillColor="#0288D1"
        android:pathData="M54,4A50,50 0 1,1 54,104A50,50 0 1,1 54,4Z" />
    <path
        android:fillColor="#FFFFFF"
        android:pathData="M54,34C34,34 18,54 18,54C18,54 34,74 54,74C74,74 90,54 90,54C90,54 74,34 54,34ZM54,66A12,12 0 1,1 54,42A12,12 0 1,1 54,66Z" />
    <path
        android:fillColor="#00897B"
        android:pathData="M54,46A8,8 0 1,1 54,62A8,8 0 1,1 54,46Z" />
    <path
        android:fillColor="#4FC3F7"
        android:pathData="M54,14C54,14 44,26 44,32A10,10 0 1,0 64,32C64,26 54,14 54,14Z" />
</vector>
EOF

# 7. Light Mode Colors
cat << 'EOF' > app/src/main/res/values/colors.xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="primary">#0288D1</color>
    <color name="primary_dark">#01579B</color>
    <color name="accent">#00897B</color>
    <color name="left_eye_color">#0288D1</color>
    <color name="right_eye_color">#2E7D32</color>
    <color name="background_gray">#F2F5F8</color>
    <color name="card_bg">#FFFFFF</color>
    <color name="surface_subtle">#E8EEF5</color>
    <color name="text_dark">#1C252C</color>
    <color name="text_light">#5A6B7C</color>
    <color name="divider">#DCE3EA</color>
    <color name="alarm_banner_bg">#D32F2F</color>
</resources>
EOF

# 8. Dark Mode Colors
cat << 'EOF' > app/src/main/res/values-night/colors.xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="primary">#29B6F6</color>
    <color name="primary_dark">#0288D1</color>
    <color name="accent">#26A69A</color>
    <color name="left_eye_color">#0288D1</color>
    <color name="right_eye_color">#2E7D32</color>
    <color name="background_gray">#121212</color>
    <color name="card_bg">#1E1E1E</color>
    <color name="surface_subtle">#2A2E33</color>
    <color name="text_dark">#F0F4F8</color>
    <color name="text_light">#A0AAB4</color>
    <color name="divider">#333840</color>
    <color name="alarm_banner_bg">#B71C1C</color>
</resources>
EOF

# 9. Themes
cat << 'EOF' > app/src/main/res/values/themes.xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <style name="Theme.EyeDropReminder" parent="Theme.MaterialComponents.DayNight.NoActionBar">
        <item name="colorPrimary">@color/primary</item>
        <item name="colorPrimaryVariant">@color/primary_dark</item>
        <item name="colorSecondary">@color/accent</item>
        <item name="android:statusBarColor">@color/primary_dark</item>
        <item name="android:windowBackground">@color/background_gray</item>
    </style>
</resources>
EOF

# 10. Clean Uncluttered Main Layout (activity_main.xml)
cat << 'EOF' > app/src/main/res/layout/activity_main.xml
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:orientation="vertical"
    android:background="@color/background_gray">

    <!-- Top Header -->
    <LinearLayout
        android:id="@+id/headerBar"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:background="@color/left_eye_color"
        android:orientation="vertical"
        android:padding="16dp"
        android:elevation="4dp">

        <TextView
            android:id="@+id/tvAppTitle"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:text="LEFT EYE CARE"
            android:textColor="#FFFFFF"
            android:textSize="22sp"
            android:textStyle="bold" />

        <TextView
            android:id="@+id/tvTodayHeaderDate"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:text="Today: 05-12-2026"
            android:textColor="#E1F5FE"
            android:textSize="14sp"
            android:textStyle="bold"
            android:layout_marginTop="2dp" />
    </LinearLayout>

    <!-- Primary Eye Selection Tabs (LEFT EYE vs RIGHT EYE) -->
    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="horizontal"
        android:padding="8dp"
        android:background="@color/card_bg"
        android:elevation="2dp">

        <Button
            android:id="@+id/btnTabLeftEye"
            android:layout_width="0dp"
            android:layout_height="54dp"
            android:layout_weight="1"
            android:layout_marginEnd="6dp"
            android:text="LEFT EYE"
            android:textSize="15sp"
            android:textStyle="bold"
            android:textColor="#FFFFFF"
            android:backgroundTint="@color/left_eye_color" />

        <Button
            android:id="@+id/btnTabRightEye"
            android:layout_width="0dp"
            android:layout_height="54dp"
            android:layout_weight="1"
            android:layout_marginStart="6dp"
            android:text="RIGHT EYE"
            android:textSize="15sp"
            android:textStyle="bold"
            android:textColor="#FFFFFF"
            android:backgroundTint="#78909C" />
    </LinearLayout>

    <!-- Sub-Navigation: 1. Today's Schedule | 2. Eye Drops & Setup -->
    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="horizontal"
        android:paddingStart="8dp"
        android:paddingEnd="8dp"
        android:paddingBottom="8dp"
        android:background="@color/card_bg"
        android:elevation="2dp">

        <Button
            android:id="@+id/btnNavSchedule"
            android:layout_width="0dp"
            android:layout_height="50dp"
            android:layout_weight="1"
            android:layout_marginEnd="6dp"
            android:text="TODAY'S SCHEDULE"
            android:textSize="13sp"
            android:textStyle="bold"
            android:textColor="#FFFFFF"
            android:backgroundTint="#00897B" />

        <Button
            android:id="@+id/btnNavDrops"
            android:layout_width="0dp"
            android:layout_height="50dp"
            android:layout_weight="1"
            android:layout_marginStart="6dp"
            android:text="EYE DROPS (+ ADD)"
            android:textSize="13sp"
            android:textStyle="bold"
            android:textColor="#FFFFFF"
            android:backgroundTint="#546E7A" />
    </LinearLayout>

    <!-- Active Alarm Banner (Shows when an alarm is ringing) -->
    <LinearLayout
        android:id="@+id/bannerActiveAlarm"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical"
        android:background="@color/alarm_banner_bg"
        android:padding="16dp"
        android:visibility="gone">

        <TextView
            android:id="@+id/tvAlarmTitle"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:text="ALARM RINGING"
            android:textColor="#FFFFFF"
            android:textSize="18sp"
            android:textStyle="bold" />

        <TextView
            android:id="@+id/tvAlarmSubtitle"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:text="Medication details"
            android:textColor="#FFFFFF"
            android:textSize="15sp"
            android:layout_marginTop="4dp" />

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="horizontal"
            android:layout_marginTop="12dp">

            <Button
                android:id="@+id/btnBannerTaken"
                android:layout_width="0dp"
                android:layout_height="52dp"
                android:layout_weight="1.2"
                android:text="✓ MARK TAKEN"
                android:textSize="14sp"
                android:textStyle="bold"
                android:textColor="#000000"
                android:backgroundTint="#FFFFFF"
                android:layout_marginEnd="6dp" />

            <Button
                android:id="@+id/btnBannerSkip"
                android:layout_width="0dp"
                android:layout_height="52dp"
                android:layout_weight="0.9"
                android:text="✕ SKIP"
                android:textSize="14sp"
                android:textStyle="bold"
                android:textColor="#FFFFFF"
                android:backgroundTint="#455A64"
                android:layout_marginEnd="6dp" />

            <Button
                android:id="@+id/btnBannerMute"
                android:layout_width="0dp"
                android:layout_height="52dp"
                android:layout_weight="0.8"
                android:text="MUTE"
                android:textSize="14sp"
                android:textStyle="bold"
                android:textColor="#FFFFFF"
                android:backgroundTint="#263238" />
        </LinearLayout>
    </LinearLayout>

    <!-- Scrollable Content Area -->
    <ScrollView
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:fillViewport="true">

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical"
            android:padding="12dp">

            <!-- VIEW 1: DAILY CHRONOLOGICAL SCHEDULE -->
            <LinearLayout
                android:id="@+id/sectionScheduleView"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical">

                <!-- Date Navigator Bar (Prev Day | Selected Date | Next Day) -->
                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:orientation="horizontal"
                    android:gravity="center_vertical"
                    android:background="@color/card_bg"
                    android:padding="10dp"
                    android:elevation="2dp"
                    android:layout_marginBottom="12dp">

                    <Button
                        android:id="@+id/btnPrevDay"
                        android:layout_width="56dp"
                        android:layout_height="48dp"
                        android:text="◀"
                        android:textSize="16sp"
                        android:textStyle="bold"
                        android:textColor="#FFFFFF"
                        android:backgroundTint="#546E7A" />

                    <LinearLayout
                        android:id="@+id/layoutDateCenter"
                        android:layout_width="0dp"
                        android:layout_height="wrap_content"
                        android:layout_weight="1"
                        android:orientation="vertical"
                        android:gravity="center"
                        android:padding="4dp">

                        <TextView
                            android:id="@+id/tvSelectedDateTitle"
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:text="TODAY (05-12-2026)"
                            android:textColor="@color/text_dark"
                            android:textSize="16sp"
                            android:textStyle="bold" />

                        <TextView
                            android:id="@+id/tvSelectedDateSummary"
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:text="Tap here to jump back to Today"
                            android:textColor="@color/text_light"
                            android:textSize="12sp" />
                    </LinearLayout>

                    <Button
                        android:id="@+id/btnNextDay"
                        android:layout_width="56dp"
                        android:layout_height="48dp"
                        android:text="▶"
                        android:textSize="16sp"
                        android:textStyle="bold"
                        android:textColor="#FFFFFF"
                        android:backgroundTint="#546E7A" />
                </LinearLayout>

                <!-- Chronological List of Reminders for Selected Date -->
                <LinearLayout
                    android:id="@+id/containerDailyReminders"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:orientation="vertical" />
            </LinearLayout>

            <!-- VIEW 2: EYE DROPS & MEDICATION DASHBOARD -->
            <LinearLayout
                android:id="@+id/sectionDropsView"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:visibility="gone">

                <Button
                    android:id="@+id/btnOpenAddDropDialog"
                    android:layout_width="match_parent"
                    android:layout_height="58dp"
                    android:text="+ ADD NEW EYE DROP"
                    android:textSize="16sp"
                    android:textStyle="bold"
                    android:textColor="#FFFFFF"
                    android:backgroundTint="@color/primary"
                    android:layout_marginBottom="14dp" />

                <TextView
                    android:id="@+id/tvMedDashboardHeader"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:text="1. Left Eye Drops"
                    android:textColor="@color/text_dark"
                    android:textSize="18sp"
                    android:textStyle="bold"
                    android:layout_marginBottom="8dp" />

                <LinearLayout
                    android:id="@+id/containerMedications"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:orientation="vertical" />
            </LinearLayout>

        </LinearLayout>
    </ScrollView>
</LinearLayout>
EOF