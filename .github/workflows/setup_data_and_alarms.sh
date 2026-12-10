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

    public static synchronized int getDayNumber(String startIso, String targetIso) {
        try {
            Date d1 = ISO_FORMAT.parse(startIso);
            Date d2 = ISO_FORMAT.parse(targetIso);
            if (d1 != null && d2 != null) {
                long diff = d2.getTime() - d1.getTime();
                return (int) (diff / (1000 * 60 * 60 * 24)) + 1;
            }
        } catch (Exception ignored) {}
        return 1;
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

    public String getEndDate() {
        return DateUtils.addDaysToDate(startDate, Math.max(1, durationDays) - 1);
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

    public String getOverallStartDate() {
        if (phases != null && !phases.isEmpty()) {
            return phases.get(0).getStartDate();
        }
        return DateUtils.getTodayDateString();
    }

    public String getOverallEndDate() {
        if (phases != null && !phases.isEmpty()) {
            MedPhase last = phases.get(phases.size() - 1);
            return last.getEndDate();
        }
        return DateUtils.getTodayDateString();
    }

    public int getTotalDurationDays() {
        if (phases == null) return 0;
        int total = 0;
        for (MedPhase p : phases) {
            total += p.getDurationDays();
        }
        return total;
    }

    public MedPhase getActivePhaseForDate(String dateStr) {
        if (phases == null || phases.isEmpty()) return null;

        for (MedPhase phase : phases) {
            String start = phase.getStartDate();
            String end = phase.getEndDate();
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
    private final int dayNumber;
    private final int totalDays;
    private boolean taken;
    private String takenTimestamp;

    public DailyReminderItem(long medId, String medName, String eye, String dateStr,
                             int scheduledMinute, int staggeredMinute, int doseIndex,
                             int totalDosesToday, String phaseDescription,
                             int dayNumber, int totalDays,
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
        this.dayNumber = dayNumber;
        this.totalDays = totalDays;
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
    public int getDayNumber() { return dayNumber; }
    public int getTotalDays() { return totalDays; }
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
            if (phase == null) continue; // Out of date range, ignore

            int dayNum = DateUtils.getDayNumber(med.getOverallStartDate(), dateStr);
            int totalDays = med.getTotalDurationDays();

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
                        dayNum,
                        totalDays,
                        taken,
                        takenTs
                ));
            }
        }

        Collections.sort(unStaggered, new Comparator<DailyReminderItem>() {
            @Override
            public int compare(DailyReminderItem o1, DailyReminderItem o2) {
                if (o1.getScheduledMinute() != o2.getScheduledMinute()) {
                    return Integer.compare(o1.getScheduledMinute(), o2.getScheduledMinute());
                }
                return Long.compare(o1.getMedId(), o2.getMedId());
            }
        });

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
                    item.getDayNumber(),
                    item.getTotalDays(),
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
                vibrator.vibrate(VIBRATE_PATTERN, 0);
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
            wakeLock.acquire(30000);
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

        Intent silenceIntent = new Intent(context, NotificationActionReceiver.class);
        silenceIntent.setAction(NotificationActionReceiver.ACTION_SILENCE);
        silenceIntent.putExtra(EXTRA_NOTIF_ID, notifId);
        PendingIntent piSilence = PendingIntent.getBroadcast(
                context,
                (notifId * 7) + 2,
                silenceIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
        );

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
echo " Part 2 Setup Complete! Start & End Date logic active."
echo "========================================================"
```

---

### Step 2: Update `.github/workflows/setup_ui_main.sh`

In GitHub, open `.github/workflows/setup_ui_main.sh` and replace it with:

```bash
#!/usr/bin/env bash
set -e

echo "========================================================"
echo " Setting up Eye Drop Reminder - Part 3: UI & Dates"
echo "========================================================"

mkdir -p app/src/main/java/com/example/eyedropreminder
mkdir -p app/src/main/res/layout

# -----------------------------------------------------------------------------
# 1. Base Activity Layout (activity_main.xml)
# -----------------------------------------------------------------------------
cat <<'EOF' > app/src/main/res/layout/activity_main.xml
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/rootContainer"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:orientation="vertical">

    <!-- Top App Bar -->
    <LinearLayout
        android:id="@+id/layoutTopBar"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="horizontal"
        android:gravity="center_vertical"
        android:paddingStart="16dp"
        android:paddingEnd="16dp"
        android:paddingTop="12dp"
        android:paddingBottom="12dp"
        android:elevation="4dp">

        <TextView
            android:id="@+id/tvAppTitle"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:text="Eye Drop Recovery"
            android:textColor="#FFFFFF"
            android:textSize="20sp"
            android:textStyle="bold" />

        <Button
            android:id="@+id/btnStaggerSettings"
            android:layout_width="wrap_content"
            android:layout_height="36dp"
            android:text="⚙ Stagger: 5m"
            android:textColor="#FFFFFF"
            android:textSize="12sp"
            android:textStyle="bold"
            android:background="?android:attr/selectableItemBackground"
            android:paddingStart="10dp"
            android:paddingEnd="10dp" />
    </LinearLayout>

    <!-- Master Eye Filter Pill Bar (ALL | LEFT | RIGHT) -->
    <LinearLayout
        android:id="@+id/layoutFilterBar"
        android:layout_width="match_parent"
        android:layout_height="50dp"
        android:orientation="horizontal"
        android:paddingStart="10dp"
        android:paddingEnd="10dp"
        android:paddingTop="6dp"
        android:paddingBottom="6dp">

        <Button
            android:id="@+id/btnFilterAll"
            android:layout_width="0dp"
            android:layout_height="match_parent"
            android:layout_weight="1"
            android:text="ALL DOSES"
            android:textSize="13sp"
            android:textStyle="bold"
            android:layout_marginEnd="4dp" />

        <Button
            android:id="@+id/btnFilterLeft"
            android:layout_width="0dp"
            android:layout_height="match_parent"
            android:layout_weight="1.2"
            android:text="👁 LEFT EYE"
            android:textSize="13sp"
            android:textStyle="bold"
            android:layout_marginEnd="4dp" />

        <Button
            android:id="@+id/btnFilterRight"
            android:layout_width="0dp"
            android:layout_height="match_parent"
            android:layout_weight="1.2"
            android:text="👁 RIGHT EYE"
            android:textSize="13sp"
            android:textStyle="bold" />
    </LinearLayout>

    <!-- Unified Single Scroll Container -->
    <ScrollView
        android:id="@+id/mainScrollView"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:fillViewport="true">

        <LinearLayout
            android:id="@+id/unifiedContentLayout"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical"
            android:padding="14dp" />
    </ScrollView>

    <!-- Persistent Bottom Bar -->
    <LinearLayout
        android:id="@+id/layoutBottomBar"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:padding="12dp"
        android:elevation="6dp">

        <Button
            android:id="@+id/btnAddMedication"
            android:layout_width="match_parent"
            android:layout_height="52dp"
            android:text="+ ADD MEDICATION"
            android:textColor="#FFFFFF"
            android:textSize="15sp"
            android:textStyle="bold" />
    </LinearLayout>

</LinearLayout>
EOF

# -----------------------------------------------------------------------------
# 2. MainActivity.java - With Full Start Date & End Date Handling
# -----------------------------------------------------------------------------
cat <<'EOF' > app/src/main/java/com/example/eyedropreminder/MainActivity.java
package com.example.eyedropreminder;

import android.Manifest;
import android.app.Activity;
import android.app.AlertDialog;
import android.app.DatePickerDialog;
import android.app.TimePickerDialog;
import android.content.DialogInterface;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.res.ColorStateList;
import android.content.res.Configuration;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Build;
import android.os.Bundle;
import android.text.TextUtils;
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
import java.util.Collections;
import java.util.Comparator;
import java.util.List;

public class MainActivity extends Activity {

    public static final String COLOR_LEFT_EYE = "#D81B60";   // Vibrant Pink
    public static final String COLOR_RIGHT_EYE = "#2E7D32";  // Forest Green
    public static final String COLOR_ALL_EYES = "#1565C0";   // Royal Blue

    public static final String COLOR_STATUS_TAKEN = "#2E7D32";
    public static final String COLOR_STATUS_MISSED = "#D84315";
    public static final String COLOR_STATUS_UPCOMING = "#0277BD";

    private DatabaseHelper dbHelper;
    private String currentEyeFilter = "ALL"; // "ALL", "LEFT", or "RIGHT"

    private LinearLayout rootContainer;
    private LinearLayout layoutTopBar;
    private TextView tvAppTitle;
    private Button btnStaggerSettings;
    private LinearLayout layoutFilterBar;
    private Button btnFilterAll;
    private Button btnFilterLeft;
    private Button btnFilterRight;
    private LinearLayout unifiedContentLayout;
    private LinearLayout layoutBottomBar;
    private Button btnAddMedication;

    private boolean isDark() {
        int nightMode = getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK;
        return nightMode == Configuration.UI_MODE_NIGHT_YES;
    }

    private int getSurfaceBgColor() {
        return isDark() ? Color.parseColor("#121212") : Color.parseColor("#F4F6F9");
    }

    private int getCardBgColor() {
        return isDark() ? Color.parseColor("#1E1E1E") : Color.parseColor("#FFFFFF");
    }

    private int getCardStrokeColor() {
        return isDark() ? Color.parseColor("#383838") : Color.parseColor("#CBD5E1");
    }

    private int getTextPrimaryColor() {
        return isDark() ? Color.parseColor("#FFFFFF") : Color.parseColor("#0F172A");
    }

    private int getTextSecondaryColor() {
        return isDark() ? Color.parseColor("#CBD5E1") : Color.parseColor("#475569");
    }

    private int getUnselectedBgColor() {
        return isDark() ? Color.parseColor("#2A313D") : Color.parseColor("#E2E8F0");
    }

    private int getUnselectedTextColor() {
        return isDark() ? Color.parseColor("#F1F5F9") : Color.parseColor("#1E293B");
    }

    private int getUnselectedStrokeColor() {
        return isDark() ? Color.parseColor("#475569") : Color.parseColor("#94A3B8");
    }

    private int getActivePrimaryColor() {
        if ("LEFT".equals(currentEyeFilter)) return Color.parseColor(COLOR_LEFT_EYE);
        if ("RIGHT".equals(currentEyeFilter)) return Color.parseColor(COLOR_RIGHT_EYE);
        return Color.parseColor(COLOR_ALL_EYES);
    }

    private int getDialogTheme() {
        return isDark() ? AlertDialog.THEME_DEVICE_DEFAULT_DARK : AlertDialog.THEME_DEVICE_DEFAULT_LIGHT;
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        dbHelper = DatabaseHelper.getInstance(this);

        initViews();
        checkPermissions();
        handleIntentData(getIntent());
        updateFilterTabsTheme();
        renderAllInOnePage();
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        handleIntentData(intent);
        updateFilterTabsTheme();
        renderAllInOnePage();
    }

    @Override
    protected void onResume() {
        super.onResume();
        AlarmSoundService.stopRinging(this);
        updateStaggerButtonLabel();
        updateFilterTabsTheme();
        renderAllInOnePage();
    }

    private void handleIntentData(Intent intent) {
        AlarmSoundService.stopRinging(this);
        if (intent != null && intent.hasExtra(AlarmReceiver.EXTRA_EYE)) {
            String eye = intent.getStringExtra(AlarmReceiver.EXTRA_EYE);
            if ("RIGHT".equalsIgnoreCase(eye)) {
                currentEyeFilter = "RIGHT";
            } else if ("LEFT".equalsIgnoreCase(eye)) {
                currentEyeFilter = "LEFT";
            }
        }
    }

    private void initViews() {
        rootContainer = findViewById(R.id.rootContainer);
        layoutTopBar = findViewById(R.id.layoutTopBar);
        tvAppTitle = findViewById(R.id.tvAppTitle);
        btnStaggerSettings = findViewById(R.id.btnStaggerSettings);
        layoutFilterBar = findViewById(R.id.layoutFilterBar);
        btnFilterAll = findViewById(R.id.btnFilterAll);
        btnFilterLeft = findViewById(R.id.btnFilterLeft);
        btnFilterRight = findViewById(R.id.btnFilterRight);
        unifiedContentLayout = findViewById(R.id.unifiedContentLayout);
        layoutBottomBar = findViewById(R.id.layoutBottomBar);
        btnAddMedication = findViewById(R.id.btnAddMedication);

        btnFilterAll.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                currentEyeFilter = "ALL";
                updateFilterTabsTheme();
                renderAllInOnePage();
            }
        });

        btnFilterLeft.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                currentEyeFilter = "LEFT";
                updateFilterTabsTheme();
                renderAllInOnePage();
            }
        });

        btnFilterRight.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                currentEyeFilter = "RIGHT";
                updateFilterTabsTheme();
                renderAllInOnePage();
            }
        });

        btnStaggerSettings.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                showStaggerSettingsDialog();
            }
        });

        btnAddMedication.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                showAddOrEditMedicationDialog(null);
            }
        });

        updateStaggerButtonLabel();
    }

    private void updateStaggerButtonLabel() {
        int delay = dbHelper.getStaggerDelayMinutes();
        btnStaggerSettings.setText("⚙ Stagger: " + delay + "m");
    }

    private void updateFilterTabsTheme() {
        int primary = getActivePrimaryColor();
        int surface = getSurfaceBgColor();

        rootContainer.setBackgroundColor(surface);
        layoutTopBar.setBackgroundColor(primary);
        layoutFilterBar.setBackgroundColor(surface);
        layoutBottomBar.setBackgroundColor(surface);

        GradientDrawable staggerPill = new GradientDrawable();
        staggerPill.setColor(Color.parseColor("#33FFFFFF"));
        staggerPill.setCornerRadius(16);
        btnStaggerSettings.setBackground(staggerPill);

        GradientDrawable addBtnBg = new GradientDrawable();
        addBtnBg.setColor(primary);
        addBtnBg.setCornerRadius(12);
        btnAddMedication.setBackground(addBtnBg);

        String addLabel = "ALL".equals(currentEyeFilter) ? "+ ADD MEDICATION" : "+ ADD " + currentEyeFilter + " EYE MEDICATION";
        btnAddMedication.setText(addLabel);

        styleFilterButton(btnFilterAll, "ALL".equals(currentEyeFilter), Color.parseColor(COLOR_ALL_EYES));
        styleFilterButton(btnFilterLeft, "LEFT".equals(currentEyeFilter), Color.parseColor(COLOR_LEFT_EYE));
        styleFilterButton(btnFilterRight, "RIGHT".equals(currentEyeFilter), Color.parseColor(COLOR_RIGHT_EYE));
    }

    private void styleFilterButton(Button btn, boolean isSelected, int activeColor) {
        GradientDrawable gd = new GradientDrawable();
        gd.setCornerRadius(10);
        if (isSelected) {
            gd.setColor(activeColor);
            gd.setStroke((int) dpToPx(2.5f), Color.WHITE);
            btn.setTextColor(Color.WHITE);
            btn.setTypeface(null, Typeface.BOLD);
        } else {
            gd.setColor(getUnselectedBgColor());
            gd.setStroke((int) dpToPx(1.5f), getUnselectedStrokeColor());
            btn.setTextColor(getUnselectedTextColor());
            btn.setTypeface(null, Typeface.NORMAL);
        }
        btn.setBackground(gd);
    }

    // =========================================================================
    // UNIFIED SINGLE-PAGE RENDERER
    // =========================================================================
    private void renderAllInOnePage() {
        unifiedContentLayout.removeAllViews();
        String todayDateStr = DateUtils.getTodayDateString();
        int currentMinuteToday = DateUtils.getCurrentMinuteOfDay();

        List<DailyReminderItem> schedule = new ArrayList<>();
        if ("ALL".equals(currentEyeFilter) || "LEFT".equals(currentEyeFilter)) {
            schedule.addAll(dbHelper.getDailyScheduleForEye("LEFT", todayDateStr));
        }
        if ("ALL".equals(currentEyeFilter) || "RIGHT".equals(currentEyeFilter)) {
            schedule.addAll(dbHelper.getDailyScheduleForEye("RIGHT", todayDateStr));
        }

        Collections.sort(schedule, new Comparator<DailyReminderItem>() {
            @Override
            public int compare(DailyReminderItem o1, DailyReminderItem o2) {
                return Integer.compare(o1.getStaggeredMinute(), o2.getStaggeredMinute());
            }
        });

        // ---------------- SECTION 1: HERO NEXT DOSE DUE ----------------
        DailyReminderItem nextDose = null;
        for (DailyReminderItem item : schedule) {
            if (!item.isTaken()) {
                nextDose = item;
                break;
            }
        }
        renderNextDoseHeroBanner(nextDose, todayDateStr);

        // ---------------- SECTION 2: TODAY'S TIMELINE ----------------
        TextView tvTimelineHeader = createSectionHeader("📅 TODAY'S SCHEDULE TIMELINE");
        unifiedContentLayout.addView(tvTimelineHeader);

        if (schedule.isEmpty()) {
            LinearLayout emptyCard = createCardContainer();
            TextView tvEmpty = new TextView(this);
            tvEmpty.setText("No doses scheduled for today.\nTap '+ ADD MEDICATION' below to configure your drops.");
            tvEmpty.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            tvEmpty.setTextColor(getTextSecondaryColor());
            tvEmpty.setGravity(Gravity.CENTER);
            tvEmpty.setPadding(16, 24, 16, 24);
            emptyCard.addView(tvEmpty);
            unifiedContentLayout.addView(emptyCard);
        } else {
            int takenCount = 0;
            for (DailyReminderItem item : schedule) {
                if (item.isTaken()) takenCount++;
            }

            TextView tvProgress = new TextView(this);
            tvProgress.setText("Progress: " + takenCount + " of " + schedule.size() + " doses completed today");
            tvProgress.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
            tvProgress.setTypeface(null, Typeface.BOLD);
            tvProgress.setTextColor(getTextPrimaryColor());
            tvProgress.setPadding(4, 4, 4, 10);
            unifiedContentLayout.addView(tvProgress);

            for (final DailyReminderItem item : schedule) {
                unifiedContentLayout.addView(createDoseItemCard(item, currentMinuteToday));
            }
        }

        // ---------------- SECTION 3: MEDICATIONS DASHBOARD ----------------
        TextView tvMedsHeader = createSectionHeader("💊 ACTIVE MEDICATIONS");
        tvMedsHeader.setPadding(4, (int) dpToPx(18), 4, (int) dpToPx(8));
        unifiedContentLayout.addView(tvMedsHeader);

        List<Medication> meds = new ArrayList<>();
        if ("ALL".equals(currentEyeFilter) || "LEFT".equals(currentEyeFilter)) {
            meds.addAll(dbHelper.getMedicationsForEye("LEFT"));
        }
        if ("ALL".equals(currentEyeFilter) || "RIGHT".equals(currentEyeFilter)) {
            meds.addAll(dbHelper.getMedicationsForEye("RIGHT"));
        }

        if (meds.isEmpty()) {
            LinearLayout emptyMedCard = createCardContainer();
            TextView tvEmpty = new TextView(this);
            tvEmpty.setText("No medications registered yet.\nTap '+ ADD MEDICATION' below to add your post-op drops.");
            tvEmpty.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            tvEmpty.setTextColor(getTextSecondaryColor());
            tvEmpty.setGravity(Gravity.CENTER);
            tvEmpty.setPadding(16, 24, 16, 24);
            emptyMedCard.addView(tvEmpty);
            unifiedContentLayout.addView(emptyMedCard);
        } else {
            for (final Medication med : meds) {
                unifiedContentLayout.addView(createMedicationDashboardCard(med, todayDateStr));
            }
        }
    }

    private TextView createSectionHeader(String title) {
        TextView tv = new TextView(this);
        tv.setText(title);
        tv.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        tv.setTypeface(null, Typeface.BOLD);
        tv.setTextColor(getTextPrimaryColor());
        tv.setPadding(4, (int) dpToPx(8), 4, (int) dpToPx(6));
        return tv;
    }

    private void renderNextDoseHeroBanner(final DailyReminderItem nextDose, String todayDateStr) {
        LinearLayout heroCard = createCardContainer();
        int heroEyeColor = (nextDose != null && "RIGHT".equals(nextDose.getEye())) ? Color.parseColor(COLOR_RIGHT_EYE) : Color.parseColor(COLOR_LEFT_EYE);

        GradientDrawable heroBg = new GradientDrawable();
        heroBg.setColor(getCardBgColor());
        heroBg.setCornerRadius(dpToPx(16));
        heroBg.setStroke((int) dpToPx(2.5f), nextDose != null ? heroEyeColor : getCardStrokeColor());
        heroCard.setBackground(heroBg);

        if (nextDose == null) {
            TextView tvAllDone = new TextView(this);
            tvAllDone.setText("🎉 ALL DOSES COMPLETED FOR TODAY!");
            tvAllDone.setTextSize(TypedValue.COMPLEX_UNIT_SP, 16);
            tvAllDone.setTypeface(null, Typeface.BOLD);
            tvAllDone.setTextColor(Color.parseColor(COLOR_STATUS_TAKEN));
            tvAllDone.setGravity(Gravity.CENTER);
            tvAllDone.setPadding(0, 10, 0, 4);
            heroCard.addView(tvAllDone);

            TextView tvSub = new TextView(this);
            tvSub.setText("Great job with your cataract recovery schedule today.");
            tvSub.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
            tvSub.setTextColor(getTextSecondaryColor());
            tvSub.setGravity(Gravity.CENTER);
            heroCard.addView(tvSub);
        } else {
            TextView tvTag = new TextView(this);
            tvTag.setText("⚡ NEXT DOSE DUE (DAY " + nextDose.getDayNumber() + " OF " + nextDose.getTotalDays() + ")");
            tvTag.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            tvTag.setTypeface(null, Typeface.BOLD);
            tvTag.setTextColor(heroEyeColor);
            heroCard.addView(tvTag);

            TextView tvHeroTime = new TextView(this);
            tvHeroTime.setText(nextDose.getFormattedStaggeredTime());
            tvHeroTime.setTextSize(TypedValue.COMPLEX_UNIT_SP, 26);
            tvHeroTime.setTypeface(null, Typeface.BOLD);
            tvHeroTime.setTextColor(getTextPrimaryColor());
            heroCard.addView(tvHeroTime);

            TextView tvHeroMed = new TextView(this);
            tvHeroMed.setText("👁 " + nextDose.getEye() + " EYE: " + nextDose.getMedName());
            tvHeroMed.setTextSize(TypedValue.COMPLEX_UNIT_SP, 17);
            tvHeroMed.setTypeface(null, Typeface.BOLD);
            tvHeroMed.setTextColor(heroEyeColor);
            tvHeroMed.setPadding(0, 4, 0, 12);
            heroCard.addView(tvHeroMed);

            Button btnHeroAction = new Button(this);
            btnHeroAction.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, (int) dpToPx(54)));
            btnHeroAction.setText("✓ MARK AS TAKEN");
            btnHeroAction.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
            btnHeroAction.setTypeface(null, Typeface.BOLD);
            btnHeroAction.setTextColor(Color.WHITE);

            GradientDrawable btnBg = new GradientDrawable();
            btnBg.setColor(heroEyeColor);
            btnBg.setCornerRadius(dpToPx(12));
            btnHeroAction.setBackground(btnBg);

            btnHeroAction.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    String nowTimeStr = DateUtils.getFormattedTime(DateUtils.getCurrentMinuteOfDay());
                    dbHelper.markDoseTaken(nextDose.getMedId(), nextDose.getEye(), nextDose.getDateStr(), nextDose.getScheduledMinute(), nextDose.getDoseIndex(), nowTimeStr);
                    AlarmSoundService.stopRinging(MainActivity.this);
                    AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                    renderAllInOnePage();
                }
            });
            heroCard.addView(btnHeroAction);
        }

        unifiedContentLayout.addView(heroCard);
    }

    private LinearLayout createDoseItemCard(final DailyReminderItem item, int currentMinuteToday) {
        LinearLayout card = createCardContainer();
        int eyeColor = "RIGHT".equals(item.getEye()) ? Color.parseColor(COLOR_RIGHT_EYE) : Color.parseColor(COLOR_LEFT_EYE);

        LinearLayout topRow = new LinearLayout(this);
        topRow.setOrientation(LinearLayout.HORIZONTAL);
        topRow.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvTime = new TextView(this);
        String timeText = item.getFormattedStaggeredTime();
        if (item.getScheduledMinute() != item.getStaggeredMinute()) {
            timeText += " (+" + (item.getStaggeredMinute() - item.getScheduledMinute()) + "m)";
        }
        tvTime.setText(timeText);
        tvTime.setTextSize(TypedValue.COMPLEX_UNIT_SP, 17);
        tvTime.setTypeface(null, Typeface.BOLD);
        tvTime.setTextColor(getTextPrimaryColor());
        topRow.addView(tvTime, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));

        TextView eyePill = new TextView(this);
        eyePill.setText(" " + item.getEye() + " ");
        eyePill.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
        eyePill.setTypeface(null, Typeface.BOLD);
        eyePill.setTextColor(Color.WHITE);
        eyePill.setPadding((int) dpToPx(8), (int) dpToPx(3), (int) dpToPx(8), (int) dpToPx(3));

        GradientDrawable eyePillBg = new GradientDrawable();
        eyePillBg.setCornerRadius(dpToPx(8));
        eyePillBg.setColor(eyeColor);
        eyePill.setBackground(eyePillBg);
        topRow.addView(eyePill);

        String status = item.getStatus(currentMinuteToday);
        TextView badge = new TextView(this);
        badge.setText(" " + status + " ");
        badge.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
        badge.setTypeface(null, Typeface.BOLD);
        badge.setTextColor(Color.WHITE);
        badge.setPadding((int) dpToPx(10), (int) dpToPx(3), (int) dpToPx(10), (int) dpToPx(3));

        LinearLayout.LayoutParams lpBadge = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lpBadge.setMarginStart((int) dpToPx(6));
        badge.setLayoutParams(lpBadge);

        GradientDrawable badgeBg = new GradientDrawable();
        badgeBg.setCornerRadius(dpToPx(8));
        if (DailyReminderItem.STATUS_TAKEN.equals(status)) {
            badgeBg.setColor(Color.parseColor(COLOR_STATUS_TAKEN));
        } else if (DailyReminderItem.STATUS_MISSED.equals(status)) {
            badgeBg.setColor(Color.parseColor(COLOR_STATUS_MISSED));
        } else {
            badgeBg.setColor(Color.parseColor(COLOR_STATUS_UPCOMING));
        }
        badge.setBackground(badgeBg);
        topRow.addView(badge);
        card.addView(topRow);

        TextView tvMedName = new TextView(this);
        tvMedName.setText(item.getMedName());
        tvMedName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 16);
        tvMedName.setTypeface(null, Typeface.BOLD);
        tvMedName.setTextColor(eyeColor);
        tvMedName.setPadding(0, (int) dpToPx(6), 0, (int) dpToPx(2));
        card.addView(tvMedName);

        TextView tvPhase = new TextView(this);
        tvPhase.setText(item.getPhaseDescription() + " • Day " + item.getDayNumber() + " of " + item.getTotalDays() + " (Dose " + (item.getDoseIndex() + 1) + " of " + item.getTotalDosesToday() + ")");
        tvPhase.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        tvPhase.setTextColor(getTextSecondaryColor());
        card.addView(tvPhase);

        if (item.isTaken() && !TextUtils.isEmpty(item.getTakenTimestamp())) {
            TextView tvTakenAt = new TextView(this);
            tvTakenAt.setText("✓ Taken at " + item.getTakenTimestamp());
            tvTakenAt.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            tvTakenAt.setTextColor(Color.parseColor(COLOR_STATUS_TAKEN));
            tvTakenAt.setTypeface(null, Typeface.ITALIC);
            tvTakenAt.setPadding(0, (int) dpToPx(4), 0, (int) dpToPx(4));
            card.addView(tvTakenAt);
        }

        Button btnAction = new Button(this);
        LinearLayout.LayoutParams lpBtn = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, (int) dpToPx(52));
        lpBtn.setMargins(0, (int) dpToPx(12), 0, 0);
        btnAction.setLayoutParams(lpBtn);
        btnAction.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        btnAction.setTypeface(null, Typeface.BOLD);

        GradientDrawable btnBg = new GradientDrawable();
        btnBg.setCornerRadius(dpToPx(12));

        if (item.isTaken()) {
            btnAction.setText("✓ COMPLETED (TAP TO UNDO)");
            btnAction.setTextColor(isDark() ? Color.parseColor("#81C784") : Color.parseColor("#2E7D32"));
            btnBg.setColor(isDark() ? Color.parseColor("#1B2E1E") : Color.parseColor("#E8F5E9"));
            btnBg.setStroke((int) dpToPx(1.5f), Color.parseColor("#2E7D32"));
            btnAction.setBackground(btnBg);
            btnAction.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    dbHelper.unmarkDoseTaken(item.getMedId(), item.getEye(), item.getDateStr(), item.getScheduledMinute(), item.getDoseIndex());
                    AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                    renderAllInOnePage();
                }
            });
        } else {
            btnAction.setText("✓ MARK AS TAKEN");
            btnAction.setTextColor(Color.WHITE);
            btnBg.setColor(eyeColor);
            btnAction.setBackground(btnBg);
            btnAction.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    String nowTimeStr = DateUtils.getFormattedTime(DateUtils.getCurrentMinuteOfDay());
                    dbHelper.markDoseTaken(item.getMedId(), item.getEye(), item.getDateStr(), item.getScheduledMinute(), item.getDoseIndex(), nowTimeStr);
                    AlarmSoundService.stopRinging(MainActivity.this);
                    AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                    renderAllInOnePage();
                }
            });
        }
        card.addView(btnAction);

        return card;
    }

    private LinearLayout createMedicationDashboardCard(final Medication med, String todayDateStr) {
        LinearLayout card = createCardContainer();
        int eyeColor = "RIGHT".equals(med.getEye()) ? Color.parseColor(COLOR_RIGHT_EYE) : Color.parseColor(COLOR_LEFT_EYE);

        LinearLayout titleRow = new LinearLayout(this);
        titleRow.setOrientation(LinearLayout.HORIZONTAL);
        titleRow.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvName = new TextView(this);
        tvName.setText("👁 " + med.getEye() + " EYE: " + med.getName());
        tvName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 17);
        tvName.setTypeface(null, Typeface.BOLD);
        tvName.setTextColor(eyeColor);
        titleRow.addView(tvName, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));

        TextView badgeType = new TextView(this);
        badgeType.setText(med.isTapering() ? " GRADUAL TAPER " : " FIXED ");
        badgeType.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
        badgeType.setTypeface(null, Typeface.BOLD);
        badgeType.setTextColor(Color.WHITE);
        badgeType.setPadding((int) dpToPx(8), (int) dpToPx(3), (int) dpToPx(8), (int) dpToPx(3));

        GradientDrawable typeBg = new GradientDrawable();
        typeBg.setCornerRadius(dpToPx(8));
        typeBg.setColor(eyeColor);
        badgeType.setBackground(typeBg);
        titleRow.addView(badgeType);
        card.addView(titleRow);

        TextView tvDetails = new TextView(this);
        tvDetails.setPadding(0, (int) dpToPx(8), 0, (int) dpToPx(8));
        tvDetails.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvDetails.setTextColor(getTextSecondaryColor());

        String startDate = med.getOverallStartDate();
        String endDate = med.getOverallEndDate();
        int totalDays = med.getTotalDurationDays();

        StringBuilder sb = new StringBuilder();
        sb.append("📅 Dates: ").append(DateUtils.getDisplayDate(startDate))
          .append("  ➔  ").append(DateUtils.getDisplayDate(endDate))
          .append(" (").append(totalDays).append(" days total)\n");

        if (med.isTapering()) {
            MedPhase activePhase = med.getActivePhaseForDate(todayDateStr);
            if (activePhase != null) {
                sb.append("Current: ").append(activePhase.getPhaseName())
                  .append(" (").append(activePhase.getDropsPerDay()).append("x daily)\n");
                sb.append("Times: ").append(activePhase.getFormattedTimesSummary()).append("\n");
            } else {
                sb.append("Taper Schedule: Not currently active today\n");
            }
            sb.append("Total Phases: ").append(med.getPhases().size());
        } else {
            MedPhase fixedPhase = med.getFixedPhase();
            if (fixedPhase != null) {
                sb.append("Frequency: ").append(fixedPhase.getDropsPerDay()).append("x daily\n");
                sb.append("Times: ").append(fixedPhase.getFormattedTimesSummary());
            }
        }
        tvDetails.setText(sb.toString());
        card.addView(tvDetails);

        LinearLayout actionsRow = new LinearLayout(this);
        actionsRow.setOrientation(LinearLayout.HORIZONTAL);

        Button btnEdit = new Button(this);
        btnEdit.setText("✏ EDIT");
        btnEdit.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        btnEdit.setTextColor(getTextPrimaryColor());

        GradientDrawable editBg = new GradientDrawable();
        editBg.setColor(getUnselectedBgColor());
        editBg.setStroke((int) dpToPx(1), getUnselectedStrokeColor());
        editBg.setCornerRadius(dpToPx(8));
        btnEdit.setBackground(editBg);

        LinearLayout.LayoutParams lpEdit = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
        lpEdit.setMarginEnd((int) dpToPx(6));
        actionsRow.addView(btnEdit, lpEdit);

        btnEdit.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                showAddOrEditMedicationDialog(med);
            }
        });

        Button btnDelete = new Button(this);
        btnDelete.setText("🗑 DELETE");
        btnDelete.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        btnDelete.setTextColor(Color.parseColor("#FF5252"));

        GradientDrawable delBg = new GradientDrawable();
        delBg.setColor(isDark() ? Color.parseColor("#2C1515") : Color.parseColor("#FFEBEE"));
        delBg.setStroke((int) dpToPx(1), Color.parseColor("#FF5252"));
        delBg.setCornerRadius(dpToPx(8));
        btnDelete.setBackground(delBg);

        LinearLayout.LayoutParams lpDel = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
        lpDel.setMarginStart((int) dpToPx(6));
        actionsRow.addView(btnDelete, lpDel);

        btnDelete.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                confirmDeleteMedication(med);
            }
        });

        card.addView(actionsRow);
        return card;
    }

    private void confirmDeleteMedication(final Medication med) {
        new AlertDialog.Builder(this, getDialogTheme())
                .setTitle("Delete Medication")
                .setMessage("Are you sure you want to delete '" + med.getName() + "'? All scheduled doses and recovery logs for this medication will be permanently removed.")
                .setPositiveButton("Delete", new DialogInterface.OnClickListener() {
                    @Override
                    public void onClick(DialogInterface dialog, int which) {
                        dbHelper.deleteMedication(med.getId());
                        AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                        renderAllInOnePage();
                        Toast.makeText(MainActivity.this, "Medication deleted", Toast.LENGTH_SHORT).show();
                    }
                })
                .setNegativeButton("Cancel", null)
                .show();
    }

    // =========================================================================
    // ADD / EDIT MEDICATION DIALOG (With Start & End Date Pickers)
    // =========================================================================
    private void showAddOrEditMedicationDialog(final Medication existingMed) {
        final boolean isEdit = (existingMed != null);
        final AlertDialog.Builder builder = new AlertDialog.Builder(this, getDialogTheme());
        builder.setTitle(isEdit ? "Edit Eye Drop" : "Add New Eye Drop");

        ScrollView scroll = new ScrollView(this);
        final LinearLayout container = new LinearLayout(this);
        container.setOrientation(LinearLayout.VERTICAL);
        container.setPadding((int) dpToPx(24), (int) dpToPx(16), (int) dpToPx(24), (int) dpToPx(16));
        scroll.addView(container);

        TextView lblName = new TextView(this);
        lblName.setText("Medication Name:");
        lblName.setTypeface(null, Typeface.BOLD);
        lblName.setTextColor(getTextPrimaryColor());
        container.addView(lblName);

        final EditText etName = new EditText(this);
        etName.setHint("e.g., Prednisolone, Moxifloxacin");
        etName.setTextColor(getTextPrimaryColor());
        etName.setHintTextColor(getTextSecondaryColor());
        if (isEdit) etName.setText(existingMed.getName());
        container.addView(etName);

        TextView lblEye = new TextView(this);
        lblEye.setText("Target Eye:");
        lblEye.setTypeface(null, Typeface.BOLD);
        lblEye.setTextColor(getTextPrimaryColor());
        lblEye.setPadding(0, (int) dpToPx(12), 0, (int) dpToPx(4));
        container.addView(lblEye);

        final RadioGroup rgEye = new RadioGroup(this);
        rgEye.setOrientation(RadioGroup.HORIZONTAL);

        final RadioButton rbLeftEye = new RadioButton(this);
        rbLeftEye.setText("👁 LEFT EYE");
        rbLeftEye.setTextColor(getTextPrimaryColor());
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            rbLeftEye.setButtonTintList(ColorStateList.valueOf(Color.parseColor(COLOR_LEFT_EYE)));
        }

        final RadioButton rbRightEye = new RadioButton(this);
        rbRightEye.setText("👁 RIGHT EYE");
        rbRightEye.setTextColor(getTextPrimaryColor());
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            rbRightEye.setButtonTintList(ColorStateList.valueOf(Color.parseColor(COLOR_RIGHT_EYE)));
        }

        rgEye.addView(rbLeftEye);
        rgEye.addView(rbRightEye);
        container.addView(rgEye);

        String defaultEye = isEdit ? existingMed.getEye() : ("RIGHT".equals(currentEyeFilter) ? "RIGHT" : "LEFT");
        if ("RIGHT".equalsIgnoreCase(defaultEye)) {
            rbRightEye.setChecked(true);
        } else {
            rbLeftEye.setChecked(true);
        }

        TextView lblType = new TextView(this);
        lblType.setText("Schedule Regime:");
        lblType.setTypeface(null, Typeface.BOLD);
        lblType.setTextColor(getTextPrimaryColor());
        lblType.setPadding(0, (int) dpToPx(12), 0, (int) dpToPx(4));
        container.addView(lblType);

        final RadioGroup rgType = new RadioGroup(this);
        rgType.setOrientation(RadioGroup.HORIZONTAL);

        final RadioButton rbFixed = new RadioButton(this);
        rbFixed.setId(View.generateViewId());
        rbFixed.setText("Standard Fixed");
        rbFixed.setTextColor(getTextPrimaryColor());

        final RadioButton rbTaper = new RadioButton(this);
        rbTaper.setId(View.generateViewId());
        rbTaper.setText("Gradual Tapering");
        rbTaper.setTextColor(getTextPrimaryColor());

        rgType.addView(rbFixed);
        rgType.addView(rbTaper);
        container.addView(rgType);

        final LinearLayout layoutFixed = new LinearLayout(this);
        layoutFixed.setOrientation(LinearLayout.VERTICAL);
        layoutFixed.setPadding(0, (int) dpToPx(10), 0, 0);

        final LinearLayout layoutTaper = new LinearLayout(this);
        layoutTaper.setOrientation(LinearLayout.VERTICAL);
        layoutTaper.setPadding(0, (int) dpToPx(10), 0, 0);

        container.addView(layoutFixed);
        container.addView(layoutTaper);

        // Fixed State
        final String[] fixedStartDate = {DateUtils.getTodayDateString()};
        final int[] fixedDurationDays = {14}; // default 14 days post-op
        final int[] fixedFrequency = {4};
        final List<Integer> fixedDoseMinutes = new ArrayList<>();

        if (isEdit && !existingMed.isTapering() && existingMed.getFixedPhase() != null) {
            MedPhase fp = existingMed.getFixedPhase();
            fixedStartDate[0] = fp.getStartDate();
            fixedDurationDays[0] = fp.getDurationDays();
            fixedFrequency[0] = fp.getDropsPerDay();
            fixedDoseMinutes.addAll(fp.getDoseMinutesList());
        } else {
            fixedDoseMinutes.addAll(DateUtils.generateStandardDoseTimes(4, 480, 240));
        }

        final LinearLayout layoutDoseBadges = new LinearLayout(this);
        layoutDoseBadges.setOrientation(LinearLayout.VERTICAL);

        setupFixedScheduleUI(layoutFixed, fixedStartDate, fixedDurationDays, fixedFrequency, fixedDoseMinutes, layoutDoseBadges);

        // Taper State
        final List<MedPhase> taperPhases = new ArrayList<>();
        final String[] taperStartDate = {DateUtils.getTodayDateString()};

        if (isEdit && existingMed.isTapering()) {
            taperPhases.addAll(existingMed.getPhases());
            if (!taperPhases.isEmpty()) {
                taperStartDate[0] = taperPhases.get(0).getStartDate();
            }
        } else {
            taperPhases.add(new MedPhase(1, "Week 1", taperStartDate[0], 7, 4, DateUtils.generateStandardDoseTimes(4, 480, 240)));
            String w2Start = DateUtils.addDaysToDate(taperStartDate[0], 7);
            taperPhases.add(new MedPhase(2, "Week 2", w2Start, 7, 3, DateUtils.generateStandardDoseTimes(3, 480, 360)));
            String w3Start = DateUtils.addDaysToDate(taperStartDate[0], 14);
            taperPhases.add(new MedPhase(3, "Week 3", w3Start, 7, 2, DateUtils.generateStandardDoseTimes(2, 480, 480)));
            String w4Start = DateUtils.addDaysToDate(taperStartDate[0], 21);
            taperPhases.add(new MedPhase(4, "Week 4", w4Start, 7, 1, DateUtils.generateStandardDoseTimes(1, 480, 0)));
        }

        final LinearLayout layoutTaperPhasesContainer = new LinearLayout(this);
        layoutTaperPhasesContainer.setOrientation(LinearLayout.VERTICAL);

        setupTaperingScheduleUI(layoutTaper, taperStartDate, taperPhases, layoutTaperPhasesContainer);

        rgType.setOnCheckedChangeListener(new RadioGroup.OnCheckedChangeListener() {
            @Override
            public void onCheckedChanged(RadioGroup group, int checkedId) {
                if (checkedId == rbFixed.getId()) {
                    layoutFixed.setVisibility(View.VISIBLE);
                    layoutTaper.setVisibility(View.GONE);
                } else {
                    layoutFixed.setVisibility(View.GONE);
                    layoutTaper.setVisibility(View.VISIBLE);
                }
            }
        });

        if (isEdit && existingMed.isTapering()) {
            rbTaper.setChecked(true);
            layoutFixed.setVisibility(View.GONE);
            layoutTaper.setVisibility(View.VISIBLE);
        } else {
            rbFixed.setChecked(true);
            layoutFixed.setVisibility(View.VISIBLE);
            layoutTaper.setVisibility(View.GONE);
        }

        builder.setView(scroll);
        builder.setPositiveButton("Save", null);
        builder.setNegativeButton("Cancel", null);

        final AlertDialog dialog = builder.create();
        dialog.show();

        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                String name = etName.getText().toString().trim();
                if (TextUtils.isEmpty(name)) {
                    etName.setError("Medication name is required");
                    return;
                }

                String chosenEye = rbRightEye.isChecked() ? "RIGHT" : "LEFT";
                boolean isTapering = rbTaper.isChecked();
                long medId = isEdit ? existingMed.getId() : -1;
                Medication medToSave = new Medication(medId, name, chosenEye, isTapering);

                if (isTapering) {
                    if (taperPhases.isEmpty()) {
                        Toast.makeText(MainActivity.this, "Please add at least one taper phase", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    medToSave.setPhases(taperPhases);
                } else {
                    MedPhase fixed = new MedPhase(1, "Fixed", fixedStartDate[0], fixedDurationDays[0], fixedFrequency[0], fixedDoseMinutes);
                    medToSave.addPhase(fixed);
                }

                if (isEdit) {
                    dbHelper.updateMedication(medToSave);
                    Toast.makeText(MainActivity.this, "Medication updated", Toast.LENGTH_SHORT).show();
                } else {
                    dbHelper.insertMedication(medToSave);
                    Toast.makeText(MainActivity.this, "Medication added", Toast.LENGTH_SHORT).show();
                }

                AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                renderAllInOnePage();
                dialog.dismiss();
            }
        });
    }

    // Fixed Schedule UI Setup Helper with Start & End Date Pickers
    private void setupFixedScheduleUI(final LinearLayout layoutFixed, final String[] fixedStartDate,
                                      final int[] fixedDurationDays, final int[] fixedFrequency,
                                      final List<Integer> fixedDoseMinutes, final LinearLayout layoutDoseBadges) {

        // Start Date & Duration Container
        LinearLayout dateContainer = new LinearLayout(this);
        dateContainer.setOrientation(LinearLayout.VERTICAL);
        dateContainer.setPadding(0, 0, 0, (int) dpToPx(10));

        // Start Date Row
        LinearLayout startRow = new LinearLayout(this);
        startRow.setOrientation(LinearLayout.HORIZONTAL);
        startRow.setGravity(Gravity.CENTER_VERTICAL);

        final TextView tvStartDate = new TextView(this);
        tvStartDate.setText("Start Date: " + DateUtils.getDisplayDate(fixedStartDate[0]));
        tvStartDate.setTypeface(null, Typeface.BOLD);
        tvStartDate.setTextColor(getTextPrimaryColor());
        startRow.addView(tvStartDate, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));

        Button btnPickStart = new Button(this);
        btnPickStart.setText("📅 Change");
        btnPickStart.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnPickStart.setTextColor(getTextPrimaryColor());

        GradientDrawable pickBg = new GradientDrawable();
        pickBg.setColor(getUnselectedBgColor());
        pickBg.setStroke((int) dpToPx(1.5f), getUnselectedStrokeColor());
        pickBg.setCornerRadius(dpToPx(6));
        btnPickStart.setBackground(pickBg);
        startRow.addView(btnPickStart);
        dateContainer.addView(startRow);

        // Duration & End Date Row
        LinearLayout durationRow = new LinearLayout(this);
        durationRow.setOrientation(LinearLayout.HORIZONTAL);
        durationRow.setGravity(Gravity.CENTER_VERTICAL);
        durationRow.setPadding(0, (int) dpToPx(6), 0, 0);

        final TextView tvEndDate = new TextView(this);
        updateFixedDateDisplay(tvStartDate, tvEndDate, fixedStartDate[0], fixedDurationDays[0]);
        tvEndDate.setTypeface(null, Typeface.BOLD);
        tvEndDate.setTextColor(getTextSecondaryColor());
        durationRow.addView(tvEndDate, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));

        Button btnPickDuration = new Button(this);
        btnPickDuration.setText("⏱ Duration");
        btnPickDuration.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnPickDuration.setTextColor(getTextPrimaryColor());

        GradientDrawable durBg = new GradientDrawable();
        durBg.setColor(getUnselectedBgColor());
        durBg.setStroke((int) dpToPx(1.5f), getUnselectedStrokeColor());
        durBg.setCornerRadius(dpToPx(6));
        btnPickDuration.setBackground(durBg);
        durationRow.addView(btnPickDuration);
        dateContainer.addView(durationRow);

        btnPickStart.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                Calendar cal = Calendar.getInstance();
                new DatePickerDialog(MainActivity.this, getDialogTheme(), new DatePickerDialog.OnDateSetListener() {
                    @Override
                    public void onDateSet(android.widget.DatePicker view, int year, int month, int dayOfMonth) {
                        fixedStartDate[0] = String.format("%04d-%02d-%02d", year, month + 1, dayOfMonth);
                        updateFixedDateDisplay(tvStartDate, tvEndDate, fixedStartDate[0], fixedDurationDays[0]);
                    }
                }, cal.get(Calendar.YEAR), cal.get(Calendar.MONTH), cal.get(Calendar.DAY_OF_MONTH)).show();
            }
        });

        btnPickDuration.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                final String[] choices = {"5 days", "7 days (1 wk)", "10 days", "14 days (2 wks)", "21 days (3 wks)", "28 days (4 wks)", "30 days (1 mo)", "Ongoing (365 days)"};
                final int[] vals = {5, 7, 10, 14, 21, 28, 30, 365};
                new AlertDialog.Builder(MainActivity.this, getDialogTheme())
                        .setTitle("Select Course Duration")
                        .setItems(choices, new DialogInterface.OnClickListener() {
                            @Override
                            public void onClick(DialogInterface d, int which) {
                                fixedDurationDays[0] = vals[which];
                                updateFixedDateDisplay(tvStartDate, tvEndDate, fixedStartDate[0], fixedDurationDays[0]);
                            }
                        }).show();
            }
        });

        layoutFixed.addView(dateContainer);

        // Daily Frequency
        TextView lblFreq = new TextView(this);
        lblFreq.setText("Daily Frequency:");
        lblFreq.setTypeface(null, Typeface.BOLD);
        lblFreq.setTextColor(getTextPrimaryColor());
        lblFreq.setPadding(0, (int) dpToPx(4), 0, 0);
        layoutFixed.addView(lblFreq);

        HorizontalScrollView hsv = new HorizontalScrollView(this);
        LinearLayout chipContainer = new LinearLayout(this);
        chipContainer.setOrientation(LinearLayout.HORIZONTAL);
        chipContainer.setPadding(0, (int) dpToPx(6), 0, (int) dpToPx(10));
        hsv.addView(chipContainer);

        final List<Button> chipButtons = new ArrayList<>();
        for (int i = 1; i <= 6; i++) {
            final int freq = i;
            final Button chip = new Button(this);
            chip.setText(freq + "x");
            chip.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            chip.setPadding((int) dpToPx(14), (int) dpToPx(4), (int) dpToPx(14), (int) dpToPx(4));
            chipButtons.add(chip);

            applySelectableChipStyle(chip, freq == fixedFrequency[0]);

            chip.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    fixedFrequency[0] = freq;
                    for (int j = 0; j < chipButtons.size(); j++) {
                        applySelectableChipStyle(chipButtons.get(j), (j + 1) == freq);
                    }
                    int interval = (freq > 1) ? Math.max(60, (720 / (freq - 1))) : 0;
                    fixedDoseMinutes.clear();
                    fixedDoseMinutes.addAll(DateUtils.generateStandardDoseTimes(freq, 480, interval));
                    renderDoseTimeBadges(layoutDoseBadges, fixedDoseMinutes);
                }
            });
            chipContainer.addView(chip);
        }
        layoutFixed.addView(hsv);

        // Quick Spacing Calculation
        TextView lblInterval = new TextView(this);
        lblInterval.setText("Quick Spacing Calculation:");
        lblInterval.setTypeface(null, Typeface.BOLD);
        lblInterval.setTextColor(getTextPrimaryColor());
        lblInterval.setPadding(0, (int) dpToPx(6), 0, (int) dpToPx(4));
        layoutFixed.addView(lblInterval);

        LinearLayout intervalContainer = new LinearLayout(this);
        intervalContainer.setOrientation(LinearLayout.HORIZONTAL);

        int[] intervalHours = {1, 2, 3, 4, 6, 8};
        for (final int hrs : intervalHours) {
            Button btnInt = new Button(this);
            btnInt.setText(hrs + "h");
            btnInt.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
            btnInt.setTextColor(getTextPrimaryColor());
            btnInt.setTypeface(null, Typeface.BOLD);

            GradientDrawable intBg = new GradientDrawable();
            intBg.setColor(getUnselectedBgColor());
            intBg.setStroke((int) dpToPx(1.5f), getUnselectedStrokeColor());
            intBg.setCornerRadius(dpToPx(6));
            btnInt.setBackground(intBg);

            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
            lp.setMargins((int) dpToPx(2), 0, (int) dpToPx(2), 0);
            btnInt.setLayoutParams(lp);

            btnInt.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    int startMin = fixedDoseMinutes.isEmpty() ? 480 : fixedDoseMinutes.get(0);
                    fixedDoseMinutes.clear();
                    fixedDoseMinutes.addAll(DateUtils.generateStandardDoseTimes(fixedFrequency[0], startMin, hrs * 60));
                    renderDoseTimeBadges(layoutDoseBadges, fixedDoseMinutes);
                }
            });
            intervalContainer.addView(btnInt);
        }
        layoutFixed.addView(intervalContainer);

        TextView lblBadges = new TextView(this);
        lblBadges.setText("Scheduled Times (Tap badge to fine-tune):");
        lblBadges.setTypeface(null, Typeface.BOLD);
        lblBadges.setTextColor(getTextPrimaryColor());
        lblBadges.setPadding(0, (int) dpToPx(12), 0, (int) dpToPx(6));
        layoutFixed.addView(lblBadges);

        layoutFixed.addView(layoutDoseBadges);
        renderDoseTimeBadges(layoutDoseBadges, fixedDoseMinutes);
    }

    private void updateFixedDateDisplay(TextView tvStart, TextView tvEnd, String startIso, int durationDays) {
        tvStart.setText("Start Date: " + DateUtils.getDisplayDate(startIso));
        String endIso = DateUtils.addDaysToDate(startIso, Math.max(1, durationDays) - 1);
        tvEnd.setText("End: " + DateUtils.getDisplayDate(endIso) + " (" + durationDays + " days)");
    }

    private void applySelectableChipStyle(Button chip, boolean isSelected) {
        GradientDrawable gd = new GradientDrawable();
        gd.setCornerRadius(dpToPx(8));
        if (isSelected) {
            gd.setColor(getActivePrimaryColor());
            gd.setStroke((int) dpToPx(2.5f), Color.WHITE);
            chip.setTextColor(Color.WHITE);
            chip.setTypeface(null, Typeface.BOLD);
        } else {
            gd.setColor(getUnselectedBgColor());
            gd.setStroke((int) dpToPx(1.5f), getUnselectedStrokeColor());
            chip.setTextColor(getUnselectedTextColor());
            chip.setTypeface(null, Typeface.NORMAL);
        }
        chip.setBackground(gd);
    }

    private void renderDoseTimeBadges(final LinearLayout container, final List<Integer> doseMinutes) {
        container.removeAllViews();
        for (int i = 0; i < doseMinutes.size(); i++) {
            final int index = i;
            final int minute = doseMinutes.get(i);

            Button badge = new Button(this);
            badge.setText("🕒 Dose " + (index + 1) + ": " + DateUtils.getFormattedTime(minute) + " (Tap to edit)");
            badge.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
            badge.setTextColor(Color.WHITE);
            badge.setTypeface(null, Typeface.BOLD);

            GradientDrawable bg = new GradientDrawable();
            bg.setColor(getActivePrimaryColor());
            bg.setStroke((int) dpToPx(1.5f), Color.parseColor("#40FFFFFF"));
            bg.setCornerRadius(dpToPx(10));
            badge.setBackground(bg);

            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.setMargins(0, (int) dpToPx(4), 0, (int) dpToPx(4));
            badge.setLayoutParams(lp);

            badge.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    int hour = minute / 60;
                    int min = minute % 60;
                    new TimePickerDialog(MainActivity.this, getDialogTheme(), new TimePickerDialog.OnTimeSetListener() {
                        @Override
                        public void onTimeSet(android.widget.TimePicker view, int hourOfDay, int minuteOfHour) {
                            doseMinutes.set(index, (hourOfDay * 60) + minuteOfHour);
                            Collections.sort(doseMinutes);
                            renderDoseTimeBadges(container, doseMinutes);
                        }
                    }, hour, min, false).show();
                }
            });

            container.addView(badge);
        }
    }

    // Tapering Schedule UI Setup Helper
    private void setupTaperingScheduleUI(final LinearLayout layoutTaper, final String[] taperStartDate,
                                         final List<MedPhase> taperPhases, final LinearLayout phasesContainer) {
        LinearLayout dateRow = new LinearLayout(this);
        dateRow.setOrientation(LinearLayout.HORIZONTAL);
        dateRow.setGravity(Gravity.CENTER_VERTICAL);
        dateRow.setPadding(0, 0, 0, (int) dpToPx(10));

        final TextView tvStartDate = new TextView(this);
        tvStartDate.setText("Start Date: " + DateUtils.getDisplayDate(taperStartDate[0]));
        tvStartDate.setTypeface(null, Typeface.BOLD);
        tvStartDate.setTextColor(getTextPrimaryColor());
        dateRow.addView(tvStartDate, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));

        Button btnPickDate = new Button(this);
        btnPickDate.setText("📅 Change");
        btnPickDate.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnPickDate.setTextColor(getTextPrimaryColor());

        GradientDrawable pickBg = new GradientDrawable();
        pickBg.setColor(getUnselectedBgColor());
        pickBg.setStroke((int) dpToPx(1.5f), getUnselectedStrokeColor());
        pickBg.setCornerRadius(dpToPx(6));
        btnPickDate.setBackground(pickBg);

        btnPickDate.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                Calendar cal = Calendar.getInstance();
                new DatePickerDialog(MainActivity.this, getDialogTheme(), new DatePickerDialog.OnDateSetListener() {
                    @Override
                    public void onDateSet(android.widget.DatePicker view, int year, int month, int dayOfMonth) {
                        taperStartDate[0] = String.format("%04d-%02d-%02d", year, month + 1, dayOfMonth);
                        tvStartDate.setText("Start Date: " + DateUtils.getDisplayDate(taperStartDate[0]));
                        recalculateTaperPhaseDates(taperStartDate[0], taperPhases);
                        renderTaperPhasesUI(phasesContainer, taperStartDate[0], taperPhases);
                    }
                }, cal.get(Calendar.YEAR), cal.get(Calendar.MONTH), cal.get(Calendar.DAY_OF_MONTH)).show();
            }
        });
        dateRow.addView(btnPickDate);
        layoutTaper.addView(dateRow);

        layoutTaper.addView(phasesContainer);
        renderTaperPhasesUI(phasesContainer, taperStartDate[0], taperPhases);

        Button btnAddPhase = new Button(this);
        btnAddPhase.setText("+ ADD NEXT TAPER PHASE");
        btnAddPhase.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        btnAddPhase.setTextColor(getActivePrimaryColor());
        btnAddPhase.setTypeface(null, Typeface.BOLD);

        GradientDrawable addPhBg = new GradientDrawable();
        addPhBg.setColor(getUnselectedBgColor());
        addPhBg.setStroke((int) dpToPx(1.5f), getActivePrimaryColor());
        addPhBg.setCornerRadius(dpToPx(8));
        btnAddPhase.setBackground(addPhBg);

        btnAddPhase.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                int nextIndex = taperPhases.size() + 1;
                int prevFreq = taperPhases.isEmpty() ? 4 : taperPhases.get(taperPhases.size() - 1).getDropsPerDay();
                int nextFreq = Math.max(1, prevFreq - 1);
                String startDate = taperStartDate[0];
                if (!taperPhases.isEmpty()) {
                    MedPhase last = taperPhases.get(taperPhases.size() - 1);
                    startDate = DateUtils.addDaysToDate(last.getStartDate(), last.getDurationDays());
                }
                MedPhase newPhase = new MedPhase(nextIndex, "Phase " + nextIndex, startDate, 7, nextFreq, DateUtils.generateStandardDoseTimes(nextFreq, 480, (nextFreq > 1 ? 720 / (nextFreq - 1) : 0)));
                taperPhases.add(newPhase);
                renderTaperPhasesUI(phasesContainer, taperStartDate[0], taperPhases);
            }
        });
        layoutTaper.addView(btnAddPhase);
    }

    private void recalculateTaperPhaseDates(String initialStartDate, List<MedPhase> phases) {
        String cur = initialStartDate;
        for (int i = 0; i < phases.size(); i++) {
            MedPhase p = phases.get(i);
            p.setPhaseNumber(i + 1);
            p.setStartDate(cur);
            cur = DateUtils.addDaysToDate(cur, p.getDurationDays());
        }
    }

    private void renderTaperPhasesUI(final LinearLayout container, final String initialStartDate, final List<MedPhase> phases) {
        container.removeAllViews();
        recalculateTaperPhaseDates(initialStartDate, phases);

        for (int i = 0; i < phases.size(); i++) {
            final int index = i;
            final MedPhase phase = phases.get(i);

            LinearLayout phaseCard = createCardContainer();

            LinearLayout header = new LinearLayout(this);
            header.setOrientation(LinearLayout.HORIZONTAL);
            header.setGravity(Gravity.CENTER_VERTICAL);

            TextView tvTitle = new TextView(this);
            tvTitle.setText(phase.getPhaseName() + " (" + phase.getDropsPerDay() + "x daily for " + phase.getDurationDays() + " days)");
            tvTitle.setTypeface(null, Typeface.BOLD);
            tvTitle.setTextColor(getActivePrimaryColor());
            header.addView(tvTitle, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));

            if (phases.size() > 1) {
                Button btnDelPhase = new Button(this);
                btnDelPhase.setText("✕");
                btnDelPhase.setTextColor(Color.parseColor("#FF5252"));
                btnDelPhase.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
                btnDelPhase.setBackgroundColor(Color.TRANSPARENT);
                btnDelPhase.setOnClickListener(new View.OnClickListener() {
                    @Override
                    public void onClick(View v) {
                        phases.remove(index);
                        renderTaperPhasesUI(container, initialStartDate, phases);
                    }
                });
                header.addView(btnDelPhase);
            }
            phaseCard.addView(header);

            TextView tvDates = new TextView(this);
            tvDates.setText("Dates: " + DateUtils.getDisplayDate(phase.getStartDate()) + "  ➔  " + DateUtils.getDisplayDate(phase.getEndDate()));
            tvDates.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            tvDates.setTextColor(getTextSecondaryColor());
            phaseCard.addView(tvDates);

            LinearLayout controls = new LinearLayout(this);
            controls.setOrientation(LinearLayout.HORIZONTAL);
            controls.setPadding(0, (int) dpToPx(6), 0, (int) dpToPx(6));

            Button btnFreq = new Button(this);
            btnFreq.setText("Drops: " + phase.getDropsPerDay() + "x");
            btnFreq.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            btnFreq.setTextColor(getTextPrimaryColor());
            btnFreq.setTypeface(null, Typeface.BOLD);

            GradientDrawable freqBg = new GradientDrawable();
            freqBg.setColor(getUnselectedBgColor());
            freqBg.setStroke((int) dpToPx(1.5f), getUnselectedStrokeColor());
            freqBg.setCornerRadius(dpToPx(6));
            btnFreq.setBackground(freqBg);

            LinearLayout.LayoutParams lpF = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
            lpF.setMarginEnd((int) dpToPx(4));
            controls.addView(btnFreq, lpF);
            btnFreq.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    final String[] freqChoices = {"1x daily", "2x daily", "3x daily", "4x daily", "5x daily", "6x daily"};
                    new AlertDialog.Builder(MainActivity.this, getDialogTheme())
                            .setTitle("Select Drops per Day")
                            .setItems(freqChoices, new DialogInterface.OnClickListener() {
                                @Override
                                public void onClick(DialogInterface d, int which) {
                                    int f = which + 1;
                                    phase.setDropsPerDay(f);
                                    int interval = (f > 1) ? 720 / (f - 1) : 0;
                                    phase.setDoseMinutesList(DateUtils.generateStandardDoseTimes(f, 480, interval));
                                    renderTaperPhasesUI(container, initialStartDate, phases);
                                }
                            }).show();
                }
            });

            Button btnDays = new Button(this);
            btnDays.setText("Duration: " + phase.getDurationDays() + " days");
            btnDays.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            btnDays.setTextColor(getTextPrimaryColor());
            btnDays.setTypeface(null, Typeface.BOLD);

            GradientDrawable daysBg = new GradientDrawable();
            daysBg.setColor(getUnselectedBgColor());
            daysBg.setStroke((int) dpToPx(1.5f), getUnselectedStrokeColor());
            daysBg.setCornerRadius(dpToPx(6));
            btnDays.setBackground(daysBg);

            LinearLayout.LayoutParams lpD = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
            lpD.setMarginStart((int) dpToPx(4));
            controls.addView(btnDays, lpD);
            btnDays.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    final String[] dayChoices = {"3 days", "5 days", "7 days (1 wk)", "10 days", "14 days (2 wks)", "21 days (3 wks)", "28 days (4 wks)"};
                    final int[] dayVals = {3, 5, 7, 10, 14, 21, 28};
                    new AlertDialog.Builder(MainActivity.this, getDialogTheme())
                            .setTitle("Select Phase Duration")
                            .setItems(dayChoices, new DialogInterface.OnClickListener() {
                                @Override
                                public void onClick(DialogInterface d, int which) {
                                    phase.setDurationDays(dayVals[which]);
                                    renderTaperPhasesUI(container, initialStartDate, phases);
                                }
                            }).show();
                }
            });

            phaseCard.addView(controls);

            LinearLayout phaseBadgesLayout = new LinearLayout(this);
            phaseBadgesLayout.setOrientation(LinearLayout.VERTICAL);
            renderDoseTimeBadges(phaseBadgesLayout, phase.getDoseMinutesList());
            phaseCard.addView(phaseBadgesLayout);

            container.addView(phaseCard);
        }
    }

    private void showStaggerSettingsDialog() {
        int currentDelay = dbHelper.getStaggerDelayMinutes();
        final String[] options = {"5 minutes delay", "10 minutes delay", "15 minutes delay"};
        final int[] values = {5, 10, 15};
        int selectedIndex = 0;
        for (int i = 0; i < values.length; i++) {
            if (values[i] == currentDelay) {
                selectedIndex = i;
                break;
            }
        }

        new AlertDialog.Builder(this, getDialogTheme())
                .setTitle("Anti-Washout Delay")
                .setSingleChoiceItems(options, selectedIndex, new DialogInterface.OnClickListener() {
                    @Override
                    public void onClick(DialogInterface dialog, int which) {
                        int chosenDelay = values[which];
                        dbHelper.setStaggerDelayMinutes(chosenDelay);
                        updateStaggerButtonLabel();
                        AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                        renderAllInOnePage();
                        dialog.dismiss();
                        Toast.makeText(MainActivity.this, "Stagger delay set to " + chosenDelay + " minutes", Toast.LENGTH_SHORT).show();
                    }
                })
                .setNegativeButton("Cancel", null)
                .show();
    }

    private LinearLayout createCardContainer() {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setPadding((int) dpToPx(18), (int) dpToPx(16), (int) dpToPx(18), (int) dpToPx(16));

        GradientDrawable bg = new GradientDrawable();
        bg.setColor(getCardBgColor());
        bg.setCornerRadius(dpToPx(16));
        bg.setStroke((int) dpToPx(1.5f), getCardStrokeColor());
        card.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.setMargins(0, 0, 0, (int) dpToPx(12));
        card.setLayoutParams(lp);
        card.setElevation(isDark() ? 0 : dpToPx(2));
        return card;
    }

    private float dpToPx(float dp) {
        return TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, dp, getResources().getDisplayMetrics());
    }

    private void checkPermissions() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, 101);
            }
        }
    }
}
EOF

chmod +x .github/workflows/setup_ui_main.sh

echo "========================================================"
echo " Part 3 UI Setup Complete! Start & End Date integrated."
echo "========================================================"