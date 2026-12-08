#!/usr/bin/env bash
set -e

echo "=== [Step 1] Building Data, Models, DB & Alarm Engine ==="

PACKAGE_DIR="app/src/main/java/com/example/eyedropreminder"
mkdir -p "$PACKAGE_DIR"

# ---------------------------------------------------------------------------
# 1. DateUtils.java
# ---------------------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/DateUtils.java"
package com.example.eyedropreminder;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class DateUtils {
    private static final SimpleDateFormat YYYY_MM_DD = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
    private static final SimpleDateFormat DISPLAY_TIME = new SimpleDateFormat("h:mm a", Locale.US);
    private static final SimpleDateFormat TIME_24 = new SimpleDateFormat("HH:mm", Locale.US);
    private static final SimpleDateFormat HUMAN_DATE = new SimpleDateFormat("EEE, MMM d, yyyy", Locale.US);

    public static synchronized String formatYyyyMmDd(Calendar cal) {
        return YYYY_MM_DD.format(cal.getTime());
    }

    public static synchronized String formatHumanDate(Calendar cal) {
        return HUMAN_DATE.format(cal.getTime());
    }

    public static synchronized String getCurrentDateYyyyMmDd() {
        return YYYY_MM_DD.format(new Date());
    }

    public static synchronized String getCurrentHhMm() {
        return TIME_24.format(new Date());
    }

    public static boolean isToday(Calendar cal) {
        Calendar today = Calendar.getInstance();
        return today.get(Calendar.YEAR) == cal.get(Calendar.YEAR) &&
               today.get(Calendar.DAY_OF_YEAR) == cal.get(Calendar.DAY_OF_YEAR);
    }

    public static synchronized String formatDisplayTime(String hhMm) {
        if (hhMm == null || !hhMm.contains(":")) return hhMm;
        try {
            Date d = TIME_24.parse(hhMm.trim());
            return DISPLAY_TIME.format(d);
        } catch (Exception e) {
            return hhMm;
        }
    }

    public static synchronized String addMinutesToTime(String hhMm, int minutesToAdd) {
        try {
            Date d = TIME_24.parse(hhMm.trim());
            Calendar c = Calendar.getInstance();
            c.setTime(d);
            c.add(Calendar.MINUTE, minutesToAdd);
            return TIME_24.format(c.getTime());
        } catch (Exception e) {
            return hhMm;
        }
    }

    public static int parseMinutesSinceMidnight(String hhMm) {
        try {
            String[] parts = hhMm.trim().split(":");
            return Integer.parseInt(parts[0]) * 60 + Integer.parseInt(parts[1]);
        } catch (Exception e) {
            return 0;
        }
    }

    public static int daysBetween(String startYyyyMmDd, String endYyyyMmDd) {
        try {
            Date d1 = YYYY_MM_DD.parse(startYyyyMmDd);
            Date d2 = YYYY_MM_DD.parse(endYyyyMmDd);
            long diff = d2.getTime() - d1.getTime();
            return (int) (diff / (1000 * 60 * 60 * 24));
        } catch (Exception e) {
            return 0;
        }
    }

    public static List<String> generateEvenlySpacedTimes(int drops, String startTimeStr) {
        List<String> list = new ArrayList<>();
        if (drops <= 0) drops = 1;
        int startMins = parseMinutesSinceMidnight(startTimeStr != null ? startTimeStr : "08:00");
        int wakingMinutes = 14 * 60; // 14 hours awake span
        int step = (drops > 1) ? (wakingMinutes / (drops - 1)) : 0;

        for (int i = 0; i < drops; i++) {
            int currentMins = startMins + (i * step);
            int h = (currentMins / 60) % 24;
            int m = currentMins % 60;
            list.add(String.format(Locale.US, "%02d:%02d", h, m));
        }
        return list;
    }
}
EOF

# ---------------------------------------------------------------------------
# 2. MedPhase.java
# ---------------------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/MedPhase.java"
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.List;

public class MedPhase {
    private long id;
    private long medId;
    private int phaseOrder;
    private int durationDays;
    private int dropsPerDay;
    private List<String> scheduledTimesList;

    public MedPhase(long id, long medId, int phaseOrder, int durationDays, int dropsPerDay, List<String> scheduledTimesList) {
        this.id = id;
        this.medId = medId;
        this.phaseOrder = phaseOrder;
        this.durationDays = durationDays;
        this.dropsPerDay = dropsPerDay;
        this.scheduledTimesList = scheduledTimesList != null ? scheduledTimesList : new ArrayList<>();
    }

    public MedPhase(long id, long medId, int phaseOrder, int durationDays, int dropsPerDay, String timesCsv) {
        this.id = id;
        this.medId = medId;
        this.phaseOrder = phaseOrder;
        this.durationDays = durationDays;
        this.dropsPerDay = dropsPerDay;
        this.scheduledTimesList = new ArrayList<>();
        if (timesCsv != null && !timesCsv.trim().isEmpty()) {
            String[] parts = timesCsv.split(",");
            for (String p : parts) {
                if (!p.trim().isEmpty()) {
                    this.scheduledTimesList.add(p.trim());
                }
            }
        }
    }

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public long getMedId() { return medId; }
    public void setMedId(long medId) { this.medId = medId; }

    public int getPhaseOrder() { return phaseOrder; }
    public void setPhaseOrder(int phaseOrder) { this.phaseOrder = phaseOrder; }

    public int getDurationDays() { return durationDays; }
    public void setDurationDays(int durationDays) { this.durationDays = durationDays; }

    public int getDropsPerDay() { return dropsPerDay; }
    public void setDropsPerDay(int dropsPerDay) { this.dropsPerDay = dropsPerDay; }

    public List<String> getScheduledTimesList() { return scheduledTimesList; }
    public void setScheduledTimes(List<String> list) { this.scheduledTimesList = list; }

    public String getScheduledTimesCsv() {
        if (scheduledTimesList == null || scheduledTimesList.isEmpty()) return "";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < scheduledTimesList.size(); i++) {
            if (i > 0) sb.append(",");
            sb.append(scheduledTimesList.get(i).trim());
        }
        return sb.toString();
    }
}
EOF

# ---------------------------------------------------------------------------
# 3. Medication.java
# ---------------------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/Medication.java"
package com.example.eyedropreminder;

public class Medication {
    private long id;
    private String name;
    private String eye;
    private boolean isTapering;
    private String startDate;
    private boolean isActive;
    private String notes;

    public Medication(long id, String name, String eye, boolean isTapering, String startDate, boolean isActive, String notes) {
        this.id = id;
        this.name = name;
        this.eye = eye;
        this.isTapering = isTapering;
        this.startDate = startDate;
        this.isActive = isActive;
        this.notes = notes;
    }

    public Medication(String name, String eye, boolean isTapering, String startDate, boolean isActive, String notes) {
        this(0, name, eye, isTapering, startDate, isActive, notes);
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

    public boolean isActive() { return isActive; }
    public void setActive(boolean active) { isActive = active; }

    public String getNotes() { return notes; }
    public void setNotes(String notes) { this.notes = notes; }
}
EOF

# ---------------------------------------------------------------------------
# 4. DailyReminderItem.java
# ---------------------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/DailyReminderItem.java"
package com.example.eyedropreminder;

public class DailyReminderItem {
    private long medId;
    private String medName;
    private String eye;
    private String phaseName;
    private int doseIndex;
    private String originalScheduledTime;
    private String effectiveScheduledTime;
    private int staggerOffsetMinutes;
    private boolean isTaken;
    private String takenTime;
    private boolean isMissed;

    public DailyReminderItem(long medId, String medName, String eye, String phaseName, int doseIndex,
                             String originalScheduledTime, String effectiveScheduledTime,
                             int staggerOffsetMinutes, boolean isTaken, String takenTime, boolean isMissed) {
        this.medId = medId;
        this.medName = medName;
        this.eye = eye;
        this.phaseName = phaseName;
        this.doseIndex = doseIndex;
        this.originalScheduledTime = originalScheduledTime;
        this.effectiveScheduledTime = effectiveScheduledTime;
        this.staggerOffsetMinutes = staggerOffsetMinutes;
        this.isTaken = isTaken;
        this.takenTime = takenTime;
        this.isMissed = isMissed;
    }

    public long getMedId() { return medId; }
    public String getMedName() { return medName; }
    public String getEye() { return eye; }
    public String getPhaseName() { return phaseName; }
    public int getDoseIndex() { return doseIndex; }
    public String getOriginalScheduledTime() { return originalScheduledTime; }
    public String getEffectiveScheduledTime() { return effectiveScheduledTime; }
    public int getStaggerOffsetMinutes() { return staggerOffsetMinutes; }
    public boolean isTaken() { return isTaken; }
    public String getTakenTime() { return takenTime; }
    public boolean isMissed() { return isMissed; }
}
EOF

# ---------------------------------------------------------------------------
# 5. DatabaseHelper.java
# ---------------------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/DatabaseHelper.java"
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

    public static final String TABLE_MEDS = "medications";
    public static final String TABLE_PHASES = "med_phases";
    public static final String TABLE_LOGS = "daily_logs";
    public static final String TABLE_SETTINGS = "app_settings";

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
        db.execSQL("CREATE TABLE " + TABLE_MEDS + " (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "name TEXT NOT NULL, " +
                "eye TEXT NOT NULL, " +
                "is_tapering INTEGER NOT NULL, " +
                "start_date TEXT NOT NULL, " +
                "is_active INTEGER DEFAULT 1, " +
                "notes TEXT);");

        db.execSQL("CREATE TABLE " + TABLE_PHASES + " (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "med_id INTEGER NOT NULL, " +
                "phase_order INTEGER NOT NULL, " +
                "duration_days INTEGER NOT NULL, " +
                "drops_per_day INTEGER NOT NULL, " +
                "scheduled_times TEXT NOT NULL);");

        db.execSQL("CREATE TABLE " + TABLE_LOGS + " (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "med_id INTEGER NOT NULL, " +
                "dose_index INTEGER NOT NULL, " +
                "log_date TEXT NOT NULL, " +
                "taken_time TEXT, " +
                "is_taken INTEGER NOT NULL, " +
                "UNIQUE(med_id, dose_index, log_date));");

        db.execSQL("CREATE TABLE " + TABLE_SETTINGS + " (" +
                "key TEXT PRIMARY KEY, " +
                "value TEXT);");

        ContentValues cv = new ContentValues();
        cv.put("key", "stagger_delay_minutes");
        cv.put("value", "5");
        db.insert(TABLE_SETTINGS, null, cv);
    }

    @Override
    public void onUpgrade(SQLiteDatabase db, int oldVersion, int newVersion) {
        // Safe migrations preserved for future schema changes
    }

    public int getStaggerDelayMinutes() {
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.query(TABLE_SETTINGS, new String[]{"value"}, "key = ?", new String[]{"stagger_delay_minutes"}, null, null, null);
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
        db.insertWithOnConflict(TABLE_SETTINGS, null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public long addMedication(Medication med, List<MedPhase> phases) {
        SQLiteDatabase db = getWritableDatabase();
        db.beginTransaction();
        long medId = -1;
        try {
            ContentValues cv = new ContentValues();
            cv.put("name", med.getName());
            cv.put("eye", med.getEye());
            cv.put("is_tapering", med.isTapering() ? 1 : 0);
            cv.put("start_date", med.getStartDate());
            cv.put("is_active", med.isActive() ? 1 : 0);
            cv.put("notes", med.getNotes());
            medId = db.insert(TABLE_MEDS, null, cv);

            if (phases != null) {
                for (int i = 0; i < phases.size(); i++) {
                    MedPhase ph = phases.get(i);
                    ContentValues pCv = new ContentValues();
                    pCv.put("med_id", medId);
                    pCv.put("phase_order", i);
                    pCv.put("duration_days", ph.getDurationDays());
                    pCv.put("drops_per_day", ph.getDropsPerDay());
                    pCv.put("scheduled_times", ph.getScheduledTimesCsv());
                    db.insert(TABLE_PHASES, null, pCv);
                }
            }
            db.setTransactionSuccessful();
        } finally {
            db.endTransaction();
        }
        return medId;
    }

    public List<Medication> getMedicationsForEye(String eye) {
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.query(TABLE_MEDS, null, "eye = ? AND is_active = 1", new String[]{eye}, null, null, "id ASC");
        if (c != null && c.moveToFirst()) {
            do {
                list.add(new Medication(
                        c.getLong(c.getColumnIndexOrThrow("id")),
                        c.getString(c.getColumnIndexOrThrow("name")),
                        c.getString(c.getColumnIndexOrThrow("eye")),
                        c.getInt(c.getColumnIndexOrThrow("is_tapering")) == 1,
                        c.getString(c.getColumnIndexOrThrow("start_date")),
                        c.getInt(c.getColumnIndexOrThrow("is_active")) == 1,
                        c.getString(c.getColumnIndexOrThrow("notes"))
                ));
            } while (c.moveToNext());
            c.close();
        }
        return list;
    }

    public List<MedPhase> getPhasesForMedication(long medId) {
        List<MedPhase> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.query(TABLE_PHASES, null, "med_id = ?", new String[]{String.valueOf(medId)}, null, null, "phase_order ASC");
        if (c != null && c.moveToFirst()) {
            do {
                list.add(new MedPhase(
                        c.getLong(c.getColumnIndexOrThrow("id")),
                        c.getLong(c.getColumnIndexOrThrow("med_id")),
                        c.getInt(c.getColumnIndexOrThrow("phase_order")),
                        c.getInt(c.getColumnIndexOrThrow("duration_days")),
                        c.getInt(c.getColumnIndexOrThrow("drops_per_day")),
                        c.getString(c.getColumnIndexOrThrow("scheduled_times"))
                ));
            } while (c.moveToNext());
            c.close();
        }
        return list;
    }

    public void updatePhases(long medId, List<MedPhase> phases) {
        SQLiteDatabase db = getWritableDatabase();
        db.beginTransaction();
        try {
            db.delete(TABLE_PHASES, "med_id = ?", new String[]{String.valueOf(medId)});
            for (int i = 0; i < phases.size(); i++) {
                MedPhase ph = phases.get(i);
                ContentValues cv = new ContentValues();
                cv.put("med_id", medId);
                cv.put("phase_order", i);
                cv.put("duration_days", ph.getDurationDays());
                cv.put("drops_per_day", ph.getDropsPerDay());
                cv.put("scheduled_times", ph.getScheduledTimesCsv());
                db.insert(TABLE_PHASES, null, cv);
            }
            db.setTransactionSuccessful();
        } finally {
            db.endTransaction();
        }
    }

    public void deleteMedication(long medId) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete(TABLE_MEDS, "id = ?", new String[]{String.valueOf(medId)});
        db.delete(TABLE_PHASES, "med_id = ?", new String[]{String.valueOf(medId)});
        db.delete(TABLE_LOGS, "med_id = ?", new String[]{String.valueOf(medId)});
    }

    public void markDoseTaken(long medId, int doseIndex, String yyyyMmDd, String timeHhMm) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("med_id", medId);
        cv.put("dose_index", doseIndex);
        cv.put("log_date", yyyyMmDd);
        cv.put("taken_time", timeHhMm);
        cv.put("is_taken", 1);
        db.insertWithOnConflict(TABLE_LOGS, null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public void markDoseUntaken(long medId, int doseIndex, String yyyyMmDd) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete(TABLE_LOGS, "med_id = ? AND dose_index = ? AND log_date = ?",
                new String[]{String.valueOf(medId), String.valueOf(doseIndex), yyyyMmDd});
    }

    public List<DailyReminderItem> getDailySchedule(String eye, String yyyyMmDd) {
        List<DailyReminderItem> rawList = new ArrayList<>();
        List<Medication> meds = getMedicationsForEye(eye);
        String today = DateUtils.getCurrentDateYyyyMmDd();
        String currentHhMm = DateUtils.getCurrentHhMm();
        int staggerDelay = getStaggerDelayMinutes();

        SQLiteDatabase db = getReadableDatabase();

        for (Medication med : meds) {
            int dayOffset = DateUtils.daysBetween(med.getStartDate(), yyyyMmDd);
            if (dayOffset < 0) continue;

            List<MedPhase> phases = getPhasesForMedication(med.getId());
            int accumDays = 0;
            MedPhase activePhase = null;
            int phaseIdx = 0;

            for (int i = 0; i < phases.size(); i++) {
                MedPhase p = phases.get(i);
                if (dayOffset >= accumDays && dayOffset < (accumDays + p.getDurationDays())) {
                    activePhase = p;
                    phaseIdx = i;
                    break;
                }
                accumDays += p.getDurationDays();
            }

            if (activePhase == null) continue;

            String phaseName = med.isTapering()
                    ? ("Phase " + (phaseIdx + 1) + " (" + activePhase.getDropsPerDay() + "x)")
                    : ("Fixed (" + activePhase.getDropsPerDay() + "x)");

            List<String> times = activePhase.getScheduledTimesList();
            for (int d = 0; d < times.size(); d++) {
                String schedTime = times.get(d);
                boolean isTaken = false;
                String takenTime = "";

                Cursor logC = db.query(TABLE_LOGS, new String[]{"is_taken", "taken_time"},
                        "med_id = ? AND dose_index = ? AND log_date = ?",
                        new String[]{String.valueOf(med.getId()), String.valueOf(d), yyyyMmDd},
                        null, null, null);
                if (logC != null && logC.moveToFirst()) {
                    isTaken = logC.getInt(0) == 1;
                    takenTime = logC.getString(1);
                    logC.close();
                }

                rawList.add(new DailyReminderItem(
                        med.getId(), med.getName(), eye, phaseName, d,
                        schedTime, schedTime, 0, isTaken, takenTime, false
                ));
            }
        }

        // Sort chronologically by original scheduled time
        Collections.sort(rawList, Comparator.comparingInt(o -> DateUtils.parseMinutesSinceMidnight(o.getOriginalScheduledTime())));

        // Apply anti-washout staggering for drops on the same eye sharing the same minute
        Map<Integer, Integer> occupiedSlots = new HashMap<>();
        List<DailyReminderItem> staggeredList = new ArrayList<>();

        for (DailyReminderItem item : rawList) {
            int originalMins = DateUtils.parseMinutesSinceMidnight(item.getOriginalScheduledTime());
            int targetMins = originalMins;
            int offsetMins = 0;

            while (occupiedSlots.containsKey(targetMins)) {
                offsetMins += staggerDelay;
                targetMins = originalMins + offsetMins;
            }
            occupiedSlots.put(targetMins, 1);

            String effectiveTime = (offsetMins == 0)
                    ? item.getOriginalScheduledTime()
                    : DateUtils.addMinutesToTime(item.getOriginalScheduledTime(), offsetMins);

            boolean isMissed = false;
            if (!item.isTaken()) {
                if (yyyyMmDd.compareTo(today) < 0) {
                    isMissed = true;
                } else if (yyyyMmDd.equals(today)) {
                    if (DateUtils.parseMinutesSinceMidnight(effectiveTime) < DateUtils.parseMinutesSinceMidnight(currentHhMm)) {
                        isMissed = true;
                    }
                }
            }

            staggeredList.add(new DailyReminderItem(
                    item.getMedId(), item.getMedName(), item.getEye(), item.getPhaseName(),
                    item.getDoseIndex(), item.getOriginalScheduledTime(), effectiveTime,
                    offsetMins, item.isTaken(), item.getTakenTime(), isMissed
            ));
        }

        // Final sort by effective staggered time
        Collections.sort(staggeredList, Comparator.comparingInt(o -> DateUtils.parseMinutesSinceMidnight(o.getEffectiveScheduledTime())));
        return staggeredList;
    }
}
EOF

# ---------------------------------------------------------------------------
# 6. AlarmSoundService.java
# ---------------------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/AlarmSoundService.java"
package com.example.eyedropreminder;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.graphics.Color;
import android.media.AudioAttributes;
import android.media.AudioManager;
import android.media.MediaPlayer;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.IBinder;
import android.os.VibrationEffect;
import android.os.Vibrator;

public class AlarmSoundService extends Service {

    public static final String ACTION_START_ALARM = "com.example.eyedropreminder.ACTION_START_ALARM";
    public static final String ACTION_STOP_ALARM  = "com.example.eyedropreminder.ACTION_STOP_ALARM";
    public static final String ACTION_DISMISS     = "com.example.eyedropreminder.ACTION_DISMISS";
    public static final String ACTION_SILENCE     = "com.example.eyedropreminder.ACTION_SILENCE";

    public static final String EXTRA_MED_ID   = "med_id";
    public static final String EXTRA_MED_NAME = "med_name";
    public static final String EXTRA_EYE      = "eye";
    public static final String EXTRA_PHASE    = "phase";

    private static final String CHANNEL_ID = "EYEDROP_SURGERY_ALARM_CHANNEL";
    private MediaPlayer mediaPlayer;
    private Vibrator vibrator;

    public static void stopRinging(Context context) {
        try {
            Intent intent = new Intent(context, AlarmSoundService.class);
            intent.setAction(ACTION_STOP_ALARM);
            context.startService(intent);
        } catch (Exception ignored) {}
    }

    @Override
    public IBinder onBind(Intent intent) { return null; }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent == null) return START_NOT_STICKY;
        String action = intent.getAction();

        if (ACTION_STOP_ALARM.equals(action) || ACTION_DISMISS.equals(action) || ACTION_SILENCE.equals(action)) {
            stopAlarmPlayback();
            stopForeground(true);
            stopSelf();
            return START_NOT_STICKY;
        }

        if (ACTION_START_ALARM.equals(action)) {
            long medId = intent.getLongExtra(EXTRA_MED_ID, 1);
            String medName = intent.getStringExtra(EXTRA_MED_NAME);
            String eye = intent.getStringExtra(EXTRA_EYE);
            String phase = intent.getStringExtra(EXTRA_PHASE);

            createNotificationChannel();
            startAlarmPlayback();

            Notification notification = buildNotification(medId, medName, eye, phase);
            int notifId = (int) (medId + 1000);

            if (Build.VERSION.SDK_INT >= 29) {
                startForeground(notifId, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK);
            } else {
                startForeground(notifId, notification);
            }
        }

        return START_NOT_STICKY;
    }

    private void startAlarmPlayback() {
        stopAlarmPlayback();
        try {
            Uri alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (alarmUri == null) alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);

            mediaPlayer = new MediaPlayer();
            mediaPlayer.setDataSource(this, alarmUri);

            AudioAttributes attrs = new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build();
            mediaPlayer.setAudioAttributes(attrs);
            mediaPlayer.setAudioStreamType(AudioManager.STREAM_ALARM);
            mediaPlayer.setLooping(true);
            mediaPlayer.prepare();
            mediaPlayer.start();
        } catch (Exception ignored) {}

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

    private void stopAlarmPlayback() {
        try {
            if (mediaPlayer != null) {
                if (mediaPlayer.isPlaying()) mediaPlayer.stop();
                mediaPlayer.reset();
                mediaPlayer.release();
                mediaPlayer = null;
            }
        } catch (Exception ignored) {}

        try {
            if (vibrator != null) {
                vibrator.cancel();
                vibrator = null;
            }
        } catch (Exception ignored) {}
    }

    private Notification buildNotification(long medId, String medName, String eye, String phase) {
        int flag = (Build.VERSION.SDK_INT >= 23) ? PendingIntent.FLAG_IMMUTABLE : 0;

        Intent openApp = new Intent(this, MainActivity.class);
        openApp.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent piOpen = PendingIntent.getActivity(this, (int) medId, openApp, flag);

        Intent silenceIntent = new Intent(this, NotificationActionReceiver.class);
        silenceIntent.setAction(ACTION_SILENCE);
        PendingIntent piSilence = PendingIntent.getBroadcast(this, (int) (medId + 500), silenceIntent, flag);

        Intent dismissIntent = new Intent(this, NotificationActionReceiver.class);
        dismissIntent.setAction(ACTION_DISMISS);
        PendingIntent piDismiss = PendingIntent.getBroadcast(this, (int) (medId + 600), dismissIntent, flag);

        Notification.Builder b = (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O)
                ? new Notification.Builder(this, CHANNEL_ID)
                : new Notification.Builder(this);

        b.setContentTitle("💧 Eye Drop Due: " + (medName != null ? medName : "Medication"))
         .setContentText((eye != null ? eye : "") + " Eye • " + (phase != null ? phase : ""))
         .setSmallIcon(android.R.drawable.ic_popup_reminder)
         .setContentIntent(piOpen)
         .setDeleteIntent(piDismiss)
         .setOngoing(true)
         .setAutoCancel(false)
         .addAction(android.R.drawable.ic_lock_silent_mode, "🔕 SILENCE", piSilence)
         .addAction(android.R.drawable.ic_menu_view, "OPEN APP", piOpen);

        if (Build.VERSION.SDK_INT >= 21) {
            b.setCategory(Notification.CATEGORY_ALARM);
            b.setVisibility(Notification.VISIBILITY_PUBLIC);
        }

        return b.build();
    }

    private void createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationManager nm = getSystemService(NotificationManager.class);
            if (nm != null) {
                NotificationChannel ch = new NotificationChannel(
                        CHANNEL_ID, "Eye Drop Surgery Reminders", NotificationManager.IMPORTANCE_HIGH);
                ch.setDescription("Ringing alarms for post-cataract eye drop recovery");
                ch.enableVibration(true);
                ch.setBypassDnd(true);
                nm.createNotificationChannel(ch);
            }
        }
    }

    @Override
    public void onDestroy() {
        stopAlarmPlayback();
        super.onDestroy();
    }
}
EOF

# ---------------------------------------------------------------------------
# 7. AlarmReceiver.java
# ---------------------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/AlarmReceiver.java"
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
        serviceIntent.setAction(AlarmSoundService.ACTION_START_ALARM);
        if (intent.getExtras() != null) {
            serviceIntent.putExtras(intent.getExtras());
        }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(serviceIntent);
            } else {
                context.startService(serviceIntent);
            }
        } catch (Exception ignored) {}
    }
}
EOF

# ---------------------------------------------------------------------------
# 8. NotificationActionReceiver.java
# ---------------------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/NotificationActionReceiver.java"
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class NotificationActionReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        AlarmSoundService.stopRinging(context);
    }
}
EOF

# ---------------------------------------------------------------------------
# 9. AlarmScheduler.java
# ---------------------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/AlarmScheduler.java"
package com.example.eyedropreminder;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.os.Build;

import java.util.Calendar;
import java.util.List;

public class AlarmScheduler {

    public static void rescheduleAll(Context context) {
        scheduleAll(context);
    }

    public static void scheduleAll(Context context) {
        AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;

        DatabaseHelper db = DatabaseHelper.getInstance(context);
        String today = DateUtils.getCurrentDateYyyyMmDd();
        int curMins = DateUtils.parseMinutesSinceMidnight(DateUtils.getCurrentHhMm());

        scheduleForEyeAndDate(context, am, db, "LEFT", today, curMins);
        scheduleForEyeAndDate(context, am, db, "RIGHT", today, curMins);
    }

    private static void scheduleForEyeAndDate(Context context, AlarmManager am, DatabaseHelper db,
                                              String eye, String yyyyMmDd, int curMins) {
        List<DailyReminderItem> items = db.getDailySchedule(eye, yyyyMmDd);
        int flag = PendingIntent.FLAG_UPDATE_CURRENT | ((Build.VERSION.SDK_INT >= 23) ? PendingIntent.FLAG_IMMUTABLE : 0);

        for (DailyReminderItem item : items) {
            if (item.isTaken()) continue;

            int itemMins = DateUtils.parseMinutesSinceMidnight(item.getEffectiveScheduledTime());
            if (itemMins <= curMins) continue;

            Calendar cal = Calendar.getInstance();
            cal.set(Calendar.HOUR_OF_DAY, itemMins / 60);
            cal.set(Calendar.MINUTE, itemMins % 60);
            cal.set(Calendar.SECOND, 0);
            cal.set(Calendar.MILLISECOND, 0);

            Intent intent = new Intent(context, AlarmReceiver.class);
            intent.putExtra(AlarmSoundService.EXTRA_MED_ID, item.getMedId());
            intent.putExtra(AlarmSoundService.EXTRA_MED_NAME, item.getMedName());
            intent.putExtra(AlarmSoundService.EXTRA_EYE, item.getEye());
            intent.putExtra(AlarmSoundService.EXTRA_PHASE, item.getPhaseName());

            int requestCode = (int) (item.getMedId() * 10000 + (itemMins * 10) + item.getDoseIndex());
            PendingIntent pi = PendingIntent.getBroadcast(context, requestCode, intent, flag);

            long triggerAt = cal.getTimeInMillis();
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi);
            } else {
                am.setExact(AlarmManager.RTC_WAKEUP, triggerAt, pi);
            }
        }
    }
}
EOF

# ---------------------------------------------------------------------------
# 10. BootReceiver.java
# ---------------------------------------------------------------------------
cat << 'EOF' > "$PACKAGE_DIR/BootReceiver.java"
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class BootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        AlarmScheduler.rescheduleAll(context);
    }
}
EOF

echo "=== [Step 1] Completed Successfully: All Data & Alarm Classes Built ==="
```

---

### Step 2: Update `setup_ui_main.sh`

Now replace `setup_ui_main.sh` with the following clean version that references the unified package without subpackage imports:

```bash
#!/usr/bin/env bash
set -e

echo "=== [Step 2] Building Complete Native UI (MainActivity.java) ==="

PACKAGE_DIR="app/src/main/java/com/example/eyedropreminder"
mkdir -p "$PACKAGE_DIR"

cat << 'EOF' > "$PACKAGE_DIR/MainActivity.java"
package com.example.eyedropreminder;

import android.app.Activity;
import android.app.AlertDialog;
import android.app.DatePickerDialog;
import android.app.TimePickerDialog;
import android.content.Context;
import android.content.DialogInterface;
import android.content.Intent;
import android.content.res.Configuration;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.PowerManager;
import android.provider.Settings;
import android.text.InputType;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.EditText;
import android.widget.HorizontalScrollView;
import android.widget.LinearLayout;
import android.widget.RadioButton;
import android.widget.RadioGroup;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

import java.util.ArrayList;
import java.util.Calendar;
import java.util.List;
import java.util.Locale;

public class MainActivity extends Activity {

    // Brand Eye Colors
    private static final int COLOR_LEFT_PINK_PRIMARY   = Color.parseColor("#D81B60");
    private static final int COLOR_LEFT_PINK_ACCENT    = Color.parseColor("#EC407A");
    private static final int COLOR_RIGHT_GREEN_PRIMARY = Color.parseColor("#2E7D32");
    private static final int COLOR_RIGHT_GREEN_ACCENT  = Color.parseColor("#66BB6A");

    // Status Colors
    private static final int COLOR_STATUS_TAKEN_BG     = Color.parseColor("#16A34A");
    private static final int COLOR_STATUS_MISSED_BG    = Color.parseColor("#D97706");
    private static final int COLOR_STATUS_UPCOMING_BG  = Color.parseColor("#2563EB");

    // State Variables
    private DatabaseHelper dbHelper;
    private String selectedEye = "LEFT";
    private int selectedTab = 0; // 0 = Schedule, 1 = Dashboard
    private Calendar currentDate = Calendar.getInstance();

    // UI Containers
    private LinearLayout rootLayout;
    private LinearLayout headerLayout;
    private LinearLayout eyeTabContainer;
    private LinearLayout subTabContainer;
    private LinearLayout dateNavContainer;
    private ScrollView contentScrollView;
    private LinearLayout contentContainer;

    // Navigation Views
    private TextView btnLeftEyeTab;
    private TextView btnRightEyeTab;
    private TextView btnScheduleTab;
    private TextView btnDashboardTab;
    private TextView tvDateDisplay;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        dbHelper = DatabaseHelper.getInstance(this);

        // Instantly silence any ringing alarm when app opens
        AlarmSoundService.stopRinging(this);

        buildProgrammaticUI();
        checkBatteryOptimization();
    }

    @Override
    protected void onResume() {
        super.onResume();
        AlarmSoundService.stopRinging(this);
        refreshCurrentView();
    }

    private boolean isNightMode() {
        return (getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES;
    }

    private int getSurfaceColor() {
        return isNightMode() ? Color.parseColor("#121212") : Color.parseColor("#F8F9FA");
    }

    private int getCardBgColor() {
        return isNightMode() ? Color.parseColor("#1E1E1E") : Color.parseColor("#FFFFFF");
    }

    private int getCardBorderColor() {
        return isNightMode() ? Color.parseColor("#2D2D2D") : Color.parseColor("#E2E8F0");
    }

    private int getPrimaryTextColor() {
        return isNightMode() ? Color.parseColor("#F1F5F9") : Color.parseColor("#0F172A");
    }

    private int getSecondaryTextColor() {
        return isNightMode() ? Color.parseColor("#94A3B8") : Color.parseColor("#64748B");
    }

    private int getActiveEyePrimaryColor() {
        return "LEFT".equals(selectedEye) ? COLOR_LEFT_PINK_PRIMARY : COLOR_RIGHT_GREEN_PRIMARY;
    }

    private void buildProgrammaticUI() {
        rootLayout = new LinearLayout(this);
        rootLayout.setOrientation(LinearLayout.VERTICAL);
        rootLayout.setBackgroundColor(getSurfaceColor());
        rootLayout.setLayoutParams(new ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));

        buildHeader();
        rootLayout.addView(headerLayout);

        buildEyeTabs();
        rootLayout.addView(eyeTabContainer);

        buildSubTabs();
        rootLayout.addView(subTabContainer);

        buildDateNavigator();
        rootLayout.addView(dateNavContainer);

        contentScrollView = new ScrollView(this);
        contentScrollView.setLayoutParams(new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, 0, 1.0f));
        contentScrollView.setFillViewport(true);

        contentContainer = new LinearLayout(this);
        contentContainer.setOrientation(LinearLayout.VERTICAL);
        contentContainer.setPadding(dpToPx(16), dpToPx(12), dpToPx(16), dpToPx(32));
        contentScrollView.addView(contentContainer);

        rootLayout.addView(contentScrollView);
        setContentView(rootLayout);

        refreshCurrentView();
    }

    private void buildHeader() {
        headerLayout = new LinearLayout(this);
        headerLayout.setOrientation(LinearLayout.HORIZONTAL);
        headerLayout.setGravity(Gravity.CENTER_VERTICAL);
        headerLayout.setPadding(dpToPx(16), dpToPx(12), dpToPx(16), dpToPx(12));
        headerLayout.setBackgroundColor(getCardBgColor());

        LinearLayout titleCol = new LinearLayout(this);
        titleCol.setOrientation(LinearLayout.VERTICAL);
        titleCol.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));

        TextView tvTitle = new TextView(this);
        tvTitle.setText("Eye Drop Recovery");
        tvTitle.setTextSize(TypedValue.COMPLEX_UNIT_SP, 20);
        tvTitle.setTypeface(Typeface.DEFAULT_BOLD);
        tvTitle.setTextColor(getPrimaryTextColor());
        titleCol.addView(tvTitle);

        TextView tvSub = new TextView(this);
        tvSub.setText("Post-Cataract Surgery Manager");
        tvSub.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        tvSub.setTextColor(getSecondaryTextColor());
        titleCol.addView(tvSub);

        headerLayout.addView(titleCol);

        Button btnStagger = new Button(this);
        btnStagger.setText("⚙ Anti-Washout");
        btnStagger.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnStagger.setTypeface(Typeface.DEFAULT_BOLD);
        btnStagger.setTextColor(getPrimaryTextColor());
        btnStagger.setBackground(createPillDrawable(getCardBorderColor(), dpToPx(16)));
        btnStagger.setPadding(dpToPx(12), dpToPx(6), dpToPx(12), dpToPx(6));
        btnStagger.setOnClickListener(v -> showStaggerDelayDialog());
        headerLayout.addView(btnStagger);
    }

    private void buildEyeTabs() {
        eyeTabContainer = new LinearLayout(this);
        eyeTabContainer.setOrientation(LinearLayout.HORIZONTAL);
        eyeTabContainer.setPadding(dpToPx(16), dpToPx(10), dpToPx(16), dpToPx(6));

        btnLeftEyeTab = new TextView(this);
        btnLeftEyeTab.setText("LEFT EYE (Pink)");
        btnLeftEyeTab.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        btnLeftEyeTab.setTypeface(Typeface.DEFAULT_BOLD);
        btnLeftEyeTab.setGravity(Gravity.CENTER);
        btnLeftEyeTab.setPadding(0, dpToPx(12), 0, dpToPx(12));
        LinearLayout.LayoutParams lpLeft = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f);
        lpLeft.setMarginEnd(dpToPx(8));
        btnLeftEyeTab.setLayoutParams(lpLeft);
        btnLeftEyeTab.setOnClickListener(v -> {
            selectedEye = "LEFT";
            refreshCurrentView();
        });
        eyeTabContainer.addView(btnLeftEyeTab);

        btnRightEyeTab = new TextView(this);
        btnRightEyeTab.setText("RIGHT EYE (Green)");
        btnRightEyeTab.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        btnRightEyeTab.setTypeface(Typeface.DEFAULT_BOLD);
        btnRightEyeTab.setGravity(Gravity.CENTER);
        btnRightEyeTab.setPadding(0, dpToPx(12), 0, dpToPx(12));
        LinearLayout.LayoutParams lpRight = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f);
        btnRightEyeTab.setLayoutParams(lpRight);
        btnRightEyeTab.setOnClickListener(v -> {
            selectedEye = "RIGHT";
            refreshCurrentView();
        });
        eyeTabContainer.addView(btnRightEyeTab);
    }

    private void buildSubTabs() {
        subTabContainer = new LinearLayout(this);
        subTabContainer.setOrientation(LinearLayout.HORIZONTAL);
        subTabContainer.setPadding(dpToPx(16), dpToPx(4), dpToPx(16), dpToPx(8));

        btnScheduleTab = new TextView(this);
        btnScheduleTab.setText("Today's Schedule");
        btnScheduleTab.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        btnScheduleTab.setTypeface(Typeface.DEFAULT_BOLD);
        btnScheduleTab.setGravity(Gravity.CENTER);
        btnScheduleTab.setPadding(0, dpToPx(8), 0, dpToPx(8));
        LinearLayout.LayoutParams lpSched = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f);
        lpSched.setMarginEnd(dpToPx(8));
        btnScheduleTab.setLayoutParams(lpSched);
        btnScheduleTab.setOnClickListener(v -> {
            selectedTab = 0;
            refreshCurrentView();
        });
        subTabContainer.addView(btnScheduleTab);

        btnDashboardTab = new TextView(this);
        btnDashboardTab.setText("Medication Dashboard");
        btnDashboardTab.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        btnDashboardTab.setTypeface(Typeface.DEFAULT_BOLD);
        btnDashboardTab.setGravity(Gravity.CENTER);
        btnDashboardTab.setPadding(0, dpToPx(8), 0, dpToPx(8));
        LinearLayout.LayoutParams lpDash = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f);
        btnDashboardTab.setLayoutParams(lpDash);
        btnDashboardTab.setOnClickListener(v -> {
            selectedTab = 1;
            refreshCurrentView();
        });
        subTabContainer.addView(btnDashboardTab);
    }

    private void buildDateNavigator() {
        dateNavContainer = new LinearLayout(this);
        dateNavContainer.setOrientation(LinearLayout.HORIZONTAL);
        dateNavContainer.setGravity(Gravity.CENTER_VERTICAL);
        dateNavContainer.setPadding(dpToPx(16), dpToPx(4), dpToPx(16), dpToPx(10));

        Button btnPrev = new Button(this);
        btnPrev.setText("◀ PREV");
        btnPrev.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnPrev.setTypeface(Typeface.DEFAULT_BOLD);
        btnPrev.setTextColor(getPrimaryTextColor());
        btnPrev.setBackground(createCardDrawable(getCardBgColor(), getCardBorderColor(), dpToPx(8)));
        btnPrev.setOnClickListener(v -> {
            currentDate.add(Calendar.DAY_OF_MONTH, -1);
            refreshCurrentView();
        });
        dateNavContainer.addView(btnPrev);

        tvDateDisplay = new TextView(this);
        tvDateDisplay.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));
        tvDateDisplay.setGravity(Gravity.CENTER);
        tvDateDisplay.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        tvDateDisplay.setTypeface(Typeface.DEFAULT_BOLD);
        tvDateDisplay.setTextColor(getPrimaryTextColor());
        tvDateDisplay.setOnClickListener(v -> {
            currentDate = Calendar.getInstance();
            refreshCurrentView();
        });
        dateNavContainer.addView(tvDateDisplay);

        Button btnNext = new Button(this);
        btnNext.setText("NEXT ▶");
        btnNext.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnNext.setTypeface(Typeface.DEFAULT_BOLD);
        btnNext.setTextColor(getPrimaryTextColor());
        btnNext.setBackground(createCardDrawable(getCardBgColor(), getCardBorderColor(), dpToPx(8)));
        btnNext.setOnClickListener(v -> {
            currentDate.add(Calendar.DAY_OF_MONTH, 1);
            refreshCurrentView();
        });
        dateNavContainer.addView(btnNext);
    }

    private void updateTabStyles() {
        boolean isLeft = "LEFT".equals(selectedEye);

        if (isLeft) {
            btnLeftEyeTab.setBackground(createPillDrawable(COLOR_LEFT_PINK_PRIMARY, dpToPx(12)));
            btnLeftEyeTab.setTextColor(Color.WHITE);
            btnRightEyeTab.setBackground(createPillDrawable(getCardBgColor(), dpToPx(12)));
            btnRightEyeTab.setTextColor(getSecondaryTextColor());
        } else {
            btnLeftEyeTab.setBackground(createPillDrawable(getCardBgColor(), dpToPx(12)));
            btnLeftEyeTab.setTextColor(getSecondaryTextColor());
            btnRightEyeTab.setBackground(createPillDrawable(COLOR_RIGHT_GREEN_PRIMARY, dpToPx(12)));
            btnRightEyeTab.setTextColor(Color.WHITE);
        }

        int activeColor = getActiveEyePrimaryColor();
        if (selectedTab == 0) {
            btnScheduleTab.setBackground(createPillDrawable(activeColor, dpToPx(8)));
            btnScheduleTab.setTextColor(Color.WHITE);
            btnDashboardTab.setBackground(createPillDrawable(getCardBgColor(), dpToPx(8)));
            btnDashboardTab.setTextColor(getSecondaryTextColor());
            dateNavContainer.setVisibility(View.VISIBLE);
        } else {
            btnScheduleTab.setBackground(createPillDrawable(getCardBgColor(), dpToPx(8)));
            btnScheduleTab.setTextColor(getSecondaryTextColor());
            btnDashboardTab.setBackground(createPillDrawable(activeColor, dpToPx(8)));
            btnDashboardTab.setTextColor(Color.WHITE);
            dateNavContainer.setVisibility(View.GONE);
        }
    }

    private void refreshCurrentView() {
        updateTabStyles();
        contentContainer.removeAllViews();

        if (selectedTab == 0) {
            renderScheduleView();
        } else {
            renderDashboardView();
        }
    }

    // ---------------------------------------------------------------------------
    // 1. TODAY'S SCHEDULE VIEW
    // ---------------------------------------------------------------------------
    private void renderScheduleView() {
        String yyyyMmDd = DateUtils.formatYyyyMmDd(currentDate);
        String humanDate = DateUtils.formatHumanDate(currentDate);
        boolean isToday = DateUtils.isToday(currentDate);

        tvDateDisplay.setText(humanDate + (isToday ? " (TODAY)" : ""));

        List<DailyReminderItem> items = dbHelper.getDailySchedule(selectedEye, yyyyMmDd);
        if (items.isEmpty()) {
            renderEmptySchedule();
            return;
        }

        int takenCount = 0;
        for (DailyReminderItem item : items) {
            if (item.isTaken()) takenCount++;
        }

        LinearLayout progressCard = new LinearLayout(this);
        progressCard.setOrientation(LinearLayout.HORIZONTAL);
        progressCard.setGravity(Gravity.CENTER_VERTICAL);
        progressCard.setPadding(dpToPx(16), dpToPx(12), dpToPx(16), dpToPx(12));
        progressCard.setBackground(createCardDrawable(getCardBgColor(), getCardBorderColor(), dpToPx(12)));
        LinearLayout.LayoutParams lpProgress = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lpProgress.setMargins(0, 0, 0, dpToPx(16));
        progressCard.setLayoutParams(lpProgress);

        TextView tvProg = new TextView(this);
        tvProg.setText("Daily Progress: " + takenCount + " of " + items.size() + " doses completed");
        tvProg.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvProg.setTypeface(Typeface.DEFAULT_BOLD);
        tvProg.setTextColor(getActiveEyePrimaryColor());
        progressCard.addView(tvProg);

        contentContainer.addView(progressCard);

        for (DailyReminderItem item : items) {
            contentContainer.addView(createScheduleCard(item, yyyyMmDd));
        }
    }

    private void renderEmptySchedule() {
        LinearLayout emptyLayout = new LinearLayout(this);
        emptyLayout.setOrientation(LinearLayout.VERTICAL);
        emptyLayout.setGravity(Gravity.CENTER);
        emptyLayout.setPadding(dpToPx(24), dpToPx(48), dpToPx(24), dpToPx(48));

        TextView tvIcon = new TextView(this);
        tvIcon.setText("💧");
        tvIcon.setTextSize(TypedValue.COMPLEX_UNIT_SP, 48);
        tvIcon.setGravity(Gravity.CENTER);
        emptyLayout.addView(tvIcon);

        TextView tvMsg = new TextView(this);
        tvMsg.setText("No eye drops scheduled for " + selectedEye + " EYE on this date.");
        tvMsg.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        tvMsg.setTypeface(Typeface.DEFAULT_BOLD);
        tvMsg.setTextColor(getPrimaryTextColor());
        tvMsg.setGravity(Gravity.CENTER);
        tvMsg.setPadding(0, dpToPx(12), 0, dpToPx(16));
        emptyLayout.addView(tvMsg);

        Button btnAdd = new Button(this);
        btnAdd.setText("+ ADD MEDICATION");
        btnAdd.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        btnAdd.setTypeface(Typeface.DEFAULT_BOLD);
        btnAdd.setTextColor(Color.WHITE);
        btnAdd.setBackground(createPillDrawable(getActiveEyePrimaryColor(), dpToPx(10)));
        btnAdd.setPadding(dpToPx(24), dpToPx(12), dpToPx(24), dpToPx(12));
        btnAdd.setOnClickListener(v -> showAddMedicationDialog());
        emptyLayout.addView(btnAdd);

        contentContainer.addView(emptyLayout);
    }

    private View createScheduleCard(DailyReminderItem item, String yyyyMmDd) {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setPadding(dpToPx(16), dpToPx(16), dpToPx(16), dpToPx(16));
        card.setBackground(createCardDrawable(getCardBgColor(), getCardBorderColor(), dpToPx(14)));
        LinearLayout.LayoutParams lpCard = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lpCard.setMargins(0, 0, 0, dpToPx(14));
        card.setLayoutParams(lpCard);

        LinearLayout topRow = new LinearLayout(this);
        topRow.setOrientation(LinearLayout.HORIZONTAL);
        topRow.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvTime = new TextView(this);
        tvTime.setText(DateUtils.formatDisplayTime(item.getEffectiveScheduledTime()));
        tvTime.setTextSize(TypedValue.COMPLEX_UNIT_SP, 20);
        tvTime.setTypeface(Typeface.DEFAULT_BOLD);
        tvTime.setTextColor(getPrimaryTextColor());
        topRow.addView(tvTime);

        View spacer = new View(this);
        topRow.addView(spacer, new LinearLayout.LayoutParams(0, 1, 1.0f));

        TextView tvBadge = new TextView(this);
        tvBadge.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
        tvBadge.setTypeface(Typeface.DEFAULT_BOLD);
        tvBadge.setPadding(dpToPx(10), dpToPx(4), dpToPx(10), dpToPx(4));

        if (item.isTaken()) {
            tvBadge.setText("✓ TAKEN (" + item.getTakenTime() + ")");
            tvBadge.setTextColor(Color.WHITE);
            tvBadge.setBackground(createPillDrawable(COLOR_STATUS_TAKEN_BG, dpToPx(6)));
        } else if (item.isMissed()) {
            tvBadge.setText("! MISSED");
            tvBadge.setTextColor(Color.WHITE);
            tvBadge.setBackground(createPillDrawable(COLOR_STATUS_MISSED_BG, dpToPx(6)));
        } else {
            tvBadge.setText("UPCOMING");
            tvBadge.setTextColor(Color.WHITE);
            tvBadge.setBackground(createPillDrawable(COLOR_STATUS_UPCOMING_BG, dpToPx(6)));
        }
        topRow.addView(tvBadge);
        card.addView(topRow);

        if (item.getStaggerOffsetMinutes() > 0) {
            TextView tvStagger = new TextView(this);
            tvStagger.setText("⏳ +" + item.getStaggerOffsetMinutes() + "m Staggered to prevent washout");
            tvStagger.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
            tvStagger.setTextColor(COLOR_STATUS_MISSED_BG);
            tvStagger.setPadding(0, dpToPx(2), 0, dpToPx(2));
            card.addView(tvStagger);
        }

        TextView tvName = new TextView(this);
        tvName.setText(item.getMedName());
        tvName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 16);
        tvName.setTypeface(Typeface.DEFAULT_BOLD);
        tvName.setTextColor(getActiveEyePrimaryColor());
        tvName.setPadding(0, dpToPx(6), 0, dpToPx(2));
        card.addView(tvName);

        TextView tvPhaseInfo = new TextView(this);
        tvPhaseInfo.setText(item.getPhaseName() + " • Dose " + (item.getDoseIndex() + 1));
        tvPhaseInfo.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        tvPhaseInfo.setTextColor(getSecondaryTextColor());
        tvPhaseInfo.setPadding(0, 0, 0, dpToPx(12));
        card.addView(tvPhaseInfo);

        if (!item.isTaken()) {
            Button btnTake = new Button(this);
            btnTake.setText("✓ MARK AS TAKEN");
            btnTake.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            btnTake.setTypeface(Typeface.DEFAULT_BOLD);
            btnTake.setTextColor(Color.WHITE);
            btnTake.setBackground(createPillDrawable(getActiveEyePrimaryColor(), dpToPx(10)));
            btnTake.setPadding(0, dpToPx(14), 0, dpToPx(14));
            LinearLayout.LayoutParams lpBtn = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(52));
            btnTake.setLayoutParams(lpBtn);
            btnTake.setOnClickListener(v -> {
                String nowTime = DateUtils.getCurrentHhMm();
                dbHelper.markDoseTaken(item.getMedId(), item.getDoseIndex(), yyyyMmDd, nowTime);
                AlarmScheduler.scheduleAll(this);
                refreshCurrentView();
                Toast.makeText(this, "Dose marked as taken at " + nowTime, Toast.LENGTH_SHORT).show();
            });
            card.addView(btnTake);
        } else {
            TextView tvUndo = new TextView(this);
            tvUndo.setText("Tap to undo taken status");
            tvUndo.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
            tvUndo.setTextColor(getSecondaryTextColor());
            tvUndo.setGravity(Gravity.CENTER);
            tvUndo.setPadding(0, dpToPx(8), 0, 0);
            tvUndo.setOnClickListener(v -> {
                dbHelper.markDoseUntaken(item.getMedId(), item.getDoseIndex(), yyyyMmDd);
                AlarmScheduler.scheduleAll(this);
                refreshCurrentView();
            });
            card.addView(tvUndo);
        }

        return card;
    }

    // ---------------------------------------------------------------------------
    // 2. MEDICATION DASHBOARD VIEW
    // ---------------------------------------------------------------------------
    private void renderDashboardView() {
        Button btnAdd = new Button(this);
        btnAdd.setText("+ ADD NEW MEDICATION (" + selectedEye + " EYE)");
        btnAdd.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        btnAdd.setTypeface(Typeface.DEFAULT_BOLD);
        btnAdd.setTextColor(Color.WHITE);
        btnAdd.setBackground(createPillDrawable(getActiveEyePrimaryColor(), dpToPx(10)));
        btnAdd.setPadding(0, dpToPx(14), 0, dpToPx(14));
        LinearLayout.LayoutParams lpAdd = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(52));
        lpAdd.setMargins(0, 0, 0, dpToPx(16));
        btnAdd.setLayoutParams(lpAdd);
        btnAdd.setOnClickListener(v -> showAddMedicationDialog());
        contentContainer.addView(btnAdd);

        List<Medication> meds = dbHelper.getMedicationsForEye(selectedEye);
        if (meds.isEmpty()) {
            TextView tvEmpty = new TextView(this);
            tvEmpty.setText("No medications added for " + selectedEye + " EYE yet.\nTap the button above to add one.");
            tvEmpty.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            tvEmpty.setTextColor(getSecondaryTextColor());
            tvEmpty.setGravity(Gravity.CENTER);
            tvEmpty.setPadding(dpToPx(24), dpToPx(32), dpToPx(24), dpToPx(32));
            contentContainer.addView(tvEmpty);
            return;
        }

        for (Medication med : meds) {
            contentContainer.addView(createDashboardCard(med));
        }
    }

    private View createDashboardCard(Medication med) {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setPadding(dpToPx(16), dpToPx(16), dpToPx(16), dpToPx(16));
        card.setBackground(createCardDrawable(getCardBgColor(), getCardBorderColor(), dpToPx(14)));
        LinearLayout.LayoutParams lpCard = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lpCard.setMargins(0, 0, 0, dpToPx(14));
        card.setLayoutParams(lpCard);

        LinearLayout header = new LinearLayout(this);
        header.setOrientation(LinearLayout.HORIZONTAL);
        header.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvName = new TextView(this);
        tvName.setText(med.getName());
        tvName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 17);
        tvName.setTypeface(Typeface.DEFAULT_BOLD);
        tvName.setTextColor(getActiveEyePrimaryColor());
        header.addView(tvName);

        View sp = new View(this);
        header.addView(sp, new LinearLayout.LayoutParams(0, 1, 1.0f));

        TextView tvType = new TextView(this);
        tvType.setText(med.isTapering() ? "GRADUAL TAPERING" : "STANDARD FIXED");
        tvType.setTextSize(TypedValue.COMPLEX_UNIT_SP, 10);
        tvType.setTypeface(Typeface.DEFAULT_BOLD);
        tvType.setTextColor(getSecondaryTextColor());
        tvType.setPadding(dpToPx(8), dpToPx(3), dpToPx(8), dpToPx(3));
        tvType.setBackground(createPillDrawable(getCardBorderColor(), dpToPx(4)));
        header.addView(tvType);

        card.addView(header);

        TextView tvStart = new TextView(this);
        tvStart.setText("Started: " + med.getStartDate());
        tvStart.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        tvStart.setTextColor(getSecondaryTextColor());
        tvStart.setPadding(0, dpToPx(4), 0, dpToPx(8));
        card.addView(tvStart);

        List<MedPhase> phases = dbHelper.getPhasesForMedication(med.getId());
        for (int i = 0; i < phases.size(); i++) {
            MedPhase ph = phases.get(i);
            LinearLayout phRow = new LinearLayout(this);
            phRow.setOrientation(LinearLayout.VERTICAL);
            phRow.setPadding(dpToPx(10), dpToPx(8), dpToPx(10), dpToPx(8));
            phRow.setBackground(createCardDrawable(getSurfaceColor(), getCardBorderColor(), dpToPx(8)));
            LinearLayout.LayoutParams lpPh = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lpPh.setMargins(0, 0, 0, dpToPx(6));
            phRow.setLayoutParams(lpPh);

            TextView tvPhTitle = new TextView(this);
            String title = med.isTapering()
                    ? ("Phase " + (i + 1) + ": " + ph.getDropsPerDay() + " drops/day for " + ph.getDurationDays() + " days")
                    : (ph.getDropsPerDay() + " drops/day for " + ph.getDurationDays() + " days");
            tvPhTitle.setText(title);
            tvPhTitle.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            tvPhTitle.setTypeface(Typeface.DEFAULT_BOLD);
            tvPhTitle.setTextColor(getPrimaryTextColor());
            phRow.addView(tvPhTitle);

            HorizontalScrollView timeScroll = new HorizontalScrollView(this);
            LinearLayout timeContainer = new LinearLayout(this);
            timeContainer.setOrientation(LinearLayout.HORIZONTAL);
            timeContainer.setPadding(0, dpToPx(4), 0, 0);

            for (String t : ph.getScheduledTimesList()) {
                TextView chip = new TextView(this);
                chip.setText(DateUtils.formatDisplayTime(t));
                chip.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
                chip.setTextColor(getPrimaryTextColor());
                chip.setBackground(createPillDrawable(getCardBgColor(), dpToPx(4)));
                chip.setPadding(dpToPx(8), dpToPx(4), dpToPx(8), dpToPx(4));
                LinearLayout.LayoutParams lpChip = new LinearLayout.LayoutParams(
                        ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT);
                lpChip.setMarginEnd(dpToPx(6));
                chip.setLayoutParams(lpChip);
                timeContainer.addView(chip);
            }
            timeScroll.addView(timeContainer);
            phRow.addView(timeScroll);

            card.addView(phRow);
        }

        LinearLayout actionRow = new LinearLayout(this);
        actionRow.setOrientation(LinearLayout.HORIZONTAL);
        actionRow.setPadding(0, dpToPx(8), 0, 0);

        Button btnEdit = new Button(this);
        btnEdit.setText("⏰ EDIT TIMINGS");
        btnEdit.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnEdit.setTypeface(Typeface.DEFAULT_BOLD);
        btnEdit.setTextColor(getActiveEyePrimaryColor());
        btnEdit.setBackground(createCardDrawable(getCardBgColor(), getActiveEyePrimaryColor(), dpToPx(8)));
        LinearLayout.LayoutParams lpEdit = new LinearLayout.LayoutParams(0, dpToPx(44), 1.0f);
        lpEdit.setMarginEnd(dpToPx(8));
        btnEdit.setLayoutParams(lpEdit);
        btnEdit.setOnClickListener(v -> showEditTimingsDialog(med, phases));
        actionRow.addView(btnEdit);

        Button btnDelete = new Button(this);
        btnDelete.setText("🗑 DELETE");
        btnDelete.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnDelete.setTypeface(Typeface.DEFAULT_BOLD);
        btnDelete.setTextColor(Color.parseColor("#EF4444"));
        btnDelete.setBackground(createCardDrawable(getCardBgColor(), Color.parseColor("#EF4444"), dpToPx(8)));
        LinearLayout.LayoutParams lpDel = new LinearLayout.LayoutParams(0, dpToPx(44), 1.0f);
        btnDelete.setLayoutParams(lpDel);
        btnDelete.setOnClickListener(v -> confirmDeleteMedication(med));
        actionRow.addView(btnDelete);

        card.addView(actionRow);
        return card;
    }

    // ---------------------------------------------------------------------------
    // 3. ADD MEDICATION DIALOG
    // ---------------------------------------------------------------------------
    private void showAddMedicationDialog() {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle("Add Medication (" + selectedEye + " Eye)");

        ScrollView scroll = new ScrollView(this);
        LinearLayout form = new LinearLayout(this);
        form.setOrientation(LinearLayout.VERTICAL);
        form.setPadding(dpToPx(20), dpToPx(12), dpToPx(20), dpToPx(12));
        scroll.addView(form);

        TextView tvNameLabel = new TextView(this);
        tvNameLabel.setText("Medication Name:");
        tvNameLabel.setTypeface(Typeface.DEFAULT_BOLD);
        tvNameLabel.setTextColor(getPrimaryTextColor());
        form.addView(tvNameLabel);

        EditText etName = new EditText(this);
        etName.setHint("e.g. Prednisolone / Moxifloxacin");
        form.addView(etName);

        HorizontalScrollView chipScroll = new HorizontalScrollView(this);
        LinearLayout chipContainer = new LinearLayout(this);
        chipContainer.setOrientation(LinearLayout.HORIZONTAL);
        chipContainer.setPadding(0, dpToPx(4), 0, dpToPx(12));

        String[] quickMeds = {"Prednisolone", "Moxifloxacin", "Nevanac", "Ketorolac", "Timolol", "Lubricant"};
        for (String qm : quickMeds) {
            Button chip = new Button(this);
            chip.setText(qm);
            chip.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
            chip.setTextColor(getPrimaryTextColor());
            chip.setBackground(createPillDrawable(getCardBorderColor(), dpToPx(12)));
            chip.setPadding(dpToPx(10), dpToPx(4), dpToPx(10), dpToPx(4));
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT, dpToPx(34));
            lp.setMarginEnd(dpToPx(6));
            chip.setLayoutParams(lp);
            chip.setOnClickListener(v -> etName.setText(qm));
            chipContainer.addView(chip);
        }
        chipScroll.addView(chipContainer);
        form.addView(chipScroll);

        TextView tvTypeLabel = new TextView(this);
        tvTypeLabel.setText("Schedule Pattern:");
        tvTypeLabel.setTypeface(Typeface.DEFAULT_BOLD);
        tvTypeLabel.setTextColor(getPrimaryTextColor());
        form.addView(tvTypeLabel);

        RadioGroup rgType = new RadioGroup(this);
        rgType.setOrientation(RadioGroup.VERTICAL);

        RadioButton rbFixed = new RadioButton(this);
        rbFixed.setId(View.generateViewId());
        rbFixed.setText("Standard Fixed Schedule (Same frequency every day)");
        rbFixed.setTextColor(getPrimaryTextColor());
        rgType.addView(rbFixed);

        RadioButton rbTapering = new RadioButton(this);
        rbTapering.setId(View.generateViewId());
        rbTapering.setText("Gradual Tapering (e.g. 4x -> 3x -> 2x -> 1x)");
        rbTapering.setTextColor(getPrimaryTextColor());
        rgType.addView(rbTapering);

        rbFixed.setChecked(true);
        form.addView(rgType);

        LinearLayout dynamicParams = new LinearLayout(this);
        dynamicParams.setOrientation(LinearLayout.VERTICAL);
        dynamicParams.setPadding(0, dpToPx(12), 0, 0);
        form.addView(dynamicParams);

        Runnable rebuildParams = () -> {
            dynamicParams.removeAllViews();
            if (rbFixed.isChecked()) {
                buildFixedScheduleForm(dynamicParams);
            } else {
                buildTaperingScheduleForm(dynamicParams);
            }
        };

        rgType.setOnCheckedChangeListener((group, checkedId) -> rebuildParams.run());
        rebuildParams.run();

        builder.setView(scroll);
        builder.setPositiveButton("SAVE MEDICATION", null);
        builder.setNegativeButton("CANCEL", null);

        AlertDialog dialog = builder.create();
        dialog.show();

        dialog.getButton(DialogInterface.BUTTON_POSITIVE).setOnClickListener(v -> {
            String name = etName.getText().toString().trim();
            if (name.isEmpty()) {
                etName.setError("Medication name is required");
                return;
            }

            boolean isTaper = rbTapering.isChecked();
            List<MedPhase> phasesToSave = new ArrayList<>();

            if (!isTaper) {
                EditText etDays = dynamicParams.findViewWithTag("fixed_days");
                EditText etDrops = dynamicParams.findViewWithTag("fixed_drops");
                int days = parseIntOrDefault(etDays != null ? etDays.getText().toString() : "21", 21);
                int drops = parseIntOrDefault(etDrops != null ? etDrops.getText().toString() : "4", 4);

                List<String> times = new ArrayList<>();
                LinearLayout timeBox = dynamicParams.findViewWithTag("fixed_time_box");
                if (timeBox != null) {
                    for (int i = 0; i < timeBox.getChildCount(); i++) {
                        View child = timeBox.getChildAt(i);
                        if (child instanceof Button) {
                            times.add((String) child.getTag());
                        }
                    }
                }
                if (times.isEmpty()) times = DateUtils.generateEvenlySpacedTimes(drops, "08:00");

                phasesToSave.add(new MedPhase(0, 0, 0, days, drops, times));
            } else {
                LinearLayout taperList = dynamicParams.findViewWithTag("taper_phase_list");
                if (taperList != null) {
                    for (int i = 0; i < taperList.getChildCount(); i++) {
                        View pView = taperList.getChildAt(i);
                        EditText etPdays = pView.findViewWithTag("p_days_" + i);
                        EditText etPdrops = pView.findViewWithTag("p_drops_" + i);
                        int pDays = parseIntOrDefault(etPdays != null ? etPdays.getText().toString() : "7", 7);
                        int pDrops = parseIntOrDefault(etPdrops != null ? etPdrops.getText().toString() : "4", 4);

                        List<String> times = new ArrayList<>();
                        LinearLayout pTimeBox = pView.findViewWithTag("p_time_box_" + i);
                        if (pTimeBox != null) {
                            for (int k = 0; k < pTimeBox.getChildCount(); k++) {
                                View child = pTimeBox.getChildAt(k);
                                if (child instanceof Button) times.add((String) child.getTag());
                            }
                        }
                        if (times.isEmpty()) times = DateUtils.generateEvenlySpacedTimes(pDrops, "08:00");
                        phasesToSave.add(new MedPhase(0, 0, i, pDays, pDrops, times));
                    }
                }
            }

            Medication med = new Medication(name, selectedEye, isTaper, DateUtils.getCurrentDateYyyyMmDd(), true, "");
            dbHelper.addMedication(med, phasesToSave);
            AlarmScheduler.scheduleAll(this);

            dialog.dismiss();
            refreshCurrentView();
            Toast.makeText(this, name + " added successfully!", Toast.LENGTH_SHORT).show();
        });
    }

    private void buildFixedScheduleForm(LinearLayout container) {
        TextView tvDays = new TextView(this);
        tvDays.setText("Duration (Days):");
        container.addView(tvDays);

        EditText etDays = new EditText(this);
        etDays.setText("21");
        etDays.setInputType(InputType.TYPE_CLASS_NUMBER);
        etDays.setTag("fixed_days");
        container.addView(etDays);

        TextView tvDrops = new TextView(this);
        tvDrops.setText("Drops Per Day (1x to 6x):");
        tvDrops.setPadding(0, dpToPx(8), 0, 0);
        container.addView(tvDrops);

        EditText etDrops = new EditText(this);
        etDrops.setText("4");
        etDrops.setInputType(InputType.TYPE_CLASS_NUMBER);
        etDrops.setTag("fixed_drops");
        container.addView(etDrops);

        TextView tvTimingHeader = new TextView(this);
        tvTimingHeader.setText("Dose Timings (Tap clock blocks to adjust):");
        tvTimingHeader.setTypeface(Typeface.DEFAULT_BOLD);
        tvTimingHeader.setPadding(0, dpToPx(12), 0, dpToPx(4));
        container.addView(tvTimingHeader);

        LinearLayout timeBox = new LinearLayout(this);
        timeBox.setOrientation(LinearLayout.VERTICAL);
        timeBox.setTag("fixed_time_box");
        container.addView(timeBox);

        Runnable refreshTimeBlocks = () -> {
            timeBox.removeAllViews();
            int count = parseIntOrDefault(etDrops.getText().toString(), 4);
            count = Math.max(1, Math.min(6, count));
            List<String> defaultTimes = DateUtils.generateEvenlySpacedTimes(count, "08:00");

            for (int i = 0; i < defaultTimes.size(); i++) {
                final int doseIdx = i;
                String t = defaultTimes.get(i);

                Button btnClock = new Button(this);
                btnClock.setText("Dose " + (doseIdx + 1) + ":  " + DateUtils.formatDisplayTime(t));
                btnClock.setTag(t);
                btnClock.setBackground(createCardDrawable(getSurfaceColor(), getCardBorderColor(), dpToPx(8)));
                btnClock.setPadding(dpToPx(12), dpToPx(8), dpToPx(12), dpToPx(8));
                LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(44));
                lp.setMargins(0, 0, 0, dpToPx(6));
                btnClock.setLayoutParams(lp);

                btnClock.setOnClickListener(v -> {
                    String current = (String) btnClock.getTag();
                    int curH = 8, curM = 0;
                    try {
                        String[] parts = current.split(":");
                        curH = Integer.parseInt(parts[0]);
                        curM = Integer.parseInt(parts[1]);
                    } catch (Exception ignored) {}

                    new TimePickerDialog(this, (view, hourOfDay, minute) -> {
                        String formatted = String.format(Locale.US, "%02d:%02d", hourOfDay, minute);
                        btnClock.setTag(formatted);
                        btnClock.setText("Dose " + (doseIdx + 1) + ":  " + DateUtils.formatDisplayTime(formatted));
                    }, curH, curM, false).show();
                });

                timeBox.addView(btnClock);
            }
        };

        etDrops.setOnFocusChangeListener((v, hasFocus) -> {
            if (!hasFocus) refreshTimeBlocks.run();
        });
        refreshTimeBlocks.run();
    }

    private void buildTaperingScheduleForm(LinearLayout container) {
        TextView tvDesc = new TextView(this);
        tvDesc.setText("Configure each tapering step (e.g. 4 drops -> 3 drops -> 2 drops -> 1 drop):");
        tvDesc.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        tvDesc.setTextColor(getSecondaryTextColor());
        tvDesc.setPadding(0, 0, 0, dpToPx(8));
        container.addView(tvDesc);

        LinearLayout phaseList = new LinearLayout(this);
        phaseList.setOrientation(LinearLayout.VERTICAL);
        phaseList.setTag("taper_phase_list");
        container.addView(phaseList);

        int[] defaultDrops = {4, 3, 2, 1};
        for (int i = 0; i < defaultDrops.length; i++) {
            phaseList.addView(createTaperPhaseView(i, 7, defaultDrops[i]));
        }
    }

    private View createTaperPhaseView(int phaseIndex, int defaultDays, int defaultDrops) {
        LinearLayout pCard = new LinearLayout(this);
        pCard.setOrientation(LinearLayout.VERTICAL);
        pCard.setPadding(dpToPx(12), dpToPx(10), dpToPx(12), dpToPx(10));
        pCard.setBackground(createCardDrawable(getSurfaceColor(), getCardBorderColor(), dpToPx(8)));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.setMargins(0, 0, 0, dpToPx(8));
        pCard.setLayoutParams(lp);

        TextView tvPhaseTitle = new TextView(this);
        tvPhaseTitle.setText("Phase " + (phaseIndex + 1));
        tvPhaseTitle.setTypeface(Typeface.DEFAULT_BOLD);
        tvPhaseTitle.setTextColor(getActiveEyePrimaryColor());
        pCard.addView(tvPhaseTitle);

        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);

        EditText etDays = new EditText(this);
        etDays.setHint("Days (7)");
        etDays.setText(String.valueOf(defaultDays));
        etDays.setInputType(InputType.TYPE_CLASS_NUMBER);
        etDays.setTag("p_days_" + phaseIndex);
        row.addView(etDays, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));

        EditText etDrops = new EditText(this);
        etDrops.setHint("Drops/day (" + defaultDrops + ")");
        etDrops.setText(String.valueOf(defaultDrops));
        etDrops.setInputType(InputType.TYPE_CLASS_NUMBER);
        etDrops.setTag("p_drops_" + phaseIndex);
        row.addView(etDrops, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));

        pCard.addView(row);

        LinearLayout pTimeBox = new LinearLayout(this);
        pTimeBox.setOrientation(LinearLayout.VERTICAL);
        pTimeBox.setTag("p_time_box_" + phaseIndex);
        pCard.addView(pTimeBox);

        Runnable refreshPhTimes = () -> {
            pTimeBox.removeAllViews();
            int count = parseIntOrDefault(etDrops.getText().toString(), defaultDrops);
            count = Math.max(1, Math.min(6, count));
            List<String> defaultTimes = DateUtils.generateEvenlySpacedTimes(count, "08:00");

            for (int k = 0; k < defaultTimes.size(); k++) {
                final int doseIdx = k;
                String t = defaultTimes.get(k);

                Button btnClock = new Button(this);
                btnClock.setText("Dose " + (doseIdx + 1) + ": " + DateUtils.formatDisplayTime(t));
                btnClock.setTag(t);
                btnClock.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
                btnClock.setBackground(createCardDrawable(getCardBgColor(), getCardBorderColor(), dpToPx(6)));
                LinearLayout.LayoutParams lpBtn = new LinearLayout.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(38));
                lpBtn.setMargins(0, dpToPx(2), 0, dpToPx(2));
                btnClock.setLayoutParams(lpBtn);

                btnClock.setOnClickListener(v -> {
                    new TimePickerDialog(this, (view, hourOfDay, minute) -> {
                        String formatted = String.format(Locale.US, "%02d:%02d", hourOfDay, minute);
                        btnClock.setTag(formatted);
                        btnClock.setText("Dose " + (doseIdx + 1) + ": " + DateUtils.formatDisplayTime(formatted));
                    }, 8, 0, false).show();
                });

                pTimeBox.addView(btnClock);
            }
        };

        etDrops.setOnFocusChangeListener((v, hasFocus) -> {
            if (!hasFocus) refreshPhTimes.run();
        });
        refreshPhTimes.run();

        return pCard;
    }

    // ---------------------------------------------------------------------------
    // 4. EDIT TIMINGS DIALOG
    // ---------------------------------------------------------------------------
    private void showEditTimingsDialog(Medication med, List<MedPhase> phases) {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle("Edit Timings: " + med.getName());

        ScrollView scroll = new ScrollView(this);
        LinearLayout container = new LinearLayout(this);
        container.setOrientation(LinearLayout.VERTICAL);
        container.setPadding(dpToPx(20), dpToPx(12), dpToPx(20), dpToPx(12));
        scroll.addView(container);

        List<List<Button>> allPhaseClockButtons = new ArrayList<>();

        for (int p = 0; p < phases.size(); p++) {
            MedPhase ph = phases.get(p);
            List<Button> phaseButtons = new ArrayList<>();

            TextView tvPhaseHeader = new TextView(this);
            tvPhaseHeader.setText(med.isTapering()
                    ? ("Phase " + (p + 1) + " (" + ph.getDropsPerDay() + " drops/day)")
                    : "Scheduled Dose Times:");
            tvPhaseHeader.setTypeface(Typeface.DEFAULT_BOLD);
            tvPhaseHeader.setTextColor(getActiveEyePrimaryColor());
            tvPhaseHeader.setPadding(0, dpToPx(8), 0, dpToPx(4));
            container.addView(tvPhaseHeader);

            List<String> currentTimes = ph.getScheduledTimesList();
            for (int d = 0; d < currentTimes.size(); d++) {
                final int doseIdx = d;
                String timeStr = currentTimes.get(d);

                Button btnClock = new Button(this);
                btnClock.setText("Dose " + (doseIdx + 1) + ":  " + DateUtils.formatDisplayTime(timeStr));
                btnClock.setTag(timeStr);
                btnClock.setBackground(createCardDrawable(getSurfaceColor(), getCardBorderColor(), dpToPx(8)));
                btnClock.setPadding(dpToPx(12), dpToPx(8), dpToPx(12), dpToPx(8));
                LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(44));
                lp.setMargins(0, 0, 0, dpToPx(6));
                btnClock.setLayoutParams(lp);

                btnClock.setOnClickListener(v -> {
                    String cur = (String) btnClock.getTag();
                    int curH = 8, curM = 0;
                    try {
                        String[] parts = cur.split(":");
                        curH = Integer.parseInt(parts[0]);
                        curM = Integer.parseInt(parts[1]);
                    } catch (Exception ignored) {}

                    new TimePickerDialog(this, (view, hourOfDay, minute) -> {
                        String formatted = String.format(Locale.US, "%02d:%02d", hourOfDay, minute);
                        btnClock.setTag(formatted);
                        btnClock.setText("Dose " + (doseIdx + 1) + ":  " + DateUtils.formatDisplayTime(formatted));
                    }, curH, curM, false).show();
                });

                phaseButtons.add(btnClock);
                container.addView(btnClock);
            }
            allPhaseClockButtons.add(phaseButtons);
        }

        builder.setView(scroll);
        builder.setPositiveButton("SAVE CHANGES", (dialog, which) -> {
            for (int p = 0; p < phases.size(); p++) {
                List<Button> buttons = allPhaseClockButtons.get(p);
                List<String> newTimes = new ArrayList<>();
                for (Button b : buttons) newTimes.add((String) b.getTag());
                phases.get(p).setScheduledTimes(newTimes);
            }

            dbHelper.updatePhases(med.getId(), phases);
            AlarmScheduler.scheduleAll(this);
            refreshCurrentView();
            Toast.makeText(this, "Timings updated successfully!", Toast.LENGTH_SHORT).show();
        });
        builder.setNegativeButton("CANCEL", null);
        builder.show();
    }

    // ---------------------------------------------------------------------------
    // 5. ANTI-WASHOUT STAGGER CONFIGURATION DIALOG
    // ---------------------------------------------------------------------------
    private void showStaggerDelayDialog() {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle("Anti-Washout Delay");

        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(dpToPx(20), dpToPx(12), dpToPx(20), dpToPx(12));

        TextView tvInfo = new TextView(this);
        tvInfo.setText("When multiple drops are scheduled at the same time on the same eye, the app automatically staggers them to prevent medication washout.");
        tvInfo.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvInfo.setTextColor(getSecondaryTextColor());
        tvInfo.setPadding(0, 0, 0, dpToPx(12));
        layout.addView(tvInfo);

        RadioGroup rg = new RadioGroup(this);
        int currentDelay = dbHelper.getStaggerDelayMinutes();

        int[] options = {5, 10, 15};
        for (int opt : options) {
            RadioButton rb = new RadioButton(this);
            rb.setText(opt + " minutes" + (opt == 5 ? " (Standard Recommendation)" : ""));
            rb.setTag(opt);
            rb.setTextColor(getPrimaryTextColor());
            if (currentDelay == opt) rb.setChecked(true);
            rg.addView(rb);
        }

        layout.addView(rg);
        builder.setView(layout);

        builder.setPositiveButton("SAVE", (dialog, which) -> {
            int selectedId = rg.getCheckedRadioButtonId();
            if (selectedId != -1) {
                RadioButton selectedRb = rg.findViewById(selectedId);
                if (selectedRb != null && selectedRb.getTag() instanceof Integer) {
                    int newDelay = (Integer) selectedRb.getTag();
                    dbHelper.setStaggerDelayMinutes(newDelay);
                    AlarmScheduler.scheduleAll(this);
                    refreshCurrentView();
                    Toast.makeText(this, "Anti-washout delay set to " + newDelay + " minutes.", Toast.LENGTH_SHORT).show();
                }
            }
        });
        builder.setNegativeButton("CANCEL", null);
        builder.show();
    }

    private void confirmDeleteMedication(Medication med) {
        new AlertDialog.Builder(this)
                .setTitle("Delete " + med.getName() + "?")
                .setMessage("Are you sure you want to remove this medication and its upcoming reminders?")
                .setPositiveButton("DELETE", (dialog, which) -> {
                    dbHelper.deleteMedication(med.getId());
                    AlarmScheduler.scheduleAll(this);
                    refreshCurrentView();
                    Toast.makeText(this, med.getName() + " deleted.", Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton("CANCEL", null)
                .show();
    }

    private void checkBatteryOptimization() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
            if (pm != null && !pm.isIgnoringBatteryOptimizations(getPackageName())) {
                new AlertDialog.Builder(this)
                        .setTitle("Ensure Alarms Ring Reliably")
                        .setMessage("To ensure medical alarms ring exactly on time even when your phone is locked or asleep, please allow unrestricted battery usage for Eye Drop Recovery.")
                        .setPositiveButton("ALLOW", (dialog, which) -> {
                            try {
                                Intent intent = new Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS);
                                intent.setData(Uri.parse("package:" + getPackageName()));
                                startActivity(intent);
                            } catch (Exception e) {
                                try {
                                    startActivity(new Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS));
                                } catch (Exception ignored) {}
                            }
                        })
                        .setNegativeButton("LATER", null)
                        .show();
            }
        }
    }

    // ---------------------------------------------------------------------------
    // UI Helpers
    // ---------------------------------------------------------------------------
    private int dpToPx(int dp) {
        return (int) TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_DIP, dp, getResources().getDisplayMetrics());
    }

    private int parseIntOrDefault(String text, int def) {
        try {
            return Integer.parseInt(text.trim());
        } catch (Exception e) {
            return def;
        }
    }

    private GradientDrawable createPillDrawable(int color, int radiusPx) {
        GradientDrawable gd = new GradientDrawable();
        gd.setShape(GradientDrawable.RECTANGLE);
        gd.setColor(color);
        gd.setCornerRadius(radiusPx);
        return gd;
    }

    private GradientDrawable createCardDrawable(int bgColor, int strokeColor, int radiusPx) {
        GradientDrawable gd = new GradientDrawable();
        gd.setShape(GradientDrawable.RECTANGLE);
        gd.setColor(bgColor);
        gd.setStroke(dpToPx(1), strokeColor);
        gd.setCornerRadius(radiusPx);
        return gd;
    }
}
EOF

echo "=== [Step 2] Complete: MainActivity.java generated successfully ==="