#!/bin/bash
set -e

# 1. DateUtils.java (Indian Date Format DD-MM-YYYY & 12-Hour Time AM/PM)
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DateUtils.java
package com.example.eyedropreminder;

import java.text.SimpleDateFormat;
import java.util.Calendar;
import java.util.Date;
import java.util.Locale;

public class DateUtils {

    public static String getTodayYmd() {
        return new SimpleDateFormat("yyyy-MM-dd", Locale.US).format(new Date());
    }

    public static String getCurrentTime12h() {
        return new SimpleDateFormat("hh:mm a", Locale.US).format(new Date());
    }

    public static int getCurrentMinutesOfDay() {
        Calendar c = Calendar.getInstance();
        return c.get(Calendar.HOUR_OF_DAY) * 60 + c.get(Calendar.MINUTE);
    }

    // Converts internal "yyyy-MM-dd" to Indian format "DD-MM-YYYY"
    public static String ymdToDmy(String ymd) {
        if (ymd == null || ymd.length() != 10) return ymd;
        String[] parts = ymd.split("-");
        if (parts.length != 3) return ymd;
        return parts[2] + "-" + parts[1] + "-" + parts[0];
    }

    // Converts Indian format "DD-MM-YYYY" to internal "yyyy-MM-dd"
    public static String dmyToYmd(String dmy) {
        if (dmy == null || dmy.length() != 10) return getTodayYmd();
        String[] parts = dmy.split("-");
        if (parts.length != 3) return getTodayYmd();
        return parts[2] + "-" + parts[1] + "-" + parts[0];
    }

    public static String addDaysYmd(String ymd, int daysToAdd) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
            Date d = sdf.parse(ymd);
            Calendar c = Calendar.getInstance();
            c.setTime(d);
            c.add(Calendar.DAY_OF_YEAR, daysToAdd);
            return sdf.format(c.getTime());
        } catch (Exception e) {
            return ymd;
        }
    }

    public static int daysBetweenYmd(String startYmd, String endYmd) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
            Date s = sdf.parse(startYmd);
            Date e = sdf.parse(endYmd);
            long diff = e.getTime() - s.getTime();
            return (int) (diff / (1000L * 60L * 60L * 24L));
        } catch (Exception ex) {
            return 0;
        }
    }

    // Converts "HH:mm" (24h) to "hh:mm AM/PM" (12h)
    public static String format12Hour(String hhmm) {
        if (hhmm == null || !hhmm.contains(":")) return hhmm;
        try {
            String[] p = hhmm.split(":");
            int hour = Integer.parseInt(p[0].trim());
            int min = Integer.parseInt(p[1].trim());
            int h12 = hour % 12;
            if (h12 == 0) h12 = 12;
            String ampm = (hour < 12) ? "AM" : "PM";
            return String.format(Locale.US, "%02d:%02d %s", h12, min, ampm);
        } catch (Exception e) {
            return hhmm;
        }
    }

    public static int hhmmToMinutes(String hhmm) {
        try {
            String[] p = hhmm.split(":");
            return Integer.parseInt(p[0].trim()) * 60 + Integer.parseInt(p[1].trim());
        } catch (Exception e) {
            return 0;
        }
    }
}
EOF

# 2. MedPhase.java (Represents either a single schedule or one 7-day phase of a tapering drop)
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/MedPhase.java
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public class MedPhase {
    public long id;
    public long medId;
    public int phaseNumber;
    public String startDateYmd;
    public String endDateYmd;
    public List<String> times24h; // Sorted list of "HH:mm"

    public MedPhase(long id, long medId, int phaseNumber, String startDateYmd, String endDateYmd, String timesCsv) {
        this.id = id;
        this.medId = medId;
        this.phaseNumber = phaseNumber;
        this.startDateYmd = startDateYmd;
        this.endDateYmd = endDateYmd;
        this.times24h = new ArrayList<>();
        if (timesCsv != null && !timesCsv.trim().isEmpty()) {
            String[] parts = timesCsv.split(",");
            for (String p : parts) {
                String trimmed = p.trim();
                if (!trimmed.isEmpty()) {
                    this.times24h.add(trimmed);
                }
            }
        }
        Collections.sort(this.times24h);
    }

    public String getTimesCsv() {
        Collections.sort(times24h);
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < times24h.size(); i++) {
            if (i > 0) sb.append(",");
            sb.append(times24h.get(i));
        }
        return sb.toString();
    }

    public String getFormattedTimesList() {
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < times24h.size(); i++) {
            if (i > 0) sb.append(" • ");
            sb.append(DateUtils.format12Hour(times24h.get(i)));
        }
        return sb.toString();
    }
}
EOF

# 3. Medication.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/Medication.java
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.List;

public class Medication {
    public long id;
    public String eye; // "LEFT" or "RIGHT"
    public String name;
    public String capColor;
    public String dosage; // e.g., "1 drop"
    public boolean isTapering;
    public List<MedPhase> phases = new ArrayList<>();

    public Medication(long id, String eye, String name, String capColor, String dosage, boolean isTapering) {
        this.id = id;
        this.eye = eye;
        this.name = name;
        this.capColor = capColor;
        this.dosage = dosage;
        this.isTapering = isTapering;
    }

    public String getOverallStartDateYmd() {
        if (phases.isEmpty()) return DateUtils.getTodayYmd();
        return phases.get(0).startDateYmd;
    }

    public String getOverallEndDateYmd() {
        if (phases.isEmpty()) return DateUtils.getTodayYmd();
        return phases.get(phases.size() - 1).endDateYmd;
    }

    public MedPhase getPhaseForDate(String dateYmd) {
        for (MedPhase p : phases) {
            if (dateYmd.compareTo(p.startDateYmd) >= 0 && dateYmd.compareTo(p.endDateYmd) <= 0) {
                return p;
            }
        }
        return null;
    }

    public boolean isCompleted(String todayYmd) {
        return todayYmd.compareTo(getOverallEndDateYmd()) > 0;
    }

    public boolean isNotStartedYet(String todayYmd) {
        return todayYmd.compareTo(getOverallStartDateYmd()) < 0;
    }
}
EOF

# 4. DailyReminderItem.java (One scheduled drop at a specific time on a specific date)
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DailyReminderItem.java
package com.example.eyedropreminder;

public class DailyReminderItem implements Comparable<DailyReminderItem> {
    public Medication medication;
    public MedPhase activePhase;
    public String dateYmd;
    public String time24h; // "HH:mm"
    public String status;  // "PENDING", "TAKEN", "SKIPPED"
    public String actionTime12h;

    public DailyReminderItem(Medication medication, MedPhase activePhase, String dateYmd, String time24h, String status, String actionTime12h) {
        this.medication = medication;
        this.activePhase = activePhase;
        this.dateYmd = dateYmd;
        this.time24h = time24h;
        this.status = status;
        this.actionTime12h = actionTime12h;
    }

    public boolean isMissed() {
        if ("TAKEN".equals(status) || "SKIPPED".equals(status)) return false;
        String todayYmd = DateUtils.getTodayYmd();
        if (dateYmd.compareTo(todayYmd) < 0) {
            return true;
        }
        if (dateYmd.equals(todayYmd)) {
            int schedMins = DateUtils.hhmmToMinutes(time24h);
            int nowMins = DateUtils.getCurrentMinutesOfDay();
            return nowMins > (schedMins + 1);
        }
        return false;
    }

    @Override
    public int compareTo(DailyReminderItem other) {
        int c = this.time24h.compareTo(other.time24h);
        if (c != 0) return c;
        return Long.compare(this.medication.id, other.medication.id);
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

import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public class DatabaseHelper extends SQLiteOpenHelper {

    private static final String DB_NAME = "eyedrop_prescription_v3.db";
    private static final int DB_VERSION = 1;

    public DatabaseHelper(Context context) {
        super(context, DB_NAME, null, DB_VERSION);
    }

    @Override
    public void onCreate(SQLiteDatabase db) {
        db.execSQL("CREATE TABLE medications (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "eye TEXT, " +
                "name TEXT, " +
                "cap_color TEXT, " +
                "dosage TEXT, " +
                "is_tapering INTEGER DEFAULT 0)");

        db.execSQL("CREATE TABLE med_phases (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "med_id INTEGER, " +
                "phase_number INTEGER, " +
                "start_date TEXT, " +
                "end_date TEXT, " +
                "times_csv TEXT)");

        db.execSQL("CREATE TABLE dose_logs (" +
                "med_id INTEGER, " +
                "date_ymd TEXT, " +
                "time_24h TEXT, " +
                "status TEXT, " +
                "action_time TEXT, " +
                "PRIMARY KEY (med_id, date_ymd, time_24h))");
    }

    @Override
    public void onUpgrade(SQLiteDatabase db, int oldVersion, int newVersion) {
        db.execSQL("DROP TABLE IF EXISTS medications");
        db.execSQL("DROP TABLE IF EXISTS med_phases");
        db.execSQL("DROP TABLE IF EXISTS dose_logs");
        onCreate(db);
    }

    public long addMedicationWithPhases(String eye, String name, String capColor, String dosage, boolean isTapering, List<MedPhase> phases) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("eye", eye);
        cv.put("name", name);
        cv.put("cap_color", capColor);
        cv.put("dosage", dosage);
        cv.put("is_tapering", isTapering ? 1 : 0);
        long medId = db.insert("medications", null, cv);

        for (int i = 0; i < phases.size(); i++) {
            MedPhase p = phases.get(i);
            ContentValues pcv = new ContentValues();
            pcv.put("med_id", medId);
            pcv.put("phase_number", i + 1);
            pcv.put("start_date", p.startDateYmd);
            pcv.put("end_date", p.endDateYmd);
            pcv.put("times_csv", p.getTimesCsv());
            db.insert("med_phases", null, pcv);
        }
        return medId;
    }

    public void deleteMedication(long medId) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete("medications", "id = ?", new String[]{String.valueOf(medId)});
        db.delete("med_phases", "med_id = ?", new String[]{String.valueOf(medId)});
        db.delete("dose_logs", "med_id = ?", new String[]{String.valueOf(medId)});
    }

    public List<Medication> getMedicationsForEye(String eye) {
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT id, eye, name, cap_color, dosage, is_tapering FROM medications WHERE eye = ? ORDER BY id ASC",
                new String[]{eye});
        while (c.moveToNext()) {
            Medication med = new Medication(
                    c.getLong(0),
                    c.getString(1),
                    c.getString(2),
                    c.getString(3),
                    c.getString(4),
                    c.getInt(5) == 1
            );
            med.phases = getPhasesForMedication(med.id);
            list.add(med);
        }
        c.close();
        return list;
    }

    public List<Medication> getAllMedications() {
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT id, eye, name, cap_color, dosage, is_tapering FROM medications ORDER BY id ASC", null);
        while (c.moveToNext()) {
            Medication med = new Medication(
                    c.getLong(0),
                    c.getString(1),
                    c.getString(2),
                    c.getString(3),
                    c.getString(4),
                    c.getInt(5) == 1
            );
            med.phases = getPhasesForMedication(med.id);
            list.add(med);
        }
        c.close();
        return list;
    }

    public Medication getMedicationById(long medId) {
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT id, eye, name, cap_color, dosage, is_tapering FROM medications WHERE id = ?",
                new String[]{String.valueOf(medId)});
        Medication med = null;
        if (c.moveToFirst()) {
            med = new Medication(
                    c.getLong(0),
                    c.getString(1),
                    c.getString(2),
                    c.getString(3),
                    c.getString(4),
                    c.getInt(5) == 1
            );
            med.phases = getPhasesForMedication(med.id);
        }
        c.close();
        return med;
    }

    public List<MedPhase> getPhasesForMedication(long medId) {
        List<MedPhase> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT id, med_id, phase_number, start_date, end_date, times_csv " +
                "FROM med_phases WHERE med_id = ? ORDER BY phase_number ASC", new String[]{String.valueOf(medId)});
        while (c.moveToNext()) {
            list.add(new MedPhase(
                    c.getLong(0),
                    c.getLong(1),
                    c.getInt(2),
                    c.getString(3),
                    c.getString(4),
                    c.getString(5)
            ));
        }
        c.close();
        return list;
    }

    public void setDoseStatus(long medId, String dateYmd, String time24h, String status) {
        SQLiteDatabase db = getWritableDatabase();
        if ("PENDING".equals(status)) {
            db.delete("dose_logs", "med_id = ? AND date_ymd = ? AND time_24h = ?",
                    new String[]{String.valueOf(medId), dateYmd, time24h});
            return;
        }
        ContentValues cv = new ContentValues();
        cv.put("med_id", medId);
        cv.put("date_ymd", dateYmd);
        cv.put("time_24h", time24h);
        cv.put("status", status);
        cv.put("action_time", DateUtils.getCurrentTime12h());
        db.insertWithOnConflict("dose_logs", null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public String[] getDoseStatus(long medId, String dateYmd, String time24h) {
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT status, action_time FROM dose_logs WHERE med_id = ? AND date_ymd = ? AND time_24h = ?",
                new String[]{String.valueOf(medId), dateYmd, time24h});
        String status = "PENDING";
        String actionTime = "";
        if (c.moveToFirst()) {
            status = c.getString(0);
            actionTime = c.getString(1) != null ? c.getString(1) : "";
        }
        c.close();
        return new String[]{status, actionTime};
    }

    public List<DailyReminderItem> getRemindersForEyeAndDate(String eye, String dateYmd) {
        List<Medication> meds = getMedicationsForEye(eye);
        List<DailyReminderItem> items = new ArrayList<>();

        for (Medication med : meds) {
            MedPhase activePhase = med.getPhaseForDate(dateYmd);
            if (activePhase != null) {
                for (String t24 : activePhase.times24h) {
                    String[] st = getDoseStatus(med.id, dateYmd, t24);
                    items.add(new DailyReminderItem(med, activePhase, dateYmd, t24, st[0], st[1]));
                }
            }
        }
        Collections.sort(items);
        return items;
    }

    public String getNextReminderTextForMedication(Medication med) {
        String todayYmd = DateUtils.getTodayYmd();
        if (med.isCompleted(todayYmd)) {
            return "Schedule Completed";
        }
        int nowMins = DateUtils.getCurrentMinutesOfDay();

        // Check remaining times today
        MedPhase todayPhase = med.getPhaseForDate(todayYmd);
        if (todayPhase != null) {
            for (String t24 : todayPhase.times24h) {
                String[] st = getDoseStatus(med.id, todayYmd, t24);
                if ("PENDING".equals(st[0]) && DateUtils.hhmmToMinutes(t24) >= nowMins) {
                    return "Today at " + DateUtils.format12Hour(t24);
                }
            }
        }

        // Check tomorrow
        String tomorrowYmd = DateUtils.addDaysYmd(todayYmd, 1);
        MedPhase tomorrowPhase = med.getPhaseForDate(tomorrowYmd);
        if (tomorrowPhase != null && !tomorrowPhase.times24h.isEmpty()) {
            return "Tomorrow at " + DateUtils.format12Hour(tomorrowPhase.times24h.get(0));
        }

        // If starts in the future
        if (med.isNotStartedYet(todayYmd) && !med.phases.isEmpty() && !med.phases.get(0).times24h.isEmpty()) {
            MedPhase first = med.phases.get(0);
            return DateUtils.ymdToDmy(first.startDateYmd) + " at " + DateUtils.format12Hour(first.times24h.get(0));
        }

        return "No upcoming reminders";
    }
}
EOF

# 6. AlarmSoundService.java (Loud Alarm Bypassing Silent/Vibrate)
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/AlarmSoundService.java
package com.example.eyedropreminder;

import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.media.AudioAttributes;
import android.media.AudioManager;
import android.media.MediaPlayer;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.Handler;
import android.os.IBinder;
import android.os.Looper;
import android.os.VibrationEffect;
import android.os.Vibrator;

@SuppressWarnings("deprecation")
public class AlarmSoundService extends Service {

    public static volatile boolean isRinging = false;
    public static volatile long activeMedId = -1;
    public static volatile String activeDateYmd = "";
    public static volatile String activeTime24h = "";

    private MediaPlayer mediaPlayer;
    private Vibrator vibrator;
    private final Handler autoStopHandler = new Handler(Looper.getMainLooper());
    private final Runnable autoStopRunnable = this::stopAlarm;

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent != null && "STOP_ALARM".equals(intent.getAction())) {
            stopAlarm();
            stopSelf();
            return START_NOT_STICKY;
        }

        if (intent != null) {
            activeMedId = intent.getLongExtra("med_id", -1);
            activeDateYmd = intent.getStringExtra("date_ymd");
            activeTime24h = intent.getStringExtra("time_24h");
        }

        startAlarmAudioAndVibration();
        return START_STICKY;
    }

    private void startAlarmAudioAndVibration() {
        stopAlarm();
        isRinging = true;

        try {
            Uri alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (alarmUri == null) {
                alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
            }

            AudioManager am = (AudioManager) getSystemService(Context.AUDIO_SERVICE);
            if (am != null) {
                int maxVol = am.getStreamMaxVolume(AudioManager.STREAM_ALARM);
                int curVol = am.getStreamVolume(AudioManager.STREAM_ALARM);
                if (curVol < (maxVol / 2)) {
                    am.setStreamVolume(AudioManager.STREAM_ALARM, Math.max(1, (int) (maxVol * 0.85)), 0);
                }
            }

            mediaPlayer = new MediaPlayer();
            mediaPlayer.setDataSource(this, alarmUri);
            mediaPlayer.setAudioAttributes(new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build());
            mediaPlayer.setLooping(true);
            mediaPlayer.prepare();
            mediaPlayer.start();
        } catch (Exception e) {
            e.printStackTrace();
        }

        try {
            vibrator = (Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
            if (vibrator != null && vibrator.hasVibrator()) {
                long[] pattern = new long[]{0, 800, 400, 800, 400};
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vibrator.vibrate(VibrationEffect.createWaveform(pattern, 0));
                } else {
                    vibrator.vibrate(pattern, 0);
                }
            }
        } catch (Exception e) {
            e.printStackTrace();
        }

        autoStopHandler.postDelayed(autoStopRunnable, 90 * 1000L);
    }

    private void stopAlarm() {
        isRinging = false;
        autoStopHandler.removeCallbacks(autoStopRunnable);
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

    @Override
    public void onDestroy() {
        stopAlarm();
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
EOF

# 7. AlarmScheduler.java (Schedules exact reminders per medication & phase)
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/AlarmScheduler.java
package com.example.eyedropreminder;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.os.Build;

import java.text.SimpleDateFormat;
import java.util.Calendar;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class AlarmScheduler {

    public static int buildUniqueId(long medId, String time24h) {
        int mins = DateUtils.hhmmToMinutes(time24h);
        return (int) (medId * 10000L + mins);
    }

    public static void rescheduleAll(Context context) {
        DatabaseHelper db = new DatabaseHelper(context);
        List<Medication> allMeds = db.getAllMedications();
        for (Medication med : allMeds) {
            scheduleMedicationAlarms(context, db, med);
        }
    }

    public static void scheduleMedicationAlarms(Context context, DatabaseHelper db, Medication med) {
        AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;

        String todayYmd = DateUtils.getTodayYmd();
        if (med.isCompleted(todayYmd)) {
            cancelMedicationAlarms(context, med);
            return;
        }

        long now = System.currentTimeMillis();

        // Search from today up to 7 days ahead (or start date if in future) to queue upcoming alarms
        String startSearchYmd = med.isNotStartedYet(todayYmd) ? med.getOverallStartDateYmd() : todayYmd;

        for (int dayOffset = 0; dayOffset <= 2; dayOffset++) {
            String targetYmd = DateUtils.addDaysYmd(startSearchYmd, dayOffset);
            MedPhase phase = med.getPhaseForDate(targetYmd);
            if (phase == null) continue;

            for (String t24 : phase.times24h) {
                String[] status = db.getDoseStatus(med.id, targetYmd, t24);
                if (!"PENDING".equals(status[0])) continue;

                long triggerMillis = computeTriggerMillis(targetYmd, t24);
                if (triggerMillis <= now) continue;

                int reqCode = buildUniqueId(med.id, t24) + (dayOffset * 1000000);
                Intent intent = new Intent(context, AlarmReceiver.class);
                intent.putExtra("med_id", med.id);
                intent.putExtra("date_ymd", targetYmd);
                intent.putExtra("time_24h", t24);

                PendingIntent pi = PendingIntent.getBroadcast(
                        context,
                        reqCode,
                        intent,
                        PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
                );

                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !am.canScheduleExactAlarms()) {
                        am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerMillis, pi);
                    } else {
                        AlarmManager.AlarmClockInfo info = new AlarmManager.AlarmClockInfo(triggerMillis, pi);
                        am.setAlarmClock(info, pi);
                    }
                } catch (SecurityException e) {
                    am.set(AlarmManager.RTC_WAKEUP, triggerMillis, pi);
                }
            }
        }
    }

    public static void cancelMedicationAlarms(Context context, Medication med) {
        AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;
        for (MedPhase p : med.phases) {
            for (String t24 : p.times24h) {
                for (int dayOffset = 0; dayOffset <= 2; dayOffset++) {
                    int reqCode = buildUniqueId(med.id, t24) + (dayOffset * 1000000);
                    Intent intent = new Intent(context, AlarmReceiver.class);
                    PendingIntent pi = PendingIntent.getBroadcast(
                            context,
                            reqCode,
                            intent,
                            PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
                    );
                    am.cancel(pi);
                }
            }
        }
    }

    private static long computeTriggerMillis(String dateYmd, String time24h) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat("yyyy-MM-dd HH:mm", Locale.US);
            Date d = sdf.parse(dateYmd + " " + time24h);
            return d != null ? d.getTime() : -1;
        } catch (Exception e) {
            return -1;
        }
    }
}
EOF

# 8. AlarmReceiver.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/AlarmReceiver.java
package com.example.eyedropreminder;

import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.Build;

import androidx.core.app.NotificationCompat;

public class AlarmReceiver extends BroadcastReceiver {

    public static final String CHANNEL_ID = "eyedrop_med_channel_v3";
    public static final String ACTION_UI_REFRESH = "com.example.eyedropreminder.UI_REFRESH";

    @Override
    public void onReceive(Context context, Intent intent) {
        long medId = intent.getLongExtra("med_id", -1);
        String dateYmd = intent.getStringExtra("date_ymd");
        String time24h = intent.getStringExtra("time_24h");
        if (medId == -1 || dateYmd == null || time24h == null) return;

        DatabaseHelper db = new DatabaseHelper(context);
        Medication med = db.getMedicationById(medId);
        if (med == null) return;

        // Verify date is still within active phase and not already taken/skipped
        MedPhase phase = med.getPhaseForDate(dateYmd);
        if (phase == null) return;

        String[] status = db.getDoseStatus(medId, dateYmd, time24h);
        if (!"PENDING".equals(status[0])) return;

        // Start loud alarm sound
        Intent soundIntent = new Intent(context, AlarmSoundService.class);
        soundIntent.putExtra("med_id", medId);
        soundIntent.putExtra("date_ymd", dateYmd);
        soundIntent.putExtra("time_24h", time24h);
        context.startService(soundIntent);

        // Post notification with TAKEN and SKIP actions
        showMedicationNotification(context, med, phase, dateYmd, time24h);

        // Ensure future days/phases are queued
        AlarmScheduler.rescheduleAll(context);

        // Notify UI if open
        Intent refresh = new Intent(ACTION_UI_REFRESH);
        refresh.setPackage(context.getPackageName());
        context.sendBroadcast(refresh);
    }

    private void showMedicationNotification(Context context, Medication med, MedPhase phase, String dateYmd, String time24h) {
        NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm == null) return;

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel ch = new NotificationChannel(
                    CHANNEL_ID,
                    "Eye Drop Medication Reminders",
                    NotificationManager.IMPORTANCE_HIGH
            );
            ch.setDescription("Exact prescribed reminders for eye drops");
            ch.enableVibration(true);
            nm.createNotificationChannel(ch);
        }

        int notifId = AlarmScheduler.buildUniqueId(med.id, time24h);
        String eyeTitle = "LEFT".equals(med.eye) ? "LEFT EYE" : "RIGHT EYE";
        String phaseTag = med.isTapering ? " (Phase " + phase.phaseNumber + ": " + phase.times24h.size() + "x/day)" : "";

        String title = eyeTitle + " • " + DateUtils.format12Hour(time24h) + " — " + med.name;
        String body = "Apply " + med.dosage + " [" + med.capColor + " Cap]" + phaseTag;

        Intent openIntent = new Intent(context, MainActivity.class);
        openIntent.putExtra("target_eye", med.eye);
        openIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent contentPi = PendingIntent.getActivity(
                context,
                notifId,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
        );

        Intent takenIntent = new Intent(context, NotificationActionReceiver.class);
        takenIntent.setAction(NotificationActionReceiver.ACTION_TAKEN);
        takenIntent.putExtra("med_id", med.id);
        takenIntent.putExtra("date_ymd", dateYmd);
        takenIntent.putExtra("time_24h", time24h);
        PendingIntent takenPi = PendingIntent.getBroadcast(
                context,
                notifId + 1,
                takenIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
        );

        Intent skipIntent = new Intent(context, NotificationActionReceiver.class);
        skipIntent.setAction(NotificationActionReceiver.ACTION_SKIP);
        skipIntent.putExtra("med_id", med.id);
        skipIntent.putExtra("date_ymd", dateYmd);
        skipIntent.putExtra("time_24h", time24h);
        PendingIntent skipPi = PendingIntent.getBroadcast(
                context,
                notifId + 2,
                skipIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
        );

        NotificationCompat.Builder builder = new NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_app_icon)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(new NotificationCompat.BigTextStyle().bigText(body))
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setOngoing(true)
                .setAutoCancel(false)
                .setContentIntent(contentPi)
                .addAction(0, "✓ MARK TAKEN", takenPi)
                .addAction(0, "✕ SKIP", skipPi);

        nm.notify(notifId, builder.build());
    }
}
EOF

# 9. NotificationActionReceiver.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/NotificationActionReceiver.java
package com.example.eyedropreminder;

import android.app.NotificationManager;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.widget.Toast;

public class NotificationActionReceiver extends BroadcastReceiver {

    public static final String ACTION_TAKEN = "com.example.eyedropreminder.ACTION_TAKEN";
    public static final String ACTION_SKIP = "com.example.eyedropreminder.ACTION_SKIP";

    @Override
    public void onReceive(Context context, Intent intent) {
        if (intent == null || intent.getAction() == null) return;

        long medId = intent.getLongExtra("med_id", -1);
        String dateYmd = intent.getStringExtra("date_ymd");
        String time24h = intent.getStringExtra("time_24h");
        if (medId == -1 || dateYmd == null || time24h == null) return;

        // Stop ringing alarm
        Intent stopSound = new Intent(context, AlarmSoundService.class);
        stopSound.setAction("STOP_ALARM");
        context.startService(stopSound);

        int notifId = AlarmScheduler.buildUniqueId(medId, time24h);
        NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm != null) {
            nm.cancel(notifId);
        }

        DatabaseHelper db = new DatabaseHelper(context);
        if (ACTION_TAKEN.equals(intent.getAction())) {
            db.setDoseStatus(medId, dateYmd, time24h, "TAKEN");
            Toast.makeText(context, "Marked as Taken", Toast.LENGTH_SHORT).show();
        } else if (ACTION_SKIP.equals(intent.getAction())) {
            db.setDoseStatus(medId, dateYmd, time24h, "SKIPPED");
            Toast.makeText(context, "Marked as Skipped", Toast.LENGTH_SHORT).show();
        }

        AlarmScheduler.rescheduleAll(context);

        Intent refresh = new Intent(AlarmReceiver.ACTION_UI_REFRESH);
        refresh.setPackage(context.getPackageName());
        context.sendBroadcast(refresh);
    }
}
EOF

# 10. BootReceiver.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/BootReceiver.java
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