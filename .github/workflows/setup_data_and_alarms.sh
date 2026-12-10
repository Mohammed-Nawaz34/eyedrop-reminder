#!/bin/bash
set -euo pipefail

echo "=========================================="
echo " Setting up Data Models, Database & Alarms "
echo "=========================================="

mkdir -p app/src/main/java/com/example/eyedropreminder

# 1. DateUtils.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DateUtils.java
package com.example.eyedropreminder;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class DateUtils {
    private static final String DATE_FORMAT = "yyyy-MM-dd";

    public static String getTodayDateStr() {
        SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
        return sdf.format(new Date());
    }

    public static String formatDate(Date date) {
        if (date == null) return getTodayDateStr();
        SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
        return sdf.format(date);
    }

    public static Date parseDate(String dateStr) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            return sdf.parse(dateStr);
        } catch (Exception e) {
            return new Date();
        }
    }

    public static String addDays(String dateStr, int days) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            Date d = sdf.parse(dateStr);
            Calendar c = Calendar.getInstance();
            c.setTime(d);
            c.add(Calendar.DAY_OF_YEAR, days);
            return sdf.format(c.getTime());
        } catch (Exception e) {
            return dateStr;
        }
    }

    public static int getDayProgress(String startDateStr, String targetDateStr) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            Date start = sdf.parse(startDateStr);
            Date target = sdf.parse(targetDateStr);
            long diff = target.getTime() - start.getTime();
            int day = (int) (diff / (1000 * 60 * 60 * 24)) + 1;
            return Math.max(1, day);
        } catch (Exception e) {
            return 1;
        }
    }

    public static String formatMinute(int minuteOfDay) {
        minuteOfDay = ((minuteOfDay % 1440) + 1440) % 1440;
        int hour = minuteOfDay / 60;
        int minute = minuteOfDay % 60;
        String amPm = (hour >= 12) ? "PM" : "AM";
        int displayHour = hour % 12;
        if (displayHour == 0) displayHour = 12;
        return String.format(Locale.US, "%d:%02d %s", displayHour, minute, amPm);
    }

    public static String formatDisplayDate(String dateStr) {
        try {
            if (getTodayDateStr().equals(dateStr)) return "Today";
            if (addDays(getTodayDateStr(), -1).equals(dateStr)) return "Yesterday";
            if (addDays(getTodayDateStr(), 1).equals(dateStr)) return "Tomorrow";
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            Date d = sdf.parse(dateStr);
            SimpleDateFormat displayFormat = new SimpleDateFormat("EEE, MMM d", Locale.US);
            return displayFormat.format(d);
        } catch (Exception e) {
            return dateStr;
        }
    }

    public static List<Integer> generateDoseTimes(int dropsPerDay, int startMinute, int intervalMinutes) {
        List<Integer> list = new ArrayList<>();
        if (dropsPerDay <= 0) dropsPerDay = 1;
        if (dropsPerDay == 1) {
            list.add(((startMinute % 1440) + 1440) % 1440);
            return list;
        }
        if (intervalMinutes <= 0) {
            intervalMinutes = Math.max(60, (12 * 60) / (dropsPerDay - 1));
        }
        int currentMinute = startMinute;
        for (int i = 0; i < dropsPerDay; i++) {
            list.add(((currentMinute % 1440) + 1440) % 1440);
            currentMinute += intervalMinutes;
        }
        return list;
    }

    public static List<Integer> generateSpreadDoseTimes(int dropsPerDay, int startMinute, int endMinute) {
        List<Integer> list = new ArrayList<>();
        if (dropsPerDay <= 0) dropsPerDay = 1;
        int normStart = ((startMinute % 1440) + 1440) % 1440;
        if (dropsPerDay == 1) {
            list.add(normStart);
            return list;
        }
        int normEnd = ((endMinute % 1440) + 1440) % 1440;
        int span = normEnd - normStart;
        if (span <= 0) {
            span += 1440;
        }
        double step = (double) span / (dropsPerDay - 1);
        for (int i = 0; i < dropsPerDay; i++) {
            int min = (int) Math.round(normStart + (i * step));
            list.add(((min % 1440) + 1440) % 1440);
        }
        return list;
    }

    public static String minutesToCsv(List<Integer> minutes) {
        if (minutes == null || minutes.isEmpty()) return "";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < minutes.size(); i++) {
            sb.append(minutes.get(i));
            if (i < minutes.size() - 1) sb.append(",");
        }
        return sb.toString();
    }

    public static List<Integer> csvToMinutes(String csv) {
        List<Integer> list = new ArrayList<>();
        if (csv == null || csv.trim().isEmpty()) return list;
        String[] parts = csv.split(",");
        for (String p : parts) {
            try {
                list.add(Integer.parseInt(p.trim()));
            } catch (Exception ignored) {}
        }
        return list;
    }

    public static List<Integer> hoursCsvToMinutes(String hoursCsv) {
        List<Integer> list = new ArrayList<>();
        if (hoursCsv == null || hoursCsv.trim().isEmpty()) return list;
        String[] parts = hoursCsv.split(",");
        for (String p : parts) {
            try {
                double hrs = Double.parseDouble(p.trim());
                list.add((int) Math.round(hrs * 60.0));
            } catch (Exception ignored) {}
        }
        return list;
    }

    public static String minutesCsvToHoursCsv(String minutesCsv) {
        List<Integer> mins = csvToMinutes(minutesCsv);
        if (mins.isEmpty()) return "";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < mins.size(); i++) {
            double hrs = mins.get(i) / 60.0;
            if (Math.abs(hrs - Math.round(hrs)) < 0.01) {
                sb.append((int) Math.round(hrs));
            } else {
                sb.append(String.format(Locale.US, "%.1f", hrs));
            }
            if (i < mins.size() - 1) sb.append(",");
        }
        return sb.toString();
    }
}
EOF

# 2. Medication.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/Medication.java
package com.example.eyedropreminder;

import java.util.List;

public class Medication {
    public static final String EYE_LEFT = "LEFT";
    public static final String EYE_RIGHT = "RIGHT";

    public static final String TYPE_FIXED = "FIXED";
    public static final String TYPE_TAPER = "TAPER";

    private long id;
    private String name;
    private String targetEye;
    private String scheduleType;
    private String startDate;
    private String endDate;
    private int totalDays;
    private int frequencyPerDay;
    private int startMinute = 540;   // 9:00 AM
    private int endMinute = 1260;    // 9:00 PM
    private int intervalMinutes = 240;
    private String doseTimesCsv;
    private String weeklyTaperCsv;
    private String weeklyIntervalsCsv; // Optional custom interval in minutes per week
    private int staggerDelayMinutes = 5;
    private String capColorName = "Pink Cap";
    private String capColorHex = "#EC4899";
    private boolean isActive = true;

    public Medication() {}

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getTargetEye() { return targetEye; }
    public void setTargetEye(String targetEye) { this.targetEye = targetEye; }

    public String getScheduleType() { return scheduleType; }
    public void setScheduleType(String scheduleType) { this.scheduleType = scheduleType; }

    public String getStartDate() { return startDate; }
    public void setStartDate(String startDate) { this.startDate = startDate; }

    public String getEndDate() { return endDate; }
    public void setEndDate(String endDate) { this.endDate = endDate; }

    public int getTotalDays() { return totalDays; }
    public void setTotalDays(int totalDays) { this.totalDays = totalDays; }

    public int getFrequencyPerDay() { return frequencyPerDay; }
    public void setFrequencyPerDay(int frequencyPerDay) { this.frequencyPerDay = frequencyPerDay; }

    public int getStartMinute() { return startMinute; }
    public void setStartMinute(int startMinute) { this.startMinute = startMinute; }

    public int getEndMinute() { return endMinute; }
    public void setEndMinute(int endMinute) { this.endMinute = endMinute; }

    public int getIntervalMinutes() { return intervalMinutes; }
    public void setIntervalMinutes(int intervalMinutes) { this.intervalMinutes = intervalMinutes; }

    public String getDoseTimesCsv() { return doseTimesCsv; }
    public void setDoseTimesCsv(String doseTimesCsv) { this.doseTimesCsv = doseTimesCsv; }

    public String getWeeklyTaperCsv() { return weeklyTaperCsv; }
    public void setWeeklyTaperCsv(String weeklyTaperCsv) { this.weeklyTaperCsv = weeklyTaperCsv; }

    public String getWeeklyIntervalsCsv() { return weeklyIntervalsCsv; }
    public void setWeeklyIntervalsCsv(String weeklyIntervalsCsv) { this.weeklyIntervalsCsv = weeklyIntervalsCsv; }

    public int getStaggerDelayMinutes() { return staggerDelayMinutes; }
    public void setStaggerDelayMinutes(int staggerDelayMinutes) { this.staggerDelayMinutes = staggerDelayMinutes; }

    public String getCapColorName() { return capColorName; }
    public void setCapColorName(String capColorName) { this.capColorName = capColorName; }

    public String getCapColorHex() { return capColorHex; }
    public void setCapColorHex(String capColorHex) { this.capColorHex = capColorHex; }

    public boolean isActive() { return isActive; }
    public void setActive(boolean active) { isActive = active; }

    public List<Integer> getWeeklyTaperList() {
        return DateUtils.csvToMinutes(weeklyTaperCsv);
    }

    public List<Integer> getWeeklyIntervalsList() {
        return DateUtils.csvToMinutes(weeklyIntervalsCsv);
    }

    public int getWeekIndexForDay(int dayNumber) {
        List<Integer> weeks = getWeeklyTaperList();
        if (weeks.isEmpty()) return 0;
        int weekIndex = Math.max(0, (dayNumber - 1) / 7);
        return Math.min(weekIndex, weeks.size() - 1);
    }

    public int getEffectiveFrequencyForDay(int dayNumber) {
        if (TYPE_TAPER.equalsIgnoreCase(scheduleType)) {
            List<Integer> weeks = getWeeklyTaperList();
            if (!weeks.isEmpty()) {
                return Math.max(1, weeks.get(getWeekIndexForDay(dayNumber)));
            }
        }
        return Math.max(1, frequencyPerDay);
    }

    public List<Integer> getEffectiveDoseTimesForDay(int dayNumber) {
        int dropsToday = getEffectiveFrequencyForDay(dayNumber);
        if (TYPE_TAPER.equalsIgnoreCase(scheduleType)) {
            int weekIdx = getWeekIndexForDay(dayNumber);
            List<Integer> customIntervals = getWeeklyIntervalsList();
            if (!customIntervals.isEmpty() && weekIdx < customIntervals.size() && customIntervals.get(weekIdx) > 0) {
                return DateUtils.generateDoseTimes(dropsToday, startMinute, customIntervals.get(weekIdx));
            }
            return DateUtils.generateSpreadDoseTimes(dropsToday, startMinute, endMinute);
        }

        List<Integer> saved = DateUtils.csvToMinutes(doseTimesCsv);
        if (saved != null && saved.size() == dropsToday) {
            return saved;
        }
        int effectiveInterval = intervalMinutes;
        if (dropsToday > 1 && (startMinute + (dropsToday - 1) * effectiveInterval) > 1380) {
            effectiveInterval = Math.max(60, (1350 - startMinute) / (dropsToday - 1));
        }
        return DateUtils.generateDoseTimes(dropsToday, startMinute, effectiveInterval);
    }
}
EOF

# 3. DailyReminderItem.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DailyReminderItem.java
package com.example.eyedropreminder;

import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;

public class DailyReminderItem {
    public static final String STATUS_UPCOMING = "UPCOMING";
    public static final String STATUS_TAKEN = "TAKEN";
    public static final String STATUS_MISSED = "MISSED";

    private long medId;
    private String medName;
    private String eye;
    private String capColorName;
    private String capColorHex;
    private int doseIndex;
    private int originalScheduledMinute;
    private int scheduledMinute;
    private int staggerMinutes;
    private boolean isStaggered;
    private String status = STATUS_UPCOMING;
    private String takenTimestamp;
    private String dateStr;
    private String phaseInfo;
    private int totalDosesToday;
    private int currentDayNumber;
    private int totalDays;

    public DailyReminderItem() {}

    public long getMedId() { return medId; }
    public void setMedId(long medId) { this.medId = medId; }

    public String getMedName() { return medName; }
    public void setMedName(String medName) { this.medName = medName; }

    public String getEye() { return eye; }
    public void setEye(String eye) { this.eye = eye; }

    public String getCapColorName() { return capColorName; }
    public void setCapColorName(String capColorName) { this.capColorName = capColorName; }

    public String getCapColorHex() { return capColorHex; }
    public void setCapColorHex(String capColorHex) { this.capColorHex = capColorHex; }

    public int getDoseIndex() { return doseIndex; }
    public void setDoseIndex(int doseIndex) { this.doseIndex = doseIndex; }

    public int getOriginalScheduledMinute() { return originalScheduledMinute; }
    public void setOriginalScheduledMinute(int originalScheduledMinute) { this.originalScheduledMinute = originalScheduledMinute; }

    public int getScheduledMinute() { return scheduledMinute; }
    public void setScheduledMinute(int scheduledMinute) { this.scheduledMinute = scheduledMinute; }

    public int getStaggerMinutes() { return staggerMinutes; }
    public void setStaggerMinutes(int staggerMinutes) { this.staggerMinutes = staggerMinutes; }

    public boolean isStaggered() { return isStaggered; }
    public void setStaggered(boolean staggered) { isStaggered = staggered; }

    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public String getTakenTimestamp() { return takenTimestamp; }
    public void setTakenTimestamp(long millis) {
        if (millis <= 0) {
            this.takenTimestamp = null;
        } else {
            SimpleDateFormat sdf = new SimpleDateFormat("h:mm a", Locale.US);
            this.takenTimestamp = sdf.format(new Date(millis));
        }
    }

    public String getDateStr() { return dateStr; }
    public void setDateStr(String dateStr) { this.dateStr = dateStr; }

    public String getPhaseInfo() { return phaseInfo; }
    public void setPhaseInfo(String phaseInfo) { this.phaseInfo = phaseInfo; }

    public int getTotalDosesToday() { return totalDosesToday; }
    public void setTotalDosesToday(int totalDosesToday) { this.totalDosesToday = totalDosesToday; }

    public int getCurrentDayNumber() { return currentDayNumber; }
    public void setCurrentDayNumber(int currentDayNumber) { this.currentDayNumber = currentDayNumber; }

    public int getTotalDays() { return totalDays; }
    public void setTotalDays(int totalDays) { this.totalDays = totalDays; }

    public int getNotificationId() {
        int eyePrefix = Medication.EYE_LEFT.equalsIgnoreCase(eye) ? 100000 : 200000;
        return eyePrefix + (int)((medId % 100) * 1000) + (doseIndex * 10) + (scheduledMinute % 10);
    }
}
EOF

# 4. DatabaseHelper.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DatabaseHelper.java
package com.example.eyedropreminder;

import android.content.ContentValues;
import android.content.Context;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.database.sqlite.SQLiteOpenHelper;
import android.text.TextUtils;

import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class DatabaseHelper extends SQLiteOpenHelper {
    private static final String DATABASE_NAME = "eyedrop_recovery_v7.db";
    private static final int DATABASE_VERSION = 8;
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
        db.execSQL("CREATE TABLE IF NOT EXISTS medications (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                "name TEXT NOT NULL," +
                "target_eye TEXT NOT NULL," +
                "schedule_type TEXT NOT NULL," +
                "start_date TEXT NOT NULL," +
                "end_date TEXT NOT NULL," +
                "total_days INTEGER NOT NULL DEFAULT 14," +
                "frequency_per_day INTEGER NOT NULL DEFAULT 3," +
                "start_minute INTEGER NOT NULL DEFAULT 540," +
                "end_minute INTEGER NOT NULL DEFAULT 1260," +
                "interval_minutes INTEGER NOT NULL DEFAULT 240," +
                "dose_times_csv TEXT," +
                "weekly_taper_csv TEXT," +
                "weekly_intervals_csv TEXT," +
                "stagger_delay_minutes INTEGER NOT NULL DEFAULT 5," +
                "cap_color_name TEXT DEFAULT 'Pink Cap'," +
                "cap_color_hex TEXT DEFAULT '#EC4899'," +
                "is_active INTEGER NOT NULL DEFAULT 1," +
                "created_at INTEGER NOT NULL DEFAULT 0)");

        db.execSQL("CREATE TABLE IF NOT EXISTS daily_logs (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                "med_id INTEGER NOT NULL," +
                "log_date TEXT NOT NULL," +
                "dose_index INTEGER NOT NULL," +
                "scheduled_minute INTEGER NOT NULL," +
                "status TEXT NOT NULL," +
                "taken_timestamp INTEGER NOT NULL," +
                "eye TEXT NOT NULL," +
                "UNIQUE(med_id, log_date, dose_index) ON CONFLICT REPLACE)");

        db.execSQL("CREATE TABLE IF NOT EXISTS dose_time_overrides (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT," +
                "med_id INTEGER NOT NULL," +
                "log_date TEXT NOT NULL," +
                "dose_index INTEGER NOT NULL," +
                "custom_minute INTEGER NOT NULL," +
                "UNIQUE(med_id, log_date, dose_index) ON CONFLICT REPLACE)");

        seedDefaultMedications(db);
    }

    @Override
    public void onUpgrade(SQLiteDatabase db, int oldVersion, int newVersion) {
        if (oldVersion < 8) {
            try {
                db.execSQL("ALTER TABLE medications ADD COLUMN end_minute INTEGER NOT NULL DEFAULT 1260");
            } catch (Exception ignored) {}
            try {
                db.execSQL("ALTER TABLE medications ADD COLUMN weekly_intervals_csv TEXT");
            } catch (Exception ignored) {}
        }
    }

    private void seedDefaultMedications(SQLiteDatabase db) {
        String today = DateUtils.getTodayDateStr();

        ContentValues pred = new ContentValues();
        pred.put("name", "Pred Forte (Steroid)");
        pred.put("target_eye", Medication.EYE_LEFT);
        pred.put("schedule_type", Medication.TYPE_TAPER);
        pred.put("start_date", today);
        pred.put("end_date", DateUtils.addDays(today, 41));
        pred.put("total_days", 42);
        pred.put("frequency_per_day", 6);
        pred.put("start_minute", 540);  // 9:00 AM
        pred.put("end_minute", 1260);   // 9:00 PM
        pred.put("interval_minutes", 144);
        pred.put("weekly_taper_csv", "6,5,4,3,2,1");
        pred.put("weekly_intervals_csv", "");
        pred.put("stagger_delay_minutes", 5);
        pred.put("cap_color_name", "Pink Cap");
        pred.put("cap_color_hex", "#EC4899");
        pred.put("is_active", 1);
        pred.put("created_at", System.currentTimeMillis());
        db.insert("medications", null, pred);

        ContentValues tears = new ContentValues();
        tears.put("name", "Refresh Tears (Lubricant)");
        tears.put("target_eye", Medication.EYE_RIGHT);
        tears.put("schedule_type", Medication.TYPE_FIXED);
        tears.put("start_date", today);
        tears.put("end_date", DateUtils.addDays(today, 29));
        tears.put("total_days", 30);
        tears.put("frequency_per_day", 3);
        tears.put("start_minute", 540);
        tears.put("end_minute", 1260);
        tears.put("interval_minutes", 360);
        tears.put("dose_times_csv", "540,900,1260");
        tears.put("stagger_delay_minutes", 5);
        tears.put("cap_color_name", "White Cap");
        tears.put("cap_color_hex", "#E2E8F0");
        tears.put("is_active", 1);
        tears.put("created_at", System.currentTimeMillis() + 10);
        db.insert("medications", null, tears);
    }

    public synchronized long insertMedication(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = toContentValues(med);
        cv.put("created_at", System.currentTimeMillis());
        return db.insert("medications", null, cv);
    }

    public synchronized void updateMedication(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = toContentValues(med);
        db.update("medications", cv, "id = ?", new String[]{String.valueOf(med.getId())});
    }

    private ContentValues toContentValues(Medication med) {
        ContentValues cv = new ContentValues();
        cv.put("name", med.getName());
        cv.put("target_eye", med.getTargetEye());
        cv.put("schedule_type", med.getScheduleType());
        cv.put("start_date", med.getStartDate());
        cv.put("end_date", med.getEndDate());
        cv.put("total_days", med.getTotalDays());
        cv.put("frequency_per_day", med.getFrequencyPerDay());
        cv.put("start_minute", med.getStartMinute());
        cv.put("end_minute", med.getEndMinute());
        cv.put("interval_minutes", med.getIntervalMinutes());
        cv.put("dose_times_csv", med.getDoseTimesCsv());
        cv.put("weekly_taper_csv", med.getWeeklyTaperCsv());
        cv.put("weekly_intervals_csv", med.getWeeklyIntervalsCsv());
        cv.put("stagger_delay_minutes", med.getStaggerDelayMinutes());
        cv.put("cap_color_name", med.getCapColorName());
        cv.put("cap_color_hex", med.getCapColorHex());
        cv.put("is_active", med.isActive() ? 1 : 0);
        return cv;
    }

    public synchronized void deleteMedication(long medId) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete("medications", "id = ?", new String[]{String.valueOf(medId)});
        db.delete("daily_logs", "med_id = ?", new String[]{String.valueOf(medId)});
        db.delete("dose_time_overrides", "med_id = ?", new String[]{String.valueOf(medId)});
    }

    public synchronized void setDoseTimeOverride(long medId, String dateStr, int doseIndex, int customMinute) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("med_id", medId);
        cv.put("log_date", dateStr);
        cv.put("dose_index", doseIndex);
        cv.put("custom_minute", customMinute);
        db.insertWithOnConflict("dose_time_overrides", null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    private Integer getDoseTimeOverride(SQLiteDatabase db, long medId, String dateStr, int doseIndex) {
        Cursor c = db.rawQuery(
                "SELECT custom_minute FROM dose_time_overrides WHERE med_id = ? AND log_date = ? AND dose_index = ?",
                new String[]{String.valueOf(medId), dateStr, String.valueOf(doseIndex)}
        );
        Integer result = null;
        if (c != null && c.moveToFirst()) {
            result = c.getInt(0);
            c.close();
        }
        return result;
    }

    public synchronized List<Medication> getAllActiveMedications() {
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor c = db.rawQuery("SELECT * FROM medications WHERE is_active = 1 ORDER BY id DESC", null);
        if (c != null && c.moveToFirst()) {
            do {
                list.add(cursorToMedication(c));
            } while (c.moveToNext());
            c.close();
        }
        return list;
    }

    private Medication cursorToMedication(Cursor c) {
        Medication m = new Medication();
        m.setId(c.getLong(c.getColumnIndexOrThrow("id")));
        m.setName(c.getString(c.getColumnIndexOrThrow("name")));
        m.setTargetEye(c.getString(c.getColumnIndexOrThrow("target_eye")));
        m.setScheduleType(c.getString(c.getColumnIndexOrThrow("schedule_type")));
        m.setStartDate(c.getString(c.getColumnIndexOrThrow("start_date")));
        m.setEndDate(c.getString(c.getColumnIndexOrThrow("end_date")));
        m.setTotalDays(c.getInt(c.getColumnIndexOrThrow("total_days")));
        m.setFrequencyPerDay(c.getInt(c.getColumnIndexOrThrow("frequency_per_day")));
        m.setStartMinute(c.getInt(c.getColumnIndexOrThrow("start_minute")));
        int endIdx = c.getColumnIndex("end_minute");
        m.setEndMinute(endIdx >= 0 ? c.getInt(endIdx) : 1260);
        m.setIntervalMinutes(c.getInt(c.getColumnIndexOrThrow("interval_minutes")));
        m.setDoseTimesCsv(c.getString(c.getColumnIndexOrThrow("dose_times_csv")));
        m.setWeeklyTaperCsv(c.getString(c.getColumnIndexOrThrow("weekly_taper_csv")));
        int wIntIdx = c.getColumnIndex("weekly_intervals_csv");
        m.setWeeklyIntervalsCsv(wIntIdx >= 0 ? c.getString(wIntIdx) : "");
        m.setStaggerDelayMinutes(c.getInt(c.getColumnIndexOrThrow("stagger_delay_minutes")));
        m.setCapColorName(c.getString(c.getColumnIndexOrThrow("cap_color_name")));
        m.setCapColorHex(c.getString(c.getColumnIndexOrThrow("cap_color_hex")));
        m.setActive(c.getInt(c.getColumnIndexOrThrow("is_active")) == 1);
        return m;
    }

    public synchronized List<DailyReminderItem> getDailyScheduleForDate(String targetDate, String eyeFilter) {
        List<DailyReminderItem> results = new ArrayList<>();
        if (targetDate == null) targetDate = DateUtils.getTodayDateStr();

        SQLiteDatabase db = getReadableDatabase();

        StringBuilder query = new StringBuilder("SELECT * FROM medications WHERE is_active = 1 AND ? >= start_date AND ? <= end_date");
        List<String> argsList = new ArrayList<>();
        argsList.add(targetDate);
        argsList.add(targetDate);

        if (!TextUtils.isEmpty(eyeFilter) && !"ALL".equalsIgnoreCase(eyeFilter)) {
            query.append(" AND target_eye = ?");
            argsList.add(eyeFilter);
        }

        Cursor c = db.rawQuery(query.toString(), argsList.toArray(new String[0]));
        List<Medication> activeMeds = new ArrayList<>();
        if (c != null && c.moveToFirst()) {
            do {
                activeMeds.add(cursorToMedication(c));
            } while (c.moveToNext());
            c.close();
        }

        List<DailyReminderItem> rawDoses = new ArrayList<>();
        int nowMinute = (Calendar.getInstance().get(Calendar.HOUR_OF_DAY) * 60) +
                Calendar.getInstance().get(Calendar.MINUTE);
        String todayStr = DateUtils.getTodayDateStr();
        boolean isToday = targetDate.equals(todayStr);

        for (Medication med : activeMeds) {
            int dayProgress = DateUtils.getDayProgress(med.getStartDate(), targetDate);
            List<Integer> times = med.getEffectiveDoseTimesForDay(dayProgress);
            int weekNum = ((dayProgress - 1) / 7) + 1;
            String phaseText = Medication.TYPE_TAPER.equalsIgnoreCase(med.getScheduleType())
                    ? "Week " + weekNum + " Taper (" + times.size() + "x/day)"
                    : "Fixed (" + times.size() + "x/day)";

            for (int i = 0; i < times.size(); i++) {
                Integer overrideMin = getDoseTimeOverride(db, med.getId(), targetDate, i);
                int originalMin = (overrideMin != null) ? overrideMin : times.get(i);

                DailyReminderItem item = new DailyReminderItem();
                item.setMedId(med.getId());
                item.setMedName(med.getName());
                item.setEye(med.getTargetEye());
                item.setCapColorName(med.getCapColorName());
                item.setCapColorHex(med.getCapColorHex());
                item.setDoseIndex(i);
                item.setOriginalScheduledMinute(originalMin);
                item.setScheduledMinute(originalMin);
                item.setStaggerMinutes(med.getStaggerDelayMinutes());
                item.setDateStr(targetDate);
                item.setPhaseInfo(phaseText);
                item.setTotalDosesToday(times.size());
                item.setCurrentDayNumber(dayProgress);
                item.setTotalDays(med.getTotalDays());

                Cursor logCursor = db.rawQuery(
                        "SELECT status, taken_timestamp FROM daily_logs WHERE med_id = ? AND log_date = ? AND dose_index = ?",
                        new String[]{String.valueOf(med.getId()), targetDate, String.valueOf(i)}
                );
                if (logCursor != null && logCursor.moveToFirst()) {
                    item.setStatus(logCursor.getString(0));
                    item.setTakenTimestamp(logCursor.getLong(1));
                    logCursor.close();
                } else {
                    if (isToday) {
                        if (originalMin < (nowMinute - 30)) {
                            item.setStatus(DailyReminderItem.STATUS_MISSED);
                        } else {
                            item.setStatus(DailyReminderItem.STATUS_UPCOMING);
                        }
                    } else if (targetDate.compareTo(todayStr) < 0) {
                        item.setStatus(DailyReminderItem.STATUS_MISSED);
                    } else {
                        item.setStatus(DailyReminderItem.STATUS_UPCOMING);
                    }
                }
                rawDoses.add(item);
            }
        }

        Map<String, List<DailyReminderItem>> eyeGroups = new HashMap<>();
        for (DailyReminderItem item : rawDoses) {
            String eye = item.getEye();
            if (!eyeGroups.containsKey(eye)) {
                eyeGroups.put(eye, new ArrayList<>());
            }
            eyeGroups.get(eye).add(item);
        }

        for (Map.Entry<String, List<DailyReminderItem>> entry : eyeGroups.entrySet()) {
            List<DailyReminderItem> eyeList = entry.getValue();
            Collections.sort(eyeList, new Comparator<DailyReminderItem>() {
                @Override
                public int compare(DailyReminderItem o1, DailyReminderItem o2) {
                    int cmp = Integer.compare(o1.getOriginalScheduledMinute(), o2.getOriginalScheduledMinute());
                    if (cmp != 0) return cmp;
                    return Long.compare(o1.getMedId(), o2.getMedId());
                }
            });

            int lastAssignedMin = -999;
            for (DailyReminderItem item : eyeList) {
                int min = item.getOriginalScheduledMinute();
                int delay = Math.max(1, item.getStaggerMinutes());
                if (lastAssignedMin >= 0 && min < (lastAssignedMin + delay)) {
                    int shifted = (lastAssignedMin + delay) % 1440;
                    item.setStaggerMinutes(shifted - min);
                    item.setScheduledMinute(shifted);
                    item.setStaggered(true);
                    lastAssignedMin = shifted;
                } else {
                    item.setStaggered(false);
                    lastAssignedMin = min;
                }
                results.add(item);
            }
        }

        Collections.sort(results, new Comparator<DailyReminderItem>() {
            @Override
            public int compare(DailyReminderItem o1, DailyReminderItem o2) {
                int cmp = Integer.compare(o1.getScheduledMinute(), o2.getScheduledMinute());
                if (cmp != 0) return cmp;
                return o1.getEye().compareTo(o2.getEye());
            }
        });

        return results;
    }

    public synchronized void markDoseTaken(long medId, String dateStr, int doseIndex, int scheduledMinute, String eye) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("med_id", medId);
        cv.put("log_date", dateStr);
        cv.put("dose_index", doseIndex);
        cv.put("scheduled_minute", scheduledMinute);
        cv.put("status", DailyReminderItem.STATUS_TAKEN);
        cv.put("taken_timestamp", System.currentTimeMillis());
        cv.put("eye", eye);
        db.insertWithOnConflict("daily_logs", null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public synchronized void unmarkDoseTaken(long medId, String dateStr, int doseIndex) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete("daily_logs", "med_id = ? AND log_date = ? AND dose_index = ?",
                new String[]{String.valueOf(medId), dateStr, String.valueOf(doseIndex)});
    }
}
EOF

# 5. AlarmSoundService.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/AlarmSoundService.java
package com.example.eyedropreminder;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.media.AudioAttributes;
import android.media.Ringtone;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.IBinder;
import android.os.VibrationEffect;
import android.os.Vibrator;

import androidx.core.app.NotificationCompat;

public class AlarmSoundService extends Service {
    private static final String SERVICE_CHANNEL_ID = "eyedrop_foreground_service";
    private static Ringtone ringtone;
    private static Vibrator vibrator;

    public static void stopRinging(Context context) {
        try {
            if (ringtone != null && ringtone.isPlaying()) {
                ringtone.stop();
            }
        } catch (Exception ignored) {}

        try {
            if (vibrator != null) {
                vibrator.cancel();
            }
        } catch (Exception ignored) {}

        try {
            context.stopService(new Intent(context, AlarmSoundService.class));
        } catch (Exception ignored) {}
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        startForegroundNotification();

        try {
            if (ringtone != null && ringtone.isPlaying()) {
                ringtone.stop();
            }
            Uri alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (alarmUri == null) {
                alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE);
            }
            ringtone = RingtoneManager.getRingtone(getApplicationContext(), alarmUri);
            if (ringtone != null) {
                ringtone.setAudioAttributes(new AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build());
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    ringtone.setLooping(true);
                }
                ringtone.play();
            }

            vibrator = (Vibrator) getSystemService(Context.VIBRATOR_SERVICE);
            if (vibrator != null && vibrator.hasVibrator()) {
                long[] pattern = {0, 700, 300, 700, 1000};
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vibrator.vibrate(VibrationEffect.createWaveform(pattern, 0));
                } else {
                    vibrator.vibrate(pattern, 0);
                }
            }
        } catch (Exception ignored) {}

        return START_NOT_STICKY;
    }

    private void startForegroundNotification() {
        NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel ch = new NotificationChannel(
                    SERVICE_CHANNEL_ID,
                    "Active Eye Drop Alarm",
                    NotificationManager.IMPORTANCE_LOW
            );
            nm.createNotificationChannel(ch);
        }

        Intent stopIntent = new Intent(this, NotificationActionReceiver.class);
        stopIntent.setAction("ACTION_SILENCE");
        PendingIntent stopPi = PendingIntent.getBroadcast(this, 999999, stopIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        Notification notif = new NotificationCompat.Builder(this, SERVICE_CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_launcher_foreground)
                .setContentTitle("Eye Drop Alarm Ringing")
                .setContentText("Tap to silence alarm")
                .setContentIntent(stopPi)
                .setOngoing(true)
                .build();

        startForeground(888888, notif);
    }

    @Override
    public void onDestroy() {
        try {
            if (ringtone != null && ringtone.isPlaying()) ringtone.stop();
            if (vibrator != null) vibrator.cancel();
        } catch (Exception ignored) {}
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
EOF

# 6. AlarmReceiver.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/AlarmReceiver.java
package com.example.eyedropreminder;

import android.app.AlarmManager;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.media.AudioAttributes;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import android.os.PowerManager;

import androidx.core.app.NotificationCompat;
import androidx.core.content.ContextCompat;

import java.util.Calendar;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class AlarmReceiver extends BroadcastReceiver {
    public static final String ACTION_TRIGGER_ALARM = "com.example.eyedropreminder.ACTION_TRIGGER_ALARM";
    public static final String ACTION_CHECK_MISSED = "com.example.eyedropreminder.ACTION_CHECK_MISSED";
    public static final String ACTION_DOSE_UPDATED = "com.example.eyedropreminder.ACTION_DOSE_UPDATED";
    public static final String CHANNEL_ID = "eyedrop_alarm_channel_v6";
    public static final String EXTRA_MED_ID = "med_id";
    public static final String EXTRA_EYE = "target_eye";
    public static final String EXTRA_MED_NAME = "med_name";
    public static final String EXTRA_CAP_NAME = "cap_name";
    public static final String EXTRA_CAP_HEX = "cap_hex";
    public static final String EXTRA_DOSE_INDEX = "dose_index";
    public static final String EXTRA_SCHEDULED_MIN = "scheduled_minute";

    @Override
    public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        if (ACTION_CHECK_MISSED.equals(action)) {
            handleMissedDoseCheck(context, intent);
            return;
        }

        PowerManager pm = (PowerManager) context.getSystemService(Context.POWER_SERVICE);
        PowerManager.WakeLock wakeLock = null;
        if (pm != null) {
            wakeLock = pm.newWakeLock(
                    PowerManager.FULL_WAKE_LOCK | PowerManager.ACQUIRE_CAUSES_WAKEUP | PowerManager.ON_AFTER_RELEASE,
                    "EyeDrop:AlarmWakeLock"
            );
            wakeLock.acquire(60000);
        }

        long medId = intent.getLongExtra(EXTRA_MED_ID, 0);
        String eye = intent.getStringExtra(EXTRA_EYE);
        if (eye == null) eye = Medication.EYE_LEFT;
        String medName = intent.getStringExtra(EXTRA_MED_NAME);
        if (medName == null) medName = "Eye Drop";
        String capName = intent.getStringExtra(EXTRA_CAP_NAME);
        if (capName == null) capName = "";
        String capHex = intent.getStringExtra(EXTRA_CAP_HEX);
        if (capHex == null) capHex = "#EC4899";
        int doseIndex = intent.getIntExtra(EXTRA_DOSE_INDEX, 0);
        int scheduledMin = intent.getIntExtra(EXTRA_SCHEDULED_MIN, 0);

        int notifId = (Medication.EYE_LEFT.equalsIgnoreCase(eye) ? 100000 : 200000)
                + (int)((medId % 100) * 1000) + (doseIndex * 10) + (scheduledMin % 10);

        Intent fullScreenIntent = new Intent(context, AlarmActivity.class);
        fullScreenIntent.putExtra(EXTRA_MED_ID, medId);
        fullScreenIntent.putExtra(EXTRA_EYE, eye);
        fullScreenIntent.putExtra(EXTRA_MED_NAME, medName);
        fullScreenIntent.putExtra(EXTRA_CAP_NAME, capName);
        fullScreenIntent.putExtra(EXTRA_CAP_HEX, capHex);
        fullScreenIntent.putExtra(EXTRA_DOSE_INDEX, doseIndex);
        fullScreenIntent.putExtra(EXTRA_SCHEDULED_MIN, scheduledMin);
        fullScreenIntent.putExtra("NOTIF_ID", notifId);
        fullScreenIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);

        PendingIntent fullScreenPi = PendingIntent.getActivity(context, notifId, fullScreenIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm != null) {
            Uri soundUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                NotificationChannel channel = new NotificationChannel(
                        CHANNEL_ID,
                        "Eye Drop Critical Alarms",
                        NotificationManager.IMPORTANCE_HIGH
                );
                channel.setDescription("High-priority alarms for post-op cataract eye drops");
                channel.enableLights(true);
                channel.setLightColor(Color.parseColor("#EC4899"));
                channel.enableVibration(true);
                channel.setVibrationPattern(new long[]{0, 700, 300, 700, 1000});
                channel.setBypassDnd(true);
                if (soundUri != null) {
                    channel.setSound(soundUri, new AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build());
                }
                nm.createNotificationChannel(channel);
            }

            Intent takenIntent = new Intent(context, NotificationActionReceiver.class);
            takenIntent.setAction("ACTION_MARK_TAKEN");
            takenIntent.putExtra(EXTRA_MED_ID, medId);
            takenIntent.putExtra(EXTRA_EYE, eye);
            takenIntent.putExtra(EXTRA_DOSE_INDEX, doseIndex);
            takenIntent.putExtra(EXTRA_SCHEDULED_MIN, scheduledMin);
            takenIntent.putExtra("NOTIF_ID", notifId);
            PendingIntent takenPi = PendingIntent.getBroadcast(context, (notifId * 7) + 1, takenIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

            Intent silenceIntent = new Intent(context, NotificationActionReceiver.class);
            silenceIntent.setAction("ACTION_SILENCE");
            silenceIntent.putExtra("NOTIF_ID", notifId);
            PendingIntent silencePi = PendingIntent.getBroadcast(context, (notifId * 7) + 2, silenceIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

            boolean isLeft = Medication.EYE_LEFT.equalsIgnoreCase(eye);
            String eyeLabel = isLeft ? "👁 LEFT EYE (PINK)" : "👁 RIGHT EYE (GREEN)";
            int eyeColor = Color.parseColor(isLeft ? "#D81B60" : "#2E7D32");

            NotificationCompat.Builder builder = new NotificationCompat.Builder(context, CHANNEL_ID)
                    .setSmallIcon(R.drawable.ic_launcher_foreground)
                    .setContentTitle(eyeLabel + " • " + medName)
                    .setContentText((capName.isEmpty() ? "" : "[" + capName + "] ") + "Due at " + DateUtils.formatMinute(scheduledMin))
                    .setColor(eyeColor)
                    .setColorized(true)
                    .setPriority(NotificationCompat.PRIORITY_MAX)
                    .setCategory(NotificationCompat.CATEGORY_ALARM)
                    .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                    .setFullScreenIntent(fullScreenPi, true)
                    .setAutoCancel(true)
                    .setContentIntent(fullScreenPi)
                    .addAction(android.R.drawable.checkbox_on_background, "✓ MARK AS TAKEN", takenPi)
                    .addAction(android.R.drawable.ic_lock_silent_mode, "🔕 SILENCE", silencePi);

            nm.notify(notifId, builder.build());
        }

        try {
            Intent serviceIntent = new Intent(context, AlarmSoundService.class);
            ContextCompat.startForegroundService(context, serviceIntent);
        } catch (Exception ignored) {}

        try {
            context.startActivity(fullScreenIntent);
        } catch (Exception ignored) {}

        scheduleMissedDoseCheck(context, medId, eye, medName, doseIndex, scheduledMin);

        if (wakeLock != null && wakeLock.isHeld()) {
            wakeLock.release();
        }

        scheduleNextAlarms(context);
    }

    private void scheduleMissedDoseCheck(Context context, long medId, String eye, String medName, int doseIndex, int scheduledMin) {
        AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;

        Intent checkIntent = new Intent(context, AlarmReceiver.class);
        checkIntent.setAction(ACTION_CHECK_MISSED);
        checkIntent.putExtra(EXTRA_MED_ID, medId);
        checkIntent.putExtra(EXTRA_EYE, eye);
        checkIntent.putExtra(EXTRA_MED_NAME, medName);
        checkIntent.putExtra(EXTRA_DOSE_INDEX, doseIndex);
        checkIntent.putExtra(EXTRA_SCHEDULED_MIN, scheduledMin);

        int reqCode = 700000 + (int)((medId % 100) * 100) + doseIndex;
        PendingIntent pi = PendingIntent.getBroadcast(context, reqCode, checkIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        long triggerAt = System.currentTimeMillis() + (30 * 60 * 1000L);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi);
        } else {
            am.setExact(AlarmManager.RTC_WAKEUP, triggerAt, pi);
        }
    }

    private void handleMissedDoseCheck(Context context, Intent intent) {
        long medId = intent.getLongExtra(EXTRA_MED_ID, 0);
        String eye = intent.getStringExtra(EXTRA_EYE);
        String medName = intent.getStringExtra(EXTRA_MED_NAME);
        int doseIndex = intent.getIntExtra(EXTRA_DOSE_INDEX, 0);
        int scheduledMin = intent.getIntExtra(EXTRA_SCHEDULED_MIN, 0);

        DatabaseHelper db = DatabaseHelper.getInstance(context);
        String today = DateUtils.getTodayDateStr();
        List<DailyReminderItem> items = db.getDailyScheduleForDate(today, "ALL");

        boolean stillNotTaken = false;
        for (DailyReminderItem item : items) {
            if (item.getMedId() == medId && item.getDoseIndex() == doseIndex) {
                if (!DailyReminderItem.STATUS_TAKEN.equalsIgnoreCase(item.getStatus())) {
                    stillNotTaken = true;
                }
                break;
            }
        }

        if (!stillNotTaken) return;

        String eyeLabel = Medication.EYE_LEFT.equalsIgnoreCase(eye) ? "LEFT EYE" : "RIGHT EYE";
        String msg = "⚠️ Eye Drop Care Alert: " + medName + " (" + eyeLabel + ") scheduled for "
                + DateUtils.formatMinute(scheduledMin) + " was missed (30 mins overdue).";

        NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm != null) {
            Intent shareIntent = new Intent(Intent.ACTION_SEND);
            shareIntent.setType("text/plain");
            shareIntent.putExtra(Intent.EXTRA_TEXT, msg);
            Intent chooser = Intent.createChooser(shareIntent, "Send Missed Drop Report to Family");
            chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);

            PendingIntent sharePi = PendingIntent.getActivity(context, 800000 + doseIndex, chooser,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

            NotificationCompat.Builder b = new NotificationCompat.Builder(context, CHANNEL_ID)
                    .setSmallIcon(R.drawable.ic_launcher_foreground)
                    .setContentTitle("⚠️ Missed Drop: " + medName)
                    .setContentText("Tap to send report to family / caregiver")
                    .setPriority(NotificationCompat.PRIORITY_HIGH)
                    .setAutoCancel(true)
                    .setContentIntent(sharePi);

            nm.notify(850000 + doseIndex, b.build());
        }
    }

    public static void scheduleNextAlarms(Context context) {
        AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;

        DatabaseHelper db = DatabaseHelper.getInstance(context);
        String today = DateUtils.getTodayDateStr();
        List<DailyReminderItem> schedule = db.getDailyScheduleForDate(today, "ALL");

        long nowMillis = System.currentTimeMillis();
        Calendar cal = Calendar.getInstance();

        Map<Integer, Integer> minuteSlotCounter = new HashMap<>();

        for (DailyReminderItem item : schedule) {
            if (DailyReminderItem.STATUS_TAKEN.equalsIgnoreCase(item.getStatus())) {
                continue;
            }

            int schedMin = item.getScheduledMinute();
            int slotOffset = minuteSlotCounter.containsKey(schedMin) ? minuteSlotCounter.get(schedMin) : 0;
            minuteSlotCounter.put(schedMin, slotOffset + 1);

            cal.setTimeInMillis(nowMillis);
            cal.set(Calendar.HOUR_OF_DAY, schedMin / 60);
            cal.set(Calendar.MINUTE, schedMin % 60);
            cal.set(Calendar.SECOND, 0);
            cal.set(Calendar.MILLISECOND, 0);

            long triggerAt = cal.getTimeInMillis() + (slotOffset * 60 * 1000L);
            if (triggerAt > nowMillis) {
                Intent intent = new Intent(context, AlarmReceiver.class);
                intent.setAction(ACTION_TRIGGER_ALARM);
                intent.putExtra(EXTRA_MED_ID, item.getMedId());
                intent.putExtra(EXTRA_EYE, item.getEye());
                intent.putExtra(EXTRA_MED_NAME, item.getMedName());
                intent.putExtra(EXTRA_CAP_NAME, item.getCapColorName());
                intent.putExtra(EXTRA_CAP_HEX, item.getCapColorHex());
                intent.putExtra(EXTRA_DOSE_INDEX, item.getDoseIndex());
                intent.putExtra(EXTRA_SCHEDULED_MIN, item.getScheduledMinute());

                PendingIntent pi = PendingIntent.getBroadcast(context, item.getNotificationId(), intent,
                        PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

                Intent showIntent = new Intent(context, MainActivity.class);
                PendingIntent showPi = PendingIntent.getActivity(context, 0, showIntent,
                        PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

                am.setAlarmClock(new AlarmManager.AlarmClockInfo(triggerAt, showPi), pi);
            }
        }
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
    @Override
    public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        int notifId = intent.getIntExtra("NOTIF_ID", 0);

        AlarmSoundService.stopRinging(context);

        if (notifId > 0) {
            NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm != null) nm.cancel(notifId);
        }

        if ("ACTION_MARK_TAKEN".equals(action)) {
            long medId = intent.getLongExtra(AlarmReceiver.EXTRA_MED_ID, 0);
            String eye = intent.getStringExtra(AlarmReceiver.EXTRA_EYE);
            int doseIndex = intent.getIntExtra(AlarmReceiver.EXTRA_DOSE_INDEX, 0);
            int scheduledMin = intent.getIntExtra(AlarmReceiver.EXTRA_SCHEDULED_MIN, 0);

            if (medId > 0) {
                DatabaseHelper db = DatabaseHelper.getInstance(context);
                db.markDoseTaken(medId, DateUtils.getTodayDateStr(), doseIndex, scheduledMin, eye);
                AlarmReceiver.scheduleNextAlarms(context);

                Intent updateIntent = new Intent(AlarmReceiver.ACTION_DOSE_UPDATED);
                updateIntent.setPackage(context.getPackageName());
                updateIntent.putExtra(AlarmReceiver.EXTRA_EYE, eye);
                updateIntent.putExtra(AlarmReceiver.EXTRA_MED_ID, medId);
                context.sendBroadcast(updateIntent);
            }
        }
    }
}
EOF

# 8. BootReceiver.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/BootReceiver.java
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class BootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        AlarmReceiver.scheduleNextAlarms(context);
    }
}
EOF

echo "Data models, Database and Alarms setup successfully."