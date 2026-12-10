#!/usr/bin/env bash
set -e

echo "========================================================"
echo " Setting up Eye Drop Reminder - Part 2: Data & Alarms   "
echo "========================================================"

PACKAGE_DIR="app/src/main/java/com/example/eyedropreminder"
mkdir -p "$PACKAGE_DIR"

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
    private String eye; // "LEFT" or "RIGHT"
    private String type; // "FIXED" or "TAPERING"
    private String startDate; // "yyyy-MM-dd"
    private int durationDays; // Used for FIXED type
    private int dropsPerDay; // Used for FIXED type
    private List<Integer> timeList = new ArrayList<>(); // Used for FIXED type
    private List<MedPhase> phases = new ArrayList<>(); // Used for TAPERING type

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
    private String eye; // "LEFT" or "RIGHT"
    private int scheduledMinute;
    private int actualTriggerMinute;
    private int doseIndex;
    private int totalDoses;
    private int dayNumber;
    private int totalDays;
    private String status; // "TAKEN", "MISSED", "UPCOMING"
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
                .setContentText("Dose reminder is currently alerting...")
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

    @Override
    public void onReceive(Context context, Intent intent) {
        long medId = intent.getLongExtra("med_id", 0);
        String medName = intent.getStringExtra("med_name");
        String eye = intent.getStringExtra("eye");
        int scheduledMinute = intent.getIntExtra("scheduled_minute", 0);
        int doseIndex = intent.getIntExtra("dose_index", 1);
        int totalDoses = intent.getIntExtra("total_doses", 1);
        int dayNumber = intent.getIntExtra("day_number", 1);
        int totalDays = intent.getIntExtra("total_days", 14);
        int delayMinutes = intent.getIntExtra("delay_minutes", 0);

        if (medName == null || medName.isEmpty()) medName = "Eye Drop";
        if (eye == null) eye = "LEFT";

        int eyePrefix = "LEFT".equalsIgnoreCase(eye) ? 100000 : 200000;
        int notifId = eyePrefix + (int)(medId % 100 * 1000) + (scheduledMinute % 1440 * 10) + (doseIndex % 10);

        AlarmSoundService.startRinging(context, medId, medName, eye, scheduledMinute);
        showNotification(context, notifId, medId, medName, eye, scheduledMinute, doseIndex, totalDoses, dayNumber, totalDays, delayMinutes);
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
            intent.putExtra("med_id", item.getMedicationId());
            intent.putExtra("med_name", item.getMedicationName());
            intent.putExtra("eye", item.getEye());
            intent.putExtra("scheduled_minute", item.getScheduledMinute());
            intent.putExtra("dose_index", item.getDoseIndex());
            intent.putExtra("total_doses", item.getTotalDoses());
            intent.putExtra("day_number", item.getDayNumber());
            intent.putExtra("total_days", item.getTotalDays());
            intent.putExtra("delay_minutes", item.getDelayMinutes());

            int eyePrefix = "LEFT".equalsIgnoreCase(item.getEye()) ? 100000 : 200000;
            int requestCode = eyePrefix + (int)(item.getMedicationId() % 100 * 1000) + (item.getScheduledMinute() % 1440 * 10) + (item.getDoseIndex() % 10);

            PendingIntent pi = PendingIntent.getBroadcast(context, requestCode, intent,
                    PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0));

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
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
        String action = intent.getAction();
        if (Intent.ACTION_BOOT_COMPLETED.equals(action) ||
            Intent.ACTION_TIME_CHANGED.equals(action) ||
            Intent.ACTION_TIMEZONE_CHANGED.equals(action)) {
            AlarmReceiver.scheduleAllAlarms(context);
        }
    }
}
EOF

echo "========================================================"
echo " Part 2 Setup Complete! Start & End Date logic active.  "
echo "========================================================"