#!/bin/bash
set -euo pipefail

echo "=========================================="
echo " Setting up Project Configurations & Manifest "
echo "=========================================="

mkdir -p app/src/main/res/values
mkdir -p app/src/main/res/drawable
mkdir -p app/src/main/res/mipmap-hdpi
mkdir -p app/src/main/res/mipmap-mdpi
mkdir -p app/src/main/res/mipmap-xhdpi
mkdir -p app/src/main/res/mipmap-xxhdpi
mkdir -p app/src/main/res/mipmap-xxxhdpi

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
    repositoriesMode.set(RepositoriesMode.PREFER_SETTINGS)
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
buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath 'com.android.tools.build:gradle:8.2.2'
    }
}
allprojects {
    repositories {
        google()
        mavenCentral()
    }
}
task clean(type: Delete) {
    delete rootProject.buildDir
}
EOF

# 3. app/build.gradle
cat << 'EOF' > app/build.gradle
plugins {
    id 'com.android.application'
}

android {
    namespace 'com.example.eyedropreminder'
    compileSdk 34

    defaultConfig {
        applicationId "com.example.eyedropreminder"
        minSdk 26
        targetSdk 34
        versionCode 3
        versionName "3.0"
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
            minifyEnabled false
            signingConfig signingConfigs.release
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
    implementation 'com.google.android.material:material:1.11.0'
    implementation 'androidx.constraintlayout:constraintlayout:2.1.4'
    implementation 'androidx.cardview:cardview:1.0.0'
    implementation 'androidx.core:core:1.12.0'
}
EOF

# 4. AndroidManifest.xml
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
        android:icon="@mipmap/ic_launcher"
        android:label="@string/app_name"
        android:roundIcon="@mipmap/ic_launcher"
        android:supportsRtl="true"
        android:theme="@style/Theme.EyeDropReminder">

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop"
            android:windowSoftInputMode="adjustResize">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <receiver
            android:name=".AlarmReceiver"
            android:exported="true">
            <intent-filter>
                <action android:name="com.example.eyedropreminder.ACTION_TRIGGER_ALARM" />
            </intent-filter>
        </receiver>

        <receiver
            android:name=".NotificationActionReceiver"
            android:exported="false" />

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

        <service
            android:name=".AlarmSoundService"
            android:exported="false" />

    </application>
</manifest>
EOF

# 5. strings.xml & colors
cat << 'EOF' > app/src/main/res/values/strings.xml
<resources>
    <string name="app_name">Eye Drop Reminder</string>
</resources>
EOF

cat << 'EOF' > app/src/main/res/values/themes.xml
<resources>
    <style name="Theme.EyeDropReminder" parent="Theme.MaterialComponents.DayNight.NoActionBar">
        <item name="colorPrimary">#1565C0</item>
        <item name="colorPrimaryVariant">#0D47A1</item>
        <item name="colorOnPrimary">#FFFFFF</item>
        <item name="android:statusBarColor">#0F172A</item>
    </style>
</resources>
EOF

# 6. Fallback launcher icon
cat << 'EOF' > app/src/main/res/drawable/ic_launcher_foreground.xml
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path
        android:fillColor="#1565C0"
        android:pathData="M0,0h108v108h-108z" />
    <path
        android:fillColor="#FFFFFF"
        android:pathData="M54,25 C35,25 18,37 12,54 C18,71 35,83 54,83 C73,83 90,71 96,54 C90,37 73,25 54,25 Z M54,72 C44.06,72 36,63.94 36,54 C36,44.06 44.06,36 54,36 C63.94,36 72,44.06 72,54 C72,63.94 63.94,72 54,72 Z" />
    <path
        android:fillColor="#2E7D32"
        android:pathData="M54,44 C48.48,44 44,48.48 44,54 C44,59.52 48.48,64 54,64 C59.52,64 64,59.52 64,54 C64,48.48 59.52,44 54,44 Z" />
</vector>
EOF

cp app/src/main/res/drawable/ic_launcher_foreground.xml app/src/main/res/mipmap-hdpi/ic_launcher.xml
cp app/src/main/res/drawable/ic_launcher_foreground.xml app/src/main/res/mipmap-mdpi/ic_launcher.xml
cp app/src/main/res/drawable/ic_launcher_foreground.xml app/src/main/res/mipmap-xhdpi/ic_launcher.xml
cp app/src/main/res/drawable/ic_launcher_foreground.xml app/src/main/res/mipmap-xxhdpi/ic_launcher.xml
cp app/src/main/res/drawable/ic_launcher_foreground.xml app/src/main/res/mipmap-xxxhdpi/ic_launcher.xml

echo "Project configuration files created successfully."
```

---

### Step 2: Update `.github/workflows/setup_data_and_alarms.sh`
In GitHub, open `.github/workflows/setup_data_and_alarms.sh`, click **Edit**, replace the entire file with this exact code, and commit:

```bash
#!/bin/bash
set -euo pipefail

echo "=========================================="
echo " Setting up Data Models, Database & Alarms "
echo "=========================================="

mkdir -p app/src/main/java/com/example/eyedropreminder

# 1. DateUtils.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DateUtils.java
package com.example.eyedropreminder;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class DateUtils {
    private static final String DATE_FORMAT = "yyyy-MM-dd";

    public static String getTodayDateStr() {
        SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
        return sdf.format(new Date());
    }

    public static String getTodayDateString() {
        return getTodayDateStr();
    }

    public static String formatDate(Date date) {
        if (date == null) return getTodayDateStr();
        SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
        return sdf.format(date);
    }

    public static Date parseDate(String dateStr) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            return sdf.parse(dateStr);
        } catch (Exception e) {
            return new Date();
        }
    }

    public static String addDays(String dateStr, int days) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            Date d = sdf.parse(dateStr);
            Calendar c = Calendar.getInstance();
            c.setTime(d);
            c.add(Calendar.DAY_OF_YEAR, days);
            return sdf.format(c.getTime());
        } catch (Exception e) {
            return dateStr;
        }
    }

    public static int getDayProgress(String startDateStr, String targetDateStr) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            Date start = sdf.parse(startDateStr);
            Date target = sdf.parse(targetDateStr);
            long diff = target.getTime() - start.getTime();
            int day = (int) (diff / (1000 * 60 * 60 * 24)) + 1;
            return Math.max(1, day);
        } catch (Exception e) {
            return 1;
        }
    }

    public static String formatMinute(int minuteOfDay) {
        minuteOfDay = ((minuteOfDay % 1440) + 1440) % 1440;
        int hour = minuteOfDay / 60;
        int minute = minuteOfDay % 60;
        String amPm = (hour >= 12) ? "PM" : "AM";
        int displayHour = hour % 12;
        if (displayHour == 0) displayHour = 12;
        return String.format(Locale.US, "%d:%02d %s", displayHour, minute, amPm);
    }

    public static String getFormattedTime(int minuteOfDay) {
        return formatMinute(minuteOfDay);
    }

    public static String formatDisplayDate(String dateStr) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            Date d = sdf.parse(dateStr);
            SimpleDateFormat displayFormat = new SimpleDateFormat("MMM d, yyyy", Locale.US);
            return displayFormat.format(d);
        } catch (Exception e) {
            return dateStr;
        }
    }

    public static List<Integer> generateStandardDoseTimes(int dropsPerDay, int startHour, int intervalHours) {
        List<Integer> list = new ArrayList<>();
        if (dropsPerDay <= 0) dropsPerDay = 1;
        int currentMinute = startHour * 60;
        for (int i = 0; i < dropsPerDay; i++) {
            list.add(currentMinute % 1440);
            currentMinute += (intervalHours * 60);
        }
        return list;
    }

    public static String minutesToCsv(List<Integer> minutes) {
        if (minutes == null || minutes.isEmpty()) return "";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < minutes.size(); i++) {
            sb.append(minutes.get(i));
            if (i < minutes.size() - 1) sb.append(",");
        }
        return sb.toString();
    }

    public static List<Integer> csvToMinutes(String csv) {
        List<Integer> list = new ArrayList<>();
        if (csv == null || csv.trim().isEmpty()) return list;
        String[] parts = csv.split(",");
        for (String p : parts) {
            try {
                list.add(Integer.parseInt(p.trim()));
            } catch (Exception ignored) {}
        }
        return list;
    }
}
EOF

# 2. MedPhase.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/MedPhase.java
package com.example.eyedropreminder;

import java.util.List;

public class MedPhase {
    private long id;
    private long medId;
    private int phaseNumber;
    private String phaseName;
    private int frequencyPerDay;
    private int durationDays;
    private String startDate;
    private String endDate;
    private String doseTimesCsv;

    public MedPhase() {}

    public MedPhase(int phaseNumber, String phaseName, int frequencyPerDay, int durationDays, String doseTimesCsv) {
        this.phaseNumber = phaseNumber;
        this.phaseName = phaseName;
        this.frequencyPerDay = frequencyPerDay;
        this.durationDays = durationDays;
        this.doseTimesCsv = doseTimesCsv;
    }

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public long getMedId() { return medId; }
    public void setMedId(long medId) { this.medId = medId; }

    public int getPhaseNumber() { return phaseNumber; }
    public void setPhaseNumber(int phaseNumber) { this.phaseNumber = phaseNumber; }

    public String getPhaseName() { return phaseName; }
    public void setPhaseName(String phaseName) { this.phaseName = phaseName; }

    public int getFrequencyPerDay() { return frequencyPerDay; }
    public void setFrequencyPerDay(int frequencyPerDay) { this.frequencyPerDay = frequencyPerDay; }

    public int getDurationDays() { return durationDays; }
    public void setDurationDays(int durationDays) { this.durationDays = durationDays; }

    public String getStartDate() { return startDate; }
    public void setStartDate(String startDate) { this.startDate = startDate; }

    public String getEndDate() { return endDate; }
    public void setEndDate(String endDate) { this.endDate = endDate; }

    public String getDoseTimesCsv() { return doseTimesCsv; }
    public void setDoseTimesCsv(String doseTimesCsv) { this.doseTimesCsv = doseTimesCsv; }

    public List<Integer> getDoseTimes() {
        return DateUtils.csvToMinutes(doseTimesCsv);
    }
}
EOF

# 3. Medication.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/Medication.java
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.List;

public class Medication {
    public static final String EYE_LEFT = "LEFT";
    public static final String EYE_RIGHT = "RIGHT";

    public static final String TYPE_FIXED = "FIXED";
    public static final String TYPE_TAPER = "TAPER";

    private long id;
    private String name;
    private String targetEye;
    private String scheduleType;
    private String startDate;
    private String endDate;
    private int totalDays;
    private int frequencyPerDay;
    private int intervalHours;
    private String doseTimesCsv;
    private int staggerDelayMinutes = 5;
    private String colorHex;
    private boolean isActive = true;
    private List<MedPhase> phases = new ArrayList<>();

    public Medication() {}

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getTargetEye() { return targetEye; }
    public void setTargetEye(String targetEye) { this.targetEye = targetEye; }

    public String getEye() { return targetEye; }
    public void setEye(String eye) { this.targetEye = eye; }

    public String getScheduleType() { return scheduleType; }
    public void setScheduleType(String scheduleType) { this.scheduleType = scheduleType; }

    public String getStartDate() { return startDate; }
    public void setStartDate(String startDate) { this.startDate = startDate; }

    public String getEndDate() { return endDate; }
    public void setEndDate(String endDate) { this.endDate = endDate; }

    public int getTotalDays() { return totalDays; }
    public void setTotalDays(int totalDays) { this.totalDays = totalDays; }

    public int getFrequencyPerDay() { return frequencyPerDay; }
    public void setFrequencyPerDay(int frequencyPerDay) { this.frequencyPerDay = frequencyPerDay; }

    public int getDailyDoseCount() { return frequencyPerDay; }
    public void setDailyDoseCount(int count) { this.frequencyPerDay = count; }

    public int getIntervalHours() { return intervalHours; }
    public void setIntervalHours(int intervalHours) { this.intervalHours = intervalHours; }

    public String getDoseTimesCsv() { return doseTimesCsv; }
    public void setDoseTimesCsv(String doseTimesCsv) { this.doseTimesCsv = doseTimesCsv; }

    public int getStaggerDelayMinutes() { return staggerDelayMinutes; }
    public void setStaggerDelayMinutes(int staggerDelayMinutes) { this.staggerDelayMinutes = staggerDelayMinutes; }

    public String getColorHex() { return colorHex; }
    public void setColorHex(String colorHex) { this.colorHex = colorHex; }

    public boolean isActive() { return isActive; }
    public void setActive(boolean active) { isActive = active; }

    public List<MedPhase> getPhases() { return phases; }
    public void setPhases(List<MedPhase> phases) { this.phases = phases; }

    public List<Integer> getDoseTimes() {
        return DateUtils.csvToMinutes(doseTimesCsv);
    }

    public void setDoseTimes(List<Integer> list) {
        this.doseTimesCsv = DateUtils.minutesToCsv(list);
    }
}
EOF

# 4. DailyReminderItem.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DailyReminderItem.java
package com.example.eyedropreminder;

public class DailyReminderItem {
    public static final String STATUS_UPCOMING = "UPCOMING";
    public static final String STATUS_TAKEN = "TAKEN";
    public static final String STATUS_MISSED = "MISSED";

    private long medId;
    private String medName;
    private String eye;
    private int doseIndex;
    private int originalScheduledMinute;
    private int scheduledMinute;
    private int staggerMinutes;
    private boolean isStaggered;
    private String status = STATUS_UPCOMING;
    private String takenTimestamp;
    private String dateStr;
    private String phaseInfo;
    private int totalDosesToday;
    private int currentDayNumber;
    private int totalDays;

    public DailyReminderItem() {}

    public long getMedId() { return medId; }
    public void setMedId(long medId) { this.medId = medId; }

    public String getMedName() { return medName; }
    public void setMedName(String medName) { this.medName = medName; }

    public String getEye() { return eye; }
    public void setEye(String eye) { this.eye = eye; }

    public String getTargetEye() { return eye; }
    public void setTargetEye(String eye) { this.eye = eye; }

    public int getDoseIndex() { return doseIndex; }
    public void setDoseIndex(int doseIndex) { this.doseIndex = doseIndex; }

    public int getOriginalScheduledMinute() { return originalScheduledMinute; }
    public void setOriginalScheduledMinute(int originalScheduledMinute) { this.originalScheduledMinute = originalScheduledMinute; }

    public int getScheduledMinute() { return scheduledMinute; }
    public void setScheduledMinute(int scheduledMinute) { this.scheduledMinute = scheduledMinute; }

    public int getStaggerMinutes() { return staggerMinutes; }
    public void setStaggerMinutes(int staggerMinutes) { this.staggerMinutes = staggerMinutes; }

    public boolean isStaggered() { return isStaggered; }
    public void setStaggered(boolean staggered) { isStaggered = staggered; }

    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public String getTakenTimestamp() { return takenTimestamp; }
    public void setTakenTimestamp(String takenTimestamp) { this.takenTimestamp = takenTimestamp; }

    public void setTakenTimestamp(long millis) {
        if (millis <= 0) {
            this.takenTimestamp = null;
        } else {
            java.text.SimpleDateFormat sdf = new java.text.SimpleDateFormat("h:mm a", java.util.Locale.US);
            this.takenTimestamp = sdf.format(new java.util.Date(millis));
        }
    }

    public String getDateStr() { return dateStr; }
    public void setDateStr(String dateStr) { this.dateStr = dateStr; }

    public String getPhaseInfo() { return phaseInfo; }
    public void setPhaseInfo(String phaseInfo) { this.phaseInfo = phaseInfo; }

    public int getTotalDosesToday() { return totalDosesToday; }
    public void setTotalDosesToday(int totalDosesToday) { this.totalDosesToday = totalDosesToday; }

    public int getCurrentDayNumber() { return currentDayNumber; }
    public void setCurrentDayNumber(int currentDayNumber) { this.currentDayNumber = currentDayNumber; }

    public int getTotalDays() { return totalDays; }
    public void setTotalDays(int totalDays) { this.totalDays = totalDays; }

    public int getNotificationId() {
        int eyePrefix = Medication.EYE_LEFT.equalsIgnoreCase(eye) ? 100000 : 200000;
        return eyePrefix + (int)((medId % 100) * 1000) + (scheduledMinute % 1440);
    }
}
EOF

# 5. DatabaseHelper.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DatabaseHelper.java
package com.example.eyedropreminder;

import android.content.ContentValues;
import android.content.Context;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.database.sqlite.SQLiteOpenHelper;
import android.text.TextUtils;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class DatabaseHelper extends SQLiteOpenHelper {
    private static final String DATABASE_NAME = "eyedrop_recovery_v5.db";
    private static final int DATABASE_VERSION = 5;
    private static DatabaseHelper instance;

    public static synchronized DatabaseHelper getInstance(Context context) {
        if (instance == null) {
            instance = new DatabaseHelper(context.getApplicationContext());
        }
        return instance;
    }

    public DatabaseHelper(Context context) {
        super(context, DATABASE_NAME, null, DATABASE_VERSION);
    }

    @Override
    public void onCreate(SQLiteDatabase db) {
        db.execSQL("CREATE TABLE IF NOT EXISTS medications (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                "name TEXT NOT NULL," +
                "target_eye TEXT NOT NULL," +
                "schedule_type TEXT NOT NULL," +
                "start_date TEXT NOT NULL," +
                "end_date TEXT NOT NULL," +
                "total_days INTEGER NOT NULL DEFAULT 14," +
                "frequency_per_day INTEGER NOT NULL DEFAULT 3," +
                "interval_hours INTEGER NOT NULL DEFAULT 4," +
                "dose_times_csv TEXT," +
                "stagger_delay_minutes INTEGER NOT NULL DEFAULT 5," +
                "color_hex TEXT," +
                "is_active INTEGER NOT NULL DEFAULT 1," +
                "created_at INTEGER NOT NULL DEFAULT 0)");

        db.execSQL("CREATE TABLE IF NOT EXISTS med_phases (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                "med_id INTEGER NOT NULL," +
                "phase_number INTEGER NOT NULL," +
                "phase_name TEXT," +
                "frequency_per_day INTEGER NOT NULL," +
                "duration_days INTEGER NOT NULL," +
                "start_date TEXT NOT NULL," +
                "end_date TEXT NOT NULL," +
                "dose_times_csv TEXT)");

        db.execSQL("CREATE TABLE IF NOT EXISTS daily_logs (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                "med_id INTEGER NOT NULL," +
                "log_date TEXT NOT NULL," +
                "dose_index INTEGER NOT NULL," +
                "scheduled_minute INTEGER NOT NULL," +
                "status TEXT NOT NULL," +
                "taken_timestamp INTEGER NOT NULL," +
                "eye TEXT NOT NULL," +
                "UNIQUE(med_id, log_date, dose_index) ON CONFLICT REPLACE)");

        seedDefaultMedications(db);
    }

    @Override
    public void onUpgrade(SQLiteDatabase db, int oldVersion, int newVersion) {
        db.execSQL("DROP TABLE IF EXISTS daily_logs");
        db.execSQL("DROP TABLE IF EXISTS med_phases");
        db.execSQL("DROP TABLE IF EXISTS medications");
        onCreate(db);
    }

    private void seedDefaultMedications(SQLiteDatabase db) {
        String today = DateUtils.getTodayDateStr();

        ContentValues moxi = new ContentValues();
        moxi.put("name", "Moxifloxacin (Antibiotic)");
        moxi.put("target_eye", Medication.EYE_LEFT);
        moxi.put("schedule_type", Medication.TYPE_FIXED);
        moxi.put("start_date", today);
        moxi.put("end_date", DateUtils.addDays(today, 13));
        moxi.put("total_days", 14);
        moxi.put("frequency_per_day", 3);
        moxi.put("interval_hours", 5);
        moxi.put("dose_times_csv", "480,780,1080");
        moxi.put("stagger_delay_minutes", 5);
        moxi.put("color_hex", "#D81B60");
        moxi.put("is_active", 1);
        moxi.put("created_at", System.currentTimeMillis());
        db.insert("medications", null, moxi);

        ContentValues pred = new ContentValues();
        pred.put("name", "Pred Forte (Steroid)");
        pred.put("target_eye", Medication.EYE_LEFT);
        pred.put("schedule_type", Medication.TYPE_FIXED);
        pred.put("start_date", today);
        pred.put("end_date", DateUtils.addDays(today, 27));
        pred.put("total_days", 28);
        pred.put("frequency_per_day", 4);
        pred.put("interval_hours", 4);
        pred.put("dose_times_csv", "480,720,960,1200");
        pred.put("stagger_delay_minutes", 5);
        pred.put("color_hex", "#D81B60");
        pred.put("is_active", 1);
        pred.put("created_at", System.currentTimeMillis() + 10);
        db.insert("medications", null, pred);
    }

    public synchronized long insertMedication(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("name", med.getName());
        cv.put("target_eye", med.getTargetEye());
        cv.put("schedule_type", med.getScheduleType());
        cv.put("start_date", med.getStartDate());
        cv.put("end_date", med.getEndDate());
        cv.put("total_days", med.getTotalDays());
        cv.put("frequency_per_day", med.getFrequencyPerDay());
        cv.put("interval_hours", med.getIntervalHours());
        cv.put("dose_times_csv", med.getDoseTimesCsv());
        cv.put("stagger_delay_minutes", med.getStaggerDelayMinutes());
        cv.put("color_hex", med.getColorHex());
        cv.put("is_active", med.isActive() ? 1 : 0);
        cv.put("created_at", System.currentTimeMillis());

        long medId = db.insert("medications", null, cv);
        if (medId != -1 && med.getPhases() != null && !med.getPhases().isEmpty()) {
            for (MedPhase p : med.getPhases()) {
                ContentValues pcv = new ContentValues();
                pcv.put("med_id", medId);
                pcv.put("phase_number", p.getPhaseNumber());
                pcv.put("phase_name", p.getPhaseName());
                pcv.put("frequency_per_day", p.getFrequencyPerDay());
                pcv.put("duration_days", p.getDurationDays());
                pcv.put("start_date", p.getStartDate());
                pcv.put("end_date", p.getEndDate());
                pcv.put("dose_times_csv", p.getDoseTimesCsv());
                db.insert("med_phases", null, pcv);
            }
        }
        return medId;
    }

    public synchronized void updateMedication(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("name", med.getName());
        cv.put("target_eye", med.getTargetEye());
        cv.put("schedule_type", med.getScheduleType());
        cv.put("start_date", med.getStartDate());
        cv.put("end_date", med.getEndDate());
        cv.put("total_days", med.getTotalDays());
        cv.put("frequency_per_day", med.getFrequencyPerDay());
        cv.put("interval_hours", med.getIntervalHours());
        cv.put("dose_times_csv", med.getDoseTimesCsv());
        cv.put("stagger_delay_minutes", med.getStaggerDelayMinutes());

        db.update("medications", cv, "id = ?", new String[]{String.valueOf(med.getId())});
        db.delete("med_phases", "med_id = ?", new String[]{String.valueOf(med.getId())});

        if (med.getPhases() != null && !med.getPhases().isEmpty()) {
            for (MedPhase p : med.getPhases()) {
                ContentValues pcv = new ContentValues();
                pcv.put("med_id", med.getId());
                pcv.put("phase_number", p.getPhaseNumber());
                pcv.put("phase_name", p.getPhaseName());
                pcv.put("frequency_per_day", p.getFrequencyPerDay());
                pcv.put("duration_days", p.getDurationDays());
                pcv.put("start_date", p.getStartDate());
                pcv.put("end_date", p.getEndDate());
                pcv.put("dose_times_csv", p.getDoseTimesCsv());
                db.insert("med_phases", null, pcv);
            }
        }
    }

    public synchronized void deleteMedication(long medId) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete("medications", "id = ?", new String[]{String.valueOf(medId)});
        db.delete("med_phases", "med_id = ?", new String[]{String.valueOf(medId)});
        db.delete("daily_logs", "med_id = ?", new String[]{String.valueOf(medId)});
    }

    public synchronized List<Medication> getAllActiveMedications() {
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT * FROM medications WHERE is_active = 1 ORDER BY id DESC", null);
        if (c != null && c.moveToFirst()) {
            do {
                list.add(cursorToMedication(c));
            } while (c.moveToNext());
            c.close();
        }
        return list;
    }

    private Medication cursorToMedication(Cursor c) {
        Medication m = new Medication();
        m.setId(c.getLong(c.getColumnIndexOrThrow("id")));
        m.setName(c.getString(c.getColumnIndexOrThrow("name")));
        m.setTargetEye(c.getString(c.getColumnIndexOrThrow("target_eye")));
        m.setScheduleType(c.getString(c.getColumnIndexOrThrow("schedule_type")));
        m.setStartDate(c.getString(c.getColumnIndexOrThrow("start_date")));
        m.setEndDate(c.getString(c.getColumnIndexOrThrow("end_date")));
        m.setTotalDays(c.getInt(c.getColumnIndexOrThrow("total_days")));
        m.setFrequencyPerDay(c.getInt(c.getColumnIndexOrThrow("frequency_per_day")));
        m.setIntervalHours(c.getInt(c.getColumnIndexOrThrow("interval_hours")));
        m.setDoseTimesCsv(c.getString(c.getColumnIndexOrThrow("dose_times_csv")));
        m.setStaggerDelayMinutes(c.getInt(c.getColumnIndexOrThrow("stagger_delay_minutes")));
        m.setColorHex(c.getString(c.getColumnIndexOrThrow("color_hex")));
        m.setActive(c.getInt(c.getColumnIndexOrThrow("is_active")) == 1);
        return m;
    }

    public synchronized List<DailyReminderItem> getDailyScheduleForEye(String targetDate, String eyeFilter) {
        return getDailyScheduleForDate(targetDate, eyeFilter);
    }

    public synchronized List<DailyReminderItem> getDailyScheduleForDate(String targetDate, String eyeFilter) {
        List<DailyReminderItem> results = new ArrayList<>();
        if (targetDate == null) targetDate = DateUtils.getTodayDateStr();

        SQLiteDatabase db = getReadableDatabase();

        StringBuilder query = new StringBuilder("SELECT * FROM medications WHERE is_active = 1 AND ? >= start_date AND ? <= end_date");
        List<String> argsList = new ArrayList<>();
        argsList.add(targetDate);
        argsList.add(targetDate);

        if (!TextUtils.isEmpty(eyeFilter) && !"ALL".equalsIgnoreCase(eyeFilter)) {
            query.append(" AND target_eye = ?");
            argsList.add(eyeFilter);
        }

        Cursor c = db.rawQuery(query.toString(), argsList.toArray(new String[0]));
        List<Medication> activeMeds = new ArrayList<>();
        if (c != null && c.moveToFirst()) {
            do {
                activeMeds.add(cursorToMedication(c));
            } while (c.moveToNext());
            c.close();
        }

        List<DailyReminderItem> rawDoses = new ArrayList<>();
        int nowMinute = (Calendar.getInstance().get(Calendar.HOUR_OF_DAY) * 60) +
                Calendar.getInstance().get(Calendar.MINUTE);
        boolean isToday = targetDate.equals(DateUtils.getTodayDateStr());

        for (Medication med : activeMeds) {
            List<Integer> times = med.getDoseTimes();
            if (times == null || times.isEmpty()) {
                times = DateUtils.generateStandardDoseTimes(med.getFrequencyPerDay(), 8, med.getIntervalHours());
            }

            int dayProgress = DateUtils.getDayProgress(med.getStartDate(), targetDate);

            for (int i = 0; i < times.size(); i++) {
                int originalMin = times.get(i);
                DailyReminderItem item = new DailyReminderItem();
                item.setMedId(med.getId());
                item.setMedName(med.getName());
                item.setEye(med.getTargetEye());
                item.setDoseIndex(i);
                item.setOriginalScheduledMinute(originalMin);
                item.setScheduledMinute(originalMin);
                item.setDateStr(targetDate);
                item.setTotalDosesToday(times.size());
                item.setCurrentDayNumber(dayProgress);
                item.setTotalDays(med.getTotalDays());

                Cursor logCursor = db.rawQuery(
                        "SELECT status, taken_timestamp FROM daily_logs WHERE med_id = ? AND log_date = ? AND dose_index = ?",
                        new String[]{String.valueOf(med.getId()), targetDate, String.valueOf(i)}
                );
                if (logCursor != null && logCursor.moveToFirst()) {
                    item.setStatus(logCursor.getString(0));
                    item.setTakenTimestamp(logCursor.getLong(1));
                    logCursor.close();
                } else {
                    if (isToday) {
                        if (originalMin < (nowMinute - 30)) {
                            item.setStatus(DailyReminderItem.STATUS_MISSED);
                        } else {
                            item.setStatus(DailyReminderItem.STATUS_UPCOMING);
                        }
                    } else if (targetDate.compareTo(DateUtils.getTodayDateStr()) < 0) {
                        item.setStatus(DailyReminderItem.STATUS_MISSED);
                    } else {
                        item.setStatus(DailyReminderItem.STATUS_UPCOMING);
                    }
                }
                rawDoses.add(item);
            }
        }

        Map<String, List<DailyReminderItem>> eyeGroups = new HashMap<>();
        for (DailyReminderItem item : rawDoses) {
            String eye = item.getEye();
            if (!eyeGroups.containsKey(eye)) {
                eyeGroups.put(eye, new ArrayList<>());
            }
            eyeGroups.get(eye).add(item);
        }

        for (Map.Entry<String, List<DailyReminderItem>> entry : eyeGroups.entrySet()) {
            List<DailyReminderItem> eyeList = entry.getValue();
            Collections.sort(eyeList, new Comparator<DailyReminderItem>() {
                @Override
                public int compare(DailyReminderItem o1, DailyReminderItem o2) {
                    return Integer.compare(o1.getOriginalScheduledMinute(), o2.getOriginalScheduledMinute());
                }
            });

            Map<Integer, Integer> clusterCount = new HashMap<>();
            for (DailyReminderItem item : eyeList) {
                int min = item.getOriginalScheduledMinute();
                int count = clusterCount.containsKey(min) ? clusterCount.get(min) : 0;
                if (count > 0) {
                    int staggered = (min + (count * 5)) % 1440;
                    item.setScheduledMinute(staggered);
                    item.setStaggerMinutes(count * 5);
                    item.setStaggered(true);
                }
                clusterCount.put(min, count + 1);
                results.add(item);
            }
        }

        Collections.sort(results, new Comparator<DailyReminderItem>() {
            @Override
            public int compare(DailyReminderItem o1, DailyReminderItem o2) {
                return Integer.compare(o1.getScheduledMinute(), o2.getScheduledMinute());
            }
        });

        return results;
    }

    public synchronized void markDoseTaken(long medId, String dateStr, int doseIndex, int scheduledMinute, String eye) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("med_id", medId);
        cv.put("log_date", dateStr);
        cv.put("dose_index", doseIndex);
        cv.put("scheduled_minute", scheduledMinute);
        cv.put("status", DailyReminderItem.STATUS_TAKEN);
        cv.put("taken_timestamp", System.currentTimeMillis());
        cv.put("eye", eye);
        db.insertWithOnConflict("daily_logs", null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public synchronized void markDoseTaken(long medId, String dateStr, String eye, int doseIndex, int minute, String timestampStr) {
        markDoseTaken(medId, dateStr, doseIndex, minute, eye);
    }

    public synchronized void unmarkDoseTaken(long medId, String dateStr, int doseIndex) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete("daily_logs", "med_id = ? AND log_date = ? AND dose_index = ?",
                new String[]{String.valueOf(medId), dateStr, String.valueOf(doseIndex)});
    }

    public synchronized void unmarkDoseTaken(long medId, String dateStr, String eye, int doseIndex, int minute) {
        unmarkDoseTaken(medId, dateStr, doseIndex);
    }
}
EOF

# 6. AlarmSoundService.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/AlarmSoundService.java
package com.example.eyedropreminder;

import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.media.AudioAttributes;
import android.media.Ringtone;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.IBinder;
import android.os.Vibrator;

public class AlarmSoundService extends Service {
    private static Ringtone ringtone;
    private static Vibrator vibrator;

    public static void stopRinging(Context context) {
        try {
            if (ringtone != null && ringtone.isPlaying()) {
                ringtone.stop();
            }
        } catch (Exception ignored) {}

        try {
            if (vibrator != null) {
                vibrator.cancel();
            }
        } catch (Exception ignored) {}

        try {
            context.stopService(new Intent(context, AlarmSoundService.class));
        } catch (Exception ignored) {}
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        try {
            Uri alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (alarmUri == null) {
                alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
            }
            ringtone = RingtoneManager.getRingtone(getApplicationContext(), alarmUri);
            if (ringtone != null) {
                ringtone.setAudioAttributes(new AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build());
                ringtone.play();
            }

            vibrator = (Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
            if (vibrator != null && vibrator.hasVibrator()) {
                long[] pattern = {0, 600, 300, 600, 1000};
                vibrator.vibrate(pattern, 0);
            }
        } catch (Exception ignored) {}
        return START_NOT_STICKY;
    }

    @Override
    public void onDestroy() {
        stopRinging(this);
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
EOF

# 7. AlarmReceiver.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/AlarmReceiver.java
package com.example.eyedropreminder;

import android.app.AlarmManager;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.media.AudioAttributes;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.PowerManager;

import androidx.core.app.NotificationCompat;

import java.util.Calendar;
import java.util.List;

public class AlarmReceiver extends BroadcastReceiver {
    public static final String ACTION_TRIGGER_ALARM = "com.example.eyedropreminder.ACTION_TRIGGER_ALARM";
    public static final String CHANNEL_ID = "eyedrop_alarm_channel_recovery";
    public static final String EXTRA_MED_ID = "med_id";
    public static final String EXTRA_EYE = "target_eye";
    public static final String EXTRA_MED_NAME = "med_name";
    public static final String EXTRA_DOSE_INDEX = "dose_index";
    public static final String EXTRA_SCHEDULED_MIN = "scheduled_minute";

    @Override
    public void onReceive(Context context, Intent intent) {
        PowerManager pm = (PowerManager) context.getSystemService(Context.POWER_SERVICE);
        PowerManager.WakeLock wakeLock = null;
        if (pm != null) {
            wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "EyeDrop:AlarmWakeLock");
            wakeLock.acquire(45000);
        }

        long medId = intent.getLongExtra(EXTRA_MED_ID, 0);
        String eye = intent.getStringExtra(EXTRA_EYE);
        if (eye == null) eye = Medication.EYE_LEFT;
        String medName = intent.getStringExtra(EXTRA_MED_NAME);
        if (medName == null) medName = "Eye Drop";
        int doseIndex = intent.getIntExtra(EXTRA_DOSE_INDEX, 0);
        int scheduledMin = intent.getIntExtra(EXTRA_SCHEDULED_MIN, 0);

        int notifId = (Medication.EYE_LEFT.equalsIgnoreCase(eye) ? 100000 : 200000) + (int)(medId % 100 * 1000) + (scheduledMin % 1440);

        NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm != null) {
            Uri soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                NotificationChannel channel = new NotificationChannel(
                        CHANNEL_ID,
                        "Eye Drop Alarms",
                        NotificationManager.IMPORTANCE_HIGH
                );
                channel.setDescription("Critical notifications for cataract eye drops");
                channel.enableLights(true);
                channel.setLightColor(Color.parseColor("#D81B60"));
                channel.enableVibration(true);
                channel.setVibrationPattern(new long[]{0, 600, 300, 600, 1000});
                if (soundUri != null) {
                    channel.setSound(soundUri, new AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build());
                }
                nm.createNotificationChannel(channel);
            }

            Intent openIntent = new Intent(context, MainActivity.class);
            openIntent.putExtra("NAV_EYE", eye);
            openIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
            PendingIntent openPi = PendingIntent.getActivity(context, notifId, openIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

            Intent takenIntent = new Intent(context, NotificationActionReceiver.class);
            takenIntent.setAction("ACTION_MARK_TAKEN");
            takenIntent.putExtra(EXTRA_MED_ID, medId);
            takenIntent.putExtra(EXTRA_EYE, eye);
            takenIntent.putExtra(EXTRA_DOSE_INDEX, doseIndex);
            takenIntent.putExtra(EXTRA_SCHEDULED_MIN, scheduledMin);
            takenIntent.putExtra("NOTIF_ID", notifId);
            PendingIntent takenPi = PendingIntent.getBroadcast(context, (notifId * 7) + 1, takenIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

            Intent silenceIntent = new Intent(context, NotificationActionReceiver.class);
            silenceIntent.setAction("ACTION_SILENCE");
            silenceIntent.putExtra("NOTIF_ID", notifId);
            PendingIntent silencePi = PendingIntent.getBroadcast(context, (notifId * 7) + 2, silenceIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

            String eyeLabel = Medication.EYE_LEFT.equalsIgnoreCase(eye) ? "👁 LEFT EYE" : "👁 RIGHT EYE";
            int eyeColor = Medication.EYE_LEFT.equalsIgnoreCase(eye) ? Color.parseColor("#D81B60") : Color.parseColor("#2E7D32");

            NotificationCompat.Builder builder = new NotificationCompat.Builder(context, CHANNEL_ID)
                    .setSmallIcon(R.drawable.ic_launcher_foreground)
                    .setContentTitle(eyeLabel + " • " + medName)
                    .setContentText("Dose scheduled for " + DateUtils.formatMinute(scheduledMin) + " is due now.")
                    .setColor(eyeColor)
                    .setPriority(NotificationCompat.PRIORITY_MAX)
                    .setCategory(NotificationCompat.CATEGORY_ALARM)
                    .setAutoCancel(true)
                    .setContentIntent(openPi)
                    .addAction(android.R.drawable.checkbox_on_background, "✓ MARK AS TAKEN", takenPi)
                    .addAction(android.R.drawable.ic_lock_silent_mode, "🔕 SILENCE", silencePi);

            nm.notify(notifId, builder.build());
        }

        try {
            Intent serviceIntent = new Intent(context, AlarmSoundService.class);
            context.startService(serviceIntent);
        } catch (Exception ignored) {}

        if (wakeLock != null && wakeLock.isHeld()) {
            wakeLock.release();
        }

        scheduleNextAlarms(context);
    }

    public static void scheduleNextAlarms(Context context) {
        AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;

        DatabaseHelper db = DatabaseHelper.getInstance(context);
        String today = DateUtils.getTodayDateStr();
        List<DailyReminderItem> schedule = db.getDailyScheduleForDate(today, "ALL");

        long nowMillis = System.currentTimeMillis();
        Calendar cal = Calendar.getInstance();

        for (DailyReminderItem item : schedule) {
            if (DailyReminderItem.STATUS_TAKEN.equalsIgnoreCase(item.getStatus())) {
                continue;
            }

            cal.setTimeInMillis(nowMillis);
            cal.set(Calendar.HOUR_OF_DAY, item.getScheduledMinute() / 60);
            cal.set(Calendar.MINUTE, item.getScheduledMinute() % 60);
            cal.set(Calendar.SECOND, 0);
            cal.set(Calendar.MILLISECOND, 0);

            long triggerAt = cal.getTimeInMillis();
            if (triggerAt > nowMillis) {
                Intent intent = new Intent(context, AlarmReceiver.class);
                intent.setAction(ACTION_TRIGGER_ALARM);
                intent.putExtra(EXTRA_MED_ID, item.getMedId());
                intent.putExtra(EXTRA_EYE, item.getEye());
                intent.putExtra(EXTRA_MED_NAME, item.getMedName());
                intent.putExtra(EXTRA_DOSE_INDEX, item.getDoseIndex());
                intent.putExtra(EXTRA_SCHEDULED_MIN, item.getScheduledMinute());

                PendingIntent pi = PendingIntent.getBroadcast(context, item.getNotificationId(), intent,
                        PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

                Intent showIntent = new Intent(context, MainActivity.class);
                PendingIntent showPi = PendingIntent.getActivity(context, 0, showIntent,
                        PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                    am.setAlarmClock(new AlarmManager.AlarmClockInfo(triggerAt, showPi), pi);
                } else {
                    am.setExact(AlarmManager.RTC_WAKEUP, triggerAt, pi);
                }
            }
        }
    }
}
EOF

# 8. NotificationActionReceiver.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/NotificationActionReceiver.java
package com.example.eyedropreminder;

import android.app.NotificationManager;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class NotificationActionReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        int notifId = intent.getIntExtra("NOTIF_ID", 0);

        AlarmSoundService.stopRinging(context);

        if (notifId > 0) {
            NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm != null) nm.cancel(notifId);
        }

        if ("ACTION_MARK_TAKEN".equals(action)) {
            long medId = intent.getLongExtra(AlarmReceiver.EXTRA_MED_ID, 0);
            String eye = intent.getStringExtra(AlarmReceiver.EXTRA_EYE);
            int doseIndex = intent.getIntExtra(AlarmReceiver.EXTRA_DOSE_INDEX, 0);
            int scheduledMin = intent.getIntExtra(AlarmReceiver.EXTRA_SCHEDULED_MIN, 0);

            if (medId > 0) {
                DatabaseHelper db = DatabaseHelper.getInstance(context);
                db.markDoseTaken(medId, DateUtils.getTodayDateStr(), doseIndex, scheduledMin, eye);
                AlarmReceiver.scheduleNextAlarms(context);
            }
        }
    }
}
EOF

# 9. BootReceiver.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/BootReceiver.java
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class BootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        AlarmReceiver.scheduleNextAlarms(context);
    }
}
EOF

echo "Data models, Database and Alarms setup successfully."
```

---

### Step 3: Update `.github/workflows/setup_ui_main.sh`
In GitHub, open `.github/workflows/setup_ui_main.sh`, click **Edit**, replace the entire file with this exact code, and commit:

```bash
#!/bin/bash
set -euo pipefail

echo "=========================================="
echo " Setting up Unified 1-Page Layout & UI   "
echo "=========================================="

mkdir -p app/src/main/res/layout
mkdir -p app/src/main/java/com/example/eyedropreminder

# 1. activity_main.xml
cat << 'EOF' > app/src/main/res/layout/activity_main.xml
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:orientation="vertical"
    android:background="#0F172A">

    <!-- Top Sticky Header & Eye Filter Pills -->
    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical"
        android:padding="16dp"
        android:background="#1E293B">

        <TextView
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:text="Post-Op Eye Recovery"
            android:textColor="#FFFFFF"
            android:textSize="22sp"
            android:textStyle="bold" />

        <TextView
            android:id="@+id/tvCurrentDateHeader"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:text="Today's Drops"
            android:textColor="#94A3B8"
            android:textSize="13sp"
            android:layout_marginTop="2dp" />

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="horizontal"
            android:layout_marginTop="14dp">

            <Button
                android:id="@+id/btnFilterAll"
                android:layout_width="0dp"
                android:layout_height="44dp"
                android:layout_weight="1"
                android:text="ALL DOSES"
                android:textColor="#FFFFFF"
                android:textStyle="bold"
                android:textSize="12sp"
                android:backgroundTint="#1565C0"
                android:layout_marginEnd="4dp" />

            <Button
                android:id="@+id/btnFilterLeft"
                android:layout_width="0dp"
                android:layout_height="44dp"
                android:layout_weight="1"
                android:text="👁 LEFT"
                android:textColor="#CBD5E1"
                android:textStyle="bold"
                android:textSize="12sp"
                android:backgroundTint="#334155"
                android:layout_marginStart="4dp"
                android:layout_marginEnd="4dp" />

            <Button
                android:id="@+id/btnFilterRight"
                android:layout_width="0dp"
                android:layout_height="44dp"
                android:layout_weight="1"
                android:text="👁 RIGHT"
                android:textColor="#CBD5E1"
                android:textStyle="bold"
                android:textSize="12sp"
                android:backgroundTint="#334155"
                android:layout_marginStart="4dp" />
        </LinearLayout>
    </LinearLayout>

    <!-- Scrollable Unified Body -->
    <ScrollView
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:fillViewport="true">

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical"
            android:padding="16dp">

            <!-- SECTION 1: HERO CARD (Next Dose Due) -->
            <androidx.cardview.widget.CardView
                android:id="@+id/cardHero"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                app:cardCornerRadius="16dp"
                app:cardElevation="6dp"
                app:cardBackgroundColor="#1E293B">

                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:orientation="vertical"
                    android:padding="18dp">

                    <LinearLayout
                        android:layout_width="match_parent"
                        android:layout_height="wrap_content"
                        android:orientation="horizontal"
                        android:gravity="center_vertical">

                        <TextView
                            android:id="@+id/tvHeroEyeBadge"
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:text="👁 LEFT EYE"
                            android:textColor="#FFFFFF"
                            android:textSize="11sp"
                            android:textStyle="bold"
                            android:background="#D81B60"
                            android:paddingStart="8dp"
                            android:paddingEnd="8dp"
                            android:paddingTop="4dp"
                            android:paddingBottom="4dp" />

                        <View
                            android:layout_width="0dp"
                            android:layout_height="1dp"
                            android:layout_weight="1" />

                        <TextView
                            android:id="@+id/tvHeroStatus"
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:text="NEXT DOSE DUE"
                            android:textColor="#38BDF8"
                            android:textStyle="bold"
                            android:textSize="11sp" />
                    </LinearLayout>

                    <TextView
                        android:id="@+id/tvHeroTime"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="8:00 AM"
                        android:textColor="#FFFFFF"
                        android:textSize="32sp"
                        android:textStyle="bold"
                        android:layout_marginTop="8dp" />

                    <TextView
                        android:id="@+id/tvHeroMedName"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="Moxifloxacin (Antibiotic)"
                        android:textColor="#F1F5F9"
                        android:textSize="17sp"
                        android:textStyle="bold"
                        android:layout_marginTop="2dp" />

                    <TextView
                        android:id="@+id/tvHeroDoseProgress"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="Dose 1 of 3 • Day 1 of 14"
                        android:textColor="#94A3B8"
                        android:textSize="13sp"
                        android:layout_marginTop="2dp" />

                    <Button
                        android:id="@+id/btnHeroMarkTaken"
                        android:layout_width="match_parent"
                        android:layout_height="54dp"
                        android:text="✓ MARK AS TAKEN"
                        android:textColor="#FFFFFF"
                        android:textStyle="bold"
                        android:textSize="15sp"
                        android:backgroundTint="#2E7D32"
                        android:layout_marginTop="14dp" />
                </LinearLayout>
            </androidx.cardview.widget.CardView>

            <!-- SECTION 2: TODAY'S TIMELINE -->
            <TextView
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="TODAY'S TIMELINE"
                android:textColor="#38BDF8"
                android:textSize="12sp"
                android:textStyle="bold"
                android:letterSpacing="0.08"
                android:layout_marginTop="24dp"
                android:layout_marginBottom="10dp" />

            <LinearLayout
                android:id="@+id/layoutTimelineList"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical" />

            <TextView
                android:id="@+id/tvEmptyTimeline"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:text="No doses found for this filter."
                android:textColor="#64748B"
                android:textSize="14sp"
                android:gravity="center"
                android:visibility="gone"
                android:padding="20dp" />

            <!-- SECTION 3: ACTIVE MEDICATIONS -->
            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="horizontal"
                android:gravity="center_vertical"
                android:layout_marginTop="26dp"
                android:layout_marginBottom="10dp">

                <TextView
                    android:layout_width="0dp"
                    android:layout_height="wrap_content"
                    android:layout_weight="1"
                    android:text="ACTIVE MEDICATIONS"
                    android:textColor="#38BDF8"
                    android:textSize="12sp"
                    android:textStyle="bold"
                    android:letterSpacing="0.08" />

                <Button
                    android:id="@+id/btnAddMedication"
                    android:layout_width="wrap_content"
                    android:layout_height="38dp"
                    android:text="+ ADD DROP"
                    android:textColor="#FFFFFF"
                    android:textSize="11sp"
                    android:textStyle="bold"
                    android:backgroundTint="#1565C0" />
            </LinearLayout>

            <LinearLayout
                android:id="@+id/layoutActiveMedsList"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical" />

            <TextView
                android:id="@+id/tvEmptyMeds"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:text="No active medications. Tap [+ ADD DROP] above."
                android:textColor="#64748B"
                android:textSize="14sp"
                android:gravity="center"
                android:visibility="gone"
                android:padding="20dp" />

            <View
                android:layout_width="match_parent"
                android:layout_height="40dp" />

        </LinearLayout>
    </ScrollView>
</LinearLayout>
EOF

# 2. MainActivity.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/MainActivity.java
package com.example.eyedropreminder;

import android.Manifest;
import android.app.AlertDialog;
import android.app.DatePickerDialog;
import android.content.DialogInterface;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.os.Build;
import android.os.Bundle;
import android.text.InputType;
import android.text.TextUtils;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.DatePicker;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.RadioButton;
import android.widget.RadioGroup;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;
import androidx.cardview.widget.CardView;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

import java.util.Calendar;
import java.util.Date;
import java.util.List;

public class MainActivity extends AppCompatActivity {
    private DatabaseHelper dbHelper;
    private String selectedFilterEye = "ALL";

    private Button btnFilterAll, btnFilterLeft, btnFilterRight;
    private TextView tvCurrentDateHeader;

    private CardView cardHero;
    private TextView tvHeroEyeBadge, tvHeroStatus, tvHeroTime, tvHeroMedName, tvHeroDoseProgress;
    private Button btnHeroMarkTaken;

    private LinearLayout layoutTimelineList;
    private TextView tvEmptyTimeline;

    private LinearLayout layoutActiveMedsList;
    private TextView tvEmptyMeds;
    private Button btnAddMedication;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        dbHelper = DatabaseHelper.getInstance(this);

        initViews();
        checkPermissions();
        setupFilterTabs();

        btnAddMedication.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                showAddEditMedicationDialog(null);
            }
        });
    }

    @Override
    protected void onResume() {
        super.onResume();
        AlarmSoundService.stopRinging(this);
        refreshAllData();
        AlarmReceiver.scheduleNextAlarms(this);
    }

    private void checkPermissions() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                ActivityCompat.requestPermissions(this, new String[]{Manifest.permission.POST_NOTIFICATIONS}, 101);
            }
        }
    }

    private void initViews() {
        btnFilterAll = findViewById(R.id.btnFilterAll);
        btnFilterLeft = findViewById(R.id.btnFilterLeft);
        btnFilterRight = findViewById(R.id.btnFilterRight);
        tvCurrentDateHeader = findViewById(R.id.tvCurrentDateHeader);

        cardHero = findViewById(R.id.cardHero);
        tvHeroEyeBadge = findViewById(R.id.tvHeroEyeBadge);
        tvHeroStatus = findViewById(R.id.tvHeroStatus);
        tvHeroTime = findViewById(R.id.tvHeroTime);
        tvHeroMedName = findViewById(R.id.tvHeroMedName);
        tvHeroDoseProgress = findViewById(R.id.tvHeroDoseProgress);
        btnHeroMarkTaken = findViewById(R.id.btnHeroMarkTaken);

        layoutTimelineList = findViewById(R.id.layoutTimelineList);
        tvEmptyTimeline = findViewById(R.id.tvEmptyTimeline);

        layoutActiveMedsList = findViewById(R.id.layoutActiveMedsList);
        tvEmptyMeds = findViewById(R.id.tvEmptyMeds);
        btnAddMedication = findViewById(R.id.btnAddMedication);

        tvCurrentDateHeader.setText(DateUtils.formatDisplayDate(DateUtils.getTodayDateStr()) + " • Recovery Schedule");
    }

    private void setupFilterTabs() {
        btnFilterAll.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                selectedFilterEye = "ALL";
                updateFilterUI();
                refreshAllData();
            }
        });

        btnFilterLeft.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                selectedFilterEye = Medication.EYE_LEFT;
                updateFilterUI();
                refreshAllData();
            }
        });

        btnFilterRight.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                selectedFilterEye = Medication.EYE_RIGHT;
                updateFilterUI();
                refreshAllData();
            }
        });

        updateFilterUI();
    }

    private void updateFilterUI() {
        btnFilterAll.setBackgroundColor(Color.parseColor(selectedFilterEye.equals("ALL") ? "#1565C0" : "#334155"));
        btnFilterAll.setTextColor(Color.parseColor(selectedFilterEye.equals("ALL") ? "#FFFFFF" : "#94A3B8"));

        btnFilterLeft.setBackgroundColor(Color.parseColor(selectedFilterEye.equals(Medication.EYE_LEFT) ? "#D81B60" : "#334155"));
        btnFilterLeft.setTextColor(Color.parseColor(selectedFilterEye.equals(Medication.EYE_LEFT) ? "#FFFFFF" : "#94A3B8"));

        btnFilterRight.setBackgroundColor(Color.parseColor(selectedFilterEye.equals(Medication.EYE_RIGHT) ? "#2E7D32" : "#334155"));
        btnFilterRight.setTextColor(Color.parseColor(selectedFilterEye.equals(Medication.EYE_RIGHT) ? "#FFFFFF" : "#94A3B8"));
    }

    private void refreshAllData() {
        loadHeroCard();
        loadTimeline();
        loadActiveMedications();
    }

    private void loadHeroCard() {
        String today = DateUtils.getTodayDateStr();
        List<DailyReminderItem> items = dbHelper.getDailyScheduleForDate(today, selectedFilterEye);

        DailyReminderItem nextDue = null;
        for (DailyReminderItem item : items) {
            if (!DailyReminderItem.STATUS_TAKEN.equalsIgnoreCase(item.getStatus())) {
                nextDue = item;
                break;
            }
        }

        if (nextDue != null) {
            final DailyReminderItem heroItem = nextDue;
            cardHero.setVisibility(View.VISIBLE);
            btnHeroMarkTaken.setVisibility(View.VISIBLE);

            boolean isLeft = Medication.EYE_LEFT.equalsIgnoreCase(heroItem.getEye());
            tvHeroEyeBadge.setText(isLeft ? "👁 LEFT EYE" : "👁 RIGHT EYE");
            tvHeroEyeBadge.setBackgroundColor(Color.parseColor(isLeft ? "#D81B60" : "#2E7D32"));

            tvHeroTime.setText(DateUtils.formatMinute(heroItem.getScheduledMinute()));
            tvHeroMedName.setText(heroItem.getMedName());
            tvHeroDoseProgress.setText("Dose " + (heroItem.getDoseIndex() + 1) + " of " + heroItem.getTotalDosesToday() +
                    " • Day " + heroItem.getCurrentDayNumber() + " of " + heroItem.getTotalDays());

            if (DailyReminderItem.STATUS_MISSED.equalsIgnoreCase(heroItem.getStatus())) {
                tvHeroStatus.setText("⚠ OVERDUE / MISSED");
                tvHeroStatus.setTextColor(Color.parseColor("#F59E0B"));
            } else {
                tvHeroStatus.setText("⏱ NEXT UPCOMING");
                tvHeroStatus.setTextColor(Color.parseColor("#38BDF8"));
            }

            btnHeroMarkTaken.setText("✓ MARK AS TAKEN");
            btnHeroMarkTaken.setBackgroundColor(Color.parseColor("#2E7D32"));
            btnHeroMarkTaken.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    dbHelper.markDoseTaken(heroItem.getMedId(), today, heroItem.getDoseIndex(), heroItem.getScheduledMinute(), heroItem.getEye());
                    AlarmSoundService.stopRinging(MainActivity.this);
                    refreshAllData();
                    AlarmReceiver.scheduleNextAlarms(MainActivity.this);
                }
            });
        } else {
            if (!items.isEmpty()) {
                cardHero.setVisibility(View.VISIBLE);
                tvHeroEyeBadge.setText("✓ ALL TAKEN");
                tvHeroEyeBadge.setBackgroundColor(Color.parseColor("#2E7D32"));
                tvHeroStatus.setText("DONE FOR TODAY");
                tvHeroStatus.setTextColor(Color.parseColor("#10B981"));
                tvHeroTime.setText("All Set! 🎉");
                tvHeroMedName.setText("All drops completed for today.");
                tvHeroDoseProgress.setText("Great job keeping up with recovery!");
                btnHeroMarkTaken.setVisibility(View.GONE);
            } else {
                cardHero.setVisibility(View.GONE);
            }
        }
    }

    private void loadTimeline() {
        layoutTimelineList.removeAllViews();
        String today = DateUtils.getTodayDateStr();
        List<DailyReminderItem> items = dbHelper.getDailyScheduleForDate(today, selectedFilterEye);

        if (items.isEmpty()) {
            tvEmptyTimeline.setVisibility(View.VISIBLE);
            return;
        }
        tvEmptyTimeline.setVisibility(View.GONE);

        for (final DailyReminderItem item : items) {
            CardView card = new CardView(this);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.setMargins(0, 0, 0, 16);
            card.setLayoutParams(lp);
            card.setRadius(12);
            card.setCardElevation(3);
            card.setCardBackgroundColor(Color.parseColor("#1E293B"));

            LinearLayout row = new LinearLayout(this);
            row.setOrientation(LinearLayout.VERTICAL);
            row.setPadding(16, 14, 16, 14);

            LinearLayout topLine = new LinearLayout(this);
            topLine.setOrientation(LinearLayout.HORIZONTAL);
            topLine.setGravity(Gravity.CENTER_VERTICAL);

            boolean isLeft = Medication.EYE_LEFT.equalsIgnoreCase(item.getEye());
            TextView tvEye = new TextView(this);
            tvEye.setText(isLeft ? "👁 LEFT EYE" : "👁 RIGHT EYE");
            tvEye.setTextColor(Color.WHITE);
            tvEye.setTextSize(10);
            tvEye.setTypeface(null, android.graphics.Typeface.BOLD);
            tvEye.setBackgroundColor(Color.parseColor(isLeft ? "#D81B60" : "#2E7D32"));
            tvEye.setPadding(8, 4, 8, 4);
            topLine.addView(tvEye);

            if (item.isStaggered()) {
                TextView tvStagger = new TextView(this);
                tvStagger.setText(" Stagger +" + item.getStaggerMinutes() + "m");
                tvStagger.setTextColor(Color.parseColor("#F59E0B"));
                tvStagger.setTextSize(10);
                tvStagger.setTypeface(null, android.graphics.Typeface.BOLD);
                tvStagger.setPadding(8, 0, 0, 0);
                topLine.addView(tvStagger);
            }

            View spacer = new View(this);
            LinearLayout.LayoutParams spacerLp = new LinearLayout.LayoutParams(0, 1, 1f);
            topLine.addView(spacer, spacerLp);

            TextView tvStatus = new TextView(this);
            tvStatus.setTextSize(11);
            tvStatus.setTypeface(null, android.graphics.Typeface.BOLD);
            if (DailyReminderItem.STATUS_TAKEN.equalsIgnoreCase(item.getStatus())) {
                tvStatus.setText("✓ TAKEN " + (item.getTakenTimestamp() != null ? item.getTakenTimestamp() : ""));
                tvStatus.setTextColor(Color.parseColor("#10B981"));
            } else if (DailyReminderItem.STATUS_MISSED.equalsIgnoreCase(item.getStatus())) {
                tvStatus.setText("⚠ MISSED");
                tvStatus.setTextColor(Color.parseColor("#F59E0B"));
            } else {
                tvStatus.setText("⏱ UPCOMING");
                tvStatus.setTextColor(Color.parseColor("#38BDF8"));
            }
            topLine.addView(tvStatus);
            row.addView(topLine);

            TextView tvTime = new TextView(this);
            tvTime.setText(DateUtils.formatMinute(item.getScheduledMinute()));
            tvTime.setTextColor(Color.WHITE);
            tvTime.setTextSize(22);
            tvTime.setTypeface(null, android.graphics.Typeface.BOLD);
            tvTime.setPadding(0, 6, 0, 0);
            row.addView(tvTime);

            TextView tvName = new TextView(this);
            tvName.setText(item.getMedName());
            tvName.setTextColor(Color.parseColor("#F1F5F9"));
            tvName.setTextSize(15);
            tvName.setTypeface(null, android.graphics.Typeface.BOLD);
            row.addView(tvName);

            TextView tvProgress = new TextView(this);
            tvProgress.setText("Dose " + (item.getDoseIndex() + 1) + " of " + item.getTotalDosesToday() +
                    " • Day " + item.getCurrentDayNumber() + " of " + item.getTotalDays());
            tvProgress.setTextColor(Color.parseColor("#94A3B8"));
            tvProgress.setTextSize(12);
            row.addView(tvProgress);

            Button btnAction = new Button(this);
            LinearLayout.LayoutParams btnLp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, 52 * (int) getResources().getDisplayMetrics().density);
            btnLp.setMargins(0, 10, 0, 0);
            btnAction.setLayoutParams(btnLp);
            btnAction.setTextSize(13);
            btnAction.setTypeface(null, android.graphics.Typeface.BOLD);

            if (DailyReminderItem.STATUS_TAKEN.equalsIgnoreCase(item.getStatus())) {
                btnAction.setText("✓ TAKEN (TAP TO UNDO)");
                btnAction.setBackgroundColor(Color.parseColor("#334155"));
                btnAction.setTextColor(Color.parseColor("#94A3B8"));
                btnAction.setOnClickListener(new View.OnClickListener() {
                    @Override
                    public void onClick(View v) {
                        dbHelper.unmarkDoseTaken(item.getMedId(), today, item.getDoseIndex());
                        refreshAllData();
                        AlarmReceiver.scheduleNextAlarms(MainActivity.this);
                    }
                });
            } else {
                btnAction.setText("✓ MARK AS TAKEN");
                btnAction.setBackgroundColor(Color.parseColor(isLeft ? "#D81B60" : "#2E7D32"));
                btnAction.setTextColor(Color.WHITE);
                btnAction.setOnClickListener(new View.OnClickListener() {
                    @Override
                    public void onClick(View v) {
                        dbHelper.markDoseTaken(item.getMedId(), today, item.getDoseIndex(), item.getScheduledMinute(), item.getEye());
                        AlarmSoundService.stopRinging(MainActivity.this);
                        refreshAllData();
                        AlarmReceiver.scheduleNextAlarms(MainActivity.this);
                    }
                });
            }

            row.addView(btnAction);
            card.addView(row);
            layoutTimelineList.addView(card);
        }
    }

    private void loadActiveMedications() {
        layoutActiveMedsList.removeAllViews();
        List<Medication> list = dbHelper.getAllActiveMedications();

        if (list.isEmpty()) {
            tvEmptyMeds.setVisibility(View.VISIBLE);
            return;
        }
        tvEmptyMeds.setVisibility(View.GONE);

        String today = DateUtils.getTodayDateStr();

        for (final Medication med : list) {
            CardView card = new CardView(this);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.setMargins(0, 0, 0, 14);
            card.setLayoutParams(lp);
            card.setRadius(12);
            card.setCardElevation(2);
            card.setCardBackgroundColor(Color.parseColor("#1E293B"));

            LinearLayout row = new LinearLayout(this);
            row.setOrientation(LinearLayout.VERTICAL);
            row.setPadding(16, 14, 16, 14);

            LinearLayout topBar = new LinearLayout(this);
            topBar.setOrientation(LinearLayout.HORIZONTAL);
            topBar.setGravity(Gravity.CENTER_VERTICAL);

            boolean isLeft = Medication.EYE_LEFT.equalsIgnoreCase(med.getTargetEye());
            TextView tvEye = new TextView(this);
            tvEye.setText(isLeft ? "👁 LEFT EYE" : "👁 RIGHT EYE");
            tvEye.setTextColor(Color.WHITE);
            tvEye.setTextSize(10);
            tvEye.setTypeface(null, android.graphics.Typeface.BOLD);
            tvEye.setBackgroundColor(Color.parseColor(isLeft ? "#D81B60" : "#2E7D32"));
            tvEye.setPadding(8, 4, 8, 4);
            topBar.addView(tvEye);

            View s = new View(this);
            LinearLayout.LayoutParams sLp = new LinearLayout.LayoutParams(0, 1, 1f);
            topBar.addView(s, sLp);

            Button btnEdit = new Button(this);
            btnEdit.setText("✏ EDIT");
            btnEdit.setTextSize(10);
            btnEdit.setTextColor(Color.WHITE);
            btnEdit.setBackgroundColor(Color.parseColor("#334155"));
            btnEdit.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    showAddEditMedicationDialog(med);
                }
            });
            topBar.addView(btnEdit);

            Button btnDelete = new Button(this);
            btnDelete.setText("🗑");
            btnDelete.setTextSize(10);
            btnDelete.setTextColor(Color.parseColor("#EF4444"));
            btnDelete.setBackgroundColor(Color.parseColor("#334155"));
            LinearLayout.LayoutParams delLp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            delLp.setMargins(8, 0, 0, 0);
            btnDelete.setLayoutParams(delLp);
            btnDelete.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    new AlertDialog.Builder(MainActivity.this)
                            .setTitle("Delete Medication")
                            .setMessage("Are you sure you want to delete " + med.getName() + "?")
                            .setPositiveButton("Delete", new DialogInterface.OnClickListener() {
                                @Override
                                public void onClick(DialogInterface dialog, int which) {
                                    dbHelper.deleteMedication(med.getId());
                                    refreshAllData();
                                    AlarmReceiver.scheduleNextAlarms(MainActivity.this);
                                }
                            })
                            .setNegativeButton("Cancel", null)
                            .show();
                }
            });
            topBar.addView(btnDelete);
            row.addView(topBar);

            TextView tvName = new TextView(this);
            tvName.setText(med.getName());
            tvName.setTextColor(Color.WHITE);
            tvName.setTextSize(16);
            tvName.setTypeface(null, android.graphics.Typeface.BOLD);
            tvName.setPadding(0, 8, 0, 2);
            row.addView(tvName);

            int currentDay = DateUtils.getDayProgress(med.getStartDate(), today);
            TextView tvDates = new TextView(this);
            tvDates.setText("📅 " + DateUtils.formatDisplayDate(med.getStartDate()) + " ➔ " +
                    DateUtils.formatDisplayDate(med.getEndDate()) + " (" + med.getTotalDays() + " days total)");
            tvDates.setTextColor(Color.parseColor("#38BDF8"));
            tvDates.setTextSize(12);
            tvDates.setTypeface(null, android.graphics.Typeface.BOLD);
            row.addView(tvDates);

            TextView tvProg = new TextView(this);
            tvProg.setText("⏱ Progress: Day " + currentDay + " of " + med.getTotalDays() + " • " +
                    med.getFrequencyPerDay() + "x daily (every " + med.getIntervalHours() + "h)");
            tvProg.setTextColor(Color.parseColor("#94A3B8"));
            tvProg.setTextSize(12);
            row.addView(tvProg);

            card.addView(row);
            layoutActiveMedsList.addView(card);
        }
    }

    private void showAddEditMedicationDialog(final Medication existingMed) {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle(existingMed == null ? "Add Eye Drop" : "Edit Eye Drop");

        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(40, 20, 40, 20);

        final EditText etName = new EditText(this);
        etName.setHint("Medication Name (e.g., Moxifloxacin)");
        if (existingMed != null) etName.setText(existingMed.getName());
        layout.addView(etName);

        final RadioGroup rgEye = new RadioGroup(this);
        rgEye.setOrientation(RadioGroup.HORIZONTAL);
        final RadioButton rbLeft = new RadioButton(this);
        rbLeft.setText("👁 LEFT EYE");
        rbLeft.setTextColor(Color.parseColor("#D81B60"));
        final RadioButton rbRight = new RadioButton(this);
        rbRight.setText("👁 RIGHT EYE");
        rbRight.setTextColor(Color.parseColor("#2E7D32"));
        rgEye.addView(rbLeft);
        rgEye.addView(rbRight);
        if (existingMed == null || Medication.EYE_LEFT.equalsIgnoreCase(existingMed.getTargetEye())) {
            rbLeft.setChecked(true);
        } else {
            rbRight.setChecked(true);
        }
        layout.addView(rgEye);

        final Calendar cal = Calendar.getInstance();
        final String[] startDateHolder = {existingMed != null ? existingMed.getStartDate() : DateUtils.getTodayDateStr()};
        final Button btnStartDate = new Button(this);
        btnStartDate.setText("Start Date: " + DateUtils.formatDisplayDate(startDateHolder[0]));
        btnStartDate.setBackgroundColor(Color.parseColor("#334155"));
        btnStartDate.setTextColor(Color.WHITE);
        layout.addView(btnStartDate);

        TextView tvDurationTitle = new TextView(this);
        tvDurationTitle.setText("TREATMENT DURATION (DAYS):");
        tvDurationTitle.setTextColor(Color.parseColor("#38BDF8"));
        tvDurationTitle.setTextSize(12);
        tvDurationTitle.setTypeface(null, android.graphics.Typeface.BOLD);
        tvDurationTitle.setPadding(0, 16, 0, 8);
        layout.addView(tvDurationTitle);

        final int[] totalDaysHolder = {existingMed != null ? existingMed.getTotalDays() : 14};
        final EditText etCustomDays = new EditText(this);
        etCustomDays.setHint("Enter number of days");
        etCustomDays.setInputType(InputType.TYPE_CLASS_NUMBER);
        etCustomDays.setText(String.valueOf(totalDaysHolder[0]));
        layout.addView(etCustomDays);

        TextView tvFreqTitle = new TextView(this);
        tvFreqTitle.setText("DAILY FREQUENCY:");
        tvFreqTitle.setTextColor(Color.parseColor("#38BDF8"));
        tvFreqTitle.setTextSize(12);
        tvFreqTitle.setTypeface(null, android.graphics.Typeface.BOLD);
        tvFreqTitle.setPadding(0, 16, 0, 8);
        layout.addView(tvFreqTitle);

        final EditText etFreq = new EditText(this);
        etFreq.setHint("Drops per day (e.g. 3)");
        etFreq.setInputType(InputType.TYPE_CLASS_NUMBER);
        etFreq.setText(String.valueOf(existingMed != null ? existingMed.getFrequencyPerDay() : 3));
        layout.addView(etFreq);

        btnStartDate.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                Date d = DateUtils.parseDate(startDateHolder[0]);
                cal.setTime(d);
                new DatePickerDialog(MainActivity.this, new DatePickerDialog.OnDateSetListener() {
                    @Override
                    public void onDateSet(DatePicker view, int year, int month, int dayOfMonth) {
                        Calendar chosen = Calendar.getInstance();
                        chosen.set(year, month, dayOfMonth);
                        startDateHolder[0] = DateUtils.formatDate(chosen.getTime());
                        btnStartDate.setText("Start Date: " + DateUtils.formatDisplayDate(startDateHolder[0]));
                    }
                }, cal.get(Calendar.YEAR), cal.get(Calendar.MONTH), cal.get(Calendar.DAY_OF_MONTH)).show();
            }
        });

        builder.setView(layout);
        builder.setPositiveButton("SAVE MEDICATION", new DialogInterface.OnClickListener() {
            @Override
            public void onClick(DialogInterface dialog, int which) {
                String name = etName.getText().toString().trim();
                if (TextUtils.isEmpty(name)) name = "Eye Drop";

                String selectedEye = rbLeft.isChecked() ? Medication.EYE_LEFT : Medication.EYE_RIGHT;
                int durationDays = 14;
                try {
                    durationDays = Integer.parseInt(etCustomDays.getText().toString().trim());
                } catch (Exception ignored) {}

                int dropsPerDay = 3;
                try {
                    dropsPerDay = Integer.parseInt(etFreq.getText().toString().trim());
                } catch (Exception ignored) {}

                int intervalHours = Math.max(2, 14 / Math.max(1, dropsPerDay));

                Medication med = existingMed != null ? existingMed : new Medication();
                med.setName(name);
                med.setTargetEye(selectedEye);
                med.setScheduleType(Medication.TYPE_FIXED);
                med.setStartDate(startDateHolder[0]);
                med.setEndDate(DateUtils.addDays(startDateHolder[0], durationDays - 1));
                med.setTotalDays(durationDays);
                med.setFrequencyPerDay(dropsPerDay);
                med.setIntervalHours(intervalHours);
                med.setDoseTimes(DateUtils.generateStandardDoseTimes(dropsPerDay, 8, intervalHours));
                med.setColorHex(selectedEye.equals(Medication.EYE_LEFT) ? "#D81B60" : "#2E7D32");

                if (existingMed == null) {
                    dbHelper.insertMedication(med);
                } else {
                    dbHelper.updateMedication(med);
                }

                refreshAllData();
                AlarmReceiver.scheduleNextAlarms(MainActivity.this);
                Toast.makeText(MainActivity.this, "Medication saved!", Toast.LENGTH_SHORT).show();
            }
        });
        builder.setNegativeButton("Cancel", null);
        builder.show();
    }
}
EOF

echo "Unified 1-Page Layout and UI setup successfully."