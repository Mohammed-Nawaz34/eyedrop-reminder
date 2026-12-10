#!/usr/bin/env bash
set -e

echo "========================================================"
echo " Setting up Eye Drop Reminder - Part 1: Project & Config"
echo "========================================================"

mkdir -p app/src/main/res/values
mkdir -p app/src/main/res/drawable
mkdir -p app/src/main/res/mipmap-hdpi
mkdir -p app/src/main/res/mipmap-mdpi
mkdir -p app/src/main/res/mipmap-xhdpi
mkdir -p app/src/main/res/mipmap-xxhdpi
mkdir -p app/src/main/res/mipmap-xxxhdpi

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

# 2. root build.gradle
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
        minSdk 24
        targetSdk 34
        versionCode 1
        versionName "1.0"
    }

    signingConfigs {
        release {
            storeFile file("release.keystore")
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
    implementation 'com.google.android.material:material:1.11.0'
    implementation 'androidx.constraintlayout:constraintlayout:2.1.4'
    implementation 'androidx.cardview:cardview:1.0.0'
    implementation 'androidx.core:core:1.12.0'
}
EOF

# 4. AndroidManifest.xml
cat << 'EOF' > app/src/main/AndroidManifest.xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="com.example.eyedropreminder">

    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    <uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
    <uses-permission android:name="android.permission.USE_EXACT_ALARM" />
    <uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT" />
    <uses-permission android:name="android.permission.VIBRATE" />
    <uses-permission android:name="android.permission.WAKE_LOCK" />
    <uses-permission android:name="android.permission.RECEIVE_BOOT_COMPLETED" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK" />
    <uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS" />

    <application
        android:allowBackup="true"
        android:icon="@mipmap/ic_launcher"
        android:label="Eye Drop Recovery"
        android:roundIcon="@mipmap/ic_launcher"
        android:supportsRtl="true"
        android:theme="@style/Theme.EyeDropReminder">

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:launchMode="singleTop">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>

        <service
            android:name=".AlarmSoundService"
            android:exported="false"
            android:foregroundServiceType="mediaPlayback" />

        <receiver
            android:name=".AlarmReceiver"
            android:exported="false" />

        <receiver
            android:name=".NotificationActionReceiver"
            android:exported="false">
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
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="android.intent.action.TIME_SET" />
                <action android:name="android.intent.action.TIMEZONE_CHANGED" />
            </intent-filter>
        </receiver>

    </application>
</manifest>
EOF

# 5. styles.xml & colors.xml
cat << 'EOF' > app/src/main/res/values/styles.xml
<resources>
    <style name="Theme.EyeDropReminder" parent="Theme.MaterialComponents.DayNight.NoActionBar">
        <item name="colorPrimary">#1565C0</item>
        <item name="colorPrimaryVariant">#0D47A1</item>
        <item name="colorOnPrimary">#FFFFFF</item>
        <item name="colorSecondary">#D81B60</item>
        <item name="colorSecondaryVariant">#AD1457</item>
        <item name="colorOnSecondary">#FFFFFF</item>
    </style>
</resources>
EOF

cat << 'EOF' > app/src/main/res/values/colors.xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="primary">#1565C0</color>
    <color name="pink_left">#D81B60</color>
    <color name="green_right">#2E7D32</color>
    <color name="white">#FFFFFF</color>
</resources>
EOF

echo "========================================================"
echo " Part 1 Setup Complete! Gradle & Manifest Synchronized. "
echo "========================================================"
```

---

### Step 2: Update `.github/workflows/setup_data_and_alarms.sh`

Open `.github/workflows/setup_data_and_alarms.sh` on GitHub, click the ✏️ pencil icon, **select all and delete**, then paste this exact script:

```bash
#!/usr/bin/env bash
set -e

echo "========================================================"
echo " Setting up Eye Drop Reminder - Part 2: Data & Alarms   "
echo "========================================================"

PACKAGE_DIR="app/src/main/java/com/example/eyedropreminder"
mkdir -p "$PACKAGE_DIR"

if [ -f app/build.gradle ] && ! grep -q "androidx.core:core" app/build.gradle; then
    sed -i "/dependencies {/a \    implementation 'androidx.core:core:1.12.0'" app/build.gradle
fi

# -------------------------------------------------------------
# 1. DateUtils.java
# -------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/DateUtils.java"
package com.example.eyedropreminder;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.Calendar;
import java.util.Date;
import java.util.Locale;

public class DateUtils {
    private static final SimpleDateFormat DB_DATE_FORMAT = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
    private static final SimpleDateFormat DISPLAY_DATE_FORMAT = new SimpleDateFormat("MMM dd, yyyy", Locale.US);
    private static final SimpleDateFormat TIME_FORMAT = new SimpleDateFormat("hh:mm a", Locale.US);

    public static synchronized String getTodayDateString() {
        return DB_DATE_FORMAT.format(new Date());
    }

    public static synchronized String formatDisplayDate(String yyyyMmDd) {
        if (yyyyMmDd == null || yyyyMmDd.trim().isEmpty()) return "";
        try {
            Date d = DB_DATE_FORMAT.parse(yyyyMmDd.trim());
            return d != null ? DISPLAY_DATE_FORMAT.format(d) : yyyyMmDd;
        } catch (ParseException e) {
            return yyyyMmDd;
        }
    }

    public static synchronized Date parseDate(String yyyyMmDd) {
        if (yyyyMmDd == null || yyyyMmDd.trim().isEmpty()) return new Date();
        try {
            Date d = DB_DATE_FORMAT.parse(yyyyMmDd.trim());
            return d != null ? d : new Date();
        } catch (ParseException e) {
            return new Date();
        }
    }

    public static synchronized String formatDate(Date date) {
        if (date == null) return getTodayDateString();
        return DB_DATE_FORMAT.format(date);
    }

    public static synchronized String addDays(String yyyyMmDd, int days) {
        try {
            Date d = DB_DATE_FORMAT.parse(yyyyMmDd.trim());
            Calendar cal = Calendar.getInstance();
            if (d != null) cal.setTime(d);
            cal.add(Calendar.DAY_OF_YEAR, days);
            return DB_DATE_FORMAT.format(cal.getTime());
        } catch (Exception e) {
            return yyyyMmDd;
        }
    }

    public static synchronized int daysBetween(String startYyyyMmDd, String endYyyyMmDd) {
        try {
            Date d1 = DB_DATE_FORMAT.parse(startYyyyMmDd.trim());
            Date d2 = DB_DATE_FORMAT.parse(endYyyyMmDd.trim());
            if (d1 == null || d2 == null) return 0;
            long diff = d2.getTime() - d1.getTime();
            return (int) (diff / (1000 * 60 * 60 * 24));
        } catch (Exception e) {
            return 0;
        }
    }

    public static String formatDisplayTime(int totalMinutes) {
        int minutesInDay = (totalMinutes % 1440 + 1440) % 1440;
        int hours = minutesInDay / 60;
        int mins = minutesInDay % 60;
        Calendar cal = Calendar.getInstance();
        cal.set(Calendar.HOUR_OF_DAY, hours);
        cal.set(Calendar.MINUTE, mins);
        return TIME_FORMAT.format(cal.getTime());
    }

    public static int getCurrentMinuteOfDay() {
        Calendar cal = Calendar.getInstance();
        return cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE);
    }
}
EOF

# -------------------------------------------------------------
# 2. MedPhase.java
# -------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/MedPhase.java"
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public class MedPhase {
    private long id;
    private long medicationId;
    private int phaseOrder;
    private int dropsPerDay;
    private int durationDays;
    private List<Integer> timeList = new ArrayList<>();

    public MedPhase() {}

    public MedPhase(int phaseOrder, int dropsPerDay, int durationDays, List<Integer> timeList) {
        this.phaseOrder = phaseOrder;
        this.dropsPerDay = dropsPerDay;
        this.durationDays = durationDays;
        this.timeList = (timeList != null) ? new ArrayList<>(timeList) : new ArrayList<Integer>();
    }

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public long getMedicationId() { return medicationId; }
    public void setMedicationId(long medicationId) { this.medicationId = medicationId; }

    public int getPhaseOrder() { return phaseOrder; }
    public void setPhaseOrder(int phaseOrder) { this.phaseOrder = phaseOrder; }

    public int getDropsPerDay() { return dropsPerDay; }
    public void setDropsPerDay(int dropsPerDay) { this.dropsPerDay = dropsPerDay; }

    public int getDurationDays() { return durationDays; }
    public void setDurationDays(int durationDays) { this.durationDays = durationDays; }

    public List<Integer> getTimeList() {
        if (timeList == null) timeList = new ArrayList<>();
        return timeList;
    }

    public void setTimeList(List<Integer> list) {
        this.timeList = (list != null) ? new ArrayList<>(list) : new ArrayList<Integer>();
        Collections.sort(this.timeList);
    }

    public String getTimeListCsv() {
        if (timeList == null || timeList.isEmpty()) return "";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < timeList.size(); i++) {
            sb.append(timeList.get(i));
            if (i < timeList.size() - 1) sb.append(",");
        }
        return sb.toString();
    }

    public void setTimeListCsv(String csv) {
        timeList = new ArrayList<>();
        if (csv == null || csv.trim().isEmpty()) return;
        String[] parts = csv.split(",");
        for (String p : parts) {
            try {
                timeList.add(Integer.parseInt(p.trim()));
            } catch (NumberFormatException ignored) {}
        }
        Collections.sort(timeList);
    }
}
EOF

# -------------------------------------------------------------
# 3. Medication.java
# -------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/Medication.java"
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public class Medication {
    private long id;
    private String name;
    private String eye;
    private String type;
    private String startDate;
    private int durationDays;
    private int dropsPerDay;
    private List<Integer> timeList = new ArrayList<>();
    private List<MedPhase> phases = new ArrayList<>();

    public Medication() {}

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getEye() { return eye != null ? eye : "LEFT"; }
    public void setEye(String eye) { this.eye = eye; }

    public String getType() { return type != null ? type : "FIXED"; }
    public void setType(String type) { this.type = type; }

    public String getStartDate() { return startDate != null ? startDate : DateUtils.getTodayDateString(); }
    public void setStartDate(String startDate) { this.startDate = startDate; }

    public int getDurationDays() { return durationDays > 0 ? durationDays : 14; }
    public void setDurationDays(int durationDays) { this.durationDays = durationDays; }

    public int getDropsPerDay() { return dropsPerDay > 0 ? dropsPerDay : 1; }
    public void setDropsPerDay(int dropsPerDay) { this.dropsPerDay = dropsPerDay; }

    public List<Integer> getTimeList() {
        if (timeList == null) timeList = new ArrayList<>();
        return timeList;
    }

    public void setTimeList(List<Integer> list) {
        this.timeList = (list != null) ? new ArrayList<>(list) : new ArrayList<Integer>();
        Collections.sort(this.timeList);
    }

    public String getTimeListCsv() {
        if (timeList == null || timeList.isEmpty()) return "";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < timeList.size(); i++) {
            sb.append(timeList.get(i));
            if (i < timeList.size() - 1) sb.append(",");
        }
        return sb.toString();
    }

    public void setTimeListCsv(String csv) {
        timeList = new ArrayList<>();
        if (csv == null || csv.trim().isEmpty()) return;
        String[] parts = csv.split(",");
        for (String p : parts) {
            try {
                timeList.add(Integer.parseInt(p.trim()));
            } catch (NumberFormatException ignored) {}
        }
        Collections.sort(timeList);
    }

    public List<MedPhase> getPhases() {
        if (phases == null) phases = new ArrayList<>();
        return phases;
    }

    public void setPhases(List<MedPhase> phases) {
        this.phases = (phases != null) ? new ArrayList<>(phases) : new ArrayList<MedPhase>();
    }

    public int getTotalDurationDays() {
        if ("TAPERING".equalsIgnoreCase(type) && phases != null && !phases.isEmpty()) {
            int sum = 0;
            for (MedPhase p : phases) sum += p.getDurationDays();
            return sum > 0 ? sum : 1;
        }
        return getDurationDays();
    }

    public String getEndDate() {
        int totalDays = getTotalDurationDays();
        return DateUtils.addDays(getStartDate(), totalDays - 1);
    }

    public boolean isActiveOn(String date) {
        int diff = DateUtils.daysBetween(getStartDate(), date);
        return diff >= 0 && diff < getTotalDurationDays();
    }

    public boolean isCompleted(String date) {
        int diff = DateUtils.daysBetween(getStartDate(), date);
        return diff >= getTotalDurationDays();
    }

    public int getTodayDayNumber(String date) {
        int diff = DateUtils.daysBetween(getStartDate(), date);
        if (diff < 0) return 0;
        return diff + 1;
    }

    public MedPhase getCurrentPhase(String date) {
        if (!"TAPERING".equalsIgnoreCase(type) || phases == null || phases.isEmpty()) return null;
        int dayIndex = DateUtils.daysBetween(getStartDate(), date);
        if (dayIndex < 0) return null;
        int accumulated = 0;
        for (MedPhase phase : phases) {
            accumulated += phase.getDurationDays();
            if (dayIndex < accumulated) {
                return phase;
            }
        }
        return null;
    }

    public int getCurrentPhaseIndex(String date) {
        if (!"TAPERING".equalsIgnoreCase(type) || phases == null || phases.isEmpty()) return 1;
        int dayIndex = DateUtils.daysBetween(getStartDate(), date);
        if (dayIndex < 0) return 1;
        int accumulated = 0;
        for (int i = 0; i < phases.size(); i++) {
            accumulated += phases.get(i).getDurationDays();
            if (dayIndex < accumulated) {
                return i + 1;
            }
        }
        return phases.size();
    }

    public int getTotalPhases() {
        return (phases != null && !phases.isEmpty()) ? phases.size() : 1;
    }
}
EOF

# -------------------------------------------------------------
# 4. DailyReminderItem.java
# -------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/DailyReminderItem.java"
package com.example.eyedropreminder;

public class DailyReminderItem implements Comparable<DailyReminderItem> {
    private long medicationId;
    private long phaseId;
    private String medicationName;
    private String eye;
    private int scheduledMinute;
    private int actualTriggerMinute;
    private int doseIndex;
    private int totalDoses;
    private int dayNumber;
    private int totalDays;
    private String status;
    private long logId;
    private long takenTimestamp;
    private int delayMinutes;
    private int phaseIndex;
    private int totalPhases;

    public DailyReminderItem() {}

    public long getMedicationId() { return medicationId; }
    public void setMedicationId(long medicationId) { this.medicationId = medicationId; }

    public long getPhaseId() { return phaseId; }
    public void setPhaseId(long phaseId) { this.phaseId = phaseId; }

    public String getMedicationName() { return medicationName; }
    public void setMedicationName(String medicationName) { this.medicationName = medicationName; }

    public String getEye() { return eye != null ? eye : "LEFT"; }
    public void setEye(String eye) { this.eye = eye; }

    public int getScheduledMinute() { return scheduledMinute; }
    public void setScheduledMinute(int scheduledMinute) { this.scheduledMinute = scheduledMinute; }

    public int getActualTriggerMinute() { return actualTriggerMinute; }
    public void setActualTriggerMinute(int actualTriggerMinute) { this.actualTriggerMinute = actualTriggerMinute; }

    public int getStaggeredMinute() { return actualTriggerMinute; }
    public void setStaggeredMinute(int min) { this.actualTriggerMinute = min; }

    public boolean isTaken() { return "TAKEN".equalsIgnoreCase(status); }
    public void setTaken(boolean taken) { this.status = taken ? "TAKEN" : "UPCOMING"; }
    public boolean isMissed() { return "MISSED".equalsIgnoreCase(status); }

    public int getDoseIndex() { return doseIndex; }
    public void setDoseIndex(int doseIndex) { this.doseIndex = doseIndex; }

    public int getTotalDoses() { return totalDoses; }
    public void setTotalDoses(int totalDoses) { this.totalDoses = totalDoses; }

    public int getDayNumber() { return dayNumber; }
    public void setDayNumber(int dayNumber) { this.dayNumber = dayNumber; }

    public int getTotalDays() { return totalDays; }
    public void setTotalDays(int totalDays) { this.totalDays = totalDays; }

    public String getStatus() { return status != null ? status : "UPCOMING"; }
    public void setStatus(String status) { this.status = status; }

    public long getLogId() { return logId; }
    public void setLogId(long logId) { this.logId = logId; }

    public long getTakenTimestamp() { return takenTimestamp; }
    public void setTakenTimestamp(long takenTimestamp) { this.takenTimestamp = takenTimestamp; }

    public int getDelayMinutes() { return delayMinutes; }
    public void setDelayMinutes(int delayMinutes) { this.delayMinutes = delayMinutes; }

    public int getPhaseIndex() { return phaseIndex; }
    public void setPhaseIndex(int phaseIndex) { this.phaseIndex = phaseIndex; }

    public int getTotalPhases() { return totalPhases; }
    public void setTotalPhases(int totalPhases) { this.totalPhases = totalPhases; }

    public String getFormattedScheduledTime() { return DateUtils.formatDisplayTime(scheduledMinute); }
    public String getFormattedStaggeredTime() { return DateUtils.formatDisplayTime(actualTriggerMinute); }
    public String getDoseProgressText() { return "Dose " + doseIndex + " of " + totalDoses; }
    public String getDayProgressText() { return "Day " + dayNumber + " of " + totalDays; }

    @Override
    public int compareTo(DailyReminderItem o) {
        if (this.actualTriggerMinute != o.actualTriggerMinute) {
            return Integer.compare(this.actualTriggerMinute, o.actualTriggerMinute);
        }
        return this.getEye().compareTo(o.getEye());
    }
}
EOF

# -------------------------------------------------------------
# 5. DatabaseHelper.java
# -------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/DatabaseHelper.java"
package com.example.eyedropreminder;

import android.content.ContentValues;
import android.content.Context;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.database.sqlite.SQLiteOpenHelper;

import java.util.ArrayList;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class DatabaseHelper extends SQLiteOpenHelper {
    private static final String DATABASE_NAME = "eyedrop_recovery_v3.db";
    private static final int DATABASE_VERSION = 3;

    private static DatabaseHelper instance;

    public static synchronized DatabaseHelper getInstance(Context context) {
        if (instance == null) {
            instance = new DatabaseHelper(context.getApplicationContext());
        }
        return instance;
    }

    private DatabaseHelper(Context context) {
        super(context, DATABASE_NAME, null, DATABASE_VERSION);
    }

    @Override
    public void onCreate(SQLiteDatabase db) {
        db.execSQL("CREATE TABLE medications (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                "name TEXT NOT NULL," +
                "eye TEXT NOT NULL," +
                "type TEXT NOT NULL," +
                "start_date TEXT NOT NULL," +
                "duration_days INTEGER," +
                "drops_per_day INTEGER," +
                "time_list_csv TEXT" +
                ")");

        db.execSQL("CREATE TABLE med_phases (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                "medication_id INTEGER NOT NULL," +
                "phase_order INTEGER NOT NULL," +
                "drops_per_day INTEGER NOT NULL," +
                "duration_days INTEGER NOT NULL," +
                "time_list_csv TEXT NOT NULL," +
                "FOREIGN KEY(medication_id) REFERENCES medications(id) ON DELETE CASCADE" +
                ")");

        db.execSQL("CREATE TABLE daily_logs (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                "medication_id INTEGER NOT NULL," +
                "date TEXT NOT NULL," +
                "dose_minute INTEGER NOT NULL," +
                "status TEXT NOT NULL," +
                "taken_timestamp INTEGER," +
                "UNIQUE(medication_id, date, dose_minute)" +
                ")");

        db.execSQL("CREATE TABLE app_settings (" +
                "key TEXT PRIMARY KEY," +
                "value TEXT NOT NULL" +
                ")");

        db.execSQL("INSERT OR IGNORE INTO app_settings (key, value) VALUES ('stagger_delay_minutes', '5')");
    }

    @Override
    public void onUpgrade(SQLiteDatabase db, int oldVersion, int newVersion) {
        db.execSQL("DROP TABLE IF EXISTS daily_logs");
        db.execSQL("DROP TABLE IF EXISTS med_phases");
        db.execSQL("DROP TABLE IF EXISTS medications");
        db.execSQL("DROP TABLE IF EXISTS app_settings");
        onCreate(db);
    }

    public int getStaggerDelayMinutes() {
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT value FROM app_settings WHERE key = 'stagger_delay_minutes'", null);
        int delay = 5;
        if (c != null && c.moveToFirst()) {
            try {
                delay = Integer.parseInt(c.getString(0));
            } catch (Exception ignored) {}
            c.close();
        }
        return delay > 0 ? delay : 5;
    }

    public void setStaggerDelayMinutes(int minutes) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("key", "stagger_delay_minutes");
        cv.put("value", String.valueOf(minutes));
        db.insertWithOnConflict("app_settings", null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public long insertMedication(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        db.beginTransaction();
        try {
            ContentValues cv = new ContentValues();
            cv.put("name", med.getName());
            cv.put("eye", med.getEye());
            cv.put("type", med.getType());
            cv.put("start_date", med.getStartDate());
            cv.put("duration_days", med.getDurationDays());
            cv.put("drops_per_day", med.getDropsPerDay());
            cv.put("time_list_csv", med.getTimeListCsv());

            long medId = db.insert("medications", null, cv);
            if (medId > 0 && "TAPERING".equalsIgnoreCase(med.getType()) && med.getPhases() != null) {
                for (int i = 0; i < med.getPhases().size(); i++) {
                    MedPhase phase = med.getPhases().get(i);
                    ContentValues pcv = new ContentValues();
                    pcv.put("medication_id", medId);
                    pcv.put("phase_order", i + 1);
                    pcv.put("drops_per_day", phase.getDropsPerDay());
                    pcv.put("duration_days", phase.getDurationDays());
                    pcv.put("time_list_csv", phase.getTimeListCsv());
                    db.insert("med_phases", null, pcv);
                }
            }
            db.setTransactionSuccessful();
            return medId;
        } finally {
            db.endTransaction();
        }
    }

    public int updateMedication(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        db.beginTransaction();
        try {
            ContentValues cv = new ContentValues();
            cv.put("name", med.getName());
            cv.put("eye", med.getEye());
            cv.put("type", med.getType());
            cv.put("start_date", med.getStartDate());
            cv.put("duration_days", med.getDurationDays());
            cv.put("drops_per_day", med.getDropsPerDay());
            cv.put("time_list_csv", med.getTimeListCsv());

            int rows = db.update("medications", cv, "id = ?", new String[]{String.valueOf(med.getId())});
            db.delete("med_phases", "medication_id = ?", new String[]{String.valueOf(med.getId())});

            if ("TAPERING".equalsIgnoreCase(med.getType()) && med.getPhases() != null) {
                for (int i = 0; i < med.getPhases().size(); i++) {
                    MedPhase phase = med.getPhases().get(i);
                    ContentValues pcv = new ContentValues();
                    pcv.put("medication_id", med.getId());
                    pcv.put("phase_order", i + 1);
                    pcv.put("drops_per_day", phase.getDropsPerDay());
                    pcv.put("duration_days", phase.getDurationDays());
                    pcv.put("time_list_csv", phase.getTimeListCsv());
                    db.insert("med_phases", null, pcv);
                }
            }
            db.setTransactionSuccessful();
            return rows;
        } finally {
            db.endTransaction();
        }
    }

    public int deleteMedication(long id) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete("daily_logs", "medication_id = ?", new String[]{String.valueOf(id)});
        db.delete("med_phases", "medication_id = ?", new String[]{String.valueOf(id)});
        return db.delete("medications", "id = ?", new String[]{String.valueOf(id)});
    }

    public Medication getMedication(long id) {
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT * FROM medications WHERE id = ?", new String[]{String.valueOf(id)});
        if (c != null && c.moveToFirst()) {
            Medication med = cursorToMedication(c);
            c.close();
            if ("TAPERING".equalsIgnoreCase(med.getType())) {
                med.setPhases(getPhasesForMedication(med.getId()));
            }
            return med;
        }
        if (c != null) c.close();
        return null;
    }

    public List<Medication> getAllMedications() {
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT * FROM medications ORDER BY id DESC", null);
        if (c != null && c.moveToFirst()) {
            do {
                Medication med = cursorToMedication(c);
                if ("TAPERING".equalsIgnoreCase(med.getType())) {
                    med.setPhases(getPhasesForMedication(med.getId()));
                }
                list.add(med);
            } while (c.moveToNext());
            c.close();
        }
        return list;
    }

    public List<Medication> getActiveMedications(String date) {
        List<Medication> all = getAllMedications();
        List<Medication> active = new ArrayList<>();
        for (Medication m : all) {
            if (m.isActiveOn(date)) {
                active.add(m);
            }
        }
        return active;
    }

    private List<MedPhase> getPhasesForMedication(long medId) {
        List<MedPhase> phases = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT * FROM med_phases WHERE medication_id = ? ORDER BY phase_order ASC",
                new String[]{String.valueOf(medId)});
        if (c != null && c.moveToFirst()) {
            do {
                MedPhase p = new MedPhase();
                p.setId(c.getLong(c.getColumnIndexOrThrow("id")));
                p.setMedicationId(c.getLong(c.getColumnIndexOrThrow("medication_id")));
                p.setPhaseOrder(c.getInt(c.getColumnIndexOrThrow("phase_order")));
                p.setDropsPerDay(c.getInt(c.getColumnIndexOrThrow("drops_per_day")));
                p.setDurationDays(c.getInt(c.getColumnIndexOrThrow("duration_days")));
                p.setTimeListCsv(c.getString(c.getColumnIndexOrThrow("time_list_csv")));
                phases.add(p);
            } while (c.moveToNext());
            c.close();
        }
        return phases;
    }

    private Medication cursorToMedication(Cursor c) {
        Medication med = new Medication();
        med.setId(c.getLong(c.getColumnIndexOrThrow("id")));
        med.setName(c.getString(c.getColumnIndexOrThrow("name")));
        med.setEye(c.getString(c.getColumnIndexOrThrow("eye")));
        med.setType(c.getString(c.getColumnIndexOrThrow("type")));
        med.setStartDate(c.getString(c.getColumnIndexOrThrow("start_date")));
        med.setDurationDays(c.getInt(c.getColumnIndexOrThrow("duration_days")));
        med.setDropsPerDay(c.getInt(c.getColumnIndexOrThrow("drops_per_day")));
        med.setTimeListCsv(c.getString(c.getColumnIndexOrThrow("time_list_csv")));
        return med;
    }

    public long logDose(long medId, String date, int doseMinute, String status) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("medication_id", medId);
        cv.put("date", date);
        cv.put("dose_minute", doseMinute);
        cv.put("status", status);
        cv.put("taken_timestamp", System.currentTimeMillis());
        return db.insertWithOnConflict("daily_logs", null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public int unlogDose(long medId, String date, int doseMinute) {
        SQLiteDatabase db = getWritableDatabase();
        return db.delete("daily_logs", "medication_id = ? AND date = ? AND dose_minute = ?",
                new String[]{String.valueOf(medId), date, String.valueOf(doseMinute)});
    }

    public List<DailyReminderItem> getDailyScheduleForEye(String eye, String date) {
        List<DailyReminderItem> all = getDailyScheduleForDate(date);
        if (eye == null || "ALL".equalsIgnoreCase(eye)) return all;
        List<DailyReminderItem> filtered = new ArrayList<>();
        for (DailyReminderItem item : all) {
            if (eye.equalsIgnoreCase(item.getEye())) {
                filtered.add(item);
            }
        }
        return filtered;
    }

    public List<DailyReminderItem> getDailyScheduleForDate(String date) {
        List<DailyReminderItem> items = new ArrayList<>();
        List<Medication> activeMeds = getActiveMedications(date);
        int staggerMinutes = getStaggerDelayMinutes();
        int nowMinute = DateUtils.getCurrentMinuteOfDay();
        boolean isToday = date.equals(DateUtils.getTodayDateString());

        for (Medication med : activeMeds) {
            List<Integer> times;
            int phaseIndex = 1;
            int totalPhases = 1;
            int dayNumber = med.getTodayDayNumber(date);
            int totalDays = med.getTotalDurationDays();
            long phaseId = 0;

            if ("TAPERING".equalsIgnoreCase(med.getType())) {
                MedPhase phase = med.getCurrentPhase(date);
                if (phase == null) continue;
                times = phase.getTimeList();
                phaseIndex = med.getCurrentPhaseIndex(date);
                totalPhases = med.getTotalPhases();
                phaseId = phase.getId();
            } else {
                times = med.getTimeList();
            }

            if (times == null || times.isEmpty()) continue;

            for (int i = 0; i < times.size(); i++) {
                int baseMinute = times.get(i);
                DailyReminderItem item = new DailyReminderItem();
                item.setMedicationId(med.getId());
                item.setPhaseId(phaseId);
                item.setMedicationName(med.getName());
                item.setEye(med.getEye());
                item.setScheduledMinute(baseMinute);
                item.setDoseIndex(i + 1);
                item.setTotalDoses(times.size());
                item.setDayNumber(dayNumber);
                item.setTotalDays(totalDays);
                item.setPhaseIndex(phaseIndex);
                item.setTotalPhases(totalPhases);

                checkLogStatus(item, date);
                items.add(item);
            }
        }

        Collections.sort(items, (a, b) -> {
            if (a.getScheduledMinute() != b.getScheduledMinute()) {
                return Integer.compare(a.getScheduledMinute(), b.getScheduledMinute());
            }
            return a.getEye().compareTo(b.getEye());
        });

        Map<String, Integer> eyeStaggerMap = new HashMap<>();
        for (DailyReminderItem item : items) {
            String key = item.getEye() + "_" + item.getScheduledMinute();
            int collisionIndex = eyeStaggerMap.containsKey(key) ? eyeStaggerMap.get(key) : 0;
            int delay = collisionIndex * staggerMinutes;
            item.setDelayMinutes(delay);
            item.setActualTriggerMinute(item.getScheduledMinute() + delay);
            eyeStaggerMap.put(key, collisionIndex + 1);

            if ("UPCOMING".equals(item.getStatus()) && isToday) {
                if (item.getActualTriggerMinute() < (nowMinute - 60)) {
                    item.setStatus("MISSED");
                }
            }
        }

        Collections.sort(items);
        return items;
    }

    private void checkLogStatus(DailyReminderItem item, String date) {
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT id, status, taken_timestamp FROM daily_logs WHERE medication_id = ? AND date = ? AND dose_minute = ?",
                new String[]{String.valueOf(item.getMedicationId()), date, String.valueOf(item.getScheduledMinute())});
        if (c != null && c.moveToFirst()) {
            item.setLogId(c.getLong(0));
            item.setStatus(c.getString(1));
            item.setTakenTimestamp(c.getLong(2));
            c.close();
        } else {
            item.setStatus("UPCOMING");
            item.setLogId(0);
        }
    }
}
EOF

# -------------------------------------------------------------
# 6. AlarmSoundService.java
# -------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/AlarmSoundService.java"
package com.example.eyedropreminder;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.media.AudioAttributes;
import android.media.AudioManager;
import android.media.MediaPlayer;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.IBinder;
import android.os.PowerManager;
import android.os.VibrationEffect;
import android.os.Vibrator;
import androidx.core.app.NotificationCompat;

public class AlarmSoundService extends Service {
    private static final String CHANNEL_ID = "eyedrop_alarm_service_channel";
    private static final int FOREGROUND_ID = 99991;

    private MediaPlayer mediaPlayer;
    private Vibrator vibrator;
    private PowerManager.WakeLock wakeLock;
    private static boolean isRinging = false;

    public static boolean isPlaying() {
        return isRinging;
    }

    public static void startRinging(Context context, long medId, String medName, String eye, int doseMinute) {
        try {
            Intent intent = new Intent(context, AlarmSoundService.class);
            intent.putExtra("med_id", medId);
            intent.putExtra("med_name", medName);
            intent.putExtra("eye", eye);
            intent.putExtra("dose_minute", doseMinute);
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent);
            } else {
                context.startService(intent);
            }
        } catch (Exception ignored) {}
    }

    public static void stopRinging(Context context) {
        try {
            Intent intent = new Intent(context, AlarmSoundService.class);
            context.stopService(intent);
        } catch (Exception ignored) {}
    }

    @Override
    public void onCreate() {
        super.onCreate();
        createNotificationChannel();
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        acquireWakeLock();
        startForeground(FOREGROUND_ID, buildForegroundNotification());
        playAlarm();
        startVibration();
        isRinging = true;
        return START_NOT_STICKY;
    }

    private void playAlarm() {
        try {
            if (mediaPlayer != null) {
                mediaPlayer.release();
                mediaPlayer = null;
            }
            Uri alert = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (alert == null) {
                alert = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
            }
            mediaPlayer = new MediaPlayer();
            mediaPlayer.setDataSource(this, alert);
            mediaPlayer.setAudioAttributes(new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build());
            mediaPlayer.setLooping(true);
            mediaPlayer.prepare();
            mediaPlayer.start();
        } catch (Exception e) {
            try {
                AudioManager am = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
                if (am != null) {
                    am.setStreamVolume(AudioManager.STREAM_ALARM, am.getStreamMaxVolume(AudioManager.STREAM_ALARM), 0);
                }
            } catch (Exception ignored) {}
        }
    }

    private void startVibration() {
        try {
            vibrator = (Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
            if (vibrator != null && vibrator.hasVibrator()) {
                long[] pattern = {0, 600, 300, 600, 1000};
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vibrator.vibrate(VibrationEffect.createWaveform(pattern, 0));
                } else {
                    vibrator.vibrate(pattern, 0);
                }
            }
        } catch (Exception ignored) {}
    }

    private void acquireWakeLock() {
        try {
            PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
            if (pm != null) {
                wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK | PowerManager.ACQUIRE_CAUSES_WAKEUP, "EyeDrop:AlarmWakeLock");
                wakeLock.acquire(10 * 60 * 1000L);
            }
        } catch (Exception ignored) {}
    }

    private Notification buildForegroundNotification() {
        return new NotificationCompat.Builder(this, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
                .setContentTitle("Eye Drop Reminder Active")
                .setContentText("Dose reminder is alerting...")
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setOngoing(true)
                .build();
    }

    private void createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel channel = new NotificationChannel(
                    CHANNEL_ID,
                    "Eye Drop Ringing Service",
                    NotificationManager.IMPORTANCE_HIGH
            );
            channel.setDescription("Keeps alarm ringing until taken or dismissed");
            NotificationManager nm = getSystemService(NotificationManager.class);
            if (nm != null) {
                nm.createNotificationChannel(channel);
            }
        }
    }

    @Override
    public void onDestroy() {
        isRinging = false;
        if (mediaPlayer != null) {
            try {
                if (mediaPlayer.isPlaying()) mediaPlayer.stop();
                mediaPlayer.release();
            } catch (Exception ignored) {}
            mediaPlayer = null;
        }
        if (vibrator != null) {
            try {
                vibrator.cancel();
            } catch (Exception ignored) {}
            vibrator = null;
        }
        if (wakeLock != null && wakeLock.isHeld()) {
            try {
                wakeLock.release();
            } catch (Exception ignored) {}
            wakeLock = null;
        }
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
EOF

# -------------------------------------------------------------
# 7. AlarmReceiver.java
# -------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/AlarmReceiver.java"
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
import androidx.core.app.NotificationCompat;

import java.util.Calendar;
import java.util.List;

public class AlarmReceiver extends BroadcastReceiver {
    public static final String CHANNEL_ID = "eyedrop_dose_reminder_channel";

    public static final String EXTRA_EYE = "eye";
    public static final String EXTRA_MED_ID = "med_id";
    public static final String EXTRA_MED_NAME = "med_name";
    public static final String EXTRA_SCHEDULED_MINUTE = "scheduled_minute";
    public static final String EXTRA_DOSE_INDEX = "dose_index";
    public static final String EXTRA_TOTAL_DOSES = "total_doses";
    public static final String EXTRA_DAY_NUMBER = "day_number";
    public static final String EXTRA_TOTAL_DAYS = "total_days";
    public static final String EXTRA_DELAY_MINUTES = "delay_minutes";

    @Override
    public void onReceive(Context context, Intent intent) {
        long medId = intent.getLongExtra(EXTRA_MED_ID, 0);
        String medName = intent.getStringExtra(EXTRA_MED_NAME);
        String eye = intent.getStringExtra(EXTRA_EYE);
        int scheduledMinute = intent.getIntExtra(EXTRA_SCHEDULED_MINUTE, 0);
        int doseIndex = intent.getIntExtra(EXTRA_DOSE_INDEX, 1);
        int totalDoses = intent.getIntExtra(EXTRA_TOTAL_DOSES, 1);
        int dayNumber = intent.getIntExtra(EXTRA_DAY_NUMBER, 1);
        int totalDays = intent.getIntExtra(EXTRA_TOTAL_DAYS, 14);
        int delayMinutes = intent.getIntExtra(EXTRA_DELAY_MINUTES, 0);

        if (medName == null || medName.isEmpty()) medName = "Eye Drop";
        if (eye == null) eye = "LEFT";

        int eyePrefix = "LEFT".equalsIgnoreCase(eye) ? 100000 : 200000;
        int notifId = eyePrefix + (int)(medId % 100 * 1000) + (scheduledMinute % 1440 * 10) + (doseIndex % 10);

        // 1. Show notification first to guarantee visibility
        showNotification(context, notifId, medId, medName, eye, scheduledMinute, doseIndex, totalDoses, dayNumber, totalDays, delayMinutes);

        // 2. Start sound & vibration foreground service
        AlarmSoundService.startRinging(context, medId, medName, eye, scheduledMinute);

        // 3. Reschedule following doses
        scheduleAllAlarms(context);
    }

    public static void showNotification(Context context, int notifId, long medId, String medName, String eye,
                                        int scheduledMinute, int doseIndex, int totalDoses,
                                        int dayNumber, int totalDays, int delayMinutes) {
        NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm == null) return;

        createNotificationChannel(context);

        String eyeLabel = "LEFT".equalsIgnoreCase(eye) ? "👁 LEFT EYE" : "👁 RIGHT EYE";
        int eyeColor = "LEFT".equalsIgnoreCase(eye) ? Color.parseColor("#D81B60") : Color.parseColor("#2E7D32");

        String timeStr = DateUtils.formatDisplayTime(scheduledMinute + delayMinutes);
        String title = eyeLabel + " Due: " + medName;
        String content = "Time: " + timeStr + " • Dose " + doseIndex + " of " + totalDoses + " (Day " + dayNumber + " of " + totalDays + ")";
        if (delayMinutes > 0) {
            content += " [+" + delayMinutes + "m delay]";
        }

        Intent openAppIntent = new Intent(context, MainActivity.class);
        openAppIntent.setAction("ACTION_VIEW_DROP_" + notifId);
        openAppIntent.putExtra("target_eye", eye);
        openAppIntent.putExtra(EXTRA_EYE, eye);
        openAppIntent.putExtra("notif_id", notifId);
        openAppIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        PendingIntent openAppPi = PendingIntent.getActivity(context, notifId, openAppIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0));

        Intent takenIntent = new Intent(context, NotificationActionReceiver.class);
        takenIntent.setAction(NotificationActionReceiver.ACTION_MARK_TAKEN);
        takenIntent.putExtra("notif_id", notifId);
        takenIntent.putExtra("med_id", medId);
        takenIntent.putExtra("scheduled_minute", scheduledMinute);
        takenIntent.putExtra("date", DateUtils.getTodayDateString());
        PendingIntent takenPi = PendingIntent.getBroadcast(context, (notifId * 7) + 1, takenIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0));

        Intent silenceIntent = new Intent(context, NotificationActionReceiver.class);
        silenceIntent.setAction(NotificationActionReceiver.ACTION_SILENCE);
        silenceIntent.putExtra("notif_id", notifId);
        PendingIntent silencePi = PendingIntent.getBroadcast(context, (notifId * 7) + 2, silenceIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0));

        Intent dismissIntent = new Intent(context, NotificationActionReceiver.class);
        dismissIntent.setAction(NotificationActionReceiver.ACTION_DISMISS);
        dismissIntent.putExtra("notif_id", notifId);
        PendingIntent dismissPi = PendingIntent.getBroadcast(context, (notifId * 7) + 3, dismissIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0));

        NotificationCompat.Builder builder = new NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.ic_popup_reminder)
                .setContentTitle(title)
                .setContentText(content)
                .setStyle(new NotificationCompat.BigTextStyle().bigText(content + "\nTap below to confirm or silence alarm."))
                .setColor(eyeColor)
                .setColorized(true)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setFullScreenIntent(openAppPi, true)
                .setContentIntent(openAppPi)
                .setDeleteIntent(dismissPi)
                .setAutoCancel(true)
                .setOngoing(true)
                .addAction(android.R.drawable.checkbox_on_background, "✓ MARK AS TAKEN", takenPi)
                .addAction(android.R.drawable.ic_lock_silent_mode, "🔕 SILENCE", silencePi);

        nm.notify(notifId, builder.build());
    }

    private static void createNotificationChannel(Context context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel channel = new NotificationChannel(
                    CHANNEL_ID,
                    "Eye Drop Dose Reminders",
                    NotificationManager.IMPORTANCE_HIGH
            );
            channel.setDescription("Critical notifications for scheduled post-surgery eye drops");
            channel.enableLights(true);
            channel.setLightColor(Color.MAGENTA);
            channel.enableVibration(true);
            channel.setVibrationPattern(new long[]{0, 600, 300, 600, 1000});
            channel.setBypassDnd(true);
            NotificationManager nm = context.getSystemService(NotificationManager.class);
            if (nm != null) {
                nm.createNotificationChannel(channel);
            }
        }
    }

    public static void scheduleAllAlarms(Context context) {
        AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;

        DatabaseHelper db = DatabaseHelper.getInstance(context);
        String today = DateUtils.getTodayDateString();
        List<DailyReminderItem> schedule = db.getDailyScheduleForDate(today);

        Calendar now = Calendar.getInstance();
        long nowMillis = now.getTimeInMillis();

        for (DailyReminderItem item : schedule) {
            if ("TAKEN".equalsIgnoreCase(item.getStatus())) continue;

            Calendar alarmTime = Calendar.getInstance();
            alarmTime.set(Calendar.HOUR_OF_DAY, item.getActualTriggerMinute() / 60);
            alarmTime.set(Calendar.MINUTE, item.getActualTriggerMinute() % 60);
            alarmTime.set(Calendar.SECOND, 0);
            alarmTime.set(Calendar.MILLISECOND, 0);

            long triggerAt = alarmTime.getTimeInMillis();
            if (triggerAt < nowMillis) {
                continue;
            }

            Intent intent = new Intent(context, AlarmReceiver.class);
            intent.putExtra(EXTRA_MED_ID, item.getMedicationId());
            intent.putExtra(EXTRA_MED_NAME, item.getMedicationName());
            intent.putExtra(EXTRA_EYE, item.getEye());
            intent.putExtra(EXTRA_SCHEDULED_MINUTE, item.getScheduledMinute());
            intent.putExtra(EXTRA_DOSE_INDEX, item.getDoseIndex());
            intent.putExtra(EXTRA_TOTAL_DOSES, item.getTotalDoses());
            intent.putExtra(EXTRA_DAY_NUMBER, item.getDayNumber());
            intent.putExtra(EXTRA_TOTAL_DAYS, item.getTotalDays());
            intent.putExtra(EXTRA_DELAY_MINUTES, item.getDelayMinutes());

            int eyePrefix = "LEFT".equalsIgnoreCase(item.getEye()) ? 100000 : 200000;
            int requestCode = eyePrefix + (int)(item.getMedicationId() % 100 * 1000) + (item.getScheduledMinute() % 1440 * 10) + (item.getDoseIndex() % 10);

            PendingIntent pi = PendingIntent.getBroadcast(context, requestCode, intent,
                    PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0));

            Intent showIntent = new Intent(context, MainActivity.class);
            PendingIntent showPi = PendingIntent.getActivity(context, requestCode, showIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0));

            // Use setAlarmClock to wake up phone in deep sleep / Doze mode reliably
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                am.setAlarmClock(new AlarmManager.AlarmClockInfo(triggerAt, showPi), pi);
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi);
            } else {
                am.setExact(AlarmManager.RTC_WAKEUP, triggerAt, pi);
            }
        }
    }
}
EOF

# -------------------------------------------------------------
# 8. NotificationActionReceiver.java
# -------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/NotificationActionReceiver.java"
package com.example.eyedropreminder;

import android.app.NotificationManager;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class NotificationActionReceiver extends BroadcastReceiver {
    public static final String ACTION_MARK_TAKEN = "com.example.eyedropreminder.ACTION_MARK_TAKEN";
    public static final String ACTION_SILENCE = "com.example.eyedropreminder.ACTION_SILENCE";
    public static final String ACTION_DISMISS = "com.example.eyedropreminder.ACTION_DISMISS";

    @Override
    public void onReceive(Context context, Intent intent) {
        if (intent == null || intent.getAction() == null) return;

        int notifId = intent.getIntExtra("notif_id", 0);
        long medId = intent.getLongExtra("med_id", 0);
        int scheduledMinute = intent.getIntExtra("scheduled_minute", 0);
        String date = intent.getStringExtra("date");
        if (date == null || date.isEmpty()) date = DateUtils.getTodayDateString();

        AlarmSoundService.stopRinging(context);

        NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm != null && notifId > 0) {
            nm.cancel(notifId);
        }

        if (ACTION_MARK_TAKEN.equals(intent.getAction())) {
            if (medId > 0) {
                DatabaseHelper db = DatabaseHelper.getInstance(context);
                db.logDose(medId, date, scheduledMinute, "TAKEN");
            }
            AlarmReceiver.scheduleAllAlarms(context);

            Intent refreshIntent = new Intent("com.example.eyedropreminder.REFRESH_UI");
            context.sendBroadcast(refreshIntent);
        }
    }
}
EOF

# -------------------------------------------------------------
# 9. BootReceiver.java
# -------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/BootReceiver.java"
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class BootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (intent == null) return;
        AlarmReceiver.scheduleAllAlarms(context);
    }
}
EOF

echo "========================================================"
echo " Part 2 Setup Complete! Start & End Date logic active.  "
echo "========================================================"
```

---

### Step 3: Update `.github/workflows/setup_ui_main.sh`

Open `.github/workflows/setup_ui_main.sh` on GitHub, click the ✏️ pencil icon, **select all and delete**, then paste this exact script:

```bash
#!/usr/bin/env bash
set -e

echo "========================================================"
echo " Setting up Eye Drop Reminder - Part 3: UI & Activities "
echo "========================================================"

RES_LAYOUT_DIR="app/src/main/res/layout"
PACKAGE_DIR="app/src/main/java/com/example/eyedropreminder"
mkdir -p "$RES_LAYOUT_DIR"
mkdir -p "$PACKAGE_DIR"

# -------------------------------------------------------------
# 1. activity_main.xml
# -------------------------------------------------------------
cat << 'EOF' > "$RES_LAYOUT_DIR/activity_main.xml"
<?xml version="1.0" encoding="utf-8"?>
<androidx.coordinatorlayout.widget.CoordinatorLayout
    xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:id="@+id/coordinatorLayout"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:fitsSystemWindows="true">

    <com.google.android.material.appbar.AppBarLayout
        android:id="@+id/appBarLayout"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:theme="@style/ThemeOverlay.MaterialComponents.Dark.ActionBar">

        <com.google.android.material.appbar.MaterialToolbar
            android:id="@+id/toolbar"
            android:layout_width="match_parent"
            android:layout_height="?attr/actionBarSize"
            app:title="Eye Drop Recovery"
            app:titleTextColor="#FFFFFF"
            app:subtitle="Post-Surgery Cataract Companion"
            app:subtitleTextColor="#CBD5E1"
            app:menu="@menu/main_menu" />

        <HorizontalScrollView
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:scrollbars="none"
            android:paddingStart="16dp"
            android:paddingEnd="16dp"
            android:paddingBottom="12dp">

            <LinearLayout
                android:id="@+id/filterChipContainer"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:orientation="horizontal">

                <Button
                    android:id="@+id/filterAllBtn"
                    style="@style/Widget.MaterialComponents.Button"
                    android:layout_width="wrap_content"
                    android:layout_height="44dp"
                    android:layout_marginEnd="8dp"
                    android:text="ALL DOSES"
                    android:textStyle="bold"
                    android:textSize="13sp" />

                <Button
                    android:id="@+id/filterLeftBtn"
                    style="@style/Widget.MaterialComponents.Button"
                    android:layout_width="wrap_content"
                    android:layout_height="44dp"
                    android:layout_marginEnd="8dp"
                    android:text="👁 LEFT EYE"
                    android:textStyle="bold"
                    android:textSize="13sp" />

                <Button
                    android:id="@+id/filterRightBtn"
                    style="@style/Widget.MaterialComponents.Button"
                    android:layout_width="wrap_content"
                    android:layout_height="44dp"
                    android:text="👁 RIGHT EYE"
                    android:textStyle="bold"
                    android:textSize="13sp" />
            </LinearLayout>
        </HorizontalScrollView>
    </com.google.android.material.appbar.AppBarLayout>

    <androidx.core.widget.NestedScrollView
        android:layout_width="match_parent"
        android:layout_height="match_parent"
        android:fillViewport="true"
        app:layout_behavior="@string/appbar_scrolling_view_behavior">

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical"
            android:padding="16dp">

            <!-- Next Dose Due Hero Card -->
            <com.google.android.material.card.MaterialCardView
                android:id="@+id/heroCard"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:layout_marginBottom="20dp"
                app:cardCornerRadius="16dp"
                app:cardElevation="4dp"
                app:strokeWidth="1.5dp">

                <LinearLayout
                    android:id="@+id/heroCardInner"
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:orientation="vertical"
                    android:padding="18dp">

                    <LinearLayout
                        android:layout_width="match_parent"
                        android:layout_height="wrap_content"
                        android:orientation="horizontal"
                        android:gravity="center_vertical"
                        android:layout_marginBottom="8dp">

                        <TextView
                            android:id="@+id/heroHeaderLabel"
                            android:layout_width="0dp"
                            android:layout_height="wrap_content"
                            android:layout_weight="1"
                            android:text="NEXT DOSE DUE"
                            android:textStyle="bold"
                            android:textSize="13sp"
                            android:letterSpacing="0.08" />

                        <TextView
                            android:id="@+id/heroEyeBadge"
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:text="👁 LEFT EYE"
                            android:textStyle="bold"
                            android:textSize="12sp"
                            android:textColor="#FFFFFF"
                            android:paddingStart="10dp"
                            android:paddingEnd="10dp"
                            android:paddingTop="4dp"
                            android:paddingBottom="4dp" />
                    </LinearLayout>

                    <TextView
                        android:id="@+id/heroMedName"
                        android:layout_width="match_parent"
                        android:layout_height="wrap_content"
                        android:text="No upcoming drops"
                        android:textSize="22sp"
                        android:textStyle="bold"
                        android:layout_marginBottom="4dp" />

                    <TextView
                        android:id="@+id/heroTimeDetails"
                        android:layout_width="match_parent"
                        android:layout_height="wrap_content"
                        android:text="All scheduled doses complete for today."
                        android:textSize="14sp"
                        android:layout_marginBottom="16dp" />

                    <Button
                        android:id="@+id/heroMarkTakenBtn"
                        style="@style/Widget.MaterialComponents.Button"
                        android:layout_width="match_parent"
                        android:layout_height="54dp"
                        android:text="✓ MARK AS TAKEN"
                        android:textStyle="bold"
                        android:textSize="15sp"
                        app:cornerRadius="12dp" />
                </LinearLayout>
            </com.google.android.material.card.MaterialCardView>

            <!-- Today's Schedule Timeline Section -->
            <TextView
                android:id="@+id/scheduleSectionTitle"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:text="Today's Schedule"
                android:textSize="18sp"
                android:textStyle="bold"
                android:layout_marginBottom="12dp" />

            <LinearLayout
                android:id="@+id/scheduleContainer"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical" />

            <TextView
                android:id="@+id/scheduleEmptyView"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:text="No drops scheduled for today. Add a medication below."
                android:textSize="14sp"
                android:gravity="center"
                android:padding="24dp"
                android:visibility="gone" />

            <!-- Active Medications Dashboard Section -->
            <TextView
                android:id="@+id/medsSectionTitle"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:text="Active Prescriptions &amp; Courses"
                android:textSize="18sp"
                android:textStyle="bold"
                android:layout_marginTop="20dp"
                android:layout_marginBottom="12dp" />

            <LinearLayout
                android:id="@+id/medicationsContainer"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical" />

            <TextView
                android:id="@+id/medsEmptyView"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:text="No medications configured."
                android:textSize="14sp"
                android:gravity="center"
                android:padding="24dp"
                android:visibility="gone" />

            <View
                android:layout_width="match_parent"
                android:layout_height="80dp" />
        </LinearLayout>
    </androidx.core.widget.NestedScrollView>

    <com.google.android.material.floatingactionbutton.ExtendedFloatingActionButton
        android:id="@+id/fabAddMedication"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:layout_gravity="bottom|end"
        android:layout_margin="20dp"
        android:text="Add Medication"
        android:textStyle="bold"
        android:textColor="#FFFFFF"
        app:icon="@android:drawable/ic_input_add"
        app:iconTint="#FFFFFF" />

</androidx.coordinatorlayout.widget.CoordinatorLayout>
EOF

# -------------------------------------------------------------
# 2. main_menu.xml
# -------------------------------------------------------------
mkdir -p "app/src/main/res/menu"
cat << 'EOF' > "app/src/main/res/menu/main_menu.xml"
<?xml version="1.0" encoding="utf-8"?>
<menu xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto">
    <item
        android:id="@+id/action_settings"
        android:title="Stagger Delay Settings"
        android:icon="@android:drawable/ic_menu_preferences"
        app:showAsAction="ifRoom" />
</menu>
EOF

# -------------------------------------------------------------
# 3. MainActivity.java
# -------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/MainActivity.java"
package com.example.eyedropreminder;

import android.Manifest;
import android.app.DatePickerDialog;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.PackageManager;
import android.content.res.Configuration;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Build;
import android.os.Bundle;
import android.view.Menu;
import android.view.MenuItem;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.RadioButton;
import android.widget.RadioGroup;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.appcompat.widget.Toolbar;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

import com.google.android.material.card.MaterialCardView;
import com.google.android.material.floatingactionbutton.ExtendedFloatingActionButton;

import java.util.ArrayList;
import java.util.Calendar;
import java.util.Date;
import java.util.List;

public class MainActivity extends AppCompatActivity {

    private DatabaseHelper dbHelper;
    private String selectedEyeFilter = "ALL";

    private Button filterAllBtn;
    private Button filterLeftBtn;
    private Button filterRightBtn;

    private MaterialCardView heroCard;
    private TextView heroHeaderLabel;
    private TextView heroEyeBadge;
    private TextView heroMedName;
    private TextView heroTimeDetails;
    private Button heroMarkTakenBtn;

    private LinearLayout scheduleContainer;
    private TextView scheduleEmptyView;

    private LinearLayout medicationsContainer;
    private TextView medsEmptyView;

    private ExtendedFloatingActionButton fabAddMedication;

    private final BroadcastReceiver refreshReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            refreshAllViews();
        }
    };

    private boolean isDark() {
        int nightMode = getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK;
        return nightMode == Configuration.UI_MODE_NIGHT_YES;
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        dbHelper = DatabaseHelper.getInstance(this);

        Toolbar toolbar = findViewById(R.id.toolbar);
        setSupportActionBar(toolbar);

        filterAllBtn = findViewById(R.id.filterAllBtn);
        filterLeftBtn = findViewById(R.id.filterLeftBtn);
        filterRightBtn = findViewById(R.id.filterRightBtn);

        heroCard = findViewById(R.id.heroCard);
        heroHeaderLabel = findViewById(R.id.heroHeaderLabel);
        heroEyeBadge = findViewById(R.id.heroEyeBadge);
        heroMedName = findViewById(R.id.heroMedName);
        heroTimeDetails = findViewById(R.id.heroTimeDetails);
        heroMarkTakenBtn = findViewById(R.id.heroMarkTakenBtn);

        scheduleContainer = findViewById(R.id.scheduleContainer);
        scheduleEmptyView = findViewById(R.id.scheduleEmptyView);

        medicationsContainer = findViewById(R.id.medicationsContainer);
        medsEmptyView = findViewById(R.id.medsEmptyView);

        fabAddMedication = findViewById(R.id.fabAddMedication);

        filterAllBtn.setOnClickListener(v -> {
            selectedEyeFilter = "ALL";
            updateFilterButtons();
            refreshAllViews();
        });

        filterLeftBtn.setOnClickListener(v -> {
            selectedEyeFilter = "LEFT";
            updateFilterButtons();
            refreshAllViews();
        });

        filterRightBtn.setOnClickListener(v -> {
            selectedEyeFilter = "RIGHT";
            updateFilterButtons();
            refreshAllViews();
        });

        fabAddMedication.setOnClickListener(v -> showAddEditMedicationDialog(null));

        requestPermissionsIfNeeded();
        handleIntent(getIntent());
        updateFilterButtons();
        refreshAllViews();
        AlarmReceiver.scheduleAllAlarms(this);
    }

    private void requestPermissionsIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                ActivityCompat.requestPermissions(this, new String[]{Manifest.permission.POST_NOTIFICATIONS}, 101);
            }
        }
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        handleIntent(intent);
        refreshAllViews();
    }

    private void handleIntent(Intent intent) {
        if (intent == null) return;
        AlarmSoundService.stopRinging(this);
        String targetEye = intent.getStringExtra("target_eye");
        if (targetEye == null) {
            targetEye = intent.getStringExtra(AlarmReceiver.EXTRA_EYE);
        }
        if (targetEye != null && !targetEye.isEmpty()) {
            selectedEyeFilter = targetEye.toUpperCase();
            updateFilterButtons();
        }
    }

    @Override
    protected void onResume() {
        super.onResume();
        AlarmSoundService.stopRinging(this);
        IntentFilter filter = new IntentFilter("com.example.eyedropreminder.REFRESH_UI");
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(refreshReceiver, filter, Context.RECEIVER_NOT_EXPORTED);
        } else {
            registerReceiver(refreshReceiver, filter);
        }
        refreshAllViews();
    }

    @Override
    protected void onPause() {
        super.onPause();
        try {
            unregisterReceiver(refreshReceiver);
        } catch (Exception ignored) {}
    }

    @Override
    public boolean onCreateOptionsMenu(Menu menu) {
        getMenuInflater().inflate(R.menu.main_menu, menu);
        return true;
    }

    @Override
    public boolean onOptionsItemSelected(MenuItem item) {
        if (item.getItemId() == R.id.action_settings) {
            showStaggerSettingsDialog();
            return true;
        }
        return super.onOptionsItemSelected(item);
    }

    private void updateFilterButtons() {
        boolean dark = isDark();
        int activeAllBg = Color.parseColor("#1565C0");
        int activeLeftBg = Color.parseColor("#D81B60");
        int activeRightBg = Color.parseColor("#2E7D32");

        int inactiveBg = dark ? Color.parseColor("#2A2A2A") : Color.parseColor("#E2E8F0");
        int inactiveText = dark ? Color.parseColor("#CBD5E1") : Color.parseColor("#475569");

        if ("ALL".equals(selectedEyeFilter)) {
            filterAllBtn.setBackgroundColor(activeAllBg);
            filterAllBtn.setTextColor(Color.WHITE);
        } else {
            filterAllBtn.setBackgroundColor(inactiveBg);
            filterAllBtn.setTextColor(inactiveText);
        }

        if ("LEFT".equals(selectedEyeFilter)) {
            filterLeftBtn.setBackgroundColor(activeLeftBg);
            filterLeftBtn.setTextColor(Color.WHITE);
        } else {
            filterLeftBtn.setBackgroundColor(inactiveBg);
            filterLeftBtn.setTextColor(inactiveText);
        }

        if ("RIGHT".equals(selectedEyeFilter)) {
            filterRightBtn.setBackgroundColor(activeRightBg);
            filterRightBtn.setTextColor(Color.WHITE);
        } else {
            filterRightBtn.setBackgroundColor(inactiveBg);
            filterRightBtn.setTextColor(inactiveText);
        }
    }

    public void refreshAllViews() {
        renderHeroCard();
        renderScheduleTimeline();
        renderActiveMedications();
    }

    private void renderHeroCard() {
        boolean dark = isDark();
        String today = DateUtils.getTodayDateString();
        List<DailyReminderItem> schedule = dbHelper.getDailyScheduleForEye(selectedEyeFilter, today);

        DailyReminderItem nextItem = null;
        for (DailyReminderItem item : schedule) {
            if (!item.isTaken()) {
                nextItem = item;
                break;
            }
        }

        int cardBg = dark ? Color.parseColor("#1E1E1E") : Color.parseColor("#FFFFFF");
        int strokeColor = dark ? Color.parseColor("#383838") : Color.parseColor("#CBD5E1");
        int primaryText = dark ? Color.parseColor("#FFFFFF") : Color.parseColor("#0F172A");
        int secondaryText = dark ? Color.parseColor("#94A3B8") : Color.parseColor("#64748B");

        heroCard.setCardBackgroundColor(cardBg);
        heroCard.setStrokeColor(strokeColor);
        heroHeaderLabel.setTextColor(secondaryText);
        heroMedName.setTextColor(primaryText);
        heroTimeDetails.setTextColor(secondaryText);

        if (nextItem == null) {
            heroEyeBadge.setVisibility(View.GONE);
            heroMedName.setText("All Doses Completed!");
            heroTimeDetails.setText("Great job! No pending eye drops for today.");
            heroMarkTakenBtn.setVisibility(View.GONE);
        } else {
            final DailyReminderItem target = nextItem;
            heroEyeBadge.setVisibility(View.VISIBLE);
            boolean isLeft = "LEFT".equalsIgnoreCase(target.getEye());
            heroEyeBadge.setText(isLeft ? "👁 LEFT EYE" : "👁 RIGHT EYE");

            GradientDrawable badgeBg = new GradientDrawable();
            badgeBg.setCornerRadius(16);
            badgeBg.setColor(isLeft ? Color.parseColor("#D81B60") : Color.parseColor("#2E7D32"));
            heroEyeBadge.setBackground(badgeBg);

            heroMedName.setText(target.getMedicationName());

            String timeStr = DateUtils.formatDisplayTime(target.getStaggeredMinute());
            String detail = "Scheduled at " + timeStr + " • Dose " + target.getDoseIndex() + " of " + target.getTotalDoses()
                    + " (Day " + target.getDayNumber() + " of " + target.getTotalDays() + ")";
            if (target.getDelayMinutes() > 0) {
                detail += " [+" + target.getDelayMinutes() + "m anti-washout]";
            }
            heroTimeDetails.setText(detail);

            heroMarkTakenBtn.setVisibility(View.VISIBLE);
            heroMarkTakenBtn.setBackgroundColor(isLeft ? Color.parseColor("#D81B60") : Color.parseColor("#2E7D32"));
            heroMarkTakenBtn.setOnClickListener(v -> {
                dbHelper.logDose(target.getMedicationId(), today, target.getScheduledMinute(), "TAKEN");
                AlarmSoundService.stopRinging(MainActivity.this);
                AlarmReceiver.scheduleAllAlarms(MainActivity.this);
                refreshAllViews();
                Toast.makeText(MainActivity.this, "Marked as Taken: " + target.getMedicationName(), Toast.LENGTH_SHORT).show();
            });
        }
    }

    private void renderScheduleTimeline() {
        scheduleContainer.removeAllViews();
        boolean dark = isDark();
        String today = DateUtils.getTodayDateString();
        List<DailyReminderItem> filtered = dbHelper.getDailyScheduleForEye(selectedEyeFilter, today);

        if (filtered.isEmpty()) {
            scheduleEmptyView.setVisibility(View.VISIBLE);
            return;
        }
        scheduleEmptyView.setVisibility(View.GONE);

        int cardBg = dark ? Color.parseColor("#1E1E1E") : Color.parseColor("#FFFFFF");
        int strokeColor = dark ? Color.parseColor("#334155") : Color.parseColor("#E2E8F0");
        int primaryText = dark ? Color.parseColor("#FFFFFF") : Color.parseColor("#0F172A");
        int secondaryText = dark ? Color.parseColor("#94A3B8") : Color.parseColor("#64748B");

        for (DailyReminderItem item : filtered) {
            MaterialCardView card = new MaterialCardView(this);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.bottomMargin = 14;
            card.setLayoutParams(lp);
            card.setRadius(24);
            card.setCardElevation(2);
            card.setStrokeWidth(2);
            card.setStrokeColor(strokeColor);
            card.setCardBackgroundColor(cardBg);

            LinearLayout layout = new LinearLayout(this);
            layout.setOrientation(LinearLayout.VERTICAL);
            layout.setPadding(20, 18, 20, 18);

            LinearLayout row1 = new LinearLayout(this);
            row1.setOrientation(LinearLayout.HORIZONTAL);
            row1.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

            TextView eyeBadge = new TextView(this);
            boolean isLeft = "LEFT".equalsIgnoreCase(item.getEye());
            eyeBadge.setText(isLeft ? "👁 LEFT EYE" : "👁 RIGHT EYE");
            eyeBadge.setTextColor(Color.WHITE);
            eyeBadge.setTextSize(11);
            eyeBadge.setTypeface(null, android.graphics.Typeface.BOLD);
            eyeBadge.setPadding(14, 6, 14, 6);
            GradientDrawable eb = new GradientDrawable();
            eb.setCornerRadius(14);
            eb.setColor(isLeft ? Color.parseColor("#D81B60") : Color.parseColor("#2E7D32"));
            eyeBadge.setBackground(eb);
            row1.addView(eyeBadge);

            View space = new View(this);
            LinearLayout.LayoutParams slp = new LinearLayout.LayoutParams(0, 1, 1f);
            space.setLayoutParams(slp);
            row1.addView(space);

            TextView statusBadge = new TextView(this);
            String status = item.getStatus();
            statusBadge.setText(status);
            statusBadge.setTextColor(Color.WHITE);
            statusBadge.setTextSize(11);
            statusBadge.setTypeface(null, android.graphics.Typeface.BOLD);
            statusBadge.setPadding(14, 6, 14, 6);
            GradientDrawable sb = new GradientDrawable();
            sb.setCornerRadius(14);
            if ("TAKEN".equalsIgnoreCase(status)) {
                sb.setColor(Color.parseColor("#2E7D32"));
            } else if ("MISSED".equalsIgnoreCase(status)) {
                sb.setColor(Color.parseColor("#D97706"));
            } else {
                sb.setColor(Color.parseColor("#2563EB"));
            }
            statusBadge.setBackground(sb);
            row1.addView(statusBadge);

            layout.addView(row1);

            TextView nameText = new TextView(this);
            nameText.setText(item.getMedicationName());
            nameText.setTextSize(18);
            nameText.setTypeface(null, android.graphics.Typeface.BOLD);
            nameText.setTextColor(primaryText);
            nameText.setPadding(0, 10, 0, 4);
            layout.addView(nameText);

            String timeStr = DateUtils.formatDisplayTime(item.getStaggeredMinute());
            String info = "Time: " + timeStr + " • Dose " + item.getDoseIndex() + " of " + item.getTotalDoses()
                    + " (Day " + item.getDayNumber() + " of " + item.getTotalDays() + ")";
            if (item.getDelayMinutes() > 0) {
                info += " [+" + item.getDelayMinutes() + "m stagger]";
            }
            TextView infoText = new TextView(this);
            infoText.setText(info);
            infoText.setTextSize(13);
            infoText.setTextColor(secondaryText);
            infoText.setPadding(0, 0, 0, 12);
            layout.addView(infoText);

            Button actionBtn = new Button(this);
            LinearLayout.LayoutParams blp = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(52));
            actionBtn.setLayoutParams(blp);
            actionBtn.setTextSize(14);
            actionBtn.setTypeface(null, android.graphics.Typeface.BOLD);

            if (item.isTaken()) {
                actionBtn.setText("✓ COMPLETED (TAP TO UNDO)");
                actionBtn.setBackgroundColor(dark ? Color.parseColor("#27272A") : Color.parseColor("#E2E8F0"));
                actionBtn.setTextColor(dark ? Color.parseColor("#A1A1AA") : Color.parseColor("#475569"));
                actionBtn.setOnClickListener(v -> {
                    dbHelper.unlogDose(item.getMedicationId(), today, item.getScheduledMinute());
                    AlarmReceiver.scheduleAllAlarms(MainActivity.this);
                    refreshAllViews();
                });
            } else {
                actionBtn.setText("✓ MARK AS TAKEN");
                actionBtn.setBackgroundColor(isLeft ? Color.parseColor("#D81B60") : Color.parseColor("#2E7D32"));
                actionBtn.setTextColor(Color.WHITE);
                actionBtn.setOnClickListener(v -> {
                    dbHelper.logDose(item.getMedicationId(), today, item.getScheduledMinute(), "TAKEN");
                    AlarmSoundService.stopRinging(MainActivity.this);
                    AlarmReceiver.scheduleAllAlarms(MainActivity.this);
                    refreshAllViews();
                });
            }

            layout.addView(actionBtn);
            card.addView(layout);
            scheduleContainer.addView(card);
        }
    }

    private void renderActiveMedications() {
        medicationsContainer.removeAllViews();
        boolean dark = isDark();
        List<Medication> allMeds = dbHelper.getAllMedications();

        List<Medication> filtered = new ArrayList<>();
        for (Medication m : allMeds) {
            if ("ALL".equals(selectedEyeFilter) || selectedEyeFilter.equalsIgnoreCase(m.getEye())) {
                filtered.add(m);
            }
        }

        if (filtered.isEmpty()) {
            medsEmptyView.setVisibility(View.VISIBLE);
            return;
        }
        medsEmptyView.setVisibility(View.GONE);

        int cardBg = dark ? Color.parseColor("#1E1E1E") : Color.parseColor("#FFFFFF");
        int strokeColor = dark ? Color.parseColor("#334155") : Color.parseColor("#E2E8F0");
        int primaryText = dark ? Color.parseColor("#FFFFFF") : Color.parseColor("#0F172A");
        int secondaryText = dark ? Color.parseColor("#94A3B8") : Color.parseColor("#64748B");

        for (Medication med : filtered) {
            MaterialCardView card = new MaterialCardView(this);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.bottomMargin = 14;
            card.setLayoutParams(lp);
            card.setRadius(20);
            card.setCardElevation(2);
            card.setStrokeWidth(2);
            card.setStrokeColor(strokeColor);
            card.setCardBackgroundColor(cardBg);

            LinearLayout layout = new LinearLayout(this);
            layout.setOrientation(LinearLayout.VERTICAL);
            layout.setPadding(20, 16, 20, 16);

            LinearLayout header = new LinearLayout(this);
            header.setOrientation(LinearLayout.HORIZONTAL);
            header.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

            TextView eyeBadge = new TextView(this);
            boolean isLeft = "LEFT".equalsIgnoreCase(med.getEye());
            eyeBadge.setText(isLeft ? "👁 LEFT EYE" : "👁 RIGHT EYE");
            eyeBadge.setTextColor(Color.WHITE);
            eyeBadge.setTextSize(11);
            eyeBadge.setTypeface(null, android.graphics.Typeface.BOLD);
            eyeBadge.setPadding(14, 6, 14, 6);
            GradientDrawable eb = new GradientDrawable();
            eb.setCornerRadius(12);
            eb.setColor(isLeft ? Color.parseColor("#D81B60") : Color.parseColor("#2E7D32"));
            eyeBadge.setBackground(eb);
            header.addView(eyeBadge);

            View space = new View(this);
            LinearLayout.LayoutParams slp = new LinearLayout.LayoutParams(0, 1, 1f);
            space.setLayoutParams(slp);
            header.addView(space);

            TextView typeBadge = new TextView(this);
            typeBadge.setText(med.getType());
            typeBadge.setTextColor(dark ? Color.parseColor("#E2E8F0") : Color.parseColor("#334155"));
            typeBadge.setTextSize(11);
            typeBadge.setTypeface(null, android.graphics.Typeface.BOLD);
            typeBadge.setPadding(12, 6, 12, 6);
            GradientDrawable tb = new GradientDrawable();
            tb.setCornerRadius(12);
            tb.setColor(dark ? Color.parseColor("#334155") : Color.parseColor("#E2E8F0"));
            typeBadge.setBackground(tb);
            header.addView(typeBadge);

            layout.addView(header);

            TextView nameView = new TextView(this);
            nameView.setText(med.getName());
            nameView.setTextSize(18);
            nameView.setTypeface(null, android.graphics.Typeface.BOLD);
            nameView.setTextColor(primaryText);
            nameView.setPadding(0, 8, 0, 4);
            layout.addView(nameView);

            String startFormatted = DateUtils.formatDisplayDate(med.getStartDate());
            String endFormatted = DateUtils.formatDisplayDate(med.getEndDate());
            int totalDays = med.getTotalDurationDays();

            TextView dateRangeView = new TextView(this);
            dateRangeView.setText("📅 " + startFormatted + " ➔ " + endFormatted + " (" + totalDays + " days total)");
            dateRangeView.setTextSize(13);
            dateRangeView.setTypeface(null, android.graphics.Typeface.BOLD);
            dateRangeView.setTextColor(isLeft ? Color.parseColor("#EC4899") : Color.parseColor("#4ADE80"));
            dateRangeView.setPadding(0, 2, 0, 6);
            layout.addView(dateRangeView);

            TextView detailView = new TextView(this);
            if ("TAPERING".equalsIgnoreCase(med.getType())) {
                detailView.setText("Tapering: " + med.getPhases().size() + " phases configured");
            } else {
                detailView.setText("Frequency: " + med.getDropsPerDay() + "x daily (" + med.getTimeList().size() + " doses set)");
            }
            detailView.setTextSize(13);
            detailView.setTextColor(secondaryText);
            detailView.setPadding(0, 0, 0, 12);
            layout.addView(detailView);

            LinearLayout btnRow = new LinearLayout(this);
            btnRow.setOrientation(LinearLayout.HORIZONTAL);
            btnRow.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

            Button editBtn = new Button(this);
            editBtn.setLayoutParams(new LinearLayout.LayoutParams(0, dpToPx(44), 1f));
            editBtn.setText("✏ EDIT");
            editBtn.setTextSize(12);
            editBtn.setTypeface(null, android.graphics.Typeface.BOLD);
            editBtn.setBackgroundColor(dark ? Color.parseColor("#27272A") : Color.parseColor("#E2E8F0"));
            editBtn.setTextColor(primaryText);
            editBtn.setOnClickListener(v -> showAddEditMedicationDialog(med));
            btnRow.addView(editBtn);

            View bSpace = new View(this);
            bSpace.setLayoutParams(new LinearLayout.LayoutParams(dpToPx(10), 1));
            btnRow.addView(bSpace);

            Button deleteBtn = new Button(this);
            deleteBtn.setLayoutParams(new LinearLayout.LayoutParams(0, dpToPx(44), 1f));
            deleteBtn.setText("🗑 DELETE");
            deleteBtn.setTextSize(12);
            deleteBtn.setTypeface(null, android.graphics.Typeface.BOLD);
            deleteBtn.setBackgroundColor(Color.parseColor("#EF4444"));
            deleteBtn.setTextColor(Color.WHITE);
            deleteBtn.setOnClickListener(v -> {
                new AlertDialog.Builder(this)
                        .setTitle("Delete Medication")
                        .setMessage("Are you sure you want to delete " + med.getName() + "?")
                        .setPositiveButton("Delete", (d, w) -> {
                            dbHelper.deleteMedication(med.getId());
                            AlarmReceiver.scheduleAllAlarms(MainActivity.this);
                            refreshAllViews();
                        })
                        .setNegativeButton("Cancel", null)
                        .show();
            });
            btnRow.addView(deleteBtn);

            layout.addView(btnRow);
            card.addView(layout);
            medicationsContainer.addView(card);
        }
    }

    private void showAddEditMedicationDialog(final Medication existingMed) {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle(existingMed == null ? "Add Medication" : "Edit Medication");

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(32, 24, 32, 24);

        TextView eyeLabel = new TextView(this);
        eyeLabel.setText("Target Eye:");
        eyeLabel.setTypeface(null, android.graphics.Typeface.BOLD);
        root.addView(eyeLabel);

        RadioGroup eyeGroup = new RadioGroup(this);
        eyeGroup.setOrientation(RadioGroup.HORIZONTAL);
        RadioButton rbLeft = new RadioButton(this);
        rbLeft.setText("Left Eye (Pink)");
        rbLeft.setTextColor(Color.parseColor("#D81B60"));
        rbLeft.setId(View.generateViewId());

        RadioButton rbRight = new RadioButton(this);
        rbRight.setText("Right Eye (Green)");
        rbRight.setTextColor(Color.parseColor("#2E7D32"));
        rbRight.setId(View.generateViewId());

        eyeGroup.addView(rbLeft);
        eyeGroup.addView(rbRight);
        root.addView(eyeGroup);

        if (existingMed != null && "RIGHT".equalsIgnoreCase(existingMed.getEye())) {
            rbRight.setChecked(true);
        } else {
            rbLeft.setChecked(true);
        }

        TextView nameLabel = new TextView(this);
        nameLabel.setText("Medication Name:");
        nameLabel.setTypeface(null, android.graphics.Typeface.BOLD);
        nameLabel.setPadding(0, 16, 0, 4);
        root.addView(nameLabel);

        final EditText nameInput = new EditText(this);
        nameInput.setHint("e.g., Prednisolone, Moxifloxacin");
        if (existingMed != null) nameInput.setText(existingMed.getName());
        root.addView(nameInput);

        TextView dateLabel = new TextView(this);
        dateLabel.setText("Course Start Date:");
        dateLabel.setTypeface(null, android.graphics.Typeface.BOLD);
        dateLabel.setPadding(0, 16, 0, 4);
        root.addView(dateLabel);

        final Button startDateBtn = new Button(this);
        final String[] selectedStartDate = {existingMed != null ? existingMed.getStartDate() : DateUtils.getTodayDateString()};
        startDateBtn.setText("📅 Start: " + DateUtils.formatDisplayDate(selectedStartDate[0]));
        startDateBtn.setOnClickListener(v -> {
            Date curr = DateUtils.parseDate(selectedStartDate[0]);
            Calendar c = Calendar.getInstance();
            c.setTime(curr);
            new DatePickerDialog(MainActivity.this, (view, year, month, dayOfMonth) -> {
                Calendar chosen = Calendar.getInstance();
                chosen.set(year, month, dayOfMonth);
                selectedStartDate[0] = DateUtils.formatDate(chosen.getTime());
                startDateBtn.setText("📅 Start: " + DateUtils.formatDisplayDate(selectedStartDate[0]));
            }, c.get(Calendar.YEAR), c.get(Calendar.MONTH), c.get(Calendar.DAY_OF_MONTH)).show();
        });
        root.addView(startDateBtn);

        TextView typeLabel = new TextView(this);
        typeLabel.setText("Schedule Type:");
        typeLabel.setTypeface(null, android.graphics.Typeface.BOLD);
        typeLabel.setPadding(0, 16, 0, 4);
        root.addView(typeLabel);

        RadioGroup typeGroup = new RadioGroup(this);
        typeGroup.setOrientation(RadioGroup.HORIZONTAL);
        RadioButton rbFixed = new RadioButton(this);
        rbFixed.setText("Fixed Schedule");
        rbFixed.setId(View.generateViewId());

        RadioButton rbTaper = new RadioButton(this);
        rbTaper.setText("Gradual Tapering");
        rbTaper.setId(View.generateViewId());

        typeGroup.addView(rbFixed);
        typeGroup.addView(rbTaper);
        root.addView(typeGroup);

        final LinearLayout fixedContainer = new LinearLayout(this);
        fixedContainer.setOrientation(LinearLayout.VERTICAL);

        final LinearLayout taperContainer = new LinearLayout(this);
        taperContainer.setOrientation(LinearLayout.VERTICAL);

        TextView durLabel = new TextView(this);
        durLabel.setText("Course Duration (Days):");
        durLabel.setTypeface(null, android.graphics.Typeface.BOLD);
        durLabel.setPadding(0, 12, 0, 4);
        fixedContainer.addView(durLabel);

        final EditText durInput = new EditText(this);
        durInput.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
        durInput.setText(existingMed != null ? String.valueOf(existingMed.getDurationDays()) : "14");
        fixedContainer.addView(durInput);

        TextView freqLabel = new TextView(this);
        freqLabel.setText("Drops Per Day (1x - 6x):");
        freqLabel.setTypeface(null, android.graphics.Typeface.BOLD);
        freqLabel.setPadding(0, 12, 0, 4);
        fixedContainer.addView(freqLabel);

        final EditText freqInput = new EditText(this);
        freqInput.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
        freqInput.setText(existingMed != null ? String.valueOf(existingMed.getDropsPerDay()) : "4");
        fixedContainer.addView(freqInput);

        root.addView(fixedContainer);
        root.addView(taperContainer);

        boolean isTapering = existingMed != null && "TAPERING".equalsIgnoreCase(existingMed.getType());
        if (isTapering) {
            rbTaper.setChecked(true);
            fixedContainer.setVisibility(View.GONE);
            taperContainer.setVisibility(View.VISIBLE);
        } else {
            rbFixed.setChecked(true);
            fixedContainer.setVisibility(View.VISIBLE);
            taperContainer.setVisibility(View.GONE);
        }

        typeGroup.setOnCheckedChangeListener((group, checkedId) -> {
            if (checkedId == rbTaper.getId()) {
                fixedContainer.setVisibility(View.GONE);
                taperContainer.setVisibility(View.VISIBLE);
            } else {
                fixedContainer.setVisibility(View.VISIBLE);
                taperContainer.setVisibility(View.GONE);
            }
        });

        final List<MedPhase> phaseList = new ArrayList<>();
        if (existingMed != null && existingMed.getPhases() != null && !existingMed.getPhases().isEmpty()) {
            phaseList.addAll(existingMed.getPhases());
        } else {
            phaseList.add(new MedPhase(1, 4, 7, generateDefaultTimes(4)));
            phaseList.add(new MedPhase(2, 3, 7, generateDefaultTimes(3)));
            phaseList.add(new MedPhase(3, 2, 7, generateDefaultTimes(2)));
            phaseList.add(new MedPhase(4, 1, 7, generateDefaultTimes(1)));
        }

        TextView taperSummary = new TextView(this);
        taperSummary.setText("Standard 4-Week Taper: Week 1 (4x/day), Week 2 (3x/day), Week 3 (2x/day), Week 4 (1x/day). Total: 28 Days.");
        taperSummary.setTextSize(13);
        taperSummary.setPadding(0, 8, 0, 8);
        taperContainer.addView(taperSummary);

        builder.setView(root);
        builder.setPositiveButton("Save", (dialog, which) -> {
            String name = nameInput.getText().toString().trim();
            if (name.isEmpty()) name = "Eye Drop";
            String eye = rbLeft.isChecked() ? "LEFT" : "RIGHT";
            String type = rbFixed.isChecked() ? "FIXED" : "TAPERING";

            Medication med = existingMed != null ? existingMed : new Medication();
            med.setName(name);
            med.setEye(eye);
            med.setType(type);
            med.setStartDate(selectedStartDate[0]);

            if ("FIXED".equals(type)) {
                int dur = 14;
                try { dur = Integer.parseInt(durInput.getText().toString().trim()); } catch (Exception ignored) {}
                int freq = 4;
                try { freq = Integer.parseInt(freqInput.getText().toString().trim()); } catch (Exception ignored) {}
                if (dur <= 0) dur = 14;
                if (freq <= 0) freq = 1;
                med.setDurationDays(dur);
                med.setDropsPerDay(freq);
                med.setTimeList(generateDefaultTimes(freq));
            } else {
                med.setPhases(phaseList);
            }

            if (existingMed == null) {
                dbHelper.insertMedication(med);
            } else {
                dbHelper.updateMedication(med);
            }

            AlarmReceiver.scheduleAllAlarms(MainActivity.this);
            refreshAllViews();
        });

        builder.setNegativeButton("Cancel", null);
        builder.show();
    }

    private List<Integer> generateDefaultTimes(int dropsPerDay) {
        List<Integer> times = new ArrayList<>();
        switch (dropsPerDay) {
            case 1:
                times.add(8 * 60);
                break;
            case 2:
                times.add(8 * 60);
                times.add(20 * 60);
                break;
            case 3:
                times.add(8 * 60);
                times.add(14 * 60);
                times.add(20 * 60);
                break;
            case 4:
                times.add(8 * 60);
                times.add(12 * 60);
                times.add(16 * 60);
                times.add(20 * 60);
                break;
            case 5:
                times.add(8 * 60);
                times.add(11 * 60);
                times.add(14 * 60);
                times.add(17 * 60);
                times.add(20 * 60);
                break;
            case 6:
                times.add(8 * 60);
                times.add(10 * 60 + 30);
                times.add(13 * 60);
                times.add(15 * 60 + 30);
                times.add(18 * 60);
                times.add(20 * 60 + 30);
                break;
            default:
                times.add(8 * 60);
                break;
        }
        return times;
    }

    private void showStaggerSettingsDialog() {
        int currentDelay = dbHelper.getStaggerDelayMinutes();
        final int[] delays = {5, 10, 15};
        String[] options = {"5 Minutes (Standard)", "10 Minutes (Recommended)", "15 Minutes (Maximum)"};
        int selectedIndex = 0;
        for (int i = 0; i < delays.length; i++) {
            if (delays[i] == currentDelay) {
                selectedIndex = i;
                break;
            }
        }

        new AlertDialog.Builder(this)
                .setTitle("Anti-Washout Stagger Delay")
                .setSingleChoiceItems(options, selectedIndex, (dialog, which) -> {
                    dbHelper.setStaggerDelayMinutes(delays[which]);
                    AlarmReceiver.scheduleAllAlarms(MainActivity.this);
                    refreshAllViews();
                    dialog.dismiss();
                    Toast.makeText(MainActivity.this, "Stagger delay set to " + delays[which] + " minutes", Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton("Cancel", null)
                .show();
    }

    private int dpToPx(int dp) {
        float density = getResources().getDisplayMetrics().density;
        return Math.round(dp * density);
    }
}
EOF

echo "========================================================"
echo " Part 3 Setup Complete! MainActivity and Layouts Ready "
echo "========================================================"