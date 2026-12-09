#!/usr/bin/env bash
set -e

echo "========================================================"
echo " Setting up Eye Drop Reminder - Part 2: Data & Alarms"
echo "========================================================"

mkdir -p app/src/main/java/com/example/eyedropreminder

# -----------------------------------------------------------------------------
# 1. DateUtils.java
# -----------------------------------------------------------------------------
cat <<'EOF' > app/src/main/java/com/example/eyedropreminder/DateUtils.java
package com.example.eyedropreminder;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class DateUtils {
    private static final SimpleDateFormat ISO_FORMAT = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
    private static final SimpleDateFormat DISPLAY_FORMAT = new SimpleDateFormat("EEE, MMM d, yyyy", Locale.US);

    public static synchronized String getTodayDateString() {
        return ISO_FORMAT.format(new Date());
    }

    public static synchronized String getDisplayDate(String isoDateStr) {
        try {
            Date date = ISO_FORMAT.parse(isoDateStr);
            if (date != null) {
                return DISPLAY_FORMAT.format(date);
            }
        } catch (ParseException ignored) {}
        return isoDateStr;
    }

    public static int getCurrentMinuteOfDay() {
        Calendar cal = Calendar.getInstance();
        return (cal.get(Calendar.HOUR_OF_DAY) * 60) + cal.get(Calendar.MINUTE);
    }

    public static String getFormattedTime(int minuteOfDay) {
        int normalized = ((minuteOfDay % 1440) + 1440) % 1440;
        int hour = normalized / 60;
        int min = normalized % 60;
        String ampm = (hour >= 12) ? "PM" : "AM";
        int displayHour = hour % 12;
        if (displayHour == 0) displayHour = 12;
        return String.format(Locale.US, "%d:%02d %s", displayHour, min, ampm);
    }

    public static synchronized String addDaysToDate(String isoDateStr, int days) {
        try {
            Date date = ISO_FORMAT.parse(isoDateStr);
            if (date != null) {
                Calendar cal = Calendar.getInstance();
                cal.setTime(date);
                cal.add(Calendar.DAY_OF_YEAR, days);
                return ISO_FORMAT.format(cal.getTime());
            }
        } catch (ParseException ignored) {}
        return isoDateStr;
    }

    public static List<Integer> generateStandardDoseTimes(int frequency, int startMinute, int intervalMinutes) {
        List<Integer> list = new ArrayList<>();
        if (frequency <= 0) return list;
        int current = startMinute;
        for (int i = 0; i < frequency; i++) {
            list.add(current % 1440);
            current += intervalMinutes;
        }
        return list;
    }
}
EOF

# -----------------------------------------------------------------------------
# 2. MedPhase.java
# -----------------------------------------------------------------------------
cat <<'EOF' > app/src/main/java/com/example/eyedropreminder/MedPhase.java
package com.example.eyedropreminder;

import android.text.TextUtils;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;

public class MedPhase {
    private int phaseNumber;
    private String phaseName;
    private String startDate;
    private int durationDays;
    private int dropsPerDay;
    private List<Integer> doseMinutesList;

    public MedPhase(int phaseNumber, String phaseName, String startDate, int durationDays, int dropsPerDay, List<Integer> doseMinutesList) {
        this.phaseNumber = phaseNumber;
        this.phaseName = phaseName;
        this.startDate = startDate;
        this.durationDays = durationDays;
        this.dropsPerDay = dropsPerDay;
        this.doseMinutesList = (doseMinutesList != null) ? new ArrayList<>(doseMinutesList) : new ArrayList<Integer>();
        Collections.sort(this.doseMinutesList);
    }

    public int getPhaseNumber() { return phaseNumber; }
    public void setPhaseNumber(int phaseNumber) { this.phaseNumber = phaseNumber; }

    public String getPhaseName() { return phaseName; }
    public void setPhaseName(String phaseName) { this.phaseName = phaseName; }

    public String getStartDate() { return startDate; }
    public void setStartDate(String startDate) { this.startDate = startDate; }

    public int getDurationDays() { return durationDays; }
    public void setDurationDays(int durationDays) { this.durationDays = durationDays; }

    public int getDropsPerDay() { return dropsPerDay; }
    public void setDropsPerDay(int dropsPerDay) { this.dropsPerDay = dropsPerDay; }

    public List<Integer> getDoseMinutesList() { return doseMinutesList; }
    public void setDoseMinutesList(List<Integer> list) {
        this.doseMinutesList = (list != null) ? new ArrayList<>(list) : new ArrayList<Integer>();
        Collections.sort(this.doseMinutesList);
    }

    public String getDoseMinutesSerialized() {
        if (doseMinutesList == null || doseMinutesList.isEmpty()) return "";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < doseMinutesList.size(); i++) {
            if (i > 0) sb.append(",");
            sb.append(doseMinutesList.get(i));
        }
        return sb.toString();
    }

    public static List<Integer> parseDoseMinutes(String serialized) {
        List<Integer> list = new ArrayList<>();
        if (TextUtils.isEmpty(serialized)) return list;
        String[] parts = serialized.split(",");
        for (String p : parts) {
            try {
                list.add(Integer.parseInt(p.trim()));
            } catch (NumberFormatException ignored) {}
        }
        Collections.sort(list);
        return list;
    }

    public String getFormattedTimesSummary() {
        if (doseMinutesList == null || doseMinutesList.isEmpty()) return "None";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < doseMinutesList.size(); i++) {
            if (i > 0) sb.append(", ");
            sb.append(DateUtils.getFormattedTime(doseMinutesList.get(i)));
        }
        return sb.toString();
    }
}
EOF

# -----------------------------------------------------------------------------
# 3. Medication.java
# -----------------------------------------------------------------------------
cat <<'EOF' > app/src/main/java/com/example/eyedropreminder/Medication.java
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.List;

public class Medication {
    private long id;
    private String name;
    private String eye; // "LEFT" or "RIGHT"
    private boolean isTapering;
    private List<MedPhase> phases;

    public Medication(long id, String name, String eye, boolean isTapering) {
        this.id = id;
        this.name = name;
        this.eye = eye;
        this.isTapering = isTapering;
        this.phases = new ArrayList<>();
    }

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getEye() { return eye; }
    public void setEye(String eye) { this.eye = eye; }

    public boolean isTapering() { return isTapering; }
    public void setTapering(boolean tapering) { isTapering = tapering; }

    public List<MedPhase> getPhases() { return phases; }
    public void setPhases(List<MedPhase> phases) {
        this.phases = (phases != null) ? phases : new ArrayList<MedPhase>();
    }

    public void addPhase(MedPhase phase) {
        if (phases == null) phases = new ArrayList<>();
        phases.add(phase);
    }

    public MedPhase getFixedPhase() {
        if (phases != null && !phases.isEmpty()) {
            return phases.get(0);
        }
        return null;
    }

    public MedPhase getActivePhaseForDate(String dateStr) {
        if (phases == null || phases.isEmpty()) return null;
        if (!isTapering) return phases.get(0);

        for (MedPhase phase : phases) {
            String start = phase.getStartDate();
            String end = DateUtils.addDaysToDate(start, phase.getDurationDays() - 1);
            if (dateStr.compareTo(start) >= 0 && dateStr.compareTo(end) <= 0) {
                return phase;
            }
        }
        return null;
    }
}
EOF

# -----------------------------------------------------------------------------
# 4. DailyReminderItem.java
# -----------------------------------------------------------------------------
cat <<'EOF' > app/src/main/java/com/example/eyedropreminder/DailyReminderItem.java
package com.example.eyedropreminder;

public class DailyReminderItem {
    public static final String STATUS_TAKEN = "TAKEN";
    public static final String STATUS_MISSED = "MISSED";
    public static final String STATUS_UPCOMING = "UPCOMING";

    private final long medId;
    private final String medName;
    private final String eye;
    private final String dateStr;
    private final int scheduledMinute;
    private final int staggeredMinute;
    private final int doseIndex;
    private final int totalDosesToday;
    private final String phaseDescription;
    private boolean taken;
    private String takenTimestamp;

    public DailyReminderItem(long medId, String medName, String eye, String dateStr,
                             int scheduledMinute, int staggeredMinute, int doseIndex,
                             int totalDosesToday, String phaseDescription,
                             boolean taken, String takenTimestamp) {
        this.medId = medId;
        this.medName = medName;
        this.eye = eye;
        this.dateStr = dateStr;
        this.scheduledMinute = scheduledMinute;
        this.staggeredMinute = staggeredMinute;
        this.doseIndex = doseIndex;
        this.totalDosesToday = totalDosesToday;
        this.phaseDescription = phaseDescription;
        this.taken = taken;
        this.takenTimestamp = takenTimestamp;
    }

    public long getMedId() { return medId; }
    public String getMedName() { return medName; }
    public String getEye() { return eye; }
    public String getDateStr() { return dateStr; }
    public int getScheduledMinute() { return scheduledMinute; }
    public int getStaggeredMinute() { return staggeredMinute; }
    public int getDoseIndex() { return doseIndex; }
    public int getTotalDosesToday() { return totalDosesToday; }
    public String getPhaseDescription() { return phaseDescription; }
    public boolean isTaken() { return taken; }
    public void setTaken(boolean taken) { this.taken = taken; }
    public String getTakenTimestamp() { return takenTimestamp; }
    public void setTakenTimestamp(String ts) { this.takenTimestamp = ts; }

    public String getFormattedStaggeredTime() {
        return DateUtils.getFormattedTime(staggeredMinute);
    }

    public String getFormattedScheduledTime() {
        return DateUtils.getFormattedTime(scheduledMinute);
    }

    public String getStatus(int currentMinuteToday) {
        if (taken) return STATUS_TAKEN;
        if (currentMinuteToday > (staggeredMinute + 60)) {
            return STATUS_MISSED;
        }
        return STATUS_UPCOMING;
    }
}
EOF

# -----------------------------------------------------------------------------
# 5. DatabaseHelper.java
# -----------------------------------------------------------------------------
cat <<'EOF' > app/src/main/java/com/example/eyedropreminder/DatabaseHelper.java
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

    private DatabaseHelper(Context context) {
        super(context, DATABASE_NAME, null, DATABASE_VERSION);
    }

    @Override
    public void onCreate(SQLiteDatabase db) {
        db.execSQL("CREATE TABLE medications (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "name TEXT NOT NULL, " +
                "eye TEXT NOT NULL, " +
                "is_tapering INTEGER NOT NULL DEFAULT 0);");

        db.execSQL("CREATE TABLE med_phases (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "med_id INTEGER NOT NULL, " +
                "phase_number INTEGER NOT NULL, " +
                "phase_name TEXT NOT NULL, " +
                "start_date TEXT NOT NULL, " +
                "duration_days INTEGER NOT NULL, " +
                "drops_per_day INTEGER NOT NULL, " +
                "dose_minutes TEXT NOT NULL, " +
                "FOREIGN KEY (med_id) REFERENCES medications(id) ON DELETE CASCADE);");

        db.execSQL("CREATE TABLE daily_logs (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "med_id INTEGER NOT NULL, " +
                "eye TEXT NOT NULL, " +
                "log_date TEXT NOT NULL, " +
                "scheduled_minute INTEGER NOT NULL, " +
                "dose_index INTEGER NOT NULL, " +
                "taken_timestamp TEXT NOT NULL, " +
                "UNIQUE(med_id, eye, log_date, scheduled_minute, dose_index) ON CONFLICT REPLACE);");

        db.execSQL("CREATE TABLE app_settings (" +
                "key TEXT PRIMARY KEY, " +
                "value TEXT NOT NULL);");

        ContentValues cv = new ContentValues();
        cv.put("key", "stagger_delay_minutes");
        cv.put("value", "5");
        db.insert("app_settings", null, cv);
    }

    @Override
    public void onUpgrade(SQLiteDatabase db, int oldVersion, int newVersion) {
        db.execSQL("DROP TABLE IF EXISTS daily_logs;");
        db.execSQL("DROP TABLE IF EXISTS med_phases;");
        db.execSQL("DROP TABLE IF EXISTS medications;");
        db.execSQL("DROP TABLE IF EXISTS app_settings;");
        onCreate(db);
    }

    public synchronized int getStaggerDelayMinutes() {
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.rawQuery("SELECT value FROM app_settings WHERE key = 'stagger_delay_minutes'", null);
        int delay = 5;
        if (cursor != null) {
            if (cursor.moveToFirst()) {
                try {
                    delay = Integer.parseInt(cursor.getString(0));
                } catch (Exception ignored) {}
            }
            cursor.close();
        }
        return delay;
    }

    public synchronized void setStaggerDelayMinutes(int delay) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("key", "stagger_delay_minutes");
        cv.put("value", String.valueOf(delay));
        db.insertWithOnConflict("app_settings", null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public synchronized long insertMedication(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        db.beginTransaction();
        long medId = -1;
        try {
            ContentValues cv = new ContentValues();
            cv.put("name", med.getName());
            cv.put("eye", med.getEye());
            cv.put("is_tapering", med.isTapering() ? 1 : 0);
            medId = db.insert("medications", null, cv);

            if (medId != -1 && med.getPhases() != null) {
                for (MedPhase phase : med.getPhases()) {
                    ContentValues pCv = new ContentValues();
                    pCv.put("med_id", medId);
                    pCv.put("phase_number", phase.getPhaseNumber());
                    pCv.put("phase_name", phase.getPhaseName());
                    pCv.put("start_date", phase.getStartDate());
                    pCv.put("duration_days", phase.getDurationDays());
                    pCv.put("drops_per_day", phase.getDropsPerDay());
                    pCv.put("dose_minutes", phase.getDoseMinutesSerialized());
                    db.insert("med_phases", null, pCv);
                }
            }
            db.setTransactionSuccessful();
        } finally {
            db.endTransaction();
        }
        return medId;
    }

    public synchronized void updateMedication(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        db.beginTransaction();
        try {
            ContentValues cv = new ContentValues();
            cv.put("name", med.getName());
            cv.put("eye", med.getEye());
            cv.put("is_tapering", med.isTapering() ? 1 : 0);
            db.update("medications", cv, "id = ?", new String[]{String.valueOf(med.getId())});

            db.delete("med_phases", "med_id = ?", new String[]{String.valueOf(med.getId())});
            if (med.getPhases() != null) {
                for (MedPhase phase : med.getPhases()) {
                    ContentValues pCv = new ContentValues();
                    pCv.put("med_id", med.getId());
                    pCv.put("phase_number", phase.getPhaseNumber());
                    pCv.put("phase_name", phase.getPhaseName());
                    pCv.put("start_date", phase.getStartDate());
                    pCv.put("duration_days", phase.getDurationDays());
                    pCv.put("drops_per_day", phase.getDropsPerDay());
                    pCv.put("dose_minutes", phase.getDoseMinutesSerialized());
                    db.insert("med_phases", null, pCv);
                }
            }
            db.setTransactionSuccessful();
        } finally {
            db.endTransaction();
        }
    }

    public synchronized void deleteMedication(long medId) {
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

    public synchronized List<Medication> getMedicationsForEye(String eye) {
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.rawQuery("SELECT id, name, eye, is_tapering FROM medications WHERE eye = ? ORDER BY id ASC", new String[]{eye});
        if (cursor != null) {
            while (cursor.moveToNext()) {
                long id = cursor.getLong(0);
                String name = cursor.getString(1);
                String eyeVal = cursor.getString(2);
                boolean isTapering = cursor.getInt(3) == 1;

                Medication med = new Medication(id, name, eyeVal, isTapering);
                med.setPhases(getPhasesForMed(db, id));
                list.add(med);
            }
            cursor.close();
        }
        return list;
    }

    public synchronized List<Medication> getAllMedications() {
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.rawQuery("SELECT id, name, eye, is_tapering FROM medications ORDER BY id ASC", null);
        if (cursor != null) {
            while (cursor.moveToNext()) {
                long id = cursor.getLong(0);
                String name = cursor.getString(1);
                String eye = cursor.getString(2);
                boolean isTapering = cursor.getInt(3) == 1;

                Medication med = new Medication(id, name, eye, isTapering);
                med.setPhases(getPhasesForMed(db, id));
                list.add(med);
            }
            cursor.close();
        }
        return list;
    }

    private List<MedPhase> getPhasesForMed(SQLiteDatabase db, long medId) {
        List<MedPhase> phases = new ArrayList<>();
        Cursor c = db.rawQuery("SELECT phase_number, phase_name, start_date, duration_days, drops_per_day, dose_minutes " +
                "FROM med_phases WHERE med_id = ? ORDER BY phase_number ASC", new String[]{String.valueOf(medId)});
        if (c != null) {
            while (c.moveToNext()) {
                int num = c.getInt(0);
                String name = c.getString(1);
                String start = c.getString(2);
                int days = c.getInt(3);
                int drops = c.getInt(4);
                String doseMinStr = c.getString(5);
                phases.add(new MedPhase(num, name, start, days, drops, MedPhase.parseDoseMinutes(doseMinStr)));
            }
            c.close();
        }
        return phases;
    }

    public synchronized void markDoseTaken(long medId, String eye, String dateStr, int scheduledMinute, int doseIndex, String timestamp) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("med_id", medId);
        cv.put("eye", eye);
        cv.put("log_date", dateStr);
        cv.put("scheduled_minute", scheduledMinute);
        cv.put("dose_index", doseIndex);
        cv.put("taken_timestamp", timestamp);
        db.insertWithOnConflict("daily_logs", null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public synchronized void unmarkDoseTaken(long medId, String eye, String dateStr, int scheduledMinute, int doseIndex) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete("daily_logs", "med_id = ? AND eye = ? AND log_date = ? AND scheduled_minute = ? AND dose_index = ?",
                new String[]{String.valueOf(medId), eye, dateStr, String.valueOf(scheduledMinute), String.valueOf(doseIndex)});
    }

    public synchronized boolean isDoseTaken(long medId, String eye, String dateStr, int scheduledMinute, int doseIndex) {
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT id FROM daily_logs WHERE med_id = ? AND eye = ? AND log_date = ? AND scheduled_minute = ? AND dose_index = ?",
                new String[]{String.valueOf(medId), eye, dateStr, String.valueOf(scheduledMinute), String.valueOf(doseIndex)});
        boolean taken = false;
        if (c != null) {
            taken = (c.getCount() > 0);
            c.close();
        }
        return taken;
    }

    public synchronized String getDoseTakenTimestamp(long medId, String eye, String dateStr, int scheduledMinute, int doseIndex) {
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT taken_timestamp FROM daily_logs WHERE med_id = ? AND eye = ? AND log_date = ? AND scheduled_minute = ? AND dose_index = ?",
                new String[]{String.valueOf(medId), eye, dateStr, String.valueOf(scheduledMinute), String.valueOf(doseIndex)});
        String ts = "";
        if (c != null) {
            if (c.moveToFirst()) {
                ts = c.getString(0);
            }
            c.close();
        }
        return ts;
    }

    public synchronized List<DailyReminderItem> getDailyScheduleForEye(String eye, String dateStr) {
        List<DailyReminderItem> unStaggered = new ArrayList<>();
        List<Medication> meds = getMedicationsForEye(eye);
        int staggerDelay = getStaggerDelayMinutes();

        for (Medication med : meds) {
            MedPhase phase = med.getActivePhaseForDate(dateStr);
            if (phase == null) continue;

            List<Integer> doseMinutes = phase.getDoseMinutesList();
            for (int i = 0; i < doseMinutes.size(); i++) {
                int minute = doseMinutes.get(i);
                boolean taken = isDoseTaken(med.getId(), eye, dateStr, minute, i);
                String takenTs = taken ? getDoseTakenTimestamp(med.getId(), eye, dateStr, minute, i) : "";
                unStaggered.add(new DailyReminderItem(
                        med.getId(),
                        med.getName(),
                        eye,
                        dateStr,
                        minute,
                        minute,
                        i,
                        doseMinutes.size(),
                        phase.getPhaseName(),
                        taken,
                        takenTs
                ));
            }
        }

        // Sort by scheduled minute, then medId
        Collections.sort(unStaggered, new Comparator<DailyReminderItem>() {
            @Override
            public int compare(DailyReminderItem o1, DailyReminderItem o2) {
                if (o1.getScheduledMinute() != o2.getScheduledMinute()) {
                    return Integer.compare(o1.getScheduledMinute(), o2.getScheduledMinute());
                }
                return Long.compare(o1.getMedId(), o2.getMedId());
            }
        });

        // Apply anti-washout staggering for drops on the SAME eye scheduled at the exact same minute
        List<DailyReminderItem> staggered = new ArrayList<>();
        Map<Integer, Integer> minuteOffsets = new HashMap<>();

        for (DailyReminderItem item : unStaggered) {
            int baseMin = item.getScheduledMinute();
            int offset = 0;
            if (minuteOffsets.containsKey(baseMin)) {
                offset = minuteOffsets.get(baseMin) + staggerDelay;
            }
            minuteOffsets.put(baseMin, offset);

            int finalStaggeredMinute = (baseMin + offset) % 1440;
            staggered.add(new DailyReminderItem(
                    item.getMedId(),
                    item.getMedName(),
                    item.getEye(),
                    item.getDateStr(),
                    item.getScheduledMinute(),
                    finalStaggeredMinute,
                    item.getDoseIndex(),
                    item.getTotalDosesToday(),
                    item.getPhaseDescription(),
                    item.isTaken(),
                    item.getTakenTimestamp()
            ));
        }

        Collections.sort(staggered, new Comparator<DailyReminderItem>() {
            @Override
            public int compare(DailyReminderItem o1, DailyReminderItem o2) {
                return Integer.compare(o1.getStaggeredMinute(), o2.getStaggeredMinute());
            }
        });

        return staggered;
    }
}
EOF

# -----------------------------------------------------------------------------
# 6. AlarmSoundService.java
# -----------------------------------------------------------------------------
cat <<'EOF' > app/src/main/java/com/example/eyedropreminder/AlarmSoundService.java
package com.example.eyedropreminder;

import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.media.AudioAttributes;
import android.media.AudioManager;
import android.media.Ringtone;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.IBinder;
import android.os.Vibrator;

public class AlarmSoundService extends Service {

    public static final String ACTION_START_RINGING = "com.example.eyedropreminder.ACTION_START_RINGING";
    public static final String ACTION_STOP_RINGING = "com.example.eyedropreminder.ACTION_STOP_RINGING";

    private static Ringtone ringtone;
    private static Vibrator vibrator;
    private static final long[] VIBRATE_PATTERN = {0, 600, 300, 600, 1000};

    public static void startRinging(Context context, String title, String body, int notifId) {
        Intent intent = new Intent(context, AlarmSoundService.class);
        intent.setAction(ACTION_START_RINGING);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            context.startForegroundService(intent);
        } else {
            context.startService(intent);
        }
    }

    public static void stopRinging(Context context) {
        Intent intent = new Intent(context, AlarmSoundService.class);
        intent.setAction(ACTION_STOP_RINGING);
        context.startService(intent);
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent != null) {
            String action = intent.getAction();
            if (ACTION_START_RINGING.equals(action)) {
                startAlarmFeedback();
            } else if (ACTION_STOP_RINGING.equals(action)) {
                stopAlarmFeedback();
                stopSelf();
            }
        }
        return START_NOT_STICKY;
    }

    private synchronized void startAlarmFeedback() {
        stopAlarmFeedback();

        try {
            Uri alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (alarmUri == null) {
                alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
            }
            ringtone = RingtoneManager.getRingtone(getApplicationContext(), alarmUri);
            if (ringtone != null) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                    ringtone.setAudioAttributes(new AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build());
                } else {
                    ringtone.setStreamType(AudioManager.STREAM_ALARM);
                }
                ringtone.play();
            }
        } catch (Exception ignored) {}

        try {
            vibrator = (Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
            if (vibrator != null && vibrator.hasVibrator()) {
                vibrator.vibrate(VIBRATE_PATTERN, 0); // 0 = loop pattern
            }
        } catch (Exception ignored) {}
    }

    private synchronized void stopAlarmFeedback() {
        if (ringtone != null) {
            try {
                if (ringtone.isPlaying()) ringtone.stop();
            } catch (Exception ignored) {}
            ringtone = null;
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
        stopAlarmFeedback();
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
EOF

# -----------------------------------------------------------------------------
# 7. AlarmReceiver.java
# -----------------------------------------------------------------------------
cat <<'EOF' > app/src/main/java/com/example/eyedropreminder/AlarmReceiver.java
package com.example.eyedropreminder;

import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.os.Build;
import android.os.PowerManager;

import java.util.Calendar;
import java.util.List;

public class AlarmReceiver extends BroadcastReceiver {

    public static final String CHANNEL_ID = "eyedrop_reminders_channel_v3";
    public static final String EXTRA_MED_ID = "extra_med_id";
    public static final String EXTRA_MED_NAME = "extra_med_name";
    public static final String EXTRA_EYE = "extra_eye";
    public static final String EXTRA_SCHEDULED_MINUTE = "extra_scheduled_minute";
    public static final String EXTRA_STAGGERED_MINUTE = "extra_staggered_minute";
    public static final String EXTRA_DOSE_INDEX = "extra_dose_index";
    public static final String EXTRA_DATE_STR = "extra_date_str";
    public static final String EXTRA_NOTIF_ID = "extra_notif_id";

    public static int buildNotificationId(String eye, long medId, int scheduledMinute, int doseIndex) {
        int eyePrefix = "RIGHT".equalsIgnoreCase(eye) ? 200000 : 100000;
        return eyePrefix + (int)((medId % 100) * 1000) + ((scheduledMinute % 1440) * 10) + (doseIndex % 10);
    }

    @Override
    public void onReceive(Context context, Intent intent) {
        PowerManager pm = (PowerManager) context.getSystemService(Context.POWER_SERVICE);
        PowerManager.WakeLock wakeLock = null;
        if (pm != null) {
            wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "EyeDropReminder::AlarmWakeLock");
            wakeLock.acquire(30000); // 30 seconds
        }

        try {
            long medId = intent.getLongExtra(EXTRA_MED_ID, -1);
            String medName = intent.getStringExtra(EXTRA_MED_NAME);
            String eye = intent.getStringExtra(EXTRA_EYE);
            int scheduledMin = intent.getIntExtra(EXTRA_SCHEDULED_MINUTE, 0);
            int staggeredMin = intent.getIntExtra(EXTRA_STAGGERED_MINUTE, scheduledMin);
            int doseIndex = intent.getIntExtra(EXTRA_DOSE_INDEX, 0);
            String dateStr = intent.getStringExtra(EXTRA_DATE_STR);
            int notifId = intent.getIntExtra(EXTRA_NOTIF_ID, buildNotificationId(eye, medId, scheduledMin, doseIndex));

            if (medName == null) medName = "Eye Drop";
            if (eye == null) eye = "LEFT";
            if (dateStr == null) dateStr = DateUtils.getTodayDateString();

            DatabaseHelper dbHelper = DatabaseHelper.getInstance(context);
            if (dbHelper.isDoseTaken(medId, eye, dateStr, scheduledMin, doseIndex)) {
                return;
            }

            AlarmSoundService.startRinging(context, medName, eye + " Eye dose due", notifId);
            showNotification(context, medId, medName, eye, scheduledMin, staggeredMin, doseIndex, dateStr, notifId);
        } finally {
            if (wakeLock != null && wakeLock.isHeld()) {
                wakeLock.release();
            }
        }
    }

    private void showNotification(Context context, long medId, String medName, String eye,
                                  int scheduledMin, int staggeredMin, int doseIndex,
                                  String dateStr, int notifId) {
        NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm == null) return;

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel channel = new NotificationChannel(
                    CHANNEL_ID,
                    "Eye Drop Doses",
                    NotificationManager.IMPORTANCE_HIGH
            );
            channel.enableVibration(true);
            channel.setVibrationPattern(new long[]{0, 600, 300, 600, 1000});
            channel.setLockscreenVisibility(Notification.VISIBILITY_PUBLIC);
            nm.createNotificationChannel(channel);
        }

        // Tap Intent -> Open app directly to active eye tab
        Intent openAppIntent = new Intent(context, MainActivity.class);
        openAppIntent.setAction("ACTION_VIEW_DROP_" + notifId);
        openAppIntent.putExtra(EXTRA_EYE, eye);
        openAppIntent.putExtra(EXTRA_NOTIF_ID, notifId);
        openAppIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        PendingIntent piOpen = PendingIntent.getActivity(
                context,
                notifId,
                openAppIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
        );

        // Mark Taken Action
        Intent markTakenIntent = new Intent(context, NotificationActionReceiver.class);
        markTakenIntent.setAction(NotificationActionReceiver.ACTION_MARK_TAKEN);
        markTakenIntent.putExtra(EXTRA_MED_ID, medId);
        markTakenIntent.putExtra(EXTRA_MED_NAME, medName);
        markTakenIntent.putExtra(EXTRA_EYE, eye);
        markTakenIntent.putExtra(EXTRA_SCHEDULED_MINUTE, scheduledMin);
        markTakenIntent.putExtra(EXTRA_DOSE_INDEX, doseIndex);
        markTakenIntent.putExtra(EXTRA_DATE_STR, dateStr);
        markTakenIntent.putExtra(EXTRA_NOTIF_ID, notifId);
        PendingIntent piMarkTaken = PendingIntent.getBroadcast(
                context,
                (notifId * 7) + 1,
                markTakenIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
        );

        // Silence Action
        Intent silenceIntent = new Intent(context, NotificationActionReceiver.class);
        silenceIntent.setAction(NotificationActionReceiver.ACTION_SILENCE);
        silenceIntent.putExtra(EXTRA_NOTIF_ID, notifId);
        PendingIntent piSilence = PendingIntent.getBroadcast(
                context,
                (notifId * 7) + 2,
                silenceIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
        );

        // Dismiss Action
        Intent dismissIntent = new Intent(context, NotificationActionReceiver.class);
        dismissIntent.setAction(NotificationActionReceiver.ACTION_DISMISS);
        dismissIntent.putExtra(EXTRA_NOTIF_ID, notifId);
        PendingIntent piDismiss = PendingIntent.getBroadcast(
                context,
                (notifId * 7) + 3,
                dismissIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
        );

        int eyeColor = "LEFT".equalsIgnoreCase(eye) ? Color.parseColor("#D81B60") : Color.parseColor("#2E7D32");

        Notification.Builder builder;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            builder = new Notification.Builder(context, CHANNEL_ID);
        } else {
            builder = new Notification.Builder(context);
            builder.setPriority(Notification.PRIORITY_MAX);
            builder.setVibrate(new long[]{0, 600, 300, 600, 1000});
        }

        builder.setSmallIcon(android.R.drawable.ic_popup_reminder)
                .setContentTitle("Eye Drop Due: " + eye + " EYE")
                .setContentText(medName + " (" + DateUtils.getFormattedTime(staggeredMin) + ")")
                .setContentIntent(piOpen)
                .setDeleteIntent(piDismiss)
                .setAutoCancel(true)
                .setColor(eyeColor)
                .setGroup("EYEDROP_NOTIF_" + notifId)
                .addAction(android.R.drawable.checkbox_on_background, "✓ MARK AS TAKEN", piMarkTaken)
                .addAction(android.R.drawable.ic_lock_silent_mode, "🔕 SILENCE", piSilence);

        nm.notify(notifId, builder.build());
    }

    public static void rescheduleAllAlarms(Context context) {
        AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;

        DatabaseHelper db = DatabaseHelper.getInstance(context);
        String todayStr = DateUtils.getTodayDateString();
        int nowMinute = DateUtils.getCurrentMinuteOfDay();

        List<DailyReminderItem> leftItems = db.getDailyScheduleForEye("LEFT", todayStr);
        List<DailyReminderItem> rightItems = db.getDailyScheduleForEye("RIGHT", todayStr);

        scheduleItemsList(context, am, leftItems, nowMinute, todayStr);
        scheduleItemsList(context, am, rightItems, nowMinute, todayStr);
    }

    private static void scheduleItemsList(Context context, AlarmManager am, List<DailyReminderItem> items, int nowMinute, String todayStr) {
        for (DailyReminderItem item : items) {
            if (item.isTaken()) continue;
            if (item.getStaggeredMinute() < nowMinute) continue;

            int notifId = buildNotificationId(item.getEye(), item.getMedId(), item.getScheduledMinute(), item.getDoseIndex());

            Intent intent = new Intent(context, AlarmReceiver.class);
            intent.putExtra(EXTRA_MED_ID, item.getMedId());
            intent.putExtra(EXTRA_MED_NAME, item.getMedName());
            intent.putExtra(EXTRA_EYE, item.getEye());
            intent.putExtra(EXTRA_SCHEDULED_MINUTE, item.getScheduledMinute());
            intent.putExtra(EXTRA_STAGGERED_MINUTE, item.getStaggeredMinute());
            intent.putExtra(EXTRA_DOSE_INDEX, item.getDoseIndex());
            intent.putExtra(EXTRA_DATE_STR, todayStr);
            intent.putExtra(EXTRA_NOTIF_ID, notifId);

            PendingIntent pi = PendingIntent.getBroadcast(
                    context,
                    notifId,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
            );

            Calendar cal = Calendar.getInstance();
            cal.set(Calendar.HOUR_OF_DAY, item.getStaggeredMinute() / 60);
            cal.set(Calendar.MINUTE, item.getStaggeredMinute() % 60);
            cal.set(Calendar.SECOND, 0);
            cal.set(Calendar.MILLISECOND, 0);

            long triggerTime = cal.getTimeInMillis();
            if (triggerTime < System.currentTimeMillis()) {
                continue;
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerTime, pi);
            } else {
                am.setExact(AlarmManager.RTC_WAKEUP, triggerTime, pi);
            }
        }
    }
}
EOF

# -----------------------------------------------------------------------------
# 8. NotificationActionReceiver.java
# -----------------------------------------------------------------------------
cat <<'EOF' > app/src/main/java/com/example/eyedropreminder/NotificationActionReceiver.java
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
        int notifId = intent.getIntExtra(AlarmReceiver.EXTRA_NOTIF_ID, -1);

        // Silence audio for any notification interaction
        AlarmSoundService.stopRinging(context);

        NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (notifId != -1 && nm != null) {
            nm.cancel(notifId);
        }

        if (ACTION_MARK_TAKEN.equals(action)) {
            long medId = intent.getLongExtra(AlarmReceiver.EXTRA_MED_ID, -1);
            String eye = intent.getStringExtra(AlarmReceiver.EXTRA_EYE);
            String dateStr = intent.getStringExtra(AlarmReceiver.EXTRA_DATE_STR);
            int scheduledMin = intent.getIntExtra(AlarmReceiver.EXTRA_SCHEDULED_MINUTE, 0);
            int doseIndex = intent.getIntExtra(AlarmReceiver.EXTRA_DOSE_INDEX, 0);

            if (medId != -1 && eye != null && dateStr != null) {
                DatabaseHelper db = DatabaseHelper.getInstance(context);
                String nowTimeStr = DateUtils.getFormattedTime(DateUtils.getCurrentMinuteOfDay());
                db.markDoseTaken(medId, eye, dateStr, scheduledMin, doseIndex, nowTimeStr);
                AlarmReceiver.rescheduleAllAlarms(context);
            }
        }
    }
}
EOF

# -----------------------------------------------------------------------------
# 9. BootReceiver.java
# -----------------------------------------------------------------------------
cat <<'EOF' > app/src/main/java/com/example/eyedropreminder/BootReceiver.java
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class BootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (intent != null && Intent.ACTION_BOOT_COMPLETED.equals(intent.getAction())) {
            AlarmReceiver.rescheduleAllAlarms(context);
        }
    }
}
EOF

chmod +x .github/workflows/setup_data_and_alarms.sh

echo "========================================================"
echo " Part 2 Setup Complete! All Data and Alarm models ready."
echo "========================================================"