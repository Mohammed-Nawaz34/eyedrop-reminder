#!/usr/bin/env bash
set -e

echo "=== Updating Data, Stagger Engine, and Bulletproof Audio Alarms (Step 1) ==="

PACKAGE_DIR="app/src/main/java/com/example/eyedropreminder"
mkdir -p "$PACKAGE_DIR"

# 1. DateUtils.java
cat << 'EOF' > "$PACKAGE_DIR/DateUtils.java"
package com.example.eyedropreminder;

import java.text.SimpleDateFormat;
import java.util.Calendar;
import java.util.Date;
import java.util.Locale;

public class DateUtils {
    private static final SimpleDateFormat DATE_FORMAT = new SimpleDateFormat("dd-MM-yyyy", Locale.US);
    private static final SimpleDateFormat DISPLAY_DATE_FORMAT = new SimpleDateFormat("EEE, dd MMM yyyy", Locale.US);
    private static final SimpleDateFormat TIME_24_FORMAT = new SimpleDateFormat("HH:mm", Locale.US);
    private static final SimpleDateFormat TIME_12_FORMAT = new SimpleDateFormat("hh:mm a", Locale.US);

    public static String getTodayDate() {
        return DATE_FORMAT.format(new Date());
    }

    public static String addDaysToDate(String dateStr, int days) {
        try {
            Date d = DATE_FORMAT.parse(dateStr);
            Calendar c = Calendar.getInstance();
            c.setTime(d);
            c.add(Calendar.DAY_OF_YEAR, days);
            return DATE_FORMAT.format(c.getTime());
        } catch (Exception e) {
            return dateStr;
        }
    }

    public static String formatDateForDisplay(String dateStr) {
        try {
            Date d = DATE_FORMAT.parse(dateStr);
            return DISPLAY_DATE_FORMAT.format(d);
        } catch (Exception e) {
            return dateStr;
        }
    }

    public static String format24to12Hour(String time24) {
        try {
            Date d = TIME_24_FORMAT.parse(time24);
            return TIME_12_FORMAT.format(d).toUpperCase(Locale.US);
        } catch (Exception e) {
            return time24;
        }
    }

    public static String getDefaultDoseTimesForFrequency(int freq) {
        switch (freq) {
            case 1: return "08:00";
            case 2: return "08:00,20:00";
            case 3: return "08:00,14:00,20:00";
            case 4: return "08:00,12:00,16:00,20:00";
            case 5: return "07:00,10:30,14:00,17:30,21:00";
            case 6: return "07:00,10:00,13:00,16:00,19:00,22:00";
            default: return "08:00,14:00,20:00";
        }
    }

    public static String generateIntervalDoseTimes(String startTime24, int count, int intervalHours) {
        StringBuilder sb = new StringBuilder();
        try {
            Date d = TIME_24_FORMAT.parse(startTime24);
            Calendar c = Calendar.getInstance();
            c.setTime(d);

            for (int i = 0; i < count; i++) {
                if (i > 0) {
                    sb.append(",");
                    c.add(Calendar.HOUR_OF_DAY, intervalHours);
                }
                sb.append(TIME_24_FORMAT.format(c.getTime()));
            }
            return sb.toString();
        } catch (Exception e) {
            return getDefaultDoseTimesForFrequency(count);
        }
    }

    public static boolean isTimeInPast(String dateStr, String timeStr) {
        try {
            SimpleDateFormat fullFormat = new SimpleDateFormat("dd-MM-yyyy HH:mm", Locale.US);
            Date doseDate = fullFormat.parse(dateStr + " " + timeStr);
            return doseDate != null && doseDate.before(new Date());
        } catch (Exception e) {
            return false;
        }
    }

    public static long getMillisForDateTime(String dateStr, String timeStr) {
        try {
            SimpleDateFormat fullFormat = new SimpleDateFormat("dd-MM-yyyy HH:mm", Locale.US);
            Date d = fullFormat.parse(dateStr + " " + timeStr);
            return d != null ? d.getTime() : 0;
        } catch (Exception e) {
            return 0;
        }
    }

    public static String addMinutesToTime(String time24, int minutes) {
        try {
            Date d = TIME_24_FORMAT.parse(time24);
            Calendar c = Calendar.getInstance();
            c.setTime(d);
            c.add(Calendar.MINUTE, minutes);
            return TIME_24_FORMAT.format(c.getTime());
        } catch (Exception e) {
            return time24;
        }
    }
}
EOF

# 2. MedPhase.java
cat << 'EOF' > "$PACKAGE_DIR/MedPhase.java"
package com.example.eyedropreminder;

public class MedPhase {
    public long id;
    public long medId;
    public int phaseNumber;
    public int durationDays;
    public int frequencyPerDay;
    public String doseTimes;

    public MedPhase(long id, long medId, int phaseNumber, int durationDays, int frequencyPerDay, String doseTimes) {
        this.id = id;
        this.medId = medId;
        this.phaseNumber = phaseNumber;
        this.durationDays = durationDays;
        this.frequencyPerDay = frequencyPerDay;
        this.doseTimes = doseTimes;
    }
}
EOF

# 3. Medication.java
cat << 'EOF' > "$PACKAGE_DIR/Medication.java"
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.List;

public class Medication {
    public long id;
    public String name;
    public String eye;
    public String startDate;
    public boolean isTapering;
    public List<MedPhase> phases;

    public Medication(long id, String name, String eye, String startDate, boolean isTapering) {
        this.id = id;
        this.name = name;
        this.eye = eye;
        this.startDate = startDate;
        this.isTapering = isTapering;
        this.phases = new ArrayList<>();
    }
}
EOF

# 4. DailyReminderItem.java (Includes Stagger Offset Info)
cat << 'EOF' > "$PACKAGE_DIR/DailyReminderItem.java"
package com.example.eyedropreminder;

public class DailyReminderItem {
    public long medId;
    public String medName;
    public String eye;
    public String date;
    public String scheduledTime;
    public String originalTime;
    public int staggerOffsetMinutes;
    public int phaseNumber;
    public int frequencyPerDay;
    public int doseIndex;
    public String status;
    public String actionTime;

    public DailyReminderItem(long medId, String medName, String eye, String date,
                             String scheduledTime, String originalTime, int staggerOffsetMinutes,
                             int phaseNumber, int frequencyPerDay, int doseIndex,
                             String status, String actionTime) {
        this.medId = medId;
        this.medName = medName;
        this.eye = eye;
        this.date = date;
        this.scheduledTime = scheduledTime;
        this.originalTime = originalTime;
        this.staggerOffsetMinutes = staggerOffsetMinutes;
        this.phaseNumber = phaseNumber;
        this.frequencyPerDay = frequencyPerDay;
        this.doseIndex = doseIndex;
        this.status = status;
        this.actionTime = actionTime;
    }
}
EOF

# 5. DatabaseHelper.java (With Dynamic Stagger Preference)
cat << 'EOF' > "$PACKAGE_DIR/DatabaseHelper.java"
package com.example.eyedropreminder;

import android.content.ContentValues;
import android.content.Context;
import android.content.SharedPreferences;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.database.sqlite.SQLiteOpenHelper;

import java.text.SimpleDateFormat;
import java.util.*;

public class DatabaseHelper extends SQLiteOpenHelper {

    private static final String DATABASE_NAME = "eyedrop_recovery_v3.db";
    private static final int DATABASE_VERSION = 1;
    private final Context context;

    public DatabaseHelper(Context context) {
        super(context, DATABASE_NAME, null, DATABASE_VERSION);
        this.context = context;
    }

    @Override
    public void onCreate(SQLiteDatabase db) {
        db.execSQL("CREATE TABLE medications (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "name TEXT NOT NULL, " +
                "eye TEXT NOT NULL, " +
                "start_date TEXT NOT NULL, " +
                "is_tapering INTEGER NOT NULL);");

        db.execSQL("CREATE TABLE med_phases (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "med_id INTEGER NOT NULL, " +
                "phase_number INTEGER NOT NULL, " +
                "duration_days INTEGER NOT NULL, " +
                "frequency INTEGER NOT NULL, " +
                "dose_times TEXT NOT NULL);");

        db.execSQL("CREATE TABLE daily_logs (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "med_id INTEGER NOT NULL, " +
                "log_date TEXT NOT NULL, " +
                "scheduled_time TEXT NOT NULL, " +
                "status TEXT NOT NULL, " +
                "action_time TEXT NOT NULL, " +
                "UNIQUE(med_id, log_date, scheduled_time));");
    }

    @Override
    public void onUpgrade(SQLiteDatabase db, int oldVersion, int newVersion) {
        db.execSQL("DROP TABLE IF EXISTS daily_logs");
        db.execSQL("DROP TABLE IF EXISTS med_phases");
        db.execSQL("DROP TABLE IF EXISTS medications");
        onCreate(db);
    }

    public int getStaggerDelayMinutes() {
        SharedPreferences sp = context.getSharedPreferences("EyeDropPrefs", Context.MODE_PRIVATE);
        return sp.getInt("stagger_delay_minutes", 5);
    }

    public void setStaggerDelayMinutes(int minutes) {
        SharedPreferences sp = context.getSharedPreferences("EyeDropPrefs", Context.MODE_PRIVATE);
        sp.edit().putInt("stagger_delay_minutes", Math.max(1, minutes)).apply();
    }

    public long addMedication(String name, String eye, String startDate, boolean isTapering) {
        SQLiteDatabase db = this.getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("name", name);
        cv.put("eye", eye);
        cv.put("start_date", startDate);
        cv.put("is_tapering", isTapering ? 1 : 0);
        return db.insert("medications", null, cv);
    }

    public long addMedPhase(long medId, int phaseNumber, int durationDays, int frequency, String doseTimes) {
        SQLiteDatabase db = this.getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("med_id", medId);
        cv.put("phase_number", phaseNumber);
        cv.put("duration_days", durationDays);
        cv.put("frequency", frequency);
        cv.put("dose_times", doseTimes);
        return db.insert("med_phases", null, cv);
    }

    public void updatePhaseTimes(long phaseId, String doseTimes) {
        SQLiteDatabase db = this.getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("dose_times", doseTimes);
        db.update("med_phases", cv, "id = ?", new String[]{String.valueOf(phaseId)});
    }

    public void deleteMedication(long medId) {
        SQLiteDatabase db = this.getWritableDatabase();
        db.delete("medications", "id = ?", new String[]{String.valueOf(medId)});
        db.delete("med_phases", "med_id = ?", new String[]{String.valueOf(medId)});
        db.delete("daily_logs", "med_id = ?", new String[]{String.valueOf(medId)});
    }

    public List<Medication> getMedicationsForEye(String eye) {
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = this.getReadableDatabase();
        Cursor c = db.rawQuery("SELECT id, name, eye, start_date, is_tapering FROM medications WHERE eye = ? ORDER BY id ASC", new String[]{eye});
        if (c.moveToFirst()) {
            do {
                long id = c.getLong(0);
                String name = c.getString(1);
                String eyeStr = c.getString(2);
                String startDate = c.getString(3);
                boolean isTapering = c.getInt(4) == 1;

                Medication med = new Medication(id, name, eyeStr, startDate, isTapering);
                med.phases = getPhasesForMedication(id);
                list.add(med);
            } while (c.moveToNext());
        }
        c.close();
        return list;
    }

    public List<MedPhase> getPhasesForMedication(long medId) {
        List<MedPhase> phases = new ArrayList<>();
        SQLiteDatabase db = this.getReadableDatabase();
        Cursor c = db.rawQuery("SELECT id, med_id, phase_number, duration_days, frequency, dose_times FROM med_phases WHERE med_id = ? ORDER BY phase_number ASC",
                new String[]{String.valueOf(medId)});
        if (c.moveToFirst()) {
            do {
                phases.add(new MedPhase(c.getLong(0), c.getLong(1), c.getInt(2), c.getInt(3), c.getInt(4), c.getString(5)));
            } while (c.moveToNext());
        }
        c.close();
        return phases;
    }

    public String getMedicationEndDate(long medId) {
        SQLiteDatabase db = this.getReadableDatabase();
        String startDate = DateUtils.getTodayDate();
        Cursor c = db.rawQuery("SELECT start_date FROM medications WHERE id = ?", new String[]{String.valueOf(medId)});
        if (c.moveToFirst()) {
            startDate = c.getString(0);
        }
        c.close();

        int totalDays = 0;
        Cursor cp = db.rawQuery("SELECT SUM(duration_days) FROM med_phases WHERE med_id = ?", new String[]{String.valueOf(medId)});
        if (cp.moveToFirst()) {
            totalDays = cp.getInt(0);
        }
        cp.close();

        if (totalDays <= 0) totalDays = 1;
        return DateUtils.addDaysToDate(startDate, totalDays - 1);
    }

    public List<DailyReminderItem> getDailyScheduleForDate(String dateStr, String eye) {
        List<DailyReminderItem> items = new ArrayList<>();
        List<Medication> meds = getMedicationsForEye(eye);
        SimpleDateFormat sdf = new SimpleDateFormat("dd-MM-yyyy", Locale.US);

        Date targetDate;
        try {
            targetDate = sdf.parse(dateStr);
        } catch (Exception e) {
            return items;
        }

        for (Medication med : meds) {
            Date medStart;
            try {
                medStart = sdf.parse(med.startDate);
            } catch (Exception e) {
                continue;
            }

            long diffMillis = targetDate.getTime() - medStart.getTime();
            if (diffMillis < 0) continue;
            long dayOffset = diffMillis / (24L * 60 * 60 * 1000);

            int accumulatedDays = 0;
            MedPhase activePhase = null;

            for (MedPhase phase : med.phases) {
                if (dayOffset >= accumulatedDays && dayOffset < (accumulatedDays + phase.durationDays)) {
                    activePhase = phase;
                    break;
                }
                accumulatedDays += phase.durationDays;
            }

            if (activePhase != null && activePhase.doseTimes != null && !activePhase.doseTimes.isEmpty()) {
                String[] times = activePhase.doseTimes.split(",");
                int doseIndex = 1;
                for (String t : times) {
                    String timeTrim = t.trim();
                    if (!timeTrim.isEmpty()) {
                        items.add(new DailyReminderItem(med.id, med.name, med.eye, dateStr, timeTrim, timeTrim, 0,
                                activePhase.phaseNumber, activePhase.frequencyPerDay, doseIndex++, "UPCOMING", ""));
                    }
                }
            }
        }

        // Apply Customizable Collision Stagger (e.g. 5, 10, or 15 mins)
        int delayGap = getStaggerDelayMinutes();
        Set<String> usedTimes = new HashSet<>();
        for (DailyReminderItem it : items) {
            int accumulatedOffset = 0;
            while (usedTimes.contains(it.scheduledTime)) {
                accumulatedOffset += delayGap;
                it.scheduledTime = DateUtils.addMinutesToTime(it.originalTime, accumulatedOffset);
                it.staggerOffsetMinutes = accumulatedOffset;
            }
            usedTimes.add(it.scheduledTime);
        }

        // Read status from DB
        SQLiteDatabase db = this.getReadableDatabase();
        for (DailyReminderItem it : items) {
            Cursor cl = db.rawQuery("SELECT status, action_time FROM daily_logs WHERE med_id = ? AND log_date = ? AND scheduled_time = ?",
                    new String[]{String.valueOf(it.medId), it.date, it.scheduledTime});
            if (cl.moveToFirst()) {
                it.status = cl.getString(0);
                it.actionTime = cl.getString(1);
            } else {
                if (DateUtils.isTimeInPast(it.date, it.scheduledTime)) {
                    it.status = "MISSED";
                } else {
                    it.status = "UPCOMING";
                }
            }
            cl.close();
        }

        Collections.sort(items, (a, b) -> a.scheduledTime.compareTo(b.scheduledTime));
        return items;
    }

    public void logDoseAction(long medId, String date, String scheduledTime, String status) {
        SQLiteDatabase db = this.getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("med_id", medId);
        cv.put("log_date", date);
        cv.put("scheduled_time", scheduledTime);
        cv.put("status", status);
        SimpleDateFormat tf = new SimpleDateFormat("hh:mm a", Locale.US);
        cv.put("action_time", tf.format(new Date()));

        db.insertWithOnConflict("daily_logs", null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }
}
EOF

# 6. AlarmSoundService.java (Resettable Audio for Back-to-Back Alarms)
cat << 'EOF' > "$PACKAGE_DIR/AlarmSoundService.java"
package com.example.eyedropreminder;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.media.AudioAttributes;
import android.media.MediaPlayer;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.IBinder;
import android.os.Vibrator;

public class AlarmSoundService extends Service {

    public static final String ACTION_START = "ACTION_START";
    public static final String ACTION_STOP = "ACTION_STOP";
    public static final String CHANNEL_ID = "EYE_DROP_ALARM_CHANNEL_V3";

    private MediaPlayer mediaPlayer;
    private Vibrator vibrator;

    public static void startRinging(Context context, String medName, String eye, String time, long medId, String date) {
        Intent intent = new Intent(context, AlarmSoundService.class);
        intent.setAction(ACTION_START);
        intent.putExtra("medName", medName);
        intent.putExtra("eye", eye);
        intent.putExtra("time", time);
        intent.putExtra("medId", medId);
        intent.putExtra("date", date);

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(intent);
        } else {
            context.startService(intent);
        }
    }

    public static void stopRinging(Context context) {
        Intent intent = new Intent(context, AlarmSoundService.class);
        intent.setAction(ACTION_STOP);
        try {
            context.startService(intent);
        } catch (Exception ignored) {}
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent == null || ACTION_STOP.equals(intent.getAction())) {
            stopAlarmPlayback();
            stopForeground(true);
            stopSelf();
            return START_NOT_STICKY;
        }

        if (ACTION_START.equals(intent.getAction())) {
            String medName = intent.getStringExtra("medName");
            String eye = intent.getStringExtra("eye");
            String time = intent.getStringExtra("time");
            long medId = intent.getLongExtra("medId", 0);
            String date = intent.getStringExtra("date");

            createChannel();
            startForeground(1001, buildNotification(medName, eye, time, medId, date));
            startPlayback();
        }

        return START_NOT_STICKY;
    }

    private synchronized void startPlayback() {
        stopAlarmPlayback();
        try {
            Uri alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (alarmUri == null) alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);

            mediaPlayer = new MediaPlayer();
            mediaPlayer.setDataSource(this, alarmUri);
            mediaPlayer.setAudioAttributes(new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build());
            mediaPlayer.setLooping(true);
            mediaPlayer.prepare();
            mediaPlayer.start();
        } catch (Exception ignored) {}

        try {
            vibrator = (Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
            if (vibrator != null) {
                long[] pattern = {0, 1000, 600, 1000, 600};
                vibrator.vibrate(pattern, 0);
            }
        } catch (Exception ignored) {}
    }

    private synchronized void stopAlarmPlayback() {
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
    }

    private void createChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel ch = new NotificationChannel(
                    CHANNEL_ID, "Eye Drop Dose Alarms", NotificationManager.IMPORTANCE_HIGH);
            ch.setDescription("Ringing reminders for scheduled eye drops");
            ch.enableVibration(true);
            ch.setSound(null, null);
            NotificationManager nm = getSystemService(NotificationManager.class);
            if (nm != null) nm.createNotificationChannel(ch);
        }
    }

    private Notification buildNotification(String medName, String eye, String time, long medId, String date) {
        Intent tapIntent = new Intent(this, MainActivity.class);
        PendingIntent tapPi = PendingIntent.getActivity(this, 1, tapIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0));

        Intent dismissIntent = new Intent(this, NotificationActionReceiver.class);
        dismissIntent.setAction("ACTION_DISMISS");
        PendingIntent dismissPi = PendingIntent.getBroadcast(this, 2, dismissIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0));

        Intent silenceIntent = new Intent(this, NotificationActionReceiver.class);
        silenceIntent.setAction("ACTION_SILENCE");
        PendingIntent silencePi = PendingIntent.getBroadcast(this, 3, silenceIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0));

        Intent takeIntent = new Intent(this, NotificationActionReceiver.class);
        takeIntent.setAction("ACTION_TAKEN");
        takeIntent.putExtra("medId", medId);
        takeIntent.putExtra("date", date);
        takeIntent.putExtra("time", time);
        PendingIntent takePi = PendingIntent.getBroadcast(this, 4, takeIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0));

        Notification.Builder b;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            b = new Notification.Builder(this, CHANNEL_ID);
        } else {
            b = new Notification.Builder(this);
        }

        b.setContentTitle("Eye Drop Due: " + medName + " (" + eye + " Eye)")
                .setContentText("Scheduled at " + DateUtils.format24to12Hour(time))
                .setSmallIcon(android.R.drawable.ic_popup_reminder)
                .setContentIntent(tapPi)
                .setDeleteIntent(dismissPi)
                .setOngoing(false)
                .setAutoCancel(true);

        b.addAction(android.R.drawable.ic_lock_silent_mode, "🔕 SILENCE", silencePi);
        b.addAction(android.R.drawable.checkbox_on_background, "✓ MARK AS TAKEN", takePi);

        return b.build();
    }

    @Override
    public void onDestroy() {
        stopAlarmPlayback();
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
EOF

# 7. AlarmScheduler.java (Unique RequestCode Per Scheduled Minute)
cat << 'EOF' > "$PACKAGE_DIR/AlarmScheduler.java"
package com.example.eyedropreminder;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.os.Build;

import java.util.List;

public class AlarmScheduler {

    private final Context context;
    private final DatabaseHelper dbHelper;

    public AlarmScheduler(Context context) {
        this.context = context.getApplicationContext();
        this.dbHelper = new DatabaseHelper(context);
    }

    public void scheduleAllUpcomingAlarms() {
        AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;

        String curDate = DateUtils.getTodayDate();
        for (int day = 0; day < 7; day++) {
            String targetDate = DateUtils.addDaysToDate(curDate, day);

            for (String eye : new String[]{"LEFT", "RIGHT"}) {
                List<DailyReminderItem> items = dbHelper.getDailyScheduleForDate(targetDate, eye);
                for (DailyReminderItem item : items) {
                    if ("UPCOMING".equals(item.status)) {
                        long triggerMillis = DateUtils.getMillisForDateTime(item.date, item.scheduledTime);
                        if (triggerMillis > System.currentTimeMillis()) {
                            Intent intent = new Intent(context, AlarmReceiver.class);
                            intent.putExtra("medName", item.medName);
                            intent.putExtra("eye", item.eye);
                            intent.putExtra("time", item.scheduledTime);
                            intent.putExtra("medId", item.medId);
                            intent.putExtra("date", item.date);

                            // Unique Request Code per drop and exact minute
                            int requestCode = (int) ((item.medId * 100000L + (triggerMillis / 60000L)) % 100000000L);
                            PendingIntent pi = PendingIntent.getBroadcast(
                                    context,
                                    requestCode,
                                    intent,
                                    PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
                            );

                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerMillis, pi);
                            } else {
                                am.setExact(AlarmManager.RTC_WAKEUP, triggerMillis, pi);
                            }
                        }
                    }
                }
            }
        }
    }
}
EOF

# 8. AlarmReceiver.java (With CPU WakeLock)
cat << 'EOF' > "$PACKAGE_DIR/AlarmReceiver.java"
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.PowerManager;

public class AlarmReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        PowerManager pm = (PowerManager) context.getSystemService(Context.POWER_SERVICE);
        PowerManager.WakeLock wakeLock = null;
        if (pm != null) {
            wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "EyeDropReminder:AlarmWakeLock");
            wakeLock.acquire(10000); // 10 seconds wakelock
        }

        String medName = intent.getStringExtra("medName");
        String eye = intent.getStringExtra("eye");
        String time = intent.getStringExtra("time");
        long medId = intent.getLongExtra("medId", 0);
        String date = intent.getStringExtra("date");

        AlarmSoundService.startRinging(context, medName, eye, time, medId, date);

        if (wakeLock != null && wakeLock.isHeld()) {
            wakeLock.release();
        }
    }
}
EOF

# 9. NotificationActionReceiver.java
cat << 'EOF' > "$PACKAGE_DIR/NotificationActionReceiver.java"
package com.example.eyedropreminder;

import android.app.NotificationManager;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class NotificationActionReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        AlarmSoundService.stopRinging(context);

        NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm != null) {
            nm.cancel(1001);
        }

        String action = intent != null ? intent.getAction() : null;
        if ("ACTION_TAKEN".equals(action)) {
            long medId = intent.getLongExtra("medId", 0);
            String date = intent.getStringExtra("date");
            String time = intent.getStringExtra("time");

            if (medId > 0 && date != null && time != null) {
                DatabaseHelper db = new DatabaseHelper(context);
                db.logDoseAction(medId, date, time, "TAKEN");
            }
        }
    }
}
EOF

# 10. BootReceiver.java
cat << 'EOF' > "$PACKAGE_DIR/BootReceiver.java"
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class BootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (Intent.ACTION_BOOT_COMPLETED.equals(intent.getAction()) ||
                "android.intent.action.QUICKBOOT_POWERON".equals(intent.getAction())) {
            AlarmScheduler scheduler = new AlarmScheduler(context);
            scheduler.scheduleAllUpcomingAlarms();
        }
    }
}
EOF

echo "Step 1 backend updates created successfully."