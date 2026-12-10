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

# 4. App build.gradle (Includes androidx.core:core and androidx.appcompat)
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

# 5. AndroidManifest.xml (clean namespace, alarm & notification permissions)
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

# 6. Ensure default launcher icons exist
mkdir -p app/src/main/res/mipmap-hdpi
mkdir -p app/src/main/res/values

cat << 'EOF' > app/src/main/res/values/strings.xml
<resources>
    <string name="app_name">Eye Drop Reminder</string>
</resources>
EOF

echo "========================================================"
echo " Part 1 Setup Complete! Gradle & Manifest Synchronized. "
echo "========================================================"
```

4. Click **Commit changes...** -> **Commit directly to the `main` branch**.

---

### Step 2: Update `.github/workflows/setup_data_and_alarms.sh`

1. Open `.github/workflows/setup_data_and_alarms.sh` on GitHub.
2. Click the **Pencil icon** (Edit this file).
3. Select all (`Ctrl+A` or `Cmd+A`), delete everything, and paste the code below:

```bash
#!/bin/bash
set -e

echo "========================================================"
echo " Setting up Eye Drop Reminder - Part 2: Data & Alarms"
echo "========================================================"

mkdir -p app/src/main/java/com/example/eyedropreminder

# ========================================================
# 1. DateUtils.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DateUtils.java
package com.example.eyedropreminder;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.Calendar;
import java.util.Date;
import java.util.Locale;

public class DateUtils {
    public static final String ISO_FORMAT = "yyyy-MM-dd";
    public static final String DISPLAY_FORMAT = "MMM dd, yyyy";

    public static String getTodayDateString() {
        SimpleDateFormat sdf = new SimpleDateFormat(ISO_FORMAT, Locale.US);
        return sdf.format(new Date());
    }

    public static String formatDisplayDate(String isoDate) {
        if (isoDate == null || isoDate.isEmpty()) return "";
        try {
            SimpleDateFormat in = new SimpleDateFormat(ISO_FORMAT, Locale.US);
            SimpleDateFormat out = new SimpleDateFormat(DISPLAY_FORMAT, Locale.US);
            Date d = in.parse(isoDate);
            return (d != null) ? out.format(d) : isoDate;
        } catch (ParseException e) {
            return isoDate;
        }
    }

    public static String addDays(String isoDate, int days) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(ISO_FORMAT, Locale.US);
            Date d = sdf.parse(isoDate);
            Calendar cal = Calendar.getInstance();
            if (d != null) cal.setTime(d);
            cal.add(Calendar.DAY_OF_YEAR, days);
            return sdf.format(cal.getTime());
        } catch (ParseException e) {
            return isoDate;
        }
    }

    public static int daysBetween(String startIso, String endIso) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(ISO_FORMAT, Locale.US);
            Date d1 = sdf.parse(startIso);
            Date d2 = sdf.parse(endIso);
            if (d1 == null || d2 == null) return 0;
            long diff = d2.getTime() - d1.getTime();
            return (int) (diff / (1000L * 60 * 60 * 24));
        } catch (ParseException e) {
            return 0;
        }
    }

    public static String minuteToTimeString(int totalMinutes) {
        int minutes = (totalMinutes % 1440 + 1440) % 1440;
        int hour = minutes / 60;
        int min = minutes % 60;
        String ampm = (hour >= 12) ? "PM" : "AM";
        int dispHour = hour % 12;
        if (dispHour == 0) dispHour = 12;
        return String.format(Locale.US, "%02d:%02d %s", dispHour, min, ampm);
    }

    public static String getFormattedTime(int totalMinutes) {
        return minuteToTimeString(totalMinutes);
    }

    public static int getCurrentMinuteOfDay() {
        Calendar cal = Calendar.getInstance();
        return cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE);
    }
}
EOF

# ========================================================
# 2. MedPhase.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/MedPhase.java
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.List;

public class MedPhase {
    private long id;
    private long medicationId;
    private int phaseOrder;
    private int frequency;
    private int durationDays;
    private String doseTimesString;

    public MedPhase() {}

    public MedPhase(int phaseOrder, int frequency, int durationDays, String doseTimesString) {
        this.phaseOrder = phaseOrder;
        this.frequency = frequency;
        this.durationDays = durationDays;
        this.doseTimesString = doseTimesString;
    }

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public long getMedicationId() { return medicationId; }
    public void setMedicationId(long medicationId) { this.medicationId = medicationId; }

    public int getPhaseOrder() { return phaseOrder; }
    public void setPhaseOrder(int phaseOrder) { this.phaseOrder = phaseOrder; }

    public int getFrequency() { return frequency; }
    public void setFrequency(int frequency) { this.frequency = frequency; }

    public int getDurationDays() { return durationDays; }
    public void setDurationDays(int durationDays) { this.durationDays = durationDays; }

    public String getDoseTimesString() { return doseTimesString; }
    public void setDoseTimesString(String doseTimesString) { this.doseTimesString = doseTimesString; }

    public List<Integer> getDoseTimesList() {
        List<Integer> list = new ArrayList<>();
        if (doseTimesString == null || doseTimesString.trim().isEmpty()) {
            return list;
        }
        String[] parts = doseTimesString.split(",");
        for (String p : parts) {
            try {
                list.add(Integer.parseInt(p.trim()));
            } catch (NumberFormatException ignored) {}
        }
        return list;
    }

    public void setDoseTimesFromList(List<Integer> list) {
        if (list == null || list.isEmpty()) {
            this.doseTimesString = "";
            return;
        }
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < list.size(); i++) {
            if (i > 0) sb.append(",");
            sb.append(list.get(i));
        }
        this.doseTimesString = sb.toString();
    }
}
EOF

# ========================================================
# 3. Medication.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/Medication.java
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.List;

public class Medication {
    private long id;
    private String name;
    private String eye;
    private boolean isTapering;
    private String startDate;
    private int totalDurationDays;
    private List<MedPhase> phases = new ArrayList<>();

    public Medication() {}

    public Medication(String name, String eye, boolean isTapering, String startDate, int totalDurationDays) {
        this.name = name;
        this.eye = eye;
        this.isTapering = isTapering;
        this.startDate = startDate;
        this.totalDurationDays = totalDurationDays;
    }

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getEye() { return eye; }
    public void setEye(String eye) { this.eye = eye; }

    public boolean isTapering() { return isTapering; }
    public void setTapering(boolean tapering) { isTapering = tapering; }

    public String getStartDate() { return startDate; }
    public void setStartDate(String startDate) { this.startDate = startDate; }

    public int getTotalDurationDays() { return totalDurationDays; }
    public void setTotalDurationDays(int totalDurationDays) { this.totalDurationDays = totalDurationDays; }

    public List<MedPhase> getPhases() { return phases; }
    public void setPhases(List<MedPhase> phases) { this.phases = phases; }

    public String getEndDate() {
        if (startDate == null || startDate.isEmpty()) return "";
        return DateUtils.addDays(startDate, Math.max(0, totalDurationDays - 1));
    }

    public String getEyeColorHex() {
        if ("LEFT".equalsIgnoreCase(eye)) {
            return "#D81B60"; // Pink
        } else if ("RIGHT".equalsIgnoreCase(eye)) {
            return "#2E7D32"; // Green
        }
        return "#1565C0";
    }

    public String getFormattedDateRange() {
        String startDisp = DateUtils.formatDisplayDate(startDate);
        String endDisp = DateUtils.formatDisplayDate(getEndDate());
        return startDisp + " ➔ " + endDisp + " (" + totalDurationDays + " days total)";
    }
}
EOF

# ========================================================
# 4. DailyReminderItem.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DailyReminderItem.java
package com.example.eyedropreminder;

public class DailyReminderItem {
    public static final String EXTRA_EYE = "EXTRA_EYE";
    public static final String STATUS_TAKEN = "TAKEN";
    public static final String STATUS_MISSED = "MISSED";
    public static final String STATUS_UPCOMING = "UPCOMING";

    private long medicationId;
    private String medicationName;
    private String eye;
    private String dateStr;
    private int scheduledMinute;
    private int staggeredMinute;
    private int doseIndex;
    private int totalDosesForDay;
    private int currentDay;
    private int totalDays;
    private String status = STATUS_UPCOMING;
    private long takenTimestamp;
    private long logId;
    private int phaseOrder;

    public DailyReminderItem() {}

    public long getMedicationId() { return medicationId; }
    public void setMedicationId(long medicationId) { this.medicationId = medicationId; }
    public long getMedId() { return medicationId; }
    public void setMedId(long medId) { this.medicationId = medId; }

    public String getMedicationName() { return medicationName; }
    public void setMedicationName(String medicationName) { this.medicationName = medicationName; }
    public String getMedName() { return medicationName; }
    public void setMedName(String medName) { this.medicationName = medName; }

    public String getEye() { return eye; }
    public void setEye(String eye) { this.eye = eye; }

    public String getDateStr() {
        return (dateStr != null && !dateStr.isEmpty()) ? dateStr : DateUtils.getTodayDateString();
    }
    public void setDateStr(String dateStr) { this.dateStr = dateStr; }

    public int getScheduledMinute() { return scheduledMinute; }
    public void setScheduledMinute(int scheduledMinute) { this.scheduledMinute = scheduledMinute; }

    public int getStaggeredMinute() {
        return (staggeredMinute > 0) ? staggeredMinute : scheduledMinute;
    }
    public void setStaggeredMinute(int staggeredMinute) { this.staggeredMinute = staggeredMinute; }

    public int getDoseIndex() { return doseIndex; }
    public void setDoseIndex(int doseIndex) { this.doseIndex = doseIndex; }

    public int getTotalDosesForDay() { return totalDosesForDay; }
    public void setTotalDosesForDay(int totalDosesForDay) { this.totalDosesForDay = totalDosesForDay; }

    public int getCurrentDay() { return currentDay; }
    public void setCurrentDay(int currentDay) { this.currentDay = currentDay; }

    public int getTotalDays() { return totalDays; }
    public void setTotalDays(int totalDays) { this.totalDays = totalDays; }

    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public boolean isTaken() {
        return STATUS_TAKEN.equalsIgnoreCase(status);
    }

    public boolean isMissed() {
        return STATUS_MISSED.equalsIgnoreCase(status);
    }

    public boolean isUpcoming() {
        return STATUS_UPCOMING.equalsIgnoreCase(status);
    }

    public long getTakenTimestamp() { return takenTimestamp; }
    public void setTakenTimestamp(long takenTimestamp) { this.takenTimestamp = takenTimestamp; }

    public long getLogId() { return logId; }
    public void setLogId(long logId) { this.logId = logId; }

    public int getPhaseOrder() { return phaseOrder; }
    public void setPhaseOrder(int phaseOrder) { this.phaseOrder = phaseOrder; }

    public String getTimeFormatted() {
        return DateUtils.minuteToTimeString(getStaggeredMinute());
    }

    public String getFormattedStaggeredTime() {
        return getTimeFormatted();
    }

    public String getEyeColorHex() {
        if ("LEFT".equalsIgnoreCase(eye)) {
            return "#D81B60"; // Pink
        } else if ("RIGHT".equalsIgnoreCase(eye)) {
            return "#2E7D32"; // Green
        }
        return "#1565C0";
    }
}
EOF

# ========================================================
# 5. DatabaseHelper.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DatabaseHelper.java
package com.example.eyedropreminder;

import android.content.ContentValues;
import android.content.Context;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.database.sqlite.SQLiteOpenHelper;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class DatabaseHelper extends SQLiteOpenHelper {
    private static final String DATABASE_NAME = "eyedrop_recovery_v3.db";
    private static final int DATABASE_VERSION = 1;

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
        db.execSQL("CREATE TABLE medications (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "name TEXT NOT NULL, " +
                "eye TEXT NOT NULL, " +
                "is_tapering INTEGER NOT NULL, " +
                "start_date TEXT NOT NULL, " +
                "duration_days INTEGER NOT NULL, " +
                "created_at INTEGER NOT NULL)");

        db.execSQL("CREATE TABLE med_phases (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "med_id INTEGER NOT NULL, " +
                "phase_order INTEGER NOT NULL, " +
                "frequency INTEGER NOT NULL, " +
                "duration_days INTEGER NOT NULL, " +
                "dose_times TEXT NOT NULL, " +
                "FOREIGN KEY(med_id) REFERENCES medications(id) ON DELETE CASCADE)");

        db.execSQL("CREATE TABLE daily_logs (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "med_id INTEGER NOT NULL, " +
                "date TEXT NOT NULL, " +
                "scheduled_minute INTEGER NOT NULL, " +
                "staggered_minute INTEGER NOT NULL, " +
                "dose_index INTEGER NOT NULL, " +
                "status TEXT NOT NULL, " +
                "taken_timestamp INTEGER NOT NULL)");

        db.execSQL("CREATE TABLE app_settings (" +
                "setting_key TEXT PRIMARY KEY, " +
                "setting_value TEXT NOT NULL)");

        ContentValues cv = new ContentValues();
        cv.put("setting_key", "stagger_delay_minutes");
        cv.put("setting_value", "5");
        db.insert("app_settings", null, cv);
    }

    @Override
    public void onUpgrade(SQLiteDatabase db, int oldVersion, int newVersion) {
        db.execSQL("DROP TABLE IF EXISTS app_settings");
        db.execSQL("DROP TABLE IF EXISTS daily_logs");
        db.execSQL("DROP TABLE IF EXISTS med_phases");
        db.execSQL("DROP TABLE IF EXISTS medications");
        onCreate(db);
    }

    public int getStaggerDelayMinutes() {
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.rawQuery("SELECT setting_value FROM app_settings WHERE setting_key = 'stagger_delay_minutes'", null);
        int delay = 5;
        if (cursor != null) {
            if (cursor.moveToFirst()) {
                try {
                    delay = Integer.parseInt(cursor.getString(0));
                } catch (NumberFormatException ignored) {}
            }
            cursor.close();
        }
        return delay;
    }

    public void setStaggerDelayMinutes(int delayMinutes) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("setting_key", "stagger_delay_minutes");
        cv.put("setting_value", String.valueOf(delayMinutes));
        db.insertWithOnConflict("app_settings", null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public long insertMedication(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("name", med.getName());
        cv.put("eye", med.getEye());
        cv.put("is_tapering", med.isTapering() ? 1 : 0);
        cv.put("start_date", med.getStartDate());
        cv.put("duration_days", med.getTotalDurationDays());
        cv.put("created_at", System.currentTimeMillis());

        long medId = db.insert("medications", null, cv);
        if (medId != -1 && med.getPhases() != null) {
            for (MedPhase phase : med.getPhases()) {
                ContentValues pcv = new ContentValues();
                pcv.put("med_id", medId);
                pcv.put("phase_order", phase.getPhaseOrder());
                pcv.put("frequency", phase.getFrequency());
                pcv.put("duration_days", phase.getDurationDays());
                pcv.put("dose_times", phase.getDoseTimesString());
                db.insert("med_phases", null, pcv);
            }
        }
        return medId;
    }

    public void updateMedication(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("name", med.getName());
        cv.put("eye", med.getEye());
        cv.put("is_tapering", med.isTapering() ? 1 : 0);
        cv.put("start_date", med.getStartDate());
        cv.put("duration_days", med.getTotalDurationDays());

        db.update("medications", cv, "id = ?", new String[]{String.valueOf(med.getId())});
        db.delete("med_phases", "med_id = ?", new String[]{String.valueOf(med.getId())});

        if (med.getPhases() != null) {
            for (MedPhase phase : med.getPhases()) {
                ContentValues pcv = new ContentValues();
                pcv.put("med_id", med.getId());
                pcv.put("phase_order", phase.getPhaseOrder());
                pcv.put("frequency", phase.getFrequency());
                pcv.put("duration_days", phase.getDurationDays());
                pcv.put("dose_times", phase.getDoseTimesString());
                db.insert("med_phases", null, pcv);
            }
        }
    }

    public void deleteMedication(long medId) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete("med_phases", "med_id = ?", new String[]{String.valueOf(medId)});
        db.delete("daily_logs", "med_id = ?", new String[]{String.valueOf(medId)});
        db.delete("medications", "id = ?", new String[]{String.valueOf(medId)});
    }

    public List<Medication> getAllMedications() {
        return getMedicationsForEye("ALL");
    }

    public List<Medication> getMedicationsForEye(String eye) {
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor;
        if ("ALL".equalsIgnoreCase(eye)) {
            cursor = db.rawQuery("SELECT id, name, eye, is_tapering, start_date, duration_days FROM medications ORDER BY id DESC", null);
        } else {
            cursor = db.rawQuery("SELECT id, name, eye, is_tapering, start_date, duration_days FROM medications WHERE UPPER(eye) = ? OR UPPER(eye) = 'BOTH' ORDER BY id DESC", new String[]{eye.toUpperCase()});
        }
        if (cursor != null) {
            while (cursor.moveToNext()) {
                Medication med = new Medication();
                med.setId(cursor.getLong(0));
                med.setName(cursor.getString(1));
                med.setEye(cursor.getString(2));
                med.setTapering(cursor.getInt(3) == 1);
                med.setStartDate(cursor.getString(4));
                med.setTotalDurationDays(cursor.getInt(5));
                med.setPhases(getPhasesForMedication(med.getId()));
                list.add(med);
            }
            cursor.close();
        }
        return list;
    }

    public List<MedPhase> getPhasesForMedication(long medId) {
        List<MedPhase> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.rawQuery("SELECT id, med_id, phase_order, frequency, duration_days, dose_times FROM med_phases WHERE med_id = ? ORDER BY phase_order ASC", new String[]{String.valueOf(medId)});
        if (cursor != null) {
            while (cursor.moveToNext()) {
                MedPhase p = new MedPhase();
                p.setId(cursor.getLong(0));
                p.setMedicationId(cursor.getLong(1));
                p.setPhaseOrder(cursor.getInt(2));
                p.setFrequency(cursor.getInt(3));
                p.setDurationDays(cursor.getInt(4));
                p.setDoseTimesString(cursor.getString(5));
                list.add(p);
            }
            cursor.close();
        }
        return list;
    }

    public void markDoseTaken(long medId, String date, int scheduledMinute, int doseIndex) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("med_id", medId);
        cv.put("date", date);
        cv.put("scheduled_minute", scheduledMinute);
        cv.put("staggered_minute", scheduledMinute);
        cv.put("dose_index", doseIndex);
        cv.put("status", DailyReminderItem.STATUS_TAKEN);
        cv.put("taken_timestamp", System.currentTimeMillis());

        db.delete("daily_logs", "med_id = ? AND date = ? AND scheduled_minute = ? AND dose_index = ?",
                new String[]{String.valueOf(medId), date, String.valueOf(scheduledMinute), String.valueOf(doseIndex)});
        db.insert("daily_logs", null, cv);
    }

    public void markDoseTaken(long medId, String eye, String date, int scheduledMinute, int doseIndex, String timeStr) {
        markDoseTaken(medId, date, scheduledMinute, doseIndex);
    }

    public void undoDoseTaken(long medId, String date, int scheduledMinute, int doseIndex) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete("daily_logs", "med_id = ? AND date = ? AND scheduled_minute = ? AND dose_index = ?",
                new String[]{String.valueOf(medId), date, String.valueOf(scheduledMinute), String.valueOf(doseIndex)});
    }

    public List<DailyReminderItem> getDailySchedule(String date) {
        return getDailyScheduleForEye(date, "ALL");
    }

    public List<DailyReminderItem> getDailyScheduleForEye(String date, String eyeFilter) {
        List<DailyReminderItem> items = new ArrayList<>();
        List<Medication> allMeds = getAllMedications();
        int staggerDelay = getStaggerDelayMinutes();
        int currentMinute = DateUtils.getCurrentMinuteOfDay();

        for (Medication med : allMeds) {
            if (!"ALL".equalsIgnoreCase(eyeFilter) && !med.getEye().equalsIgnoreCase(eyeFilter)) {
                continue;
            }

            int dayOffset = DateUtils.daysBetween(med.getStartDate(), date);
            if (dayOffset < 0 || dayOffset >= med.getTotalDurationDays()) {
                continue;
            }

            int currentDay = dayOffset + 1;
            MedPhase activePhase = null;
            int daysAccum = 0;
            for (MedPhase p : med.getPhases()) {
                if (dayOffset >= daysAccum && dayOffset < (daysAccum + p.getDurationDays())) {
                    activePhase = p;
                    break;
                }
                daysAccum += p.getDurationDays();
            }

            if (activePhase == null && !med.getPhases().isEmpty()) {
                activePhase = med.getPhases().get(0);
            }

            if (activePhase != null) {
                List<Integer> times = activePhase.getDoseTimesList();
                for (int i = 0; i < times.size(); i++) {
                    int scheduledMin = times.get(i);
                    DailyReminderItem item = new DailyReminderItem();
                    item.setMedicationId(med.getId());
                    item.setMedicationName(med.getName());
                    item.setEye(med.getEye());
                    item.setDateStr(date);
                    item.setScheduledMinute(scheduledMin);
                    item.setStaggeredMinute(scheduledMin);
                    item.setDoseIndex(i + 1);
                    item.setTotalDosesForDay(times.size());
                    item.setCurrentDay(currentDay);
                    item.setTotalDays(med.getTotalDurationDays());
                    item.setPhaseOrder(activePhase.getPhaseOrder());

                    checkLoggedStatus(item, date, currentMinute);
                    items.add(item);
                }
            }
        }

        applyAntiWashoutStaggering(items, staggerDelay);

        Collections.sort(items, new Comparator<DailyReminderItem>() {
            @Override
            public int compare(DailyReminderItem o1, DailyReminderItem o2) {
                return Integer.compare(o1.getStaggeredMinute(), o2.getStaggeredMinute());
            }
        });

        return items;
    }

    private void checkLoggedStatus(DailyReminderItem item, String date, int currentMinute) {
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.rawQuery("SELECT id, status, taken_timestamp FROM daily_logs WHERE med_id = ? AND date = ? AND scheduled_minute = ? AND dose_index = ?",
                new String[]{String.valueOf(item.getMedicationId()), date, String.valueOf(item.getScheduledMinute()), String.valueOf(item.getDoseIndex())});
        if (cursor != null) {
            if (cursor.moveToFirst()) {
                item.setLogId(cursor.getLong(0));
                item.setStatus(cursor.getString(1));
                item.setTakenTimestamp(cursor.getLong(2));
            } else {
                if (currentMinute > (item.getScheduledMinute() + 60)) {
                    item.setStatus(DailyReminderItem.STATUS_MISSED);
                } else {
                    item.setStatus(DailyReminderItem.STATUS_UPCOMING);
                }
            }
            cursor.close();
        }
    }

    private void applyAntiWashoutStaggering(List<DailyReminderItem> items, int staggerDelay) {
        Map<String, List<DailyReminderItem>> eyeMinMap = new HashMap<>();
        for (DailyReminderItem item : items) {
            String key = item.getEye().toUpperCase() + "_" + item.getScheduledMinute();
            if (!eyeMinMap.containsKey(key)) {
                eyeMinMap.put(key, new ArrayList<DailyReminderItem>());
            }
            eyeMinMap.get(key).add(item);
        }

        for (List<DailyReminderItem> group : eyeMinMap.values()) {
            if (group.size() > 1) {
                for (int i = 0; i < group.size(); i++) {
                    DailyReminderItem item = group.get(i);
                    item.setStaggeredMinute(item.getScheduledMinute() + (i * staggerDelay));
                }
            }
        }
    }
}
EOF

# ========================================================
# 6. AlarmSoundService.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/AlarmSoundService.java
package com.example.eyedropreminder;

import android.content.Context;
import android.media.AudioAttributes;
import android.media.AudioManager;
import android.media.Ringtone;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.PowerManager;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.util.Log;

public class AlarmSoundService {
    private static final String TAG = "AlarmSoundService";
    private static Ringtone sRingtone;
    private static Vibrator sVibrator;
    private static PowerManager.WakeLock sWakeLock;

    public static synchronized void acquireWakeLock(Context context) {
        if (sWakeLock == null) {
            PowerManager pm = (PowerManager) context.getSystemService(Context.POWER_SERVICE);
            if (pm != null) {
                sWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "EyeDropReminder:AlarmWakeLock");
            }
        }
        if (sWakeLock != null && !sWakeLock.isHeld()) {
            sWakeLock.acquire(60 * 1000L);
        }
    }

    public static synchronized void releaseWakeLock() {
        if (sWakeLock != null && sWakeLock.isHeld()) {
            try {
                sWakeLock.release();
            } catch (Exception ignored) {}
        }
    }

    public static synchronized void playRingtone(Context context, String medName, String eye) {
        acquireWakeLock(context);
        stopRinging(context);

        try {
            Uri alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (alarmUri == null) {
                alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
            }
            if (alarmUri == null) {
                alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE);
            }

            sRingtone = RingtoneManager.getRingtone(context.getApplicationContext(), alarmUri);
            if (sRingtone != null) {
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.LOLLIPOP) {
                    AudioAttributes attrs = new AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .setLegacyStreamType(AudioManager.STREAM_ALARM)
                            .build();
                    sRingtone.setAudioAttributes(attrs);
                } else {
                    sRingtone.setStreamType(AudioManager.STREAM_ALARM);
                }
                sRingtone.play();
            }

            long[] pattern = {0, 600, 300, 600, 1000};
            sVibrator = (Vibrator) context.getSystemService(Context.VIBRATOR_SERVICE);
            if (sVibrator != null && sVibrator.hasVibrator()) {
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                    sVibrator.vibrate(VibrationEffect.createWaveform(pattern, -1));
                } else {
                    sVibrator.vibrate(pattern, -1);
                }
            }
        } catch (Exception e) {
            Log.e(TAG, "Error playing alarm audio/vibration", e);
        }
    }

    public static synchronized void stopRinging(Context context) {
        try {
            if (sRingtone != null && sRingtone.isPlaying()) {
                sRingtone.stop();
                sRingtone = null;
            }
            if (sVibrator != null) {
                sVibrator.cancel();
                sVibrator = null;
            }
        } catch (Exception e) {
            Log.e(TAG, "Error stopping ringtone", e);
        } finally {
            releaseWakeLock();
        }
    }
}
EOF

# ========================================================
# 7. AlarmReceiver.java
# ========================================================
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
import android.os.Build;
import android.util.Log;

import androidx.core.app.NotificationCompat;
import androidx.core.app.NotificationManagerCompat;

import java.util.Calendar;
import java.util.List;

public class AlarmReceiver extends BroadcastReceiver {
    private static final String TAG = "AlarmReceiver";
    public static final String CHANNEL_ID = "eyedrop_alarm_channel_high";

    public static final String ACTION_ALARM_TRIGGER = "com.example.eyedropreminder.ACTION_ALARM_TRIGGER";
    public static final String EXTRA_MED_ID = "EXTRA_MED_ID";
    public static final String EXTRA_MED_NAME = "EXTRA_MED_NAME";
    public static final String EXTRA_EYE = "EXTRA_EYE";
    public static final String EXTRA_SCHEDULED_MIN = "EXTRA_SCHEDULED_MIN";
    public static final String EXTRA_STAGGERED_MIN = "EXTRA_STAGGERED_MIN";
    public static final String EXTRA_DOSE_INDEX = "EXTRA_DOSE_INDEX";
    public static final String EXTRA_DAY_INDEX = "EXTRA_DAY_INDEX";
    public static final String EXTRA_TOTAL_DAYS = "EXTRA_TOTAL_DAYS";
    public static final String EXTRA_NOTIF_ID = "EXTRA_NOTIF_ID";

    public static int generateNotificationId(String eye, long medId, int minute, int doseIndex) {
        int eyePrefix = "RIGHT".equalsIgnoreCase(eye) ? 200000 : 100000;
        int medPart = (int) ((medId % 100) * 1000);
        int minPart = (minute % 1440) * 10;
        return eyePrefix + medPart + minPart + (doseIndex % 10);
    }

    @Override
    public void onReceive(Context context, Intent intent) {
        long medId = intent.getLongExtra(EXTRA_MED_ID, 0);
        String medName = intent.getStringExtra(EXTRA_MED_NAME);
        String eye = intent.getStringExtra(EXTRA_EYE);
        int scheduledMin = intent.getIntExtra(EXTRA_SCHEDULED_MIN, 0);
        int staggeredMin = intent.getIntExtra(EXTRA_STAGGERED_MIN, scheduledMin);
        int doseIndex = intent.getIntExtra(EXTRA_DOSE_INDEX, 1);
        int dayIndex = intent.getIntExtra(EXTRA_DAY_INDEX, 1);
        int totalDays = intent.getIntExtra(EXTRA_TOTAL_DAYS, 1);

        if (medName == null) medName = "Eye Drop";
        if (eye == null) eye = "EYE";

        int notifId = generateNotificationId(eye, medId, staggeredMin, doseIndex);

        AlarmSoundService.playRingtone(context, medName, eye);
        createNotificationChannel(context);

        Intent openAppIntent = new Intent(context, MainActivity.class);
        openAppIntent.setAction("ACTION_VIEW_DROP_" + notifId);
        openAppIntent.putExtra(EXTRA_EYE, eye);
        openAppIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent contentPi = PendingIntent.getActivity(
                context, notifId, openAppIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        Intent takenIntent = new Intent(context, NotificationActionReceiver.class);
        takenIntent.setAction(NotificationActionReceiver.ACTION_MARK_TAKEN);
        takenIntent.putExtra(EXTRA_MED_ID, medId);
        takenIntent.putExtra(EXTRA_EYE, eye);
        takenIntent.putExtra(EXTRA_SCHEDULED_MIN, scheduledMin);
        takenIntent.putExtra(EXTRA_DOSE_INDEX, doseIndex);
        takenIntent.putExtra(EXTRA_NOTIF_ID, notifId);
        PendingIntent takenPi = PendingIntent.getBroadcast(
                context, (notifId * 7) + 1, takenIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        Intent silenceIntent = new Intent(context, NotificationActionReceiver.class);
        silenceIntent.setAction(NotificationActionReceiver.ACTION_SILENCE);
        silenceIntent.putExtra(EXTRA_NOTIF_ID, notifId);
        PendingIntent silencePi = PendingIntent.getBroadcast(
                context, (notifId * 7) + 2, silenceIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        Intent dismissIntent = new Intent(context, NotificationActionReceiver.class);
        dismissIntent.setAction(NotificationActionReceiver.ACTION_DISMISS);
        dismissIntent.putExtra(EXTRA_NOTIF_ID, notifId);
        PendingIntent dismissPi = PendingIntent.getBroadcast(
                context, (notifId * 7) + 3, dismissIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        int color = "RIGHT".equalsIgnoreCase(eye) ? Color.parseColor("#2E7D32") : Color.parseColor("#D81B60");
        String timeStr = DateUtils.minuteToTimeString(staggeredMin);

        NotificationCompat.Builder builder = new NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.ic_dialog_info)
                .setContentTitle("👁 " + eye.toUpperCase() + " EYE: Time for " + medName)
                .setContentText("Dose " + doseIndex + " • Day " + dayIndex + " of " + totalDays + " (" + timeStr + ")")
                .setColor(color)
                .setColorized(true)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setAutoCancel(true)
                .setContentIntent(contentPi)
                .setDeleteIntent(dismissPi)
                .addAction(android.R.drawable.checkbox_on_background, "✓ MARK AS TAKEN", takenPi)
                .addAction(android.R.drawable.ic_lock_silent_mode, "🔕 SILENCE", silencePi);

        try {
            NotificationManagerCompat.from(context).notify(notifId, builder.build());
        } catch (SecurityException se) {
            Log.e(TAG, "Notification permission missing", se);
        }
    }

    private static void createNotificationChannel(Context context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm != null && nm.getNotificationChannel(CHANNEL_ID) == null) {
                NotificationChannel channel = new NotificationChannel(
                        CHANNEL_ID,
                        "Eye Drop Alarms",
                        NotificationManager.IMPORTANCE_HIGH
                );
                channel.setDescription("Critical alerts for cataract recovery eye drop schedule");
                channel.enableLights(true);
                channel.setLightColor(Color.MAGENTA);
                channel.enableVibration(true);
                channel.setBypassDnd(true);
                channel.setLockscreenVisibility(android.app.Notification.VISIBILITY_PUBLIC);
                nm.createNotificationChannel(channel);
            }
        }
    }

    public static void scheduleAllAlarms(Context context) {
        DatabaseHelper db = DatabaseHelper.getInstance(context);
        AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;

        createNotificationChannel(context);

        String today = DateUtils.getTodayDateString();
        String tomorrow = DateUtils.addDays(today, 1);
        int currentMin = DateUtils.getCurrentMinuteOfDay();

        scheduleDayAlarms(context, am, db, today, currentMin);
        scheduleDayAlarms(context, am, db, tomorrow, -1);
    }

    private static void scheduleDayAlarms(Context context, AlarmManager am, DatabaseHelper db, String dateIso, int minFilter) {
        List<DailyReminderItem> items = db.getDailySchedule(dateIso);
        for (DailyReminderItem item : items) {
            if (item.isTaken()) continue;
            if (minFilter >= 0 && item.getStaggeredMinute() <= minFilter) continue;

            Calendar cal = Calendar.getInstance();
            try {
                java.text.SimpleDateFormat sdf = new java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US);
                java.util.Date d = sdf.parse(dateIso);
                if (d != null) cal.setTime(d);
            } catch (Exception ignored) {}

            cal.set(Calendar.HOUR_OF_DAY, item.getStaggeredMinute() / 60);
            cal.set(Calendar.MINUTE, item.getStaggeredMinute() % 60);
            cal.set(Calendar.SECOND, 0);
            cal.set(Calendar.MILLISECOND, 0);

            long triggerAt = cal.getTimeInMillis();
            if (triggerAt <= System.currentTimeMillis()) continue;

            int notifId = generateNotificationId(item.getEye(), item.getMedicationId(), item.getStaggeredMinute(), item.getDoseIndex());

            Intent intent = new Intent(context, AlarmReceiver.class);
            intent.setAction(ACTION_ALARM_TRIGGER);
            intent.putExtra(EXTRA_MED_ID, item.getMedicationId());
            intent.putExtra(EXTRA_MED_NAME, item.getMedicationName());
            intent.putExtra(EXTRA_EYE, item.getEye());
            intent.putExtra(EXTRA_SCHEDULED_MIN, item.getScheduledMinute());
            intent.putExtra(EXTRA_STAGGERED_MIN, item.getStaggeredMinute());
            intent.putExtra(EXTRA_DOSE_INDEX, item.getDoseIndex());
            intent.putExtra(EXTRA_DAY_INDEX, item.getCurrentDay());
            intent.putExtra(EXTRA_TOTAL_DAYS, item.getTotalDays());

            PendingIntent pi = PendingIntent.getBroadcast(
                    context, notifId, intent,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

            Intent showIntent = new Intent(context, MainActivity.class);
            PendingIntent showPi = PendingIntent.getActivity(
                    context, notifId + 500000, showIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                am.setAlarmClock(new AlarmManager.AlarmClockInfo(triggerAt, showPi), pi);
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
                am.setExact(AlarmManager.RTC_WAKEUP, triggerAt, pi);
            } else {
                am.set(AlarmManager.RTC_WAKEUP, triggerAt, pi);
            }
        }
    }
}
EOF

# ========================================================
# 8. NotificationActionReceiver.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/NotificationActionReceiver.java
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

import androidx.core.app.NotificationManagerCompat;

public class NotificationActionReceiver extends BroadcastReceiver {
    public static final String ACTION_MARK_TAKEN = "com.example.eyedropreminder.ACTION_MARK_TAKEN";
    public static final String ACTION_SILENCE = "com.example.eyedropreminder.ACTION_SILENCE";
    public static final String ACTION_DISMISS = "com.example.eyedropreminder.ACTION_DISMISS";

    @Override
    public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        int notifId = intent.getIntExtra(AlarmReceiver.EXTRA_NOTIF_ID, 0);

        AlarmSoundService.stopRinging(context);

        if (ACTION_MARK_TAKEN.equals(action)) {
            long medId = intent.getLongExtra(AlarmReceiver.EXTRA_MED_ID, 0);
            int scheduledMin = intent.getIntExtra(AlarmReceiver.EXTRA_SCHEDULED_MIN, 0);
            int doseIndex = intent.getIntExtra(AlarmReceiver.EXTRA_DOSE_INDEX, 1);
            String today = DateUtils.getTodayDateString();

            DatabaseHelper.getInstance(context).markDoseTaken(medId, today, scheduledMin, doseIndex);
            NotificationManagerCompat.from(context).cancel(notifId);
            AlarmReceiver.scheduleAllAlarms(context);

        } else if (ACTION_SILENCE.equals(action)) {
            // Audio already stopped
        } else if (ACTION_DISMISS.equals(action)) {
            NotificationManagerCompat.from(context).cancel(notifId);
        }
    }
}
EOF

# ========================================================
# 9. BootReceiver.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/BootReceiver.java
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class BootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        if (Intent.ACTION_BOOT_COMPLETED.equals(action)
                || Intent.ACTION_MY_PACKAGE_REPLACED.equals(action)
                || Intent.ACTION_TIME_CHANGED.equals(action)
                || Intent.ACTION_TIMEZONE_CHANGED.equals(action)) {
            AlarmReceiver.scheduleAllAlarms(context);
        }
    }
}
EOF

echo "========================================================"
echo " Part 2 Setup Complete! Data Models & Alarms Created.  "
echo "========================================================"