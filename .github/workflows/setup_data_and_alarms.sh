#!/usr/bin/env bash
set -e

echo "====================================================="
echo "Generating Data, Database, and Robust Alarm System..."
echo "====================================================="

mkdir -p app/src/main/java/com/example/eyedropreminder

# 1. DateUtils.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DateUtils.java
package com.example.eyedropreminder;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.Calendar;
import java.util.Date;
import java.util.Locale;

public class DateUtils {
    private static final String DATE_FORMAT = "yyyy-MM-dd";
    private static final String TIME_FORMAT = "hh:mm a";

    public static String getTodayDateString() {
        return new SimpleDateFormat(DATE_FORMAT, Locale.US).format(new Date());
    }

    public static String formatDate(Date date) {
        return new SimpleDateFormat(DATE_FORMAT, Locale.US).format(date);
    }

    public static Date parseDate(String dateStr) {
        try {
            return new SimpleDateFormat(DATE_FORMAT, Locale.US).parse(dateStr);
        } catch (ParseException e) {
            return new Date();
        }
    }

    public static int getDaysDifference(String startDateStr, String targetDateStr) {
        Date start = parseDate(startDateStr);
        Date target = parseDate(targetDateStr);
        long diff = target.getTime() - start.getTime();
        return (int) (diff / (1000 * 60 * 60 * 24));
    }

    public static String formatTime12H(int hourOfDay, int minute) {
        Calendar cal = Calendar.getInstance();
        cal.set(Calendar.HOUR_OF_DAY, hourOfDay);
        cal.set(Calendar.MINUTE, minute);
        return new SimpleDateFormat(TIME_FORMAT, Locale.US).format(cal.getTime());
    }

    public static int parseTimeToMinutes(String time12h) {
        try {
            Date date = new SimpleDateFormat(TIME_FORMAT, Locale.US).parse(time12h);
            Calendar cal = Calendar.getInstance();
            cal.setTime(date);
            return (cal.get(Calendar.HOUR_OF_DAY) * 60) + cal.get(Calendar.MINUTE);
        } catch (ParseException e) {
            return 8 * 60; // fallback 08:00 AM
        }
    }

    public static String minutesToTimeString(int totalMinutes) {
        int h = (totalMinutes / 60) % 24;
        int m = totalMinutes % 60;
        return formatTime12H(h, m);
    }
}
EOF

# 2. MedPhase.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/MedPhase.java
package com.example.eyedropreminder;

public class MedPhase {
    private int phaseNumber;
    private int durationDays;
    private int dropsPerDay;
    private String customTimesJson;

    public MedPhase(int phaseNumber, int durationDays, int dropsPerDay, String customTimesJson) {
        this.phaseNumber = phaseNumber;
        this.durationDays = durationDays;
        this.dropsPerDay = dropsPerDay;
        this.customTimesJson = customTimesJson;
    }

    public int getPhaseNumber() { return phaseNumber; }
    public int getDurationDays() { return durationDays; }
    public int getDropsPerDay() { return dropsPerDay; }
    public String getCustomTimesJson() { return customTimesJson; }
    public void setCustomTimesJson(String json) { this.customTimesJson = json; }
}
EOF

# 3. Medication.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/Medication.java
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.List;

public class Medication {
    private int id;
    private String name;
    private String eye; // "LEFT" or "RIGHT"
    private String regimenType; // "STANDARD" or "TAPERING"
    private String startDate; // yyyy-MM-dd
    private int standardDurationDays;
    private int standardDropsPerDay;
    private String standardTimesJson;
    private List<MedPhase> phases;

    public Medication(int id, String name, String eye, String regimenType, String startDate,
                      int standardDurationDays, int standardDropsPerDay, String standardTimesJson) {
        this.id = id;
        this.name = name;
        this.eye = eye;
        this.regimenType = regimenType;
        this.startDate = startDate;
        this.standardDurationDays = standardDurationDays;
        this.standardDropsPerDay = standardDropsPerDay;
        this.standardTimesJson = standardTimesJson;
        this.phases = new ArrayList<>();
    }

    public int getId() { return id; }
    public String getName() { return name; }
    public String getEye() { return eye; }
    public String getRegimenType() { return regimenType; }
    public String getStartDate() { return startDate; }
    public int getStandardDurationDays() { return standardDurationDays; }
    public int getStandardDropsPerDay() { return standardDropsPerDay; }
    public String getStandardTimesJson() { return standardTimesJson; }
    public List<MedPhase> getPhases() { return phases; }
    public void setPhases(List<MedPhase> phases) { this.phases = phases; }
}
EOF

# 4. DailyReminderItem.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DailyReminderItem.java
package com.example.eyedropreminder;

public class DailyReminderItem {
    private int medId;
    private String medName;
    private String eye;
    private int doseIndex;
    private String scheduledTime;
    private int scheduledMinutes;
    private boolean isTaken;
    private String regimenType;
    private int currentPhaseNum;
    private int totalPhases;

    public DailyReminderItem(int medId, String medName, String eye, int doseIndex,
                             String scheduledTime, int scheduledMinutes, boolean isTaken,
                             String regimenType, int currentPhaseNum, int totalPhases) {
        this.medId = medId;
        this.medName = medName;
        this.eye = eye;
        this.doseIndex = doseIndex;
        this.scheduledTime = scheduledTime;
        this.scheduledMinutes = scheduledMinutes;
        this.isTaken = isTaken;
        this.regimenType = regimenType;
        this.currentPhaseNum = currentPhaseNum;
        this.totalPhases = totalPhases;
    }

    public int getMedId() { return medId; }
    public String getMedName() { return medName; }
    public String getEye() { return eye; }
    public int getDoseIndex() { return doseIndex; }
    public String getScheduledTime() { return scheduledTime; }
    public int getScheduledMinutes() { return scheduledMinutes; }
    public void setScheduledMinutes(int mins) { 
        this.scheduledMinutes = mins; 
        this.scheduledTime = DateUtils.minutesToTimeString(mins);
    }
    public boolean isTaken() { return isTaken; }
    public void setTaken(boolean taken) { isTaken = taken; }
    public String getRegimenType() { return regimenType; }
    public int getCurrentPhaseNum() { return currentPhaseNum; }
    public int getTotalPhases() { return totalPhases; }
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

import org.json.JSONArray;
import org.json.JSONException;

import java.util.ArrayList;
import java.util.Collections;
import java.util.Comparator;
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
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "name TEXT NOT NULL, " +
                "eye TEXT NOT NULL, " +
                "regimen_type TEXT NOT NULL, " +
                "start_date TEXT NOT NULL, " +
                "standard_duration_days INTEGER, " +
                "standard_drops_per_day INTEGER, " +
                "standard_times_json TEXT" +
                ");");

        db.execSQL("CREATE TABLE med_phases (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "med_id INTEGER NOT NULL, " +
                "phase_number INTEGER NOT NULL, " +
                "duration_days INTEGER NOT NULL, " +
                "drops_per_day INTEGER NOT NULL, " +
                "custom_times_json TEXT, " +
                "FOREIGN KEY (med_id) REFERENCES medications(id) ON DELETE CASCADE" +
                ");");

        db.execSQL("CREATE TABLE daily_logs (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "log_date TEXT NOT NULL, " +
                "med_id INTEGER NOT NULL, " +
                "dose_index INTEGER NOT NULL, " +
                "scheduled_time TEXT NOT NULL, " +
                "taken INTEGER NOT NULL DEFAULT 0, " +
                "taken_timestamp INTEGER DEFAULT 0, " +
                "UNIQUE(log_date, med_id, dose_index)" +
                ");");

        db.execSQL("CREATE TABLE app_settings (" +
                "setting_key TEXT PRIMARY KEY, " +
                "setting_val TEXT" +
                ");");

        // Default anti-washout staggering delay = 5 minutes
        db.execSQL("INSERT INTO app_settings (setting_key, setting_val) VALUES ('stagger_delay_minutes', '5');");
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
        Cursor cursor = db.rawQuery("SELECT setting_val FROM app_settings WHERE setting_key='stagger_delay_minutes'", null);
        int val = 5;
        if (cursor != null) {
            if (cursor.moveToFirst()) {
                try {
                    val = Integer.parseInt(cursor.getString(0));
                } catch (Exception ignored) {}
            }
            cursor.close();
        }
        return val;
    }

    public void setStaggerDelayMinutes(int minutes) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("setting_key", "stagger_delay_minutes");
        cv.put("setting_val", String.valueOf(minutes));
        db.insertWithOnConflict("app_settings", null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public long insertMedication(String name, String eye, String regimenType, String startDate,
                                 int durationDays, int dropsPerDay, String timesJson, List<MedPhase> phases) {
        SQLiteDatabase db = getWritableDatabase();
        db.beginTransaction();
        long medId = -1;
        try {
            ContentValues cv = new ContentValues();
            cv.put("name", name.trim());
            cv.put("eye", eye.toUpperCase());
            cv.put("regimen_type", regimenType.toUpperCase());
            cv.put("start_date", startDate);
            cv.put("standard_duration_days", durationDays);
            cv.put("standard_drops_per_day", dropsPerDay);
            cv.put("standard_times_json", timesJson);
            medId = db.insert("medications", null, cv);

            if ("TAPERING".equalsIgnoreCase(regimenType) && phases != null) {
                for (MedPhase p : phases) {
                    ContentValues pCv = new ContentValues();
                    pCv.put("med_id", medId);
                    pCv.put("phase_number", p.getPhaseNumber());
                    pCv.put("duration_days", p.getDurationDays());
                    pCv.put("drops_per_day", p.getDropsPerDay());
                    pCv.put("custom_times_json", p.getCustomTimesJson());
                    db.insert("med_phases", null, pCv);
                }
            }
            db.setTransactionSuccessful();
        } finally {
            db.endTransaction();
        }
        return medId;
    }

    public void deleteMedication(int medId) {
        SQLiteDatabase db = getWritableDatabase();
        db.beginTransaction();
        try {
            db.delete("daily_logs", "med_id=?", new String[]{String.valueOf(medId)});
            db.delete("med_phases", "med_id=?", new String[]{String.valueOf(medId)});
            db.delete("medications", "id=?", new String[]{String.valueOf(medId)});
            db.setTransactionSuccessful();
        } finally {
            db.endTransaction();
        }
    }

    public List<Medication> getMedicationsByEye(String eye) {
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.rawQuery("SELECT * FROM medications WHERE eye=? ORDER BY id ASC", new String[]{eye.toUpperCase()});
        if (cursor != null) {
            while (cursor.moveToNext()) {
                int id = cursor.getInt(cursor.getColumnIndexOrThrow("id"));
                String name = cursor.getString(cursor.getColumnIndexOrThrow("name"));
                String eyeStr = cursor.getString(cursor.getColumnIndexOrThrow("eye"));
                String reg = cursor.getString(cursor.getColumnIndexOrThrow("regimen_type"));
                String start = cursor.getString(cursor.getColumnIndexOrThrow("start_date"));
                int dur = cursor.getInt(cursor.getColumnIndexOrThrow("standard_duration_days"));
                int drops = cursor.getInt(cursor.getColumnIndexOrThrow("standard_drops_per_day"));
                String timesJson = cursor.getString(cursor.getColumnIndexOrThrow("standard_times_json"));

                Medication med = new Medication(id, name, eyeStr, reg, start, dur, drops, timesJson);
                if ("TAPERING".equalsIgnoreCase(reg)) {
                    med.setPhases(getPhasesForMedication(id));
                }
                list.add(med);
            }
            cursor.close();
        }
        return list;
    }

    public List<MedPhase> getPhasesForMedication(int medId) {
        List<MedPhase> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.rawQuery("SELECT * FROM med_phases WHERE med_id=? ORDER BY phase_number ASC", new String[]{String.valueOf(medId)});
        if (cursor != null) {
            while (cursor.moveToNext()) {
                int pNum = cursor.getInt(cursor.getColumnIndexOrThrow("phase_number"));
                int dur = cursor.getInt(cursor.getColumnIndexOrThrow("duration_days"));
                int drops = cursor.getInt(cursor.getColumnIndexOrThrow("drops_per_day"));
                String timesJson = cursor.getString(cursor.getColumnIndexOrThrow("custom_times_json"));
                list.add(new MedPhase(pNum, dur, drops, timesJson));
            }
            cursor.close();
        }
        return list;
    }

    public boolean isDoseTaken(String dateStr, int medId, int doseIndex) {
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.rawQuery("SELECT taken FROM daily_logs WHERE log_date=? AND med_id=? AND dose_index=?",
                new String[]{dateStr, String.valueOf(medId), String.valueOf(doseIndex)});
        boolean taken = false;
        if (cursor != null) {
            if (cursor.moveToFirst()) {
                taken = cursor.getInt(0) == 1;
            }
            cursor.close();
        }
        return taken;
    }

    public void setDoseTaken(String dateStr, int medId, int doseIndex, String scheduledTime, boolean taken) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("log_date", dateStr);
        cv.put("med_id", medId);
        cv.put("dose_index", doseIndex);
        cv.put("scheduled_time", scheduledTime);
        cv.put("taken", taken ? 1 : 0);
        cv.put("taken_timestamp", taken ? System.currentTimeMillis() : 0);
        db.insertWithOnConflict("daily_logs", null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public List<DailyReminderItem> getTodaySchedule(String targetDate, String eyeFilter) {
        List<DailyReminderItem> items = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        String query = "SELECT * FROM medications";
        String[] args = null;
        if (eyeFilter != null) {
            query += " WHERE eye=?";
            args = new String[]{eyeFilter.toUpperCase()};
        }
        Cursor cursor = db.rawQuery(query, args);
        if (cursor != null) {
            while (cursor.moveToNext()) {
                int medId = cursor.getInt(cursor.getColumnIndexOrThrow("id"));
                String name = cursor.getString(cursor.getColumnIndexOrThrow("name"));
                String eye = cursor.getString(cursor.getColumnIndexOrThrow("eye"));
                String regimen = cursor.getString(cursor.getColumnIndexOrThrow("regimen_type"));
                String startDate = cursor.getString(cursor.getColumnIndexOrThrow("start_date"));

                int daysDiff = DateUtils.getDaysDifference(startDate, targetDate);
                if (daysDiff < 0) continue; // Future medication

                if ("STANDARD".equalsIgnoreCase(regimen)) {
                    int duration = cursor.getInt(cursor.getColumnIndexOrThrow("standard_duration_days"));
                    if (daysDiff < duration) {
                        String timesJson = cursor.getString(cursor.getColumnIndexOrThrow("standard_times_json"));
                        addItemsFromJson(items, medId, name, eye, regimen, timesJson, targetDate, 1, 1);
                    }
                } else {
                    List<MedPhase> phases = getPhasesForMedication(medId);
                    int accumulatedDays = 0;
                    for (int i = 0; i < phases.size(); i++) {
                        MedPhase p = phases.get(i);
                        if (daysDiff >= accumulatedDays && daysDiff < (accumulatedDays + p.getDurationDays())) {
                            addItemsFromJson(items, medId, name, eye, regimen, p.getCustomTimesJson(), targetDate, p.getPhaseNumber(), phases.size());
                            break;
                        }
                        accumulatedDays += p.getDurationDays();
                    }
                }
            }
            cursor.close();
        }

        // Apply anti-washout staggering for drops on the SAME eye sharing the same minute
        applyAntiWashoutStaggering(items, getStaggerDelayMinutes());

        // Sort chronologically
        Collections.sort(items, new Comparator<DailyReminderItem>() {
            @Override
            public int compare(DailyReminderItem o1, DailyReminderItem o2) {
                return Integer.compare(o1.getScheduledMinutes(), o2.getScheduledMinutes());
            }
        });

        return items;
    }

    private void addItemsFromJson(List<DailyReminderItem> list, int medId, String name, String eye,
                                   String regimen, String timesJson, String targetDate, int phaseNum, int totalPhases) {
        if (timesJson == null || timesJson.trim().isEmpty()) return;
        try {
            JSONArray arr = new JSONArray(timesJson);
            for (int i = 0; i < arr.length(); i++) {
                String timeStr = arr.getString(i);
                int mins = DateUtils.parseTimeToMinutes(timeStr);
                boolean taken = isDoseTaken(targetDate, medId, i);
                list.add(new DailyReminderItem(medId, name, eye, i, timeStr, mins, taken, regimen, phaseNum, totalPhases));
            }
        } catch (JSONException e) {
            e.printStackTrace();
        }
    }

    private void applyAntiWashoutStaggering(List<DailyReminderItem> list, int staggerDelay) {
        if (staggerDelay <= 0) return;
        // Group items by Eye so staggering is only applied per-eye (Left and Right fire simultaneously)
        List<DailyReminderItem> leftList = new ArrayList<>();
        List<DailyReminderItem> rightList = new ArrayList<>();
        for (DailyReminderItem item : list) {
            if ("LEFT".equalsIgnoreCase(item.getEye())) leftList.add(item);
            else rightList.add(item);
        }

        staggerEyeList(leftList, staggerDelay);
        staggerEyeList(rightList, staggerDelay);
    }

    private void staggerEyeList(List<DailyReminderItem> eyeList, int staggerDelay) {
        Collections.sort(eyeList, new Comparator<DailyReminderItem>() {
            @Override
            public int compare(DailyReminderItem a, DailyReminderItem b) {
                int cmp = Integer.compare(a.getScheduledMinutes(), b.getScheduledMinutes());
                if (cmp != 0) return cmp;
                return Integer.compare(a.getMedId(), b.getMedId());
            }
        });

        for (int i = 1; i < eyeList.size(); i++) {
            DailyReminderItem prev = eyeList.get(i - 1);
            DailyReminderItem curr = eyeList.get(i);
            if (curr.getScheduledMinutes() < prev.getScheduledMinutes() + staggerDelay) {
                int newMins = prev.getScheduledMinutes() + staggerDelay;
                curr.setScheduledMinutes(newMins);
            }
        }
    }
}
EOF

# 6. AlarmSoundService.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/AlarmSoundService.java
package com.example.eyedropreminder;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.media.AudioAttributes;
import android.media.AudioManager;
import android.media.MediaPlayer;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.IBinder;
import android.os.PowerManager;
import android.os.Vibrator;

import java.util.Collections;
import java.util.HashSet;
import java.util.Set;

public class AlarmSoundService extends Service {
    public static final String ACTION_START_ALARM = "com.example.eyedropreminder.ACTION_START_ALARM";
    public static final String ACTION_STOP_ALARM = "com.example.eyedropreminder.ACTION_STOP_ALARM";
    public static final String CHANNEL_ID = "eyedrop_alarm_channel";

    private static MediaPlayer mediaPlayer;
    private static Vibrator vibrator;
    private static PowerManager.WakeLock wakeLock;
    private static final Object LOCK = new Object();
    private static final Set<Integer> activeNotifIds = Collections.synchronizedSet(new HashSet<>());
    private static boolean isForegroundStarted = false;

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }

    @Override
    public void onCreate() {
        super.onCreate();
        createNotificationChannel();
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent == null) return START_NOT_STICKY;
        String action = intent.getAction();

        if (ACTION_START_ALARM.equals(action)) {
            int notifId = intent.getIntExtra("notif_id", 1001);
            int medId = intent.getIntExtra("med_id", -1);
            String medName = intent.getStringExtra("med_name");
            String eye = intent.getStringExtra("eye");
            int doseIndex = intent.getIntExtra("dose_index", 0);
            String scheduledTime = intent.getStringExtra("scheduled_time");

            synchronized (LOCK) {
                activeNotifIds.add(notifId);
            }

            playAlarmSoundAndVibrate();
            acquireWakeLock();

            Notification notification = buildNotification(notifId, medId, medName, eye, doseIndex, scheduledTime);
            NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);

            if (!isForegroundStarted) {
                try {
                    startForeground(notifId, notification);
                    isForegroundStarted = true;
                } catch (Exception e) {
                    if (nm != null) nm.notify(notifId, notification);
                }
            } else {
                if (nm != null) {
                    nm.notify(notifId, notification);
                }
            }
        } else if (ACTION_STOP_ALARM.equals(action)) {
            stopAudioAndVibration();
            releaseWakeLock();
            detachForeground();
            stopSelf();
        }

        return START_NOT_STICKY;
    }

    private void detachForeground() {
        if (isForegroundStarted) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                    stopForeground(STOP_FOREGROUND_DETACH);
                } else {
                    stopForeground(false);
                }
            } catch (Exception ignored) {}
            isForegroundStarted = false;
        }
    }

    private Notification buildNotification(int notifId, int medId, String medName, String eye, int doseIndex, String scheduledTime) {
        boolean isLeft = "LEFT".equalsIgnoreCase(eye);
        String eyeDisplay = isLeft ? "🌸 LEFT EYE" : "🌿 RIGHT EYE";
        String title = eyeDisplay + ": " + (medName != null ? medName : "Eye Drop");
        String text = "Scheduled: " + scheduledTime + " • Tap to mark dose taken";

        Intent openIntent = new Intent(this, MainActivity.class);
        openIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        openIntent.putExtra("select_eye", eye);
        PendingIntent piContent = PendingIntent.getActivity(
                this,
                notifId,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
        );

        Intent markTakenIntent = new Intent(this, NotificationActionReceiver.class);
        markTakenIntent.setAction(NotificationActionReceiver.ACTION_MARK_TAKEN);
        markTakenIntent.putExtra("notif_id", notifId);
        markTakenIntent.putExtra("med_id", medId);
        markTakenIntent.putExtra("dose_index", doseIndex);
        markTakenIntent.putExtra("scheduled_time", scheduledTime);
        markTakenIntent.putExtra("eye", eye);

        PendingIntent piMarkTaken = PendingIntent.getBroadcast(
                this,
                (notifId * 7) + 1,
                markTakenIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
        );

        Intent silenceIntent = new Intent(this, NotificationActionReceiver.class);
        silenceIntent.setAction(NotificationActionReceiver.ACTION_SILENCE);
        silenceIntent.putExtra("notif_id", notifId);

        PendingIntent piSilence = PendingIntent.getBroadcast(
                this,
                (notifId * 7) + 2,
                silenceIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
        );

        Intent dismissIntent = new Intent(this, NotificationActionReceiver.class);
        dismissIntent.setAction(NotificationActionReceiver.ACTION_DISMISS);
        dismissIntent.putExtra("notif_id", notifId);

        PendingIntent piDismiss = PendingIntent.getBroadcast(
                this,
                (notifId * 7) + 3,
                dismissIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
        );

        Notification.Builder builder;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            builder = new Notification.Builder(this, CHANNEL_ID);
        } else {
            builder = new Notification.Builder(this);
        }

        builder.setContentTitle(title)
                .setContentText(text)
                .setSmallIcon(android.R.drawable.ic_popup_reminder)
                .setContentIntent(piContent)
                .setDeleteIntent(piDismiss)
                .setAutoCancel(false)
                .setOngoing(true)
                .setColor(isLeft ? Color.parseColor("#D81B60") : Color.parseColor("#2E7D32"))
                // Give unique group key per notification so Android NEVER auto-bundles or dismisses siblings
                .setGroup("EYEDROP_NOTIF_" + notifId);

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            builder.setVisibility(Notification.VISIBILITY_PUBLIC)
                   .setPriority(Notification.PRIORITY_MAX)
                   .setCategory(Notification.CATEGORY_ALARM);
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT_WATCH) {
            Notification.Action actionMark = new Notification.Action.Builder(
                    android.R.drawable.checkbox_on_background,
                    "✓ MARK AS TAKEN",
                    piMarkTaken
            ).build();

            Notification.Action actionSilence = new Notification.Action.Builder(
                    android.R.drawable.ic_lock_silent_mode,
                    "🔕 SILENCE",
                    piSilence
            ).build();

            builder.addAction(actionMark);
            builder.addAction(actionSilence);
        }

        return builder.build();
    }

    private void playAlarmSoundAndVibrate() {
        synchronized (LOCK) {
            try {
                if (mediaPlayer == null) {
                    Uri alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
                    if (alarmUri == null) {
                        alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
                    }
                    mediaPlayer = new MediaPlayer();
                    mediaPlayer.setDataSource(this, alarmUri);
                    mediaPlayer.setAudioStreamType(AudioManager.STREAM_ALARM);
                    mediaPlayer.setLooping(true);
                    mediaPlayer.prepare();
                    mediaPlayer.start();
                }
            } catch (Exception e) {
                e.printStackTrace();
            }

            try {
                if (vibrator == null) {
                    vibrator = (Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
                }
                if (vibrator != null && vibrator.hasVibrator()) {
                    long[] pattern = {0, 600, 300, 600, 1000};
                    vibrator.vibrate(pattern, 0); // 0 = loop
                }
            } catch (Exception e) {
                e.printStackTrace();
            }
        }
    }

    private static void stopAudioAndVibration() {
        synchronized (LOCK) {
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
    }

    private void acquireWakeLock() {
        try {
            if (wakeLock == null) {
                PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
                wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK | PowerManager.ACQUIRE_CAUSES_WAKEUP, "eyedrop:alarm_wakelock");
                wakeLock.acquire(10 * 60 * 1000L); // 10 minutes max
            }
        } catch (Exception ignored) {}
    }

    private static void releaseWakeLock() {
        try {
            if (wakeLock != null && wakeLock.isHeld()) {
                wakeLock.release();
                wakeLock = null;
            }
        } catch (Exception ignored) {}
    }

    public static void stopRinging(Context context) {
        stopAudioAndVibration();
        releaseWakeLock();
        Intent stopIntent = new Intent(context, AlarmSoundService.class);
        stopIntent.setAction(ACTION_STOP_ALARM);
        try {
            context.startService(stopIntent);
        } catch (Exception ignored) {}
    }

    public static void removeActiveNotification(Context context, int notifId) {
        NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm != null) {
            nm.cancel(notifId);
        }
        synchronized (LOCK) {
            activeNotifIds.remove(Integer.valueOf(notifId));
            if (activeNotifIds.isEmpty()) {
                stopRinging(context);
            }
        }
    }

    private void createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel channel = new NotificationChannel(
                    CHANNEL_ID,
                    "Eye Drop Surgery Alarms",
                    NotificationManager.IMPORTANCE_HIGH
            );
            channel.setDescription("Critical medication alarms for eye surgery recovery");
            channel.enableLights(true);
            channel.setLightColor(Color.MAGENTA);
            channel.enableVibration(true);
            channel.setVibrationPattern(new long[]{0, 600, 300, 600, 1000});

            AudioAttributes audioAttributes = new AudioAttributes.Builder()
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .build();
            Uri soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            channel.setSound(soundUri, audioAttributes);
            channel.setLockscreenVisibility(Notification.VISIBILITY_PUBLIC);

            NotificationManager nm = getSystemService(NotificationManager.class);
            if (nm != null) {
                nm.createNotificationChannel(channel);
            }
        }
    }

    @Override
    public void onDestroy() {
        stopAudioAndVibration();
        releaseWakeLock();
        detachForeground();
        super.onDestroy();
    }
}
EOF

# 7. NotificationActionReceiver.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/NotificationActionReceiver.java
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
        if (intent == null) return;
        String action = intent.getAction();
        int notifId = intent.getIntExtra("notif_id", -1);

        if (ACTION_MARK_TAKEN.equals(action)) {
            int medId = intent.getIntExtra("med_id", -1);
            int doseIndex = intent.getIntExtra("dose_index", 0);
            String scheduledTime = intent.getStringExtra("scheduled_time");
            String todayStr = DateUtils.getTodayDateString();

            DatabaseHelper db = DatabaseHelper.getInstance(context);
            if (medId != -1 && scheduledTime != null) {
                db.setDoseTaken(todayStr, medId, doseIndex, scheduledTime, true);
            }

            // Reschedule remaining alarms for the day
            AlarmReceiver.scheduleDailyAlarms(context);

            // Silence audio and dismiss ONLY this single notification
            AlarmSoundService.removeActiveNotification(context, notifId);

        } else if (ACTION_SILENCE.equals(action)) {
            // Silence alarm sound/vibration immediately
            AlarmSoundService.stopRinging(context);
            if (notifId != -1) {
                AlarmSoundService.removeActiveNotification(context, notifId);
            }

        } else if (ACTION_DISMISS.equals(action)) {
            // User swiped notification away
            if (notifId != -1) {
                AlarmSoundService.removeActiveNotification(context, notifId);
            }
        }
    }
}
EOF

# 8. AlarmReceiver.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/AlarmReceiver.java
package com.example.eyedropreminder;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.Build;

import java.util.Calendar;
import java.util.List;

public class AlarmReceiver extends BroadcastReceiver {
    public static final String ACTION_TRIGGER_ALARM = "com.example.eyedropreminder.ACTION_TRIGGER_ALARM";

    @Override
    public void onReceive(Context context, Intent intent) {
        if (intent == null) return;
        String action = intent.getAction();

        if (ACTION_TRIGGER_ALARM.equals(action)) {
            int medId = intent.getIntExtra("med_id", -1);
            String medName = intent.getStringExtra("med_name");
            String eye = intent.getStringExtra("eye");
            int doseIndex = intent.getIntExtra("dose_index", 0);
            String scheduledTime = intent.getStringExtra("scheduled_time");
            int notifId = intent.getIntExtra("notif_id", -1);

            if (notifId == -1) {
                int eyePrefix = "LEFT".equalsIgnoreCase(eye) ? 100000 : 200000;
                notifId = eyePrefix + (medId * 1000) + doseIndex;
            }

            // Start foreground sound and vibration service
            Intent serviceIntent = new Intent(context, AlarmSoundService.class);
            serviceIntent.setAction(AlarmSoundService.ACTION_START_ALARM);
            serviceIntent.putExtra("notif_id", notifId);
            serviceIntent.putExtra("med_id", medId);
            serviceIntent.putExtra("med_name", medName);
            serviceIntent.putExtra("eye", eye);
            serviceIntent.putExtra("dose_index", doseIndex);
            serviceIntent.putExtra("scheduled_time", scheduledTime);

            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(serviceIntent);
                } else {
                    context.startService(serviceIntent);
                }
            } catch (Exception e) {
                e.printStackTrace();
            }
        }
    }

    public static void scheduleDailyAlarms(Context context) {
        DatabaseHelper db = DatabaseHelper.getInstance(context);
        String today = DateUtils.getTodayDateString();
        List<DailyReminderItem> items = db.getTodaySchedule(today, null);

        AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;

        Calendar nowCal = Calendar.getInstance();
        int currentMinutes = (nowCal.get(Calendar.HOUR_OF_DAY) * 60) + nowCal.get(Calendar.MINUTE);

        for (DailyReminderItem item : items) {
            if (item.isTaken()) continue; // Do not schedule alarms for already taken doses

            int itemMins = item.getScheduledMinutes();
            if (itemMins < currentMinutes) continue; // Past time today

            Calendar targetCal = Calendar.getInstance();
            targetCal.set(Calendar.HOUR_OF_DAY, itemMins / 60);
            targetCal.set(Calendar.MINUTE, itemMins % 60);
            targetCal.set(Calendar.SECOND, 0);
            targetCal.set(Calendar.MILLISECOND, 0);

            int eyePrefix = "LEFT".equalsIgnoreCase(item.getEye()) ? 100000 : 200000;
            int notifId = eyePrefix + (item.getMedId() * 1000) + (itemMins * 10) + item.getDoseIndex();

            Intent intent = new Intent(context, AlarmReceiver.class);
            intent.setAction(ACTION_TRIGGER_ALARM);
            intent.putExtra("med_id", item.getMedId());
            intent.putExtra("med_name", item.getMedName());
            intent.putExtra("eye", item.getEye());
            intent.putExtra("dose_index", item.getDoseIndex());
            intent.putExtra("scheduled_time", item.getScheduledTime());
            intent.putExtra("notif_id", notifId);

            int reqCode = notifId;
            PendingIntent pi = PendingIntent.getBroadcast(
                    context,
                    reqCode,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
            );

            long triggerAtMillis = targetCal.getTimeInMillis();
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi);
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
                am.setExact(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi);
            } else {
                am.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi);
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
        if (intent == null) return;
        String action = intent.getAction();
        if (Intent.ACTION_BOOT_COMPLETED.equals(action) ||
            "android.intent.action.QUICKBOOT_POWERON".equals(action) ||
            "com.htc.intent.action.QUICKBOOT_POWERON".equals(action)) {
            // Re-arm alarms on reboot
            AlarmReceiver.scheduleDailyAlarms(context);
        }
    }
}
EOF

echo "Step 1: Data, Database, and Multi-Notification Alarms generated successfully."
EOF
chmod +x .github/workflows/setup_data_and_alarms.sh