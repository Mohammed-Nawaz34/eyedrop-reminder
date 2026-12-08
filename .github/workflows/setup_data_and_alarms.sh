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
        int wakingMinutes = 14 * 60;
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
    public void onUpgrade(SQLiteDatabase db, int oldVersion, int newVersion) {}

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

        Collections.sort(rawList, Comparator.comparingInt(o -> DateUtils.parseMinutesSinceMidnight(o.getOriginalScheduledTime())));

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

# Auto-cleanup: remove any obsolete subpackage imports if present in old files
find . -type f \( -name "MainActivity.java" -o -name "setup_ui_main.sh" \) -exec sed -i '/import com.example.eyedropreminder.alarms/d' {} + 2>/dev/null || true
find . -type f \( -name "MainActivity.java" -o -name "setup_ui_main.sh" \) -exec sed -i '/import com.example.eyedropreminder.db/d' {} + 2>/dev/null || true
find . -type f \( -name "MainActivity.java" -o -name "setup_ui_main.sh" \) -exec sed -i '/import com.example.eyedropreminder.models/d' {} + 2>/dev/null || true
find . -type f \( -name "MainActivity.java" -o -name "setup_ui_main.sh" \) -exec sed -i '/import com.example.eyedropreminder.utils/d' {} + 2>/dev/null || true

echo "=== [Step 1] Completed Successfully: All Data & Alarm Classes Built ==="