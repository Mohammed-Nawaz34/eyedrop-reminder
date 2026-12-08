#!/bin/bash
set -e

echo "=== Generating Data Models, Database Helper, and Alarm System ==="

SRC_DIR="app/src/main/java/com/example/eyedropreminder"
mkdir -p "$SRC_DIR"

# 1. DateUtils.java (Indian DD-MM-YYYY format and 12-hour AM/PM format)
cat << 'EOF' > "$SRC_DIR/DateUtils.java"
package com.example.eyedropreminder;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.Calendar;
import java.util.Date;
import java.util.Locale;

public class DateUtils {
    public static final String DATE_FORMAT = "dd-MM-yyyy";
    public static final String TIME_FORMAT_24 = "HH:mm";
    public static final String TIME_FORMAT_12 = "hh:mm a";

    public static String getTodayDateString() {
        SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
        return sdf.format(new Date());
    }

    public static String formatDisplayDate(String dateStr) {
        try {
            SimpleDateFormat sdfIn = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            Date d = sdfIn.parse(dateStr);
            SimpleDateFormat sdfOut = new SimpleDateFormat("EEE, dd MMM yyyy", Locale.US);
            return sdfOut.format(d);
        } catch (Exception e) {
            return dateStr;
        }
    }

    public static String formatTo12Hour(String time24) {
        try {
            SimpleDateFormat sdf24 = new SimpleDateFormat(TIME_FORMAT_24, Locale.US);
            Date d = sdf24.parse(time24);
            SimpleDateFormat sdf12 = new SimpleDateFormat(TIME_FORMAT_12, Locale.US);
            return sdf12.format(d);
        } catch (Exception e) {
            return time24;
        }
    }

    public static String addDaysToDate(String startDateStr, int daysToAdd) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            Calendar c = Calendar.getInstance();
            c.setTime(sdf.parse(startDateStr));
            c.add(Calendar.DAY_OF_YEAR, daysToAdd);
            return sdf.format(c.getTime());
        } catch (Exception e) {
            return startDateStr;
        }
    }

    public static int getDaysDifference(String startDateStr, String endDateStr) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            Date start = sdf.parse(startDateStr);
            Date end = sdf.parse(endDateStr);
            long diff = end.getTime() - start.getTime();
            return (int) (diff / (1000 * 60 * 60 * 24));
        } catch (Exception e) {
            return 0;
        }
    }

    public static boolean isDateInRange(String checkDateStr, String startDateStr, String endDateStr) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            Date check = sdf.parse(checkDateStr);
            Date start = sdf.parse(startDateStr);
            Date end = sdf.parse(endDateStr);
            return (!check.before(start)) && (!check.after(end));
        } catch (Exception e) {
            return false;
        }
    }

    public static String addMinutesToTime24(String time24, int minutesToAdd) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(TIME_FORMAT_24, Locale.US);
            Calendar c = Calendar.getInstance();
            c.setTime(sdf.parse(time24));
            c.add(Calendar.MINUTE, minutesToAdd);
            return sdf.format(c.getTime());
        } catch (Exception e) {
            return time24;
        }
    }
}
EOF

# 2. MedPhase.java
cat << 'EOF' > "$SRC_DIR/MedPhase.java"
package com.example.eyedropreminder;

import org.json.JSONArray;
import java.util.ArrayList;
import java.util.List;

public class MedPhase {
    public long id;
    public long medicationId;
    public int phaseIndex;
    public String phaseName;
    public String startDate;
    public String endDate;
    public int frequencyPerDay;
    public String timesJson; // JSON array of 24h strings e.g. ["09:00","13:00"]

    public MedPhase() {}

    public MedPhase(int phaseIndex, String phaseName, String startDate, String endDate, int frequencyPerDay, List<String> timesList) {
        this.phaseIndex = phaseIndex;
        this.phaseName = phaseName;
        this.startDate = startDate;
        this.endDate = endDate;
        this.frequencyPerDay = frequencyPerDay;
        setTimesList(timesList);
    }

    public List<String> getTimesList() {
        List<String> list = new ArrayList<>();
        if (timesJson != null && !timesJson.isEmpty()) {
            try {
                JSONArray arr = new JSONArray(timesJson);
                for (int i = 0; i < arr.length(); i++) {
                    list.add(arr.getString(i));
                }
            } catch (Exception e) {
                e.printStackTrace();
            }
        }
        return list;
    }

    public void setTimesList(List<String> times) {
        JSONArray arr = new JSONArray();
        if (times != null) {
            for (String t : times) {
                arr.put(t);
            }
        }
        this.timesJson = arr.toString();
    }
}
EOF

# 3. Medication.java
cat << 'EOF' > "$SRC_DIR/Medication.java"
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.List;

public class Medication {
    public long id;
    public String name;
    public String eyeType; // "LEFT" or "RIGHT"
    public String medType; // "STANDARD" or "TAPERING"
    public String overallStartDate;
    public String overallEndDate;
    public int durationDays;
    public int isActive; // 1 = true, 0 = false

    public List<MedPhase> phases = new ArrayList<>();

    public Medication() {}

    public Medication(String name, String eyeType, String medType, String overallStartDate, String overallEndDate, int durationDays) {
        this.name = name;
        this.eyeType = eyeType;
        this.medType = medType;
        this.overallStartDate = overallStartDate;
        this.overallEndDate = overallEndDate;
        this.durationDays = durationDays;
        this.isActive = 1;
    }
}
EOF

# 4. DailyReminderItem.java
cat << 'EOF' > "$SRC_DIR/DailyReminderItem.java"
package com.example.eyedropreminder;

public class DailyReminderItem {
    public long id;
    public long medicationId;
    public String medicationName;
    public String eyeType;
    public String scheduledDate;
    public String scheduledTime24;
    public String phaseName;
    public String status; // "UPCOMING", "TAKEN", "SKIPPED", "MISSED"
    public String actionTimestamp;

    public DailyReminderItem() {}
}
EOF

# 5. DatabaseHelper.java
cat << 'EOF' > "$SRC_DIR/DatabaseHelper.java"
package com.example.eyedropreminder;

import android.content.ContentValues;
import android.content.Context;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.database.sqlite.SQLiteOpenHelper;
import org.json.JSONArray;
import java.util.ArrayList;
import java.util.List;

public class DatabaseHelper extends SQLiteOpenHelper {
    private static final String DATABASE_NAME = "eyedrop_prescription_v3.db";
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
                "eye_type TEXT NOT NULL," +
                "med_type TEXT NOT NULL," +
                "start_date TEXT NOT NULL," +
                "end_date TEXT NOT NULL," +
                "duration_days INTEGER NOT NULL," +
                "is_active INTEGER NOT NULL DEFAULT 1" +
                ");");

        db.execSQL("CREATE TABLE med_phases (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                "medication_id INTEGER NOT NULL," +
                "phase_index INTEGER NOT NULL," +
                "phase_name TEXT NOT NULL," +
                "start_date TEXT NOT NULL," +
                "end_date TEXT NOT NULL," +
                "frequency_per_day INTEGER NOT NULL," +
                "times_json TEXT NOT NULL," +
                "FOREIGN KEY (medication_id) REFERENCES medications(id) ON DELETE CASCADE" +
                ");");

        db.execSQL("CREATE TABLE daily_logs (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                "medication_id INTEGER NOT NULL," +
                "scheduled_date TEXT NOT NULL," +
                "scheduled_time TEXT NOT NULL," +
                "status TEXT NOT NULL," +
                "action_timestamp TEXT," +
                "UNIQUE(medication_id, scheduled_date, scheduled_time)" +
                ");");
    }

    @Override
    public void onUpgrade(SQLiteDatabase db, int oldV, int newV) {
        db.execSQL("DROP TABLE IF EXISTS daily_logs");
        db.execSQL("DROP TABLE IF EXISTS med_phases");
        db.execSQL("DROP TABLE IF EXISTS medications");
        onCreate(db);
    }

    public synchronized long insertMedicationWithPhases(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        db.beginTransaction();
        long medId = -1;
        try {
            ContentValues cv = new ContentValues();
            cv.put("name", med.name);
            cv.put("eye_type", med.eyeType);
            cv.put("med_type", med.medType);
            cv.put("start_date", med.overallStartDate);
            cv.put("end_date", med.overallEndDate);
            cv.put("duration_days", med.durationDays);
            cv.put("is_active", 1);
            medId = db.insert("medications", null, cv);

            if (medId != -1) {
                for (MedPhase ph : med.phases) {
                    ContentValues pcv = new ContentValues();
                    pcv.put("medication_id", medId);
                    pcv.put("phase_index", ph.phaseIndex);
                    pcv.put("phase_name", ph.phaseName);
                    pcv.put("start_date", ph.startDate);
                    pcv.put("end_date", ph.endDate);
                    pcv.put("frequency_per_day", ph.frequencyPerDay);
                    pcv.put("times_json", ph.timesJson);
                    db.insert("med_phases", null, pcv);
                }
            }
            db.setTransactionSuccessful();
        } finally {
            db.endTransaction();
        }
        return medId;
    }

    public synchronized void updateMedicationPhases(long medId, List<MedPhase> newPhases) {
        SQLiteDatabase db = getWritableDatabase();
        db.beginTransaction();
        try {
            db.delete("med_phases", "medication_id = ?", new String[]{String.valueOf(medId)});
            for (MedPhase ph : newPhases) {
                ContentValues pcv = new ContentValues();
                pcv.put("medication_id", medId);
                pcv.put("phase_index", ph.phaseIndex);
                pcv.put("phase_name", ph.phaseName);
                pcv.put("start_date", ph.startDate);
                pcv.put("end_date", ph.endDate);
                pcv.put("frequency_per_day", ph.frequencyPerDay);
                pcv.put("times_json", ph.timesJson);
                db.insert("med_phases", null, pcv);
            }
            db.setTransactionSuccessful();
        } finally {
            db.endTransaction();
        }
    }

    public synchronized void deleteMedication(long medId) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete("medications", "id = ?", new String[]{String.valueOf(medId)});
        db.delete("med_phases", "medication_id = ?", new String[]{String.valueOf(medId)});
        db.delete("daily_logs", "medication_id = ?", new String[]{String.valueOf(medId)});
    }

    public synchronized List<Medication> getActiveMedicationsForEye(String eyeType) {
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT * FROM medications WHERE eye_type = ? AND is_active = 1 ORDER BY id ASC", new String[]{eyeType});
        if (c.moveToFirst()) {
            do {
                Medication m = new Medication();
                m.id = c.getLong(c.getColumnIndexOrThrow("id"));
                m.name = c.getString(c.getColumnIndexOrThrow("name"));
                m.eyeType = c.getString(c.getColumnIndexOrThrow("eye_type"));
                m.medType = c.getString(c.getColumnIndexOrThrow("med_type"));
                m.overallStartDate = c.getString(c.getColumnIndexOrThrow("start_date"));
                m.overallEndDate = c.getString(c.getColumnIndexOrThrow("end_date"));
                m.durationDays = c.getInt(c.getColumnIndexOrThrow("duration_days"));
                m.isActive = c.getInt(c.getColumnIndexOrThrow("is_active"));

                Cursor pc = db.rawQuery("SELECT * FROM med_phases WHERE medication_id = ? ORDER BY phase_index ASC", new String[]{String.valueOf(m.id)});
                if (pc.moveToFirst()) {
                    do {
                        MedPhase ph = new MedPhase();
                        ph.id = pc.getLong(pc.getColumnIndexOrThrow("id"));
                        ph.medicationId = pc.getLong(pc.getColumnIndexOrThrow("medication_id"));
                        ph.phaseIndex = pc.getInt(pc.getColumnIndexOrThrow("phase_index"));
                        ph.phaseName = pc.getString(pc.getColumnIndexOrThrow("phase_name"));
                        ph.startDate = pc.getString(pc.getColumnIndexOrThrow("start_date"));
                        ph.endDate = pc.getString(pc.getColumnIndexOrThrow("end_date"));
                        ph.frequencyPerDay = pc.getInt(pc.getColumnIndexOrThrow("frequency_per_day"));
                        ph.timesJson = pc.getString(pc.getColumnIndexOrThrow("times_json"));
                        m.phases.add(ph);
                    } while (pc.moveToNext());
                }
                pc.close();
                list.add(m);
            } while (c.moveToNext());
        }
        c.close();
        return list;
    }

    public synchronized Medication getMedicationById(long medId) {
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT * FROM medications WHERE id = ?", new String[]{String.valueOf(medId)});
        Medication m = null;
        if (c.moveToFirst()) {
            m = new Medication();
            m.id = c.getLong(c.getColumnIndexOrThrow("id"));
            m.name = c.getString(c.getColumnIndexOrThrow("name"));
            m.eyeType = c.getString(c.getColumnIndexOrThrow("eye_type"));
            m.medType = c.getString(c.getColumnIndexOrThrow("med_type"));
            m.overallStartDate = c.getString(c.getColumnIndexOrThrow("start_date"));
            m.overallEndDate = c.getString(c.getColumnIndexOrThrow("end_date"));
            m.durationDays = c.getInt(c.getColumnIndexOrThrow("duration_days"));
            m.isActive = c.getInt(c.getColumnIndexOrThrow("is_active"));

            Cursor pc = db.rawQuery("SELECT * FROM med_phases WHERE medication_id = ? ORDER BY phase_index ASC", new String[]{String.valueOf(m.id)});
            if (pc.moveToFirst()) {
                do {
                    MedPhase ph = new MedPhase();
                    ph.id = pc.getLong(pc.getColumnIndexOrThrow("id"));
                    ph.medicationId = pc.getLong(pc.getColumnIndexOrThrow("medication_id"));
                    ph.phaseIndex = pc.getInt(pc.getColumnIndexOrThrow("phase_index"));
                    ph.phaseName = pc.getString(pc.getColumnIndexOrThrow("phase_name"));
                    ph.startDate = pc.getString(pc.getColumnIndexOrThrow("start_date"));
                    ph.endDate = pc.getString(pc.getColumnIndexOrThrow("end_date"));
                    ph.frequencyPerDay = pc.getInt(pc.getColumnIndexOrThrow("frequency_per_day"));
                    ph.timesJson = pc.getString(pc.getColumnIndexOrThrow("times_json"));
                    m.phases.add(ph);
                } while (pc.moveToNext());
            }
            pc.close();
        }
        c.close();
        return m;
    }

    public synchronized List<DailyReminderItem> getScheduleForDate(String eyeType, String dateStr) {
        List<DailyReminderItem> items = new ArrayList<>();
        List<Medication> meds = getActiveMedicationsForEye(eyeType);
        SQLiteDatabase db = getReadableDatabase();

        for (Medication med : meds) {
            for (MedPhase ph : med.phases) {
                if (DateUtils.isDateInRange(dateStr, ph.startDate, ph.endDate)) {
                    List<String> times = ph.getTimesList();
                    for (String t : times) {
                        DailyReminderItem item = new DailyReminderItem();
                        item.medicationId = med.id;
                        item.medicationName = med.name;
                        item.eyeType = med.eyeType;
                        item.scheduledDate = dateStr;
                        item.scheduledTime24 = t;
                        item.phaseName = ph.phaseName;
                        item.status = "UPCOMING";

                        Cursor c = db.rawQuery("SELECT status, action_timestamp FROM daily_logs WHERE medication_id = ? AND scheduled_date = ? AND scheduled_time = ?",
                                new String[]{String.valueOf(med.id), dateStr, t});
                        if (c.moveToFirst()) {
                            item.status = c.getString(c.getColumnIndexOrThrow("status"));
                            item.actionTimestamp = c.getString(c.getColumnIndexOrThrow("action_timestamp"));
                        }
                        c.close();
                        items.add(item);
                    }
                    break;
                }
            }
        }

        // Sort items chronologically by 24h time
        items.sort((a, b) -> a.scheduledTime24.compareTo(b.scheduledTime24));
        return items;
    }

    public synchronized void setDoseStatus(long medId, String dateStr, String time24, String status) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("medication_id", medId);
        cv.put("scheduled_date", dateStr);
        cv.put("scheduled_time", time24);
        cv.put("status", status);
        cv.put("action_timestamp", String.valueOf(System.currentTimeMillis()));
        db.insertWithOnConflict("daily_logs", null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }
}
EOF

# 6. AlarmSoundService.java
cat << 'EOF' > "$SRC_DIR/AlarmSoundService.java"
package com.example.eyedropreminder;

import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.media.AudioAttributes;
import android.media.AudioManager;
import android.media.MediaPlayer;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.IBinder;
import android.os.VibrationEffect;
import android.os.Vibrator;

public class AlarmSoundService extends Service {
    private MediaPlayer mediaPlayer;
    private Vibrator vibrator;

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        String action = intent != null ? intent.getAction() : null;
        if ("STOP_ALARM".equals(action)) {
            stopAlarmPlayback();
            stopSelf();
            return START_NOT_STICKY;
        }

        playAlarmSound();
        return START_STICKY;
    }

    private void playAlarmSound() {
        try {
            if (mediaPlayer == null) {
                Uri alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
                if (alarmUri == null) {
                    alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
                }
                mediaPlayer = new MediaPlayer();
                mediaPlayer.setDataSource(this, alarmUri);
                AudioAttributes attrs = new AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build();
                mediaPlayer.setAudioAttributes(attrs);
                mediaPlayer.setLooping(true);
                mediaPlayer.prepare();
                mediaPlayer.start();
            }

            vibrator = (Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
            if (vibrator != null && vibrator.hasVibrator()) {
                long[] pattern = {0, 800, 400, 800, 400};
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                    vibrator.vibrate(VibrationEffect.createWaveform(pattern, 0));
                } else {
                    vibrator.vibrate(pattern, 0);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    private void stopAlarmPlayback() {
        if (mediaPlayer != null) {
            try {
                if (mediaPlayer.isPlaying()) mediaPlayer.stop();
                mediaPlayer.release();
            } catch (Exception e) {}
            mediaPlayer = null;
        }
        if (vibrator != null) {
            vibrator.cancel();
            vibrator = null;
        }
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

# 7. AlarmScheduler.java (With Smart 5-Minute Auto-Spacing for colliding drops)
cat << 'EOF' > "$SRC_DIR/AlarmScheduler.java"
package com.example.eyedropreminder;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class AlarmScheduler {

    public static void rescheduleAllAlarms(Context context) {
        DatabaseHelper db = DatabaseHelper.getInstance(context);
        String today = DateUtils.getTodayDateString();

        List<DailyReminderItem> allToday = new ArrayList<>();
        allToday.addAll(db.getScheduleForDate("LEFT", today));
        allToday.addAll(db.getScheduleForDate("RIGHT", today));

        // Group by Eye + Time to auto-stagger exact collisions by 5 minutes
        Map<String, Integer> collisionCounter = new HashMap<>();

        for (DailyReminderItem item : allToday) {
            if ("UPCOMING".equals(item.status)) {
                String key = item.eyeType + "_" + item.scheduledTime24;
                int offsetCount = collisionCounter.getOrDefault(key, 0);
                collisionCounter.put(key, offsetCount + 1);

                String finalTime24 = item.scheduledTime24;
                if (offsetCount > 0) {
                    finalTime24 = DateUtils.addMinutesToTime24(item.scheduledTime24, offsetCount * 5);
                }

                scheduleSingleAlarm(context, item, finalTime24);
            }
        }
    }

    public static void scheduleSingleAlarm(Context context, DailyReminderItem item, String time24) {
        try {
            String[] parts = time24.split(":");
            int hour = Integer.parseInt(parts[0]);
            int minute = Integer.parseInt(parts[1]);

            Calendar cal = Calendar.getInstance();
            cal.set(Calendar.HOUR_OF_DAY, hour);
            cal.set(Calendar.MINUTE, minute);
            cal.set(Calendar.SECOND, 0);
            cal.set(Calendar.MILLISECOND, 0);

            if (cal.getTimeInMillis() <= System.currentTimeMillis()) {
                return; // Time has already passed for today
            }

            AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
            if (am == null) return;

            Intent intent = new Intent(context, AlarmReceiver.class);
            intent.putExtra("med_id", item.medicationId);
            intent.putExtra("med_name", item.medicationName);
            intent.putExtra("eye_type", item.eyeType);
            intent.putExtra("scheduled_date", item.scheduledDate);
            intent.putExtra("scheduled_time", item.scheduledTime24);

            int requestCode = (int) (item.medicationId * 10000 + hour * 100 + minute);
            PendingIntent pi = PendingIntent.getBroadcast(
                    context,
                    requestCode,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
            );

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, cal.getTimeInMillis(), pi);
            } else {
                am.setExact(AlarmManager.RTC_WAKEUP, cal.getTimeInMillis(), pi);
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }

    public static void cancelAlarmForDose(Context context, long medId, String time24) {
        try {
            String[] parts = time24.split(":");
            int hour = Integer.parseInt(parts[0]);
            int minute = Integer.parseInt(parts[1]);
            int requestCode = (int) (medId * 10000 + hour * 100 + minute);

            Intent intent = new Intent(context, AlarmReceiver.class);
            PendingIntent pi = PendingIntent.getBroadcast(
                    context,
                    requestCode,
                    intent,
                    PendingIntent.FLAG_NO_CREATE | PendingIntent.FLAG_IMMUTABLE
            );
            if (pi != null) {
                AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
                if (am != null) am.cancel(pi);
                pi.cancel();
            }
        } catch (Exception e) {}
    }
}
EOF

# 8. AlarmReceiver.java
cat << 'EOF' > "$SRC_DIR/AlarmReceiver.java"
package com.example.eyedropreminder;

import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.os.Build;
import androidx.core.app.NotificationCompat;

public class AlarmReceiver extends BroadcastReceiver {
    public static final String CHANNEL_ID = "EYE_DROP_ALARM_CHANNEL_V3";

    @Override
    public void onReceive(Context context, Intent intent) {
        long medId = intent.getLongExtra("med_id", -1);
        String medName = intent.getStringExtra("med_name");
        String eyeType = intent.getStringExtra("eye_type");
        String scheduledDate = intent.getStringExtra("scheduled_date");
        String scheduledTime = intent.getStringExtra("scheduled_time");

        if (medName == null) medName = "Eye Drop";
        if (eyeType == null) eyeType = "EYE";

        // 1. Play continuous STREAM_ALARM ringtone
        Intent soundIntent = new Intent(context, AlarmSoundService.class);
        context.startService(soundIntent);

        // 2. Build full-screen high-priority notification
        NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel channel = new NotificationChannel(
                    CHANNEL_ID,
                    "Eye Drop Surgery Reminder",
                    NotificationManager.IMPORTANCE_HIGH
            );
            channel.enableLights(true);
            channel.setLightColor(Color.RED);
            channel.enableVibration(true);
            if (nm != null) nm.createNotificationChannel(channel);
        }

        Intent openAppIntent = new Intent(context, MainActivity.class);
        openAppIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent openAppPi = PendingIntent.getActivity(
                context, (int) System.currentTimeMillis(), openAppIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
        );

        // Mark Taken Action
        Intent takenIntent = new Intent(context, NotificationActionReceiver.class);
        takenIntent.setAction("ACTION_TAKEN");
        takenIntent.putExtra("med_id", medId);
        takenIntent.putExtra("scheduled_date", scheduledDate);
        takenIntent.putExtra("scheduled_time", scheduledTime);
        PendingIntent takenPi = PendingIntent.getBroadcast(
                context, (int) (medId * 100 + 1), takenIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
        );

        // Skip Action
        Intent skipIntent = new Intent(context, NotificationActionReceiver.class);
        skipIntent.setAction("ACTION_SKIP");
        skipIntent.putExtra("med_id", medId);
        skipIntent.putExtra("scheduled_date", scheduledDate);
        skipIntent.putExtra("scheduled_time", scheduledTime);
        PendingIntent skipPi = PendingIntent.getBroadcast(
                context, (int) (medId * 100 + 2), skipIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
        );

        String title = eyeType + " EYE: " + medName;
        String content = "Time for your " + DateUtils.formatTo12Hour(scheduledTime) + " eye drop.";

        NotificationCompat.Builder builder = new NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_app_icon)
                .setContentTitle(title)
                .setContentText(content)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setAutoCancel(true)
                .setContentIntent(openAppPi)
                .addAction(R.drawable.ic_app_icon, "✓ MARK TAKEN", takenPi)
                .addAction(R.drawable.ic_app_icon, "✕ SKIP", skipPi);

        if (nm != null) {
            nm.notify((int) medId, builder.build());
        }
    }
}
EOF

# 9. NotificationActionReceiver.java
cat << 'EOF' > "$SRC_DIR/NotificationActionReceiver.java"
package com.example.eyedropreminder;

import android.app.NotificationManager;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class NotificationActionReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        long medId = intent.getLongExtra("med_id", -1);
        String scheduledDate = intent.getStringExtra("scheduled_date");
        String scheduledTime = intent.getStringExtra("scheduled_time");

        // Stop ringing
        Intent stopSound = new Intent(context, AlarmSoundService.class);
        stopSound.setAction("STOP_ALARM");
        context.startService(stopSound);

        // Cancel notification
        NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm != null) nm.cancel((int) medId);

        DatabaseHelper db = DatabaseHelper.getInstance(context);
        if ("ACTION_TAKEN".equals(action)) {
            db.setDoseStatus(medId, scheduledDate, scheduledTime, "TAKEN");
        } else if ("ACTION_SKIP".equals(action)) {
            db.setDoseStatus(medId, scheduledDate, scheduledTime, "SKIPPED");
        }

        // Broadcast to update open UI
        Intent updateUi = new Intent("com.example.eyedropreminder.REFRESH_SCHEDULE");
        context.sendBroadcast(updateUi);
    }
}
EOF

# 10. BootReceiver.java
cat << 'EOF' > "$SRC_DIR/BootReceiver.java"
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class BootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (Intent.ACTION_BOOT_COMPLETED.equals(intent.getAction()) ||
            Intent.ACTION_MY_PACKAGE_REPLACED.equals(intent.getAction())) {
            AlarmScheduler.rescheduleAllAlarms(context);
        }
    }
}
EOF

echo "✓ Data, Database, and Alarm models generated successfully with 5-minute Auto-Spacing."