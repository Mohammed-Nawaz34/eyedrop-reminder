#!/bin/bash
set -e

echo "=== STEP 1: Setting up Models, Database, and Clean 1-to-1 Alarms ==="

APP_DIR="app/src/main/java/com/example/eyedropreminder"
mkdir -p "$APP_DIR"

# 1. DateUtils.java
cat << 'EOF' > "$APP_DIR/DateUtils.java"
package com.example.eyedropreminder;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.Calendar;
import java.util.Date;
import java.util.Locale;

public class DateUtils {
    public static final String DATE_FORMAT = "yyyy-MM-dd";
    public static final String TIME_FORMAT_24 = "HH:mm";
    public static final String TIME_FORMAT_12 = "hh:mm a";

    public static String getTodayDateString() {
        return new SimpleDateFormat(DATE_FORMAT, Locale.US).format(new Date());
    }

    public static String format12Hour(String time24) {
        if (time24 == null || time24.trim().isEmpty()) return "--:--";
        try {
            SimpleDateFormat inFmt = new SimpleDateFormat(TIME_FORMAT_24, Locale.US);
            SimpleDateFormat outFmt = new SimpleDateFormat(TIME_FORMAT_12, Locale.US);
            Date d = inFmt.parse(time24.trim());
            return d != null ? outFmt.format(d) : time24;
        } catch (ParseException e) {
            return time24;
        }
    }

    public static String format24Hour(int hourOfDay, int minute) {
        return String.format(Locale.US, "%02d:%02d", hourOfDay, minute);
    }

    public static int parseTimeToMinutes(String time24) {
        if (time24 == null || !time24.contains(":")) return 0;
        try {
            String[] parts = time24.trim().split(":");
            return Integer.parseInt(parts[0]) * 60 + Integer.parseInt(parts[1]);
        } catch (Exception e) {
            return 0;
        }
    }

    public static String minutesTo24Hour(int totalMinutes) {
        int normalized = ((totalMinutes % 1440) + 1440) % 1440;
        int h = normalized / 60;
        int m = normalized % 60;
        return format24Hour(h, m);
    }

    public static int getDaysBetween(String startDateStr, String endDateStr) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            Date s = sdf.parse(startDateStr);
            Date e = sdf.parse(endDateStr);
            if (s == null || e == null) return 0;
            long diff = e.getTime() - s.getTime();
            return (int) (diff / (1000 * 60 * 60 * 24));
        } catch (Exception e) {
            return 0;
        }
    }
}
EOF

# 2. MedPhase.java
cat << 'EOF' > "$APP_DIR/MedPhase.java"
package com.example.eyedropreminder;

import java.io.Serializable;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

public class MedPhase implements Serializable {
    private long id;
    private long medId;
    private int phaseOrder;
    private int dropsPerDay;
    private int durationDays;
    private String doseTimesCsv;

    public MedPhase() {}

    public MedPhase(int phaseOrder, int dropsPerDay, int durationDays, String doseTimesCsv) {
        this.phaseOrder = phaseOrder;
        this.dropsPerDay = dropsPerDay;
        this.durationDays = durationDays;
        this.doseTimesCsv = doseTimesCsv;
    }

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }
    public long getMedId() { return medId; }
    public void setMedId(long medId) { this.medId = medId; }
    public int getPhaseOrder() { return phaseOrder; }
    public void setPhaseOrder(int phaseOrder) { this.phaseOrder = phaseOrder; }
    public int getDropsPerDay() { return dropsPerDay; }
    public void setDropsPerDay(int dropsPerDay) { this.dropsPerDay = dropsPerDay; }
    public int getDurationDays() { return durationDays; }
    public void setDurationDays(int durationDays) { this.durationDays = durationDays; }
    public String getDoseTimesCsv() { return doseTimesCsv; }
    public void setDoseTimesCsv(String doseTimesCsv) { this.doseTimesCsv = doseTimesCsv; }

    public List<String> getDoseTimesList() {
        List<String> list = new ArrayList<>();
        if (doseTimesCsv != null && !doseTimesCsv.trim().isEmpty()) {
            for (String t : doseTimesCsv.split(",")) {
                if (!t.trim().isEmpty()) list.add(t.trim());
            }
        }
        return list;
    }

    public void setDoseTimesList(List<String> times) {
        if (times == null || times.isEmpty()) {
            this.doseTimesCsv = "";
            return;
        }
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < times.size(); i++) {
            sb.append(times.get(i).trim());
            if (i < times.size() - 1) sb.append(",");
        }
        this.doseTimesCsv = sb.toString();
    }
}
EOF

# 3. Medication.java
cat << 'EOF' > "$APP_DIR/Medication.java"
package com.example.eyedropreminder;

import java.io.Serializable;
import java.util.ArrayList;
import java.util.List;

public class Medication implements Serializable {
    private long id;
    private String name;
    private String eye; // "LEFT" or "RIGHT"
    private boolean isTapering;
    private String startDate;
    private int durationDays;
    private int fixedFrequency;
    private String fixedDoseTimesCsv;
    private List<MedPhase> phases = new ArrayList<>();

    public Medication() {}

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
    public int getDurationDays() { return durationDays; }
    public void setDurationDays(int durationDays) { this.durationDays = durationDays; }
    public int getFixedFrequency() { return fixedFrequency; }
    public void setFixedFrequency(int fixedFrequency) { this.fixedFrequency = fixedFrequency; }
    public String getFixedDoseTimesCsv() { return fixedDoseTimesCsv; }
    public void setFixedDoseTimesCsv(String fixedDoseTimesCsv) { this.fixedDoseTimesCsv = fixedDoseTimesCsv; }
    public List<MedPhase> getPhases() { return phases; }
    public void setPhases(List<MedPhase> phases) { this.phases = phases; }

    public List<String> getFixedDoseTimesList() {
        List<String> list = new ArrayList<>();
        if (fixedDoseTimesCsv != null && !fixedDoseTimesCsv.trim().isEmpty()) {
            for (String t : fixedDoseTimesCsv.split(",")) {
                if (!t.trim().isEmpty()) list.add(t.trim());
            }
        }
        return list;
    }

    public void setFixedDoseTimesList(List<String> times) {
        if (times == null || times.isEmpty()) {
            this.fixedDoseTimesCsv = "";
            return;
        }
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < times.size(); i++) {
            sb.append(times.get(i).trim());
            if (i < times.size() - 1) sb.append(",");
        }
        this.fixedDoseTimesCsv = sb.toString();
    }
}
EOF

# 4. DailyReminderItem.java
cat << 'EOF' > "$APP_DIR/DailyReminderItem.java"
package com.example.eyedropreminder;

import java.io.Serializable;

public class DailyReminderItem implements Serializable, Comparable<DailyReminderItem> {
    private long medId;
    private String medName;
    private String eye;
    private String originalTime;   // HH:mm
    private String scheduledTime;  // HH:mm (adjusted for anti-washout staggering)
    private int doseIndex;
    private int totalDosesToday;
    private int staggerOffsetMinutes;
    private boolean isTaken;
    private String takenTimestamp;
    private boolean isMissed;
    private String phaseInfo;

    public DailyReminderItem() {}

    public long getMedId() { return medId; }
    public void setMedId(long medId) { this.medId = medId; }
    public String getMedName() { return medName; }
    public void setMedName(String medName) { this.medName = medName; }
    public String getEye() { return eye; }
    public void setEye(String eye) { this.eye = eye; }
    public String getOriginalTime() { return originalTime; }
    public void setOriginalTime(String originalTime) { this.originalTime = originalTime; }
    public String getScheduledTime() { return scheduledTime; }
    public void setScheduledTime(String scheduledTime) { this.scheduledTime = scheduledTime; }
    public int getDoseIndex() { return doseIndex; }
    public void setDoseIndex(int doseIndex) { this.doseIndex = doseIndex; }
    public int getTotalDosesToday() { return totalDosesToday; }
    public void setTotalDosesToday(int totalDosesToday) { this.totalDosesToday = totalDosesToday; }
    public int getStaggerOffsetMinutes() { return staggerOffsetMinutes; }
    public void setStaggerOffsetMinutes(int staggerOffsetMinutes) { this.staggerOffsetMinutes = staggerOffsetMinutes; }
    public boolean isTaken() { return isTaken; }
    public void setTaken(boolean taken) { isTaken = taken; }
    public String getTakenTimestamp() { return takenTimestamp; }
    public void setTakenTimestamp(String takenTimestamp) { this.takenTimestamp = takenTimestamp; }
    public boolean isMissed() { return isMissed; }
    public void setMissed(boolean missed) { isMissed = missed; }
    public String getPhaseInfo() { return phaseInfo; }
    public void setPhaseInfo(String phaseInfo) { this.phaseInfo = phaseInfo; }

    @Override
    public int compareTo(DailyReminderItem o) {
        int m1 = DateUtils.parseTimeToMinutes(this.scheduledTime);
        int m2 = DateUtils.parseTimeToMinutes(o.scheduledTime);
        if (m1 != m2) return Integer.compare(m1, m2);
        return Long.compare(this.medId, o.medId);
    }
}
EOF

# 5. DatabaseHelper.java
cat << 'EOF' > "$APP_DIR/DatabaseHelper.java"
package com.example.eyedropreminder;

import android.content.ContentValues;
import android.content.Context;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.database.sqlite.SQLiteOpenHelper;

import java.util.ArrayList;
import java.util.List;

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

    private DatabaseHelper(Context context) {
        super(context, DATABASE_NAME, null, DATABASE_VERSION);
    }

    @Override
    public void onCreate(SQLiteDatabase db) {
        db.execSQL("CREATE TABLE medications (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                "name TEXT NOT NULL," +
                "eye TEXT NOT NULL," +
                "is_tapering INTEGER NOT NULL DEFAULT 0," +
                "start_date TEXT NOT NULL," +
                "duration_days INTEGER NOT NULL DEFAULT 0," +
                "fixed_frequency INTEGER NOT NULL DEFAULT 1," +
                "fixed_dose_times TEXT" +
                ");");

        db.execSQL("CREATE TABLE med_phases (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                "med_id INTEGER NOT NULL," +
                "phase_order INTEGER NOT NULL," +
                "drops_per_day INTEGER NOT NULL," +
                "duration_days INTEGER NOT NULL," +
                "dose_times TEXT," +
                "FOREIGN KEY(med_id) REFERENCES medications(id) ON DELETE CASCADE" +
                ");");

        db.execSQL("CREATE TABLE daily_logs (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                "date_str TEXT NOT NULL," +
                "med_id INTEGER NOT NULL," +
                "dose_index INTEGER NOT NULL," +
                "scheduled_time TEXT NOT NULL," +
                "is_taken INTEGER NOT NULL DEFAULT 0," +
                "taken_timestamp TEXT," +
                "UNIQUE(date_str, med_id, dose_index)" +
                ");");

        db.execSQL("CREATE TABLE app_settings (" +
                "key TEXT PRIMARY KEY," +
                "value TEXT NOT NULL" +
                ");");

        ContentValues cv = new ContentValues();
        cv.put("key", "stagger_delay_minutes");
        cv.put("value", "5");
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
        Cursor c = db.rawQuery("SELECT value FROM app_settings WHERE key = 'stagger_delay_minutes'", null);
        int delay = 5;
        if (c != null && c.moveToFirst()) {
            try { delay = Integer.parseInt(c.getString(0)); } catch (Exception ignored) {}
            c.close();
        }
        return delay;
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
        long medId = -1;
        try {
            ContentValues cv = new ContentValues();
            cv.put("name", med.getName());
            cv.put("eye", med.getEye());
            cv.put("is_tapering", med.isTapering() ? 1 : 0);
            cv.put("start_date", med.getStartDate());
            cv.put("duration_days", med.getDurationDays());
            cv.put("fixed_frequency", med.getFixedFrequency());
            cv.put("fixed_dose_times", med.getFixedDoseTimesCsv());
            medId = db.insert("medications", null, cv);

            if (med.isTapering() && med.getPhases() != null) {
                for (MedPhase p : med.getPhases()) {
                    ContentValues pcv = new ContentValues();
                    pcv.put("med_id", medId);
                    pcv.put("phase_order", p.getPhaseOrder());
                    pcv.put("drops_per_day", p.getDropsPerDay());
                    pcv.put("duration_days", p.getDurationDays());
                    pcv.put("dose_times", p.getDoseTimesCsv());
                    db.insert("med_phases", null, pcv);
                }
            }
            db.setTransactionSuccessful();
        } finally {
            db.endTransaction();
        }
        return medId;
    }

    public void updateMedication(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        db.beginTransaction();
        try {
            ContentValues cv = new ContentValues();
            cv.put("name", med.getName());
            cv.put("eye", med.getEye());
            cv.put("is_tapering", med.isTapering() ? 1 : 0);
            cv.put("start_date", med.getStartDate());
            cv.put("duration_days", med.getDurationDays());
            cv.put("fixed_frequency", med.getFixedFrequency());
            cv.put("fixed_dose_times", med.getFixedDoseTimesCsv());
            db.update("medications", cv, "id = ?", new String[]{String.valueOf(med.getId())});

            db.delete("med_phases", "med_id = ?", new String[]{String.valueOf(med.getId())});
            if (med.isTapering() && med.getPhases() != null) {
                for (MedPhase p : med.getPhases()) {
                    ContentValues pcv = new ContentValues();
                    pcv.put("med_id", med.getId());
                    pcv.put("phase_order", p.getPhaseOrder());
                    pcv.put("drops_per_day", p.getDropsPerDay());
                    pcv.put("duration_days", p.getDurationDays());
                    pcv.put("dose_times", p.getDoseTimesCsv());
                    db.insert("med_phases", null, pcv);
                }
            }
            db.setTransactionSuccessful();
        } finally {
            db.endTransaction();
        }
    }

    public void deleteMedication(long medId) {
        SQLiteDatabase db = getWritableDatabase();
        db.beginTransaction();
        try {
            db.delete("daily_logs", "med_id = ?", new String[]{String.valueOf(medId)});
            db.delete("med_phases", "med_id = ?", new String[]{String.valueOf(medId)});
            db.delete("medications", "id = ?", new String[]{String.valueOf(medId)});
            db.setTransactionSuccessful();
        } finally {
            db.endTransaction();
        }
    }

    public List<Medication> getMedicationsByEye(String eye) {
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT id, name, eye, is_tapering, start_date, duration_days, fixed_frequency, fixed_dose_times FROM medications WHERE eye = ? ORDER BY id ASC", new String[]{eye});
        if (c != null && c.moveToFirst()) {
            do {
                Medication m = new Medication();
                m.setId(c.getLong(0));
                m.setName(c.getString(1));
                m.setEye(c.getString(2));
                m.setTapering(c.getInt(3) == 1);
                m.setStartDate(c.getString(4));
                m.setDurationDays(c.getInt(5));
                m.setFixedFrequency(c.getInt(6));
                m.setFixedDoseTimesCsv(c.getString(7));
                if (m.isTapering()) {
                    m.setPhases(getPhasesForMed(m.getId()));
                }
                list.add(m);
            } while (c.moveToNext());
            c.close();
        }
        return list;
    }

    public List<MedPhase> getPhasesForMed(long medId) {
        List<MedPhase> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT id, med_id, phase_order, drops_per_day, duration_days, dose_times FROM med_phases WHERE med_id = ? ORDER BY phase_order ASC", new String[]{String.valueOf(medId)});
        if (c != null && c.moveToFirst()) {
            do {
                MedPhase p = new MedPhase();
                p.setId(c.getLong(0));
                p.setMedId(c.getLong(1));
                p.setPhaseOrder(c.getInt(2));
                p.setDropsPerDay(c.getInt(3));
                p.setDurationDays(c.getInt(4));
                p.setDoseTimesCsv(c.getString(5));
                list.add(p);
            } while (c.moveToNext());
            c.close();
        }
        return list;
    }

    public void setDoseTaken(String dateStr, long medId, int doseIndex, String scheduledTime, boolean taken) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("date_str", dateStr);
        cv.put("med_id", medId);
        cv.put("dose_index", doseIndex);
        cv.put("scheduled_time", scheduledTime);
        cv.put("is_taken", taken ? 1 : 0);
        if (taken) {
            String timeNow = new java.text.SimpleDateFormat("hh:mm a", java.util.Locale.US).format(new java.util.Date());
            cv.put("taken_timestamp", timeNow);
        } else {
            cv.putNull("taken_timestamp");
        }
        db.insertWithOnConflict("daily_logs", null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public boolean isDoseTaken(String dateStr, long medId, int doseIndex) {
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT is_taken FROM daily_logs WHERE date_str = ? AND med_id = ? AND dose_index = ?", new String[]{dateStr, String.valueOf(medId), String.valueOf(doseIndex)});
        boolean taken = false;
        if (c != null && c.moveToFirst()) {
            taken = c.getInt(0) == 1;
            c.close();
        }
        return taken;
    }

    public String getDoseTakenTimestamp(String dateStr, long medId, int doseIndex) {
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT taken_timestamp FROM daily_logs WHERE date_str = ? AND med_id = ? AND dose_index = ? AND is_taken = 1", new String[]{dateStr, String.valueOf(medId), String.valueOf(doseIndex)});
        String ts = null;
        if (c != null && c.moveToFirst()) {
            ts = c.getString(0);
            c.close();
        }
        return ts;
    }
}
EOF

# 6. AlarmSoundService.java
cat << 'EOF' > "$APP_DIR/AlarmSoundService.java"
package com.example.eyedropreminder;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.media.AudioAttributes;
import android.media.AudioManager;
import android.media.MediaPlayer;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.IBinder;
import android.os.VibrationEffect;
import android.os.Vibrator;

import java.util.HashSet;
import java.util.Set;

public class AlarmSoundService extends Service {
    public static final String CHANNEL_ID = "eyedrop_alarm_channel_v3";
    public static final String ACTION_SILENCE = "com.example.eyedropreminder.ACTION_SILENCE";
    public static final String ACTION_DISMISS = "com.example.eyedropreminder.ACTION_DISMISS";
    public static final String ACTION_MARK_TAKEN = "com.example.eyedropreminder.ACTION_MARK_TAKEN";

    private static final Set<Integer> activeNotifIds = new HashSet<>();
    private MediaPlayer mediaPlayer;
    private Vibrator vibrator;

    public static void stopRinging(Context context) {
        try {
            Intent intent = new Intent(context, AlarmSoundService.class);
            context.stopService(intent);
        } catch (Exception ignored) {}
    }

    @Override
    public IBinder onBind(Intent intent) { return null; }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent != null && (ACTION_SILENCE.equals(intent.getAction()) || ACTION_DISMISS.equals(intent.getAction()) || ACTION_MARK_TAKEN.equals(intent.getAction()))) {
            stopSelf();
            return START_NOT_STICKY;
        }

        String medName = intent != null && intent.getStringExtra("med_name") != null ? intent.getStringExtra("med_name") : "Eye Drop";
        String eye = intent != null && intent.getStringExtra("eye") != null ? intent.getStringExtra("eye") : "Recovery";
        String scheduledTime = intent != null && intent.getStringExtra("scheduled_time") != null ? intent.getStringExtra("scheduled_time") : "";
        long medId = intent != null ? intent.getLongExtra("med_id", -1) : -1;
        int doseIndex = intent != null ? intent.getIntExtra("dose_index", -1) : -1;
        int notifId = intent != null ? intent.getIntExtra("notif_id", 1001) : 1001;

        createNotificationChannel();

        Intent openIntent = new Intent(this, MainActivity.class);
        openIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent contentPendingIntent = PendingIntent.getActivity(this, notifId, openIntent, PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0));

        // 1. Mark As Taken Intent with isolated Request Code
        Intent takenIntent = new Intent(this, NotificationActionReceiver.class);
        takenIntent.setAction(ACTION_MARK_TAKEN);
        takenIntent.putExtra("notif_id", notifId);
        takenIntent.putExtra("med_id", medId);
        takenIntent.putExtra("dose_index", doseIndex);
        takenIntent.putExtra("scheduled_time", scheduledTime);
        PendingIntent takenPendingIntent = PendingIntent.getBroadcast(this, (notifId * 7) + 1, takenIntent, PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0));

        // 2. Silence Intent with isolated Request Code
        Intent silenceIntent = new Intent(this, NotificationActionReceiver.class);
        silenceIntent.setAction(ACTION_SILENCE);
        silenceIntent.putExtra("notif_id", notifId);
        PendingIntent silencePendingIntent = PendingIntent.getBroadcast(this, (notifId * 7) + 2, silenceIntent, PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0));

        // 3. Dismiss Intent with isolated Request Code
        Intent dismissIntent = new Intent(this, NotificationActionReceiver.class);
        dismissIntent.setAction(ACTION_DISMISS);
        dismissIntent.putExtra("notif_id", notifId);
        PendingIntent dismissPendingIntent = PendingIntent.getBroadcast(this, (notifId * 7) + 3, dismissIntent, PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0));

        String eyeLabel = "LEFT".equalsIgnoreCase(eye) ? "Left Eye (Pink)" : "Right Eye (Green)";
        String timeDisplay = !scheduledTime.isEmpty() ? DateUtils.format12Hour(scheduledTime) : "Now";

        Notification.Builder builder;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            builder = new Notification.Builder(this, CHANNEL_ID);
        } else {
            builder = new Notification.Builder(this);
            builder.setPriority(Notification.PRIORITY_MAX);
        }

        builder.setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
                .setContentTitle("💧 Eye Drop Due: " + medName + " (" + eyeLabel + ")")
                .setContentText("Time for " + eyeLabel + " dose at " + timeDisplay)
                .setContentIntent(contentPendingIntent)
                .setDeleteIntent(dismissPendingIntent)
                .setAutoCancel(true);

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            builder.setCategory(Notification.CATEGORY_ALARM);
        }

        // Action 1: Mark As Taken
        builder.addAction(android.R.drawable.checkbox_on_background, "✓ MARK AS TAKEN", takenPendingIntent);
        // Action 2: Silence
        builder.addAction(android.R.drawable.ic_lock_power_off, "🔕 SILENCE", silencePendingIntent);

        Notification notification = builder.build();

        // CLEAN 1:1 POSTING - Prevents duplicate notifications
        if (activeNotifIds.isEmpty()) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(notifId, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK);
            } else {
                startForeground(notifId, notification);
            }
        } else {
            NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm != null) {
                nm.notify(notifId, notification);
            }
        }
        activeNotifIds.add(notifId);

        playRingtoneAndVibrate();
        return START_NOT_STICKY;
    }

    private void playRingtoneAndVibrate() {
        try {
            if (mediaPlayer != null) {
                try { mediaPlayer.stop(); mediaPlayer.release(); } catch (Exception ignored) {}
                mediaPlayer = null;
            }
            Uri alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (alarmUri == null) alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
            if (alarmUri == null) alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE);

            mediaPlayer = new MediaPlayer();
            mediaPlayer.setDataSource(this, alarmUri);
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                mediaPlayer.setAudioAttributes(new AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build());
            } else {
                mediaPlayer.setAudioStreamType(AudioManager.STREAM_ALARM);
            }
            mediaPlayer.setLooping(true);
            mediaPlayer.prepare();
            mediaPlayer.start();
        } catch (Exception e) {
            e.printStackTrace();
        }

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

    private void createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel channel = new NotificationChannel(
                    CHANNEL_ID,
                    "Eye Drop Surgery Alarms",
                    NotificationManager.IMPORTANCE_HIGH
            );
            channel.setDescription("Critical medication alarms for eye surgery recovery");
            channel.enableVibration(true);
            NotificationManager nm = getSystemService(NotificationManager.class);
            if (nm != null) nm.createNotificationChannel(channel);
        }
    }

    @Override
    public void onDestroy() {
        super.onDestroy();
        activeNotifIds.clear();
        if (mediaPlayer != null) {
            try {
                if (mediaPlayer.isPlaying()) mediaPlayer.stop();
                mediaPlayer.release();
            } catch (Exception ignored) {}
            mediaPlayer = null;
        }
        if (vibrator != null) {
            try { vibrator.cancel(); } catch (Exception ignored) {}
        }
    }
}
EOF

# 7. AlarmReceiver.java
cat << 'EOF' > "$APP_DIR/AlarmReceiver.java"
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import android.os.PowerManager;

public class AlarmReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        PowerManager pm = (PowerManager) context.getSystemService(Context.POWER_SERVICE);
        PowerManager.WakeLock wakeLock = null;
        if (pm != null) {
            wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "EyeDropReminder:AlarmWakeLock");
            wakeLock.acquire(15000);
        }

        Intent serviceIntent = new Intent(context, AlarmSoundService.class);
        if (intent != null) {
            serviceIntent.putExtra("med_name", intent.getStringExtra("med_name"));
            serviceIntent.putExtra("eye", intent.getStringExtra("eye"));
            serviceIntent.putExtra("scheduled_time", intent.getStringExtra("scheduled_time"));
            serviceIntent.putExtra("med_id", intent.getLongExtra("med_id", -1));
            serviceIntent.putExtra("dose_index", intent.getIntExtra("dose_index", -1));
            serviceIntent.putExtra("notif_id", intent.getIntExtra("notif_id", 1001));
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(serviceIntent);
        } else {
            context.startService(serviceIntent);
        }
    }
}
EOF

# 8. NotificationActionReceiver.java
cat << 'EOF' > "$APP_DIR/NotificationActionReceiver.java"
package com.example.eyedropreminder;

import android.app.NotificationManager;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class NotificationActionReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        AlarmSoundService.stopRinging(context);

        if (intent != null) {
            int notifId = intent.getIntExtra("notif_id", -1);
            NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm != null && notifId != -1) {
                nm.cancel(notifId);
            }

            // Handle Direct "Mark As Taken" from Notification Banner
            if (AlarmSoundService.ACTION_MARK_TAKEN.equals(intent.getAction())) {
                long medId = intent.getLongExtra("med_id", -1);
                int doseIndex = intent.getIntExtra("dose_index", -1);
                String scheduledTime = intent.getStringExtra("scheduled_time");
                if (medId != -1 && doseIndex != -1) {
                    String todayStr = DateUtils.getTodayDateString();
                    DatabaseHelper.getInstance(context).setDoseTaken(todayStr, medId, doseIndex, scheduledTime, true);
                    AlarmScheduler.rescheduleAll(context);
                }
            }
        }
    }
}
EOF

# 9. BootReceiver.java
cat << 'EOF' > "$APP_DIR/BootReceiver.java"
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class BootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (Intent.ACTION_BOOT_COMPLETED.equals(intent.getAction()) ||
            "android.intent.action.QUICKBOOT_POWERON".equals(intent.getAction())) {
            AlarmScheduler.rescheduleAll(context);
        }
    }
}
EOF

# 10. AlarmScheduler.java
cat << 'EOF' > "$APP_DIR/AlarmScheduler.java"
package com.example.eyedropreminder;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.os.Build;

import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class AlarmScheduler {

    public static List<DailyReminderItem> getTodayScheduleForEye(Context context, String eye) {
        DatabaseHelper db = DatabaseHelper.getInstance(context);
        String today = DateUtils.getTodayDateString();
        int staggerDelay = db.getStaggerDelayMinutes();
        List<Medication> meds = db.getMedicationsByEye(eye);

        List<DailyReminderItem> rawItems = new ArrayList<>();
        for (Medication m : meds) {
            int daysSinceStart = DateUtils.getDaysBetween(m.getStartDate(), today);
            if (daysSinceStart < 0) continue;

            if (!m.isTapering()) {
                if (m.getDurationDays() > 0 && daysSinceStart >= m.getDurationDays()) continue;
                List<String> times = m.getFixedDoseTimesList();
                for (int i = 0; i < times.size(); i++) {
                    DailyReminderItem item = new DailyReminderItem();
                    item.setMedId(m.getId());
                    item.setMedName(m.getName());
                    item.setEye(m.getEye());
                    item.setOriginalTime(times.get(i));
                    item.setDoseIndex(i);
                    item.setTotalDosesToday(times.size());
                    item.setPhaseInfo("Standard Fixed");
                    rawItems.add(item);
                }
            } else {
                List<MedPhase> phases = m.getPhases();
                int accumulatedDays = 0;
                MedPhase currentPhase = null;
                int currentPhaseIndex = 0;

                for (int pIdx = 0; pIdx < phases.size(); pIdx++) {
                    MedPhase p = phases.get(pIdx);
                    if (daysSinceStart >= accumulatedDays && daysSinceStart < (accumulatedDays + p.getDurationDays())) {
                        currentPhase = p;
                        currentPhaseIndex = pIdx + 1;
                        break;
                    }
                    accumulatedDays += p.getDurationDays();
                }

                if (currentPhase != null) {
                    List<String> times = currentPhase.getDoseTimesList();
                    for (int i = 0; i < times.size(); i++) {
                        DailyReminderItem item = new DailyReminderItem();
                        item.setMedId(m.getId());
                        item.setMedName(m.getName());
                        item.setEye(m.getEye());
                        item.setOriginalTime(times.get(i));
                        item.setDoseIndex(i);
                        item.setTotalDosesToday(times.size());
                        item.setPhaseInfo("Phase " + currentPhaseIndex + " (" + currentPhase.getDropsPerDay() + "x/day)");
                        rawItems.add(item);
                    }
                }
            }
        }

        // Anti-washout staggering calculation
        Map<Integer, List<DailyReminderItem>> minuteGroups = new HashMap<>();
        for (DailyReminderItem item : rawItems) {
            int mins = DateUtils.parseTimeToMinutes(item.getOriginalTime());
            if (!minuteGroups.containsKey(mins)) {
                minuteGroups.put(mins, new ArrayList<>());
            }
            minuteGroups.get(mins).add(item);
        }

        List<DailyReminderItem> finalItems = new ArrayList<>();
        Calendar nowCal = Calendar.getInstance();
        int nowMinutes = nowCal.get(Calendar.HOUR_OF_DAY) * 60 + nowCal.get(Calendar.MINUTE);

        for (Map.Entry<Integer, List<DailyReminderItem>> entry : minuteGroups.entrySet()) {
            int originalMins = entry.getKey();
            List<DailyReminderItem> group = entry.getValue();
            for (int i = 0; i < group.size(); i++) {
                DailyReminderItem it = group.get(i);
                int offset = i * staggerDelay;
                int staggeredMins = originalMins + offset;
                it.setStaggerOffsetMinutes(offset);
                it.setScheduledTime(DateUtils.minutesTo24Hour(staggeredMins));

                boolean taken = db.isDoseTaken(today, it.getMedId(), it.getDoseIndex());
                it.setTaken(taken);
                if (taken) {
                    it.setTakenTimestamp(db.getDoseTakenTimestamp(today, it.getMedId(), it.getDoseIndex()));
                    it.setMissed(false);
                } else {
                    it.setMissed(staggeredMins < nowMinutes);
                }
                finalItems.add(it);
            }
        }

        Collections.sort(finalItems);
        return finalItems;
    }

    public static void rescheduleAll(Context context) {
        AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;

        List<DailyReminderItem> leftItems = getTodayScheduleForEye(context, "LEFT");
        List<DailyReminderItem> rightItems = getTodayScheduleForEye(context, "RIGHT");

        List<DailyReminderItem> allItems = new ArrayList<>();
        allItems.addAll(leftItems);
        allItems.addAll(rightItems);

        Calendar now = Calendar.getInstance();

        for (DailyReminderItem item : allItems) {
            if (item.isTaken()) continue;

            int itemMins = DateUtils.parseTimeToMinutes(item.getScheduledTime());
            Calendar alarmCal = Calendar.getInstance();
            alarmCal.set(Calendar.HOUR_OF_DAY, itemMins / 60);
            alarmCal.set(Calendar.MINUTE, itemMins % 60);
            alarmCal.set(Calendar.SECOND, 0);
            alarmCal.set(Calendar.MILLISECOND, 0);

            if (alarmCal.before(now)) continue;

            int eyePrefix = "LEFT".equalsIgnoreCase(item.getEye()) ? 100000 : 200000;
            int reqCode = (int) (eyePrefix + (item.getMedId() * 1000) + (itemMins * 10) + item.getDoseIndex());

            Intent intent = new Intent(context, AlarmReceiver.class);
            intent.putExtra("med_name", item.getMedName());
            intent.putExtra("eye", item.getEye());
            intent.putExtra("scheduled_time", item.getScheduledTime());
            intent.putExtra("med_id", item.getMedId());
            intent.putExtra("dose_index", item.getDoseIndex());
            intent.putExtra("notif_id", reqCode);

            PendingIntent pi = PendingIntent.getBroadcast(
                    context,
                    reqCode,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
            );

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, alarmCal.getTimeInMillis(), pi);
            } else {
                am.setExact(AlarmManager.RTC_WAKEUP, alarmCal.getTimeInMillis(), pi);
            }
        }
    }
}
EOF

echo "STEP 1 COMPLETE: Clean 1-to-1 alarm notifications successfully configured."