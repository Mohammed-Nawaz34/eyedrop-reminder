#!/usr/bin/env bash
set -euo pipefail

echo "========================================================"
echo " Setting up Eye Drop Reminder - Part 2: Data & Alarms"
echo "========================================================"

mkdir -p app/src/main/java/com/example/eyedropreminder

# ------------------------------------------------------------------------------
# 1. DateUtils.java
# ------------------------------------------------------------------------------
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DateUtils.java
package com.example.eyedropreminder;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class DateUtils {
    public static final String DATE_FORMAT = "yyyy-MM-dd";

    public static String getTodayDateStr() {
        SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
        return sdf.format(new Date());
    }

    public static String getTodayDateString() {
        return getTodayDateStr();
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
        } catch (ParseException e) {
            return new Date();
        }
    }

    public static String addDaysToDate(String dateStr, int days) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            Date date = sdf.parse(dateStr);
            Calendar cal = Calendar.getInstance();
            if (date != null) cal.setTime(date);
            cal.add(Calendar.DAY_OF_YEAR, days);
            return sdf.format(cal.getTime());
        } catch (Exception e) {
            return dateStr;
        }
    }

    public static int getDaysDifference(String startDateStr, String endDateStr) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            Date start = sdf.parse(startDateStr);
            Date end = sdf.parse(endDateStr);
            if (start == null || end == null) return 1;
            long diffMillis = end.getTime() - start.getTime();
            int diffDays = (int) (diffMillis / (1000 * 60 * 60 * 24));
            return Math.max(1, diffDays + 1);
        } catch (Exception e) {
            return 1;
        }
    }

    public static boolean isDateInRange(String targetDate, String startDate, String endDate) {
        if (targetDate == null || startDate == null || endDate == null) return false;
        return targetDate.compareTo(startDate) >= 0 && targetDate.compareTo(endDate) <= 0;
    }

    public static String formatMinute(int minuteOfDay) {
        int m = minuteOfDay % 1440;
        if (m < 0) m += 1440;
        int hours = m / 60;
        int minutes = m % 60;
        String amPm = (hours >= 12) ? "PM" : "AM";
        int displayHours = hours % 12;
        if (displayHours == 0) displayHours = 12;
        return String.format(Locale.US, "%02d:%02d %s", displayHours, minutes, amPm);
    }

    public static String getFormattedTime(int minuteOfDay) {
        return formatMinute(minuteOfDay);
    }

    public static String getFormattedTime(String timeStr) {
        return timeStr != null ? timeStr : "";
    }

    public static String getDisplayDate(String dateStr) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            Date date = sdf.parse(dateStr);
            SimpleDateFormat outSdf = new SimpleDateFormat("EEE, dd MMM yyyy", Locale.US);
            return (date != null) ? outSdf.format(date) : dateStr;
        } catch (Exception e) {
            return dateStr;
        }
    }

    public static String getShortDisplayDate(String dateStr) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DATE_FORMAT, Locale.US);
            Date date = sdf.parse(dateStr);
            SimpleDateFormat outSdf = new SimpleDateFormat("dd MMM", Locale.US);
            return (date != null) ? outSdf.format(date) : dateStr;
        } catch (Exception e) {
            return dateStr;
        }
    }

    public static int getCurrentMinuteOfDay() {
        Calendar cal = Calendar.getInstance();
        return (cal.get(Calendar.HOUR_OF_DAY) * 60) + cal.get(Calendar.MINUTE);
    }

    public static List<Integer> generateStandardDoseTimes(int dropsPerDay, int startMinute, int intervalMinutes) {
        List<Integer> list = new ArrayList<>();
        for (int i = 0; i < dropsPerDay; i++) {
            list.add(startMinute + (i * intervalMinutes));
        }
        return list;
    }

    public static List<Integer> generateStandardDoseTimes(int dropsPerDay) {
        return Medication.generateStandardDoseTimes(dropsPerDay);
    }
}
EOF

# ------------------------------------------------------------------------------
# 2. MedPhase.java
# ------------------------------------------------------------------------------
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/MedPhase.java
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.List;

public class MedPhase {
    private long id;
    private long medId;
    private int phaseNumber;
    private String startDate;
    private String endDate;
    private int dropsPerDay;
    private int durationDays;
    private List<Integer> doseMinutes = new ArrayList<>();

    public MedPhase() {}

    public MedPhase(int phaseNumber, String startDate, String endDate, int dropsPerDay, int durationDays, List<Integer> doseMinutes) {
        this.phaseNumber = phaseNumber;
        this.startDate = startDate;
        this.endDate = endDate;
        this.dropsPerDay = dropsPerDay;
        this.durationDays = durationDays;
        if (doseMinutes != null) this.doseMinutes = new ArrayList<>(doseMinutes);
    }

    public MedPhase(int phaseNumber, String startDate, int dropsPerDay, int durationDays, List<Integer> doseMinutes) {
        this.phaseNumber = phaseNumber;
        this.startDate = startDate;
        this.dropsPerDay = dropsPerDay;
        this.durationDays = durationDays;
        this.endDate = DateUtils.addDaysToDate(startDate, Math.max(0, durationDays - 1));
        if (doseMinutes != null) this.doseMinutes = new ArrayList<>(doseMinutes);
    }

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public long getMedId() { return medId; }
    public void setMedId(long medId) { this.medId = medId; }

    public int getPhaseNumber() { return phaseNumber; }
    public void setPhaseNumber(int phaseNumber) { this.phaseNumber = phaseNumber; }

    public String getStartDate() { return startDate; }
    public void setStartDate(String startDate) { 
        this.startDate = startDate; 
        if (this.durationDays > 0) {
            this.endDate = DateUtils.addDaysToDate(startDate, Math.max(0, durationDays - 1));
        }
    }

    public String getEndDate() { return endDate; }
    public void setEndDate(String endDate) { this.endDate = endDate; }

    public int getDropsPerDay() { return dropsPerDay; }
    public void setDropsPerDay(int dropsPerDay) { this.dropsPerDay = dropsPerDay; }

    public int getDurationDays() { return durationDays; }
    public void setDurationDays(int durationDays) { 
        this.durationDays = durationDays; 
        if (this.startDate != null) {
            this.endDate = DateUtils.addDaysToDate(this.startDate, Math.max(0, durationDays - 1));
        }
    }

    public List<Integer> getDoseMinutes() { return doseMinutes; }
    public List<Integer> getDoseMinutesList() { return doseMinutes; }
    public void setDoseMinutes(List<Integer> doseMinutes) { this.doseMinutes = doseMinutes; }
    public void setDoseMinutesList(List<Integer> doseMinutes) { this.doseMinutes = doseMinutes; }

    public String getDoseMinutesCsv() {
        if (doseMinutes == null || doseMinutes.isEmpty()) return "";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < doseMinutes.size(); i++) {
            sb.append(doseMinutes.get(i));
            if (i < doseMinutes.size() - 1) sb.append(",");
        }
        return sb.toString();
    }

    public void setDoseMinutesFromCsv(String csv) {
        this.doseMinutes = new ArrayList<>();
        if (csv == null || csv.trim().isEmpty()) return;
        String[] parts = csv.split(",");
        for (String p : parts) {
            try {
                this.doseMinutes.add(Integer.parseInt(p.trim()));
            } catch (NumberFormatException ignored) {}
        }
    }

    public String getFormattedTimesSummary() {
        if (doseMinutes == null || doseMinutes.isEmpty()) return "No times configured";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < doseMinutes.size(); i++) {
            sb.append(DateUtils.formatMinute(doseMinutes.get(i)));
            if (i < doseMinutes.size() - 1) sb.append(", ");
        }
        return sb.toString();
    }

    public String getPhaseName() {
        return "Phase " + phaseNumber + " (" + dropsPerDay + "x/day, " + durationDays + "d)";
    }

    public String getPhaseDescription() {
        return dropsPerDay + " drops/day • " + durationDays + " days (" + DateUtils.getShortDisplayDate(startDate) + " – " + DateUtils.getShortDisplayDate(endDate) + ")";
    }
}
EOF

# ------------------------------------------------------------------------------
# 3. Medication.java
# ------------------------------------------------------------------------------
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/Medication.java
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;

public class Medication {
    private long id;
    private String name;
    private String targetEye; // "LEFT" or "RIGHT"
    private boolean isTapering;
    private String instructions = "";
    private List<MedPhase> phases = new ArrayList<>();

    public Medication() {}

    public Medication(long id, String name, String targetEye, boolean isTapering) {
        this.id = id;
        this.name = name;
        this.targetEye = targetEye;
        this.isTapering = isTapering;
    }

    public Medication(long id, String name, String targetEye, boolean isTapering, String instructions) {
        this.id = id;
        this.name = name;
        this.targetEye = targetEye;
        this.isTapering = isTapering;
        this.instructions = instructions;
    }

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getTargetEye() { return targetEye; }
    public void setTargetEye(String targetEye) { this.targetEye = targetEye; }

    public String getEye() { return targetEye != null ? targetEye : "LEFT"; }
    public void setEye(String eye) { this.targetEye = eye; }

    public boolean isTapering() { return isTapering; }
    public void setTapering(boolean tapering) { isTapering = tapering; }

    public String getInstructions() { return instructions; }
    public void setInstructions(String instructions) { this.instructions = instructions; }

    public List<MedPhase> getPhases() { return phases; }
    public void setPhases(List<MedPhase> phases) { this.phases = phases; }

    public void addPhase(MedPhase phase) {
        if (this.phases == null) this.phases = new ArrayList<>();
        this.phases.add(phase);
    }

    public MedPhase getFixedPhase() {
        if (phases != null && !phases.isEmpty()) {
            return phases.get(0);
        }
        return null;
    }

    public MedPhase getActivePhaseForDate(String dateStr) {
        if (phases == null || phases.isEmpty()) return null;
        for (MedPhase phase : phases) {
            if (DateUtils.isDateInRange(dateStr, phase.getStartDate(), phase.getEndDate())) {
                return phase;
            }
        }
        return null;
    }

    public String getStartDate() {
        if (phases == null || phases.isEmpty()) return DateUtils.getTodayDateStr();
        return phases.get(0).getStartDate();
    }

    public String getEndDate() {
        if (phases == null || phases.isEmpty()) return DateUtils.getTodayDateStr();
        return phases.get(phases.size() - 1).getEndDate();
    }

    public int getTotalDurationDays() {
        if (phases == null || phases.isEmpty()) return 0;
        int total = 0;
        for (MedPhase p : phases) {
            total += p.getDurationDays();
        }
        return total;
    }

    public String getDropsPerDaySummary() {
        if (phases == null || phases.isEmpty()) return "Not scheduled";
        if (!isTapering && phases.size() == 1) {
            MedPhase p = phases.get(0);
            return p.getDropsPerDay() + " drops/day • " + p.getDurationDays() + " days total";
        }
        return "Tapering schedule • " + phases.size() + " phases (" + getTotalDurationDays() + " days total)";
    }

    public static List<Integer> generateStandardDoseTimes(int dropsPerDay) {
        List<Integer> list = new ArrayList<>();
        switch (dropsPerDay) {
            case 1:
                list.add(8 * 60);
                break;
            case 2:
                list.addAll(Arrays.asList(8 * 60, 20 * 60));
                break;
            case 3:
                list.addAll(Arrays.asList(8 * 60, 14 * 60, 20 * 60));
                break;
            case 4:
                list.addAll(Arrays.asList(8 * 60, 12 * 60, 16 * 60, 20 * 60));
                break;
            case 5:
                list.addAll(Arrays.asList(8 * 60, 11 * 60, 14 * 60, 17 * 60, 20 * 60));
                break;
            case 6:
                list.addAll(Arrays.asList(8 * 60, 10 * 60 + 24, 12 * 60 + 48, 15 * 60 + 12, 17 * 60 + 36, 20 * 60));
                break;
            default:
                int interval = Math.max(60, (12 * 60) / Math.max(1, dropsPerDay - 1));
                for (int i = 0; i < dropsPerDay; i++) {
                    list.add((8 * 60) + (i * interval));
                }
                break;
        }
        return list;
    }

    public static List<Integer> generateStandardDoseTimes(int dropsPerDay, int startMinute, int intervalMinutes) {
        return DateUtils.generateStandardDoseTimes(dropsPerDay, startMinute, intervalMinutes);
    }
}
EOF

# ------------------------------------------------------------------------------
# 4. DailyReminderItem.java
# ------------------------------------------------------------------------------
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DailyReminderItem.java
package com.example.eyedropreminder;

public class DailyReminderItem implements Comparable<DailyReminderItem> {
    public static final String STATUS_TAKEN = "TAKEN";
    public static final String STATUS_MISSED = "MISSED";
    public static final String STATUS_UPCOMING = "UPCOMING";

    private long medId;
    private long phaseId;
    private String medName = "";
    private String targetEye = "LEFT";
    private String dateStr = "";
    private int scheduledMinute;
    private int staggeredMinute;
    private int doseIndex = 1;
    private int totalDosesToday = 1;
    private int dayNumber = 1;
    private int totalDays = 14;
    private boolean isTaken;
    private String takenTimestamp = "";
    private String phaseDescription = "";
    private int staggerDelayMinutes;

    public DailyReminderItem() {}

    public long getMedId() { return medId; }
    public void setMedId(long medId) { this.medId = medId; }

    public long getPhaseId() { return phaseId; }
    public void setPhaseId(long phaseId) { this.phaseId = phaseId; }

    public String getMedName() { return medName != null ? medName : ""; }
    public void setMedName(String medName) { this.medName = medName; }

    public String getTargetEye() { return targetEye != null ? targetEye : "LEFT"; }
    public void setTargetEye(String targetEye) { this.targetEye = targetEye; }

    public String getEye() { return getTargetEye(); }
    public void setEye(String eye) { setTargetEye(eye); }

    public String getDateStr() { return dateStr != null ? dateStr : ""; }
    public void setDateStr(String dateStr) { this.dateStr = dateStr; }

    public int getScheduledMinute() { return scheduledMinute; }
    public void setScheduledMinute(int scheduledMinute) { this.scheduledMinute = scheduledMinute; }

    public int getStaggeredMinute() { return staggeredMinute; }
    public void setStaggeredMinute(int staggeredMinute) { this.staggeredMinute = staggeredMinute; }

    public int getDoseIndex() { return doseIndex; }
    public void setDoseIndex(int doseIndex) { this.doseIndex = doseIndex; }

    public int getTotalDosesToday() { return totalDosesToday; }
    public void setTotalDosesToday(int totalDosesToday) { this.totalDosesToday = totalDosesToday; }

    public int getDayNumber() { return dayNumber; }
    public void setDayNumber(int dayNumber) { this.dayNumber = dayNumber; }

    public int getTotalDays() { return totalDays; }
    public void setTotalDays(int totalDays) { this.totalDays = totalDays; }

    public boolean isTaken() { return isTaken; }
    public void setTaken(boolean taken) { isTaken = taken; }

    public String getTakenTimestamp() { return takenTimestamp != null ? takenTimestamp : ""; }
    public void setTakenTimestamp(String ts) { this.takenTimestamp = ts; }
    public void setTakenTimestamp(long ts) { this.takenTimestamp = String.valueOf(ts); }
    public long getTakenTimestampMillis() {
        try { return Long.parseLong(takenTimestamp); } catch (Exception e) { return 0; }
    }

    public String getPhaseDescription() { return phaseDescription != null ? phaseDescription : ""; }
    public void setPhaseDescription(String phaseDescription) { this.phaseDescription = phaseDescription; }

    public int getStaggerDelayMinutes() { return staggerDelayMinutes; }
    public void setStaggerDelayMinutes(int staggerDelayMinutes) { this.staggerDelayMinutes = staggerDelayMinutes; }

    public boolean isStaggered() {
        return staggeredMinute != scheduledMinute;
    }

    public String getFormattedTime() {
        return DateUtils.formatMinute(scheduledMinute);
    }

    public String getFormattedStaggeredTime() {
        return DateUtils.formatMinute(staggeredMinute);
    }

    public String getStatus(int currentMinute) {
        if (isTaken) return STATUS_TAKEN;
        if (currentMinute > staggeredMinute + 45) return STATUS_MISSED;
        return STATUS_UPCOMING;
    }

    public String getStatus() {
        return getStatus(DateUtils.getCurrentMinuteOfDay());
    }

    public int getNotificationId() {
        int eyePrefix = "LEFT".equalsIgnoreCase(targetEye) ? 100000 : 200000;
        int mId = (int) (medId % 100);
        int minuteCode = (staggeredMinute % 1440) * 10;
        int dIndex = doseIndex % 10;
        return eyePrefix + (mId * 1000) + minuteCode + dIndex;
    }

    @Override
    public int compareTo(DailyReminderItem o) {
        if (this.staggeredMinute != o.staggeredMinute) {
            return Integer.compare(this.staggeredMinute, o.staggeredMinute);
        }
        return Long.compare(this.medId, o.medId);
    }
}
EOF

# ------------------------------------------------------------------------------
# 5. DatabaseHelper.java
# ------------------------------------------------------------------------------
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DatabaseHelper.java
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

    public static final String TABLE_MEDICATIONS = "medications";
    public static final String COL_MED_ID = "id";
    public static final String COL_MED_NAME = "name";
    public static final String COL_MED_EYE = "target_eye";
    public static final String COL_MED_IS_TAPERING = "is_tapering";
    public static final String COL_MED_INSTRUCTIONS = "instructions";

    public static final String TABLE_PHASES = "med_phases";
    public static final String COL_PHASE_ID = "id";
    public static final String COL_PHASE_MED_ID = "med_id";
    public static final String COL_PHASE_NUMBER = "phase_number";
    public static final String COL_PHASE_START_DATE = "start_date";
    public static final String COL_PHASE_END_DATE = "end_date";
    public static final String COL_PHASE_DROPS_DAY = "drops_per_day";
    public static final String COL_PHASE_DURATION = "duration_days";
    public static final String COL_PHASE_DOSE_MINUTES = "dose_minutes";

    public static final String TABLE_DAILY_LOGS = "daily_logs";
    public static final String COL_LOG_ID = "id";
    public static final String COL_LOG_MED_ID = "med_id";
    public static final String COL_LOG_DATE = "date_str";
    public static final String COL_LOG_DOSE_INDEX = "dose_index";
    public static final String COL_LOG_SCHEDULED_MINUTE = "scheduled_minute";
    public static final String COL_LOG_TIMESTAMP = "taken_timestamp";

    public static final String TABLE_SETTINGS = "app_settings";
    public static final String COL_SETTING_KEY = "setting_key";
    public static final String COL_SETTING_VAL = "setting_val";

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
        db.execSQL("CREATE TABLE " + TABLE_MEDICATIONS + " (" +
                COL_MED_ID + " INTEGER PRIMARY KEY AUTOINCREMENT, " +
                COL_MED_NAME + " TEXT NOT NULL, " +
                COL_MED_EYE + " TEXT NOT NULL, " +
                COL_MED_IS_TAPERING + " INTEGER NOT NULL DEFAULT 0, " +
                COL_MED_INSTRUCTIONS + " TEXT)");

        db.execSQL("CREATE TABLE " + TABLE_PHASES + " (" +
                COL_PHASE_ID + " INTEGER PRIMARY KEY AUTOINCREMENT, " +
                COL_PHASE_MED_ID + " INTEGER NOT NULL, " +
                COL_PHASE_NUMBER + " INTEGER NOT NULL, " +
                COL_PHASE_START_DATE + " TEXT NOT NULL, " +
                COL_PHASE_END_DATE + " TEXT NOT NULL, " +
                COL_PHASE_DROPS_DAY + " INTEGER NOT NULL, " +
                COL_PHASE_DURATION + " INTEGER NOT NULL, " +
                COL_PHASE_DOSE_MINUTES + " TEXT NOT NULL, " +
                "FOREIGN KEY(" + COL_PHASE_MED_ID + ") REFERENCES " + TABLE_MEDICATIONS + "(" + COL_MED_ID + ") ON DELETE CASCADE)");

        db.execSQL("CREATE TABLE " + TABLE_DAILY_LOGS + " (" +
                COL_LOG_ID + " INTEGER PRIMARY KEY AUTOINCREMENT, " +
                COL_LOG_MED_ID + " INTEGER NOT NULL, " +
                COL_LOG_DATE + " TEXT NOT NULL, " +
                COL_LOG_DOSE_INDEX + " INTEGER NOT NULL, " +
                COL_LOG_SCHEDULED_MINUTE + " INTEGER NOT NULL, " +
                COL_LOG_TIMESTAMP + " INTEGER NOT NULL, " +
                "UNIQUE(" + COL_LOG_MED_ID + ", " + COL_LOG_DATE + ", " + COL_LOG_DOSE_INDEX + ", " + COL_LOG_SCHEDULED_MINUTE + "))");

        db.execSQL("CREATE TABLE " + TABLE_SETTINGS + " (" +
                COL_SETTING_KEY + " TEXT PRIMARY KEY, " +
                COL_SETTING_VAL + " TEXT NOT NULL)");

        ContentValues cv = new ContentValues();
        cv.put(COL_SETTING_KEY, "stagger_delay_minutes");
        cv.put(COL_SETTING_VAL, "5");
        db.insert(TABLE_SETTINGS, null, cv);
    }

    @Override
    public void onUpgrade(SQLiteDatabase db, int oldVersion, int newVersion) {
        db.execSQL("DROP TABLE IF EXISTS " + TABLE_DAILY_LOGS);
        db.execSQL("DROP TABLE IF EXISTS " + TABLE_PHASES);
        db.execSQL("DROP TABLE IF EXISTS " + TABLE_MEDICATIONS);
        db.execSQL("DROP TABLE IF EXISTS " + TABLE_SETTINGS);
        onCreate(db);
    }

    public int getStaggerDelayMinutes() {
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.query(TABLE_SETTINGS, new String[]{COL_SETTING_VAL},
                COL_SETTING_KEY + "=?", new String[]{"stagger_delay_minutes"},
                null, null, null);
        int val = 5;
        if (cursor != null && cursor.moveToFirst()) {
            val = cursor.getInt(0);
            cursor.close();
        }
        return val <= 0 ? 5 : val;
    }

    public void setStaggerDelayMinutes(int minutes) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put(COL_SETTING_KEY, "stagger_delay_minutes");
        cv.put(COL_SETTING_VAL, String.valueOf(minutes));
        db.insertWithOnConflict(TABLE_SETTINGS, null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public long insertMedication(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        db.beginTransaction();
        try {
            ContentValues cv = new ContentValues();
            cv.put(COL_MED_NAME, med.getName());
            cv.put(COL_MED_EYE, med.getTargetEye());
            cv.put(COL_MED_IS_TAPERING, med.isTapering() ? 1 : 0);
            cv.put(COL_MED_INSTRUCTIONS, med.getInstructions());

            long medId = db.insert(TABLE_MEDICATIONS, null, cv);
            if (medId != -1 && med.getPhases() != null) {
                for (MedPhase phase : med.getPhases()) {
                    ContentValues pCv = new ContentValues();
                    pCv.put(COL_PHASE_MED_ID, medId);
                    pCv.put(COL_PHASE_NUMBER, phase.getPhaseNumber());
                    pCv.put(COL_PHASE_START_DATE, phase.getStartDate());
                    pCv.put(COL_PHASE_END_DATE, phase.getEndDate());
                    pCv.put(COL_PHASE_DROPS_DAY, phase.getDropsPerDay());
                    pCv.put(COL_PHASE_DURATION, phase.getDurationDays());
                    pCv.put(COL_PHASE_DOSE_MINUTES, phase.getDoseMinutesCsv());
                    db.insert(TABLE_PHASES, null, pCv);
                }
            }
            db.setTransactionSuccessful();
            return medId;
        } finally {
            db.endTransaction();
        }
    }

    public boolean updateMedication(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        db.beginTransaction();
        try {
            ContentValues cv = new ContentValues();
            cv.put(COL_MED_NAME, med.getName());
            cv.put(COL_MED_EYE, med.getTargetEye());
            cv.put(COL_MED_IS_TAPERING, med.isTapering() ? 1 : 0);
            cv.put(COL_MED_INSTRUCTIONS, med.getInstructions());

            db.update(TABLE_MEDICATIONS, cv, COL_MED_ID + "=?", new String[]{String.valueOf(med.getId())});
            db.delete(TABLE_PHASES, COL_PHASE_MED_ID + "=?", new String[]{String.valueOf(med.getId())});

            if (med.getPhases() != null) {
                for (MedPhase phase : med.getPhases()) {
                    ContentValues pCv = new ContentValues();
                    pCv.put(COL_PHASE_MED_ID, med.getId());
                    pCv.put(COL_PHASE_NUMBER, phase.getPhaseNumber());
                    pCv.put(COL_PHASE_START_DATE, phase.getStartDate());
                    pCv.put(COL_PHASE_END_DATE, phase.getEndDate());
                    pCv.put(COL_PHASE_DROPS_DAY, phase.getDropsPerDay());
                    pCv.put(COL_PHASE_DURATION, phase.getDurationDays());
                    pCv.put(COL_PHASE_DOSE_MINUTES, phase.getDoseMinutesCsv());
                    db.insert(TABLE_PHASES, null, pCv);
                }
            }
            db.setTransactionSuccessful();
            return true;
        } finally {
            db.endTransaction();
        }
    }

    public boolean deleteMedication(long medId) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete(TABLE_PHASES, COL_PHASE_MED_ID + "=?", new String[]{String.valueOf(medId)});
        db.delete(TABLE_DAILY_LOGS, COL_LOG_MED_ID + "=?", new String[]{String.valueOf(medId)});
        int count = db.delete(TABLE_MEDICATIONS, COL_MED_ID + "=?", new String[]{String.valueOf(medId)});
        return count > 0;
    }

    public List<Medication> getAllMedications() {
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.query(TABLE_MEDICATIONS, null, null, null, null, null, COL_MED_ID + " ASC");
        if (cursor != null && cursor.moveToFirst()) {
            do {
                Medication med = new Medication();
                med.setId(cursor.getLong(cursor.getColumnIndexOrThrow(COL_MED_ID)));
                med.setName(cursor.getString(cursor.getColumnIndexOrThrow(COL_MED_NAME)));
                med.setTargetEye(cursor.getString(cursor.getColumnIndexOrThrow(COL_MED_EYE)));
                med.setTapering(cursor.getInt(cursor.getColumnIndexOrThrow(COL_MED_IS_TAPERING)) == 1);
                med.setInstructions(cursor.getString(cursor.getColumnIndexOrThrow(COL_MED_INSTRUCTIONS)));
                med.setPhases(getPhasesForMedication(med.getId()));
                list.add(med);
            } while (cursor.moveToNext());
            cursor.close();
        }
        return list;
    }

    public List<Medication> getMedicationsForEye(String eye) {
        if (eye == null || "ALL".equalsIgnoreCase(eye)) {
            return getAllMedications();
        }
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.query(TABLE_MEDICATIONS, null, COL_MED_EYE + "=?",
                new String[]{eye}, null, null, COL_MED_ID + " ASC");
        if (cursor != null && cursor.moveToFirst()) {
            do {
                Medication med = new Medication();
                med.setId(cursor.getLong(cursor.getColumnIndexOrThrow(COL_MED_ID)));
                med.setName(cursor.getString(cursor.getColumnIndexOrThrow(COL_MED_NAME)));
                med.setTargetEye(cursor.getString(cursor.getColumnIndexOrThrow(COL_MED_EYE)));
                med.setTapering(cursor.getInt(cursor.getColumnIndexOrThrow(COL_MED_IS_TAPERING)) == 1);
                med.setInstructions(cursor.getString(cursor.getColumnIndexOrThrow(COL_MED_INSTRUCTIONS)));
                med.setPhases(getPhasesForMedication(med.getId()));
                list.add(med);
            } while (cursor.moveToNext());
            cursor.close();
        }
        return list;
    }

    public Medication getMedicationById(long medId) {
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.query(TABLE_MEDICATIONS, null, COL_MED_ID + "=?",
                new String[]{String.valueOf(medId)}, null, null, null);
        if (cursor != null && cursor.moveToFirst()) {
            Medication med = new Medication();
            med.setId(cursor.getLong(cursor.getColumnIndexOrThrow(COL_MED_ID)));
            med.setName(cursor.getString(cursor.getColumnIndexOrThrow(COL_MED_NAME)));
            med.setTargetEye(cursor.getString(cursor.getColumnIndexOrThrow(COL_MED_EYE)));
            med.setTapering(cursor.getInt(cursor.getColumnIndexOrThrow(COL_MED_IS_TAPERING)) == 1);
            med.setInstructions(cursor.getString(cursor.getColumnIndexOrThrow(COL_MED_INSTRUCTIONS)));
            cursor.close();
            med.setPhases(getPhasesForMedication(medId));
            return med;
        }
        if (cursor != null) cursor.close();
        return null;
    }

    public List<MedPhase> getPhasesForMedication(long medId) {
        List<MedPhase> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.query(TABLE_PHASES, null, COL_PHASE_MED_ID + "=?",
                new String[]{String.valueOf(medId)}, null, null, COL_PHASE_NUMBER + " ASC");
        if (cursor != null && cursor.moveToFirst()) {
            do {
                MedPhase p = new MedPhase();
                p.setId(cursor.getLong(cursor.getColumnIndexOrThrow(COL_PHASE_ID)));
                p.setMedId(cursor.getLong(cursor.getColumnIndexOrThrow(COL_PHASE_MED_ID)));
                p.setPhaseNumber(cursor.getInt(cursor.getColumnIndexOrThrow(COL_PHASE_NUMBER)));
                p.setStartDate(cursor.getString(cursor.getColumnIndexOrThrow(COL_PHASE_START_DATE)));
                p.setEndDate(cursor.getString(cursor.getColumnIndexOrThrow(COL_PHASE_END_DATE)));
                p.setDropsPerDay(cursor.getInt(cursor.getColumnIndexOrThrow(COL_PHASE_DROPS_DAY)));
                p.setDurationDays(cursor.getInt(cursor.getColumnIndexOrThrow(COL_PHASE_DURATION)));
                p.setDoseMinutesFromCsv(cursor.getString(cursor.getColumnIndexOrThrow(COL_PHASE_DOSE_MINUTES)));
                list.add(p);
            } while (cursor.moveToNext());
            cursor.close();
        }
        return list;
    }

    public void markDoseTaken(long medId, String dateStr, int doseIndex, int scheduledMinute, long timestamp) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put(COL_LOG_MED_ID, medId);
        cv.put(COL_LOG_DATE, dateStr);
        cv.put(COL_LOG_DOSE_INDEX, doseIndex);
        cv.put(COL_LOG_SCHEDULED_MINUTE, scheduledMinute);
        cv.put(COL_LOG_TIMESTAMP, timestamp > 0 ? timestamp : System.currentTimeMillis());
        db.insertWithOnConflict(TABLE_DAILY_LOGS, null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public void markDoseTaken(long medId, String dateStr, int doseIndex, int scheduledMinute) {
        markDoseTaken(medId, dateStr, doseIndex, scheduledMinute, System.currentTimeMillis());
    }

    public void markDoseTaken(long medId, String eye, String dateStr, int scheduledMinute, int doseIndex, String timestampStr) {
        long ts = System.currentTimeMillis();
        try {
            ts = Long.parseLong(timestampStr);
        } catch (Exception ignored) {}
        markDoseTaken(medId, dateStr, doseIndex, scheduledMinute, ts);
    }

    public void markDoseTaken(long medId, String eye, String dateStr, int scheduledMinute, int doseIndex) {
        markDoseTaken(medId, dateStr, doseIndex, scheduledMinute, System.currentTimeMillis());
    }

    public void unmarkDoseTaken(long medId, String dateStr, int doseIndex, int scheduledMinute) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete(TABLE_DAILY_LOGS,
                COL_LOG_MED_ID + "=? AND " + COL_LOG_DATE + "=? AND " + COL_LOG_DOSE_INDEX + "=? AND " + COL_LOG_SCHEDULED_MINUTE + "=?",
                new String[]{String.valueOf(medId), dateStr, String.valueOf(doseIndex), String.valueOf(scheduledMinute)});
    }

    public void unmarkDoseTaken(long medId, String eye, String dateStr, int scheduledMinute, int doseIndex) {
        unmarkDoseTaken(medId, dateStr, doseIndex, scheduledMinute);
    }

    public boolean isDoseTaken(long medId, String dateStr, int doseIndex, int scheduledMinute) {
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.query(TABLE_DAILY_LOGS, new String[]{COL_LOG_ID},
                COL_LOG_MED_ID + "=? AND " + COL_LOG_DATE + "=? AND " + COL_LOG_DOSE_INDEX + "=? AND " + COL_LOG_SCHEDULED_MINUTE + "=?",
                new String[]{String.valueOf(medId), dateStr, String.valueOf(doseIndex), String.valueOf(scheduledMinute)},
                null, null, null);
        boolean taken = (cursor != null && cursor.moveToFirst());
        if (cursor != null) cursor.close();
        return taken;
    }

    public long getDoseTakenTimestamp(long medId, String dateStr, int doseIndex, int scheduledMinute) {
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.query(TABLE_DAILY_LOGS, new String[]{COL_LOG_TIMESTAMP},
                COL_LOG_MED_ID + "=? AND " + COL_LOG_DATE + "=? AND " + COL_LOG_DOSE_INDEX + "=? AND " + COL_LOG_SCHEDULED_MINUTE + "=?",
                new String[]{String.valueOf(medId), dateStr, String.valueOf(doseIndex), String.valueOf(scheduledMinute)},
                null, null, null);
        long ts = 0;
        if (cursor != null && cursor.moveToFirst()) {
            ts = cursor.getLong(0);
            cursor.close();
        }
        return ts;
    }

    public List<DailyReminderItem> getTodayTimelineItems(String eyeFilter) {
        String today = DateUtils.getTodayDateStr();
        List<Medication> allMeds = getAllMedications();
        List<DailyReminderItem> items = new ArrayList<>();
        int staggerDelay = getStaggerDelayMinutes();

        for (Medication med : allMeds) {
            if (eyeFilter != null && !"ALL".equalsIgnoreCase(eyeFilter) && !eyeFilter.equalsIgnoreCase(med.getTargetEye())) {
                continue;
            }
            MedPhase activePhase = med.getActivePhaseForDate(today);
            if (activePhase == null) continue;

            int dayNumber = DateUtils.getDaysDifference(activePhase.getStartDate(), today);
            int totalDays = activePhase.getDurationDays();
            List<Integer> times = activePhase.getDoseMinutes();
            int totalDoses = times.size();

            for (int i = 0; i < times.size(); i++) {
                int doseMinute = times.get(i);
                DailyReminderItem item = new DailyReminderItem();
                item.setMedId(med.getId());
                item.setPhaseId(activePhase.getId());
                item.setMedName(med.getName());
                item.setTargetEye(med.getTargetEye());
                item.setDateStr(today);
                item.setScheduledMinute(doseMinute);
                item.setStaggeredMinute(doseMinute);
                item.setDoseIndex(i + 1);
                item.setTotalDosesToday(totalDoses);
                item.setDayNumber(dayNumber);
                item.setTotalDays(totalDays);
                item.setPhaseDescription(activePhase.getPhaseDescription());
                item.setStaggerDelayMinutes(0);

                long ts = getDoseTakenTimestamp(med.getId(), today, i + 1, doseMinute);
                if (ts > 0) {
                    item.setTaken(true);
                    item.setTakenTimestamp(ts);
                } else {
                    item.setTaken(false);
                }
                items.add(item);
            }
        }

        Map<String, Map<Integer, Integer>> eyeMinuteCounts = new HashMap<>();
        for (DailyReminderItem item : items) {
            String eye = item.getTargetEye();
            if (!eyeMinuteCounts.containsKey(eye)) {
                eyeMinuteCounts.put(eye, new HashMap<Integer, Integer>());
            }
            Map<Integer, Integer> minMap = eyeMinuteCounts.get(eye);
            int scheduled = item.getScheduledMinute();
            int count = minMap.containsKey(scheduled) ? minMap.get(scheduled) : 0;
            if (count > 0) {
                int offset = count * staggerDelay;
                item.setStaggeredMinute(scheduled + offset);
                item.setStaggerDelayMinutes(offset);
            }
            minMap.put(scheduled, count + 1);
        }

        Collections.sort(items);
        return items;
    }

    public List<DailyReminderItem> getDailyScheduleForEye(String eye, String dateStr) {
        return getTodayTimelineItems(eye);
    }

    public List<DailyReminderItem> getDailyScheduleForEye(String eye) {
        return getTodayTimelineItems(eye);
    }

    public DailyReminderItem getNextDueDose(String eyeFilter) {
        List<DailyReminderItem> items = getTodayTimelineItems(eyeFilter);
        int currentMinute = DateUtils.getCurrentMinuteOfDay();

        for (DailyReminderItem item : items) {
            if (!item.isTaken() && item.getStaggeredMinute() >= currentMinute) {
                return item;
            }
        }
        for (DailyReminderItem item : items) {
            if (!item.isTaken()) {
                return item;
            }
        }
        return null;
    }

    public void rescheduleAllAlarms(Context context) {
        AlarmReceiver.rescheduleAllAlarms(context);
    }
}
EOF

# ------------------------------------------------------------------------------
# 6. AlarmSoundService.java
# ------------------------------------------------------------------------------
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/AlarmSoundService.java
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
    public static final String ACTION_START_RINGING = "com.example.eyedropreminder.ACTION_START_RINGING";
    public static final String ACTION_STOP_RINGING = "com.example.eyedropreminder.ACTION_STOP_RINGING";
    public static final String EXTRA_MED_NAME = "extra_med_name";
    public static final String EXTRA_EYE = "extra_eye";
    public static final String EXTRA_TARGET_EYE = "extra_eye";
    public static final String EXTRA_NOTIF_ID = "extra_notif_id";

    private MediaPlayer mediaPlayer;
    private Vibrator vibrator;
    private PowerManager.WakeLock wakeLock;

    public static void startRinging(Context context, String medName, String eye, int notifId) {
        Intent intent = new Intent(context, AlarmSoundService.class);
        intent.setAction(ACTION_START_RINGING);
        intent.putExtra(EXTRA_MED_NAME, medName);
        intent.putExtra(EXTRA_EYE, eye);
        intent.putExtra(EXTRA_NOTIF_ID, notifId);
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
    public void onCreate() {
        super.onCreate();
        PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
        if (pm != null) {
            wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "EyeDropReminder:AlarmSoundWakeLock");
            wakeLock.acquire(120 * 1000L);
        }
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent != null && ACTION_STOP_RINGING.equals(intent.getAction())) {
            stopAudioAndVibrate();
            stopForeground(true);
            stopSelf();
            return START_NOT_STICKY;
        }

        String medName = (intent != null && intent.hasExtra(EXTRA_MED_NAME)) ? intent.getStringExtra(EXTRA_MED_NAME) : "Eye Drop";
        String eye = (intent != null && intent.hasExtra(EXTRA_EYE)) ? intent.getStringExtra(EXTRA_EYE) : "EYE";
        int notifId = (intent != null) ? intent.getIntExtra(EXTRA_NOTIF_ID, 999999) : 999999;

        startForeground(notifId, buildServiceNotification(medName, eye));
        playAlarmAudioAndVibrate();

        return START_NOT_STICKY;
    }

    private void playAlarmAudioAndVibrate() {
        try {
            Uri alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (alarmUri == null) {
                alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
            }
            if (mediaPlayer == null) {
                mediaPlayer = new MediaPlayer();
                mediaPlayer.setDataSource(this, alarmUri);
                AudioAttributes attr = new AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_ALARM)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build();
                mediaPlayer.setAudioAttributes(attr);
                mediaPlayer.setAudioStreamType(AudioManager.STREAM_ALARM);
                mediaPlayer.setLooping(true);
                mediaPlayer.prepare();
                mediaPlayer.start();
            }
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

    private void stopAudioAndVibrate() {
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
        }
    }

    private Notification buildServiceNotification(String medName, String eye) {
        String channelId = "eyedrop_alarm_service_channel";
        NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && nm != null) {
            NotificationChannel chan = new NotificationChannel(channelId, "Alarm Ringing Audio", NotificationManager.IMPORTANCE_HIGH);
            chan.setSound(null, null);
            chan.enableVibration(false);
            nm.createNotificationChannel(chan);
        }
        return new NotificationCompat.Builder(this, channelId)
                .setSmallIcon(R.drawable.ic_launcher)
                .setContentTitle("👁 Eye Drop Alarm Ringing")
                .setContentText("Dose due for " + eye + ": " + medName)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setOngoing(true)
                .build();
    }

    @Override
    public void onDestroy() {
        stopAudioAndVibrate();
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
EOF

# ------------------------------------------------------------------------------
# 7. AlarmReceiver.java
# ------------------------------------------------------------------------------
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
import android.os.Build;
import androidx.core.app.NotificationCompat;

import java.util.Calendar;
import java.util.List;

public class AlarmReceiver extends BroadcastReceiver {
    public static final String ACTION_FIRE_ALARM = "com.example.eyedropreminder.ACTION_FIRE_ALARM";
    public static final String EXTRA_MED_ID = "med_id";
    public static final String EXTRA_MED_NAME = "med_name";
    public static final String EXTRA_TARGET_EYE = "target_eye";
    public static final String EXTRA_EYE = "target_eye";
    public static final String EXTRA_DOSE_INDEX = "dose_index";
    public static final String EXTRA_TOTAL_DOSES = "total_doses";
    public static final String EXTRA_SCHEDULED_MINUTE = "scheduled_minute";
    public static final String EXTRA_STAGGERED_MINUTE = "staggered_minute";
    public static final String EXTRA_DATE_STR = "date_str";
    public static final String EXTRA_NOTIF_ID = "notif_id";

    public static final String CHANNEL_ID = "eyedrop_urgent_alarms";

    @Override
    public void onReceive(Context context, Intent intent) {
        if (intent == null || !ACTION_FIRE_ALARM.equals(intent.getAction())) return;

        long medId = intent.getLongExtra(EXTRA_MED_ID, 0);
        String medName = intent.getStringExtra(EXTRA_MED_NAME);
        String eye = intent.getStringExtra(EXTRA_TARGET_EYE);
        int doseIndex = intent.getIntExtra(EXTRA_DOSE_INDEX, 1);
        int totalDoses = intent.getIntExtra(EXTRA_TOTAL_DOSES, 1);
        int scheduledMinute = intent.getIntExtra(EXTRA_SCHEDULED_MINUTE, 0);
        int staggeredMinute = intent.getIntExtra(EXTRA_STAGGERED_MINUTE, 0);
        String dateStr = intent.getStringExtra(EXTRA_DATE_STR);
        int notifId = intent.getIntExtra(EXTRA_NOTIF_ID, 100000);

        DatabaseHelper db = DatabaseHelper.getInstance(context);
        if (db.isDoseTaken(medId, dateStr, doseIndex, scheduledMinute)) {
            return;
        }

        createNotificationChannel(context);

        Intent openAppIntent = new Intent(context, MainActivity.class);
        openAppIntent.setAction("ACTION_VIEW_DROP_" + notifId);
        openAppIntent.putExtra("NAV_EYE", eye);
        openAppIntent.putExtra("CANCEL_NOTIF_ID", notifId);
        openAppIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent openAppPi = PendingIntent.getActivity(
                context, notifId, openAppIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
        );

        Intent markTakenIntent = new Intent(context, NotificationActionReceiver.class);
        markTakenIntent.setAction(NotificationActionReceiver.ACTION_MARK_TAKEN);
        markTakenIntent.putExtra(EXTRA_MED_ID, medId);
        markTakenIntent.putExtra(EXTRA_DATE_STR, dateStr);
        markTakenIntent.putExtra(EXTRA_DOSE_INDEX, doseIndex);
        markTakenIntent.putExtra(EXTRA_SCHEDULED_MINUTE, scheduledMinute);
        markTakenIntent.putExtra(EXTRA_NOTIF_ID, notifId);
        PendingIntent markTakenPi = PendingIntent.getBroadcast(
                context, (notifId * 7) + 1, markTakenIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
        );

        Intent silenceIntent = new Intent(context, NotificationActionReceiver.class);
        silenceIntent.setAction(NotificationActionReceiver.ACTION_SILENCE);
        silenceIntent.putExtra(EXTRA_NOTIF_ID, notifId);
        PendingIntent silencePi = PendingIntent.getBroadcast(
                context, (notifId * 7) + 2, silenceIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
        );

        Intent dismissIntent = new Intent(context, NotificationActionReceiver.class);
        dismissIntent.setAction(NotificationActionReceiver.ACTION_DISMISS);
        dismissIntent.putExtra(EXTRA_NOTIF_ID, notifId);
        PendingIntent dismissPi = PendingIntent.getBroadcast(
                context, (notifId * 7) + 3, dismissIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
        );

        boolean isLeft = "LEFT".equalsIgnoreCase(eye);
        int eyeColor = isLeft ? Color.parseColor("#D81B60") : Color.parseColor("#2E7D32");
        String eyeText = isLeft ? "👁 LEFT EYE" : "👁 RIGHT EYE";

        String title = "Dose Due for " + eyeText + ": " + medName;
        String content = "Dose " + doseIndex + " of " + totalDoses + " (" + DateUtils.formatMinute(staggeredMinute) + ")";

        NotificationCompat.Builder builder = new NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_launcher)
                .setContentTitle(title)
                .setContentText(content)
                .setStyle(new NotificationCompat.BigTextStyle().bigText(
                        "Time to instill your drop in " + eyeText + ".\n" +
                        "• Medicine: " + medName + "\n" +
                        "• Dose: " + doseIndex + " of " + totalDoses + "\n" +
                        "• Scheduled: " + DateUtils.formatMinute(staggeredMinute)
                ))
                .setColor(eyeColor)
                .setColorized(true)
                .setContentIntent(openAppPi)
                .setDeleteIntent(dismissPi)
                .setAutoCancel(true)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .addAction(R.drawable.ic_launcher, "✓ MARK AS TAKEN", markTakenPi)
                .addAction(R.drawable.ic_launcher, "🔕 SILENCE", silencePi);

        NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (nm != null) {
            nm.notify(notifId, builder.build());
        }

        AlarmSoundService.startRinging(context, medName, eyeText, notifId);
        rescheduleAllAlarms(context);
    }

    public static void rescheduleAllAlarms(Context context) {
        DatabaseHelper db = DatabaseHelper.getInstance(context);
        List<DailyReminderItem> items = db.getTodayTimelineItems("ALL");

        AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;

        for (DailyReminderItem item : items) {
            if (item.isTaken()) continue;

            Calendar cal = Calendar.getInstance();
            cal.set(Calendar.HOUR_OF_DAY, item.getStaggeredMinute() / 60);
            cal.set(Calendar.MINUTE, item.getStaggeredMinute() % 60);
            cal.set(Calendar.SECOND, 0);
            cal.set(Calendar.MILLISECOND, 0);

            long triggerAt = cal.getTimeInMillis();
            if (triggerAt <= System.currentTimeMillis() - (2 * 60 * 1000L)) {
                continue;
            }

            Intent intent = new Intent(context, AlarmReceiver.class);
            intent.setAction(ACTION_FIRE_ALARM);
            intent.putExtra(EXTRA_MED_ID, item.getMedId());
            intent.putExtra(EXTRA_MED_NAME, item.getMedName());
            intent.putExtra(EXTRA_TARGET_EYE, item.getTargetEye());
            intent.putExtra(EXTRA_DOSE_INDEX, item.getDoseIndex());
            intent.putExtra(EXTRA_TOTAL_DOSES, item.getTotalDosesToday());
            intent.putExtra(EXTRA_SCHEDULED_MINUTE, item.getScheduledMinute());
            intent.putExtra(EXTRA_STAGGERED_MINUTE, item.getStaggeredMinute());
            intent.putExtra(EXTRA_DATE_STR, item.getDateStr());
            intent.putExtra(EXTRA_NOTIF_ID, item.getNotificationId());

            PendingIntent pi = PendingIntent.getBroadcast(
                    context, item.getNotificationId(), intent,
                    PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
            );

            Intent showIntent = new Intent(context, MainActivity.class);
            PendingIntent showPi = PendingIntent.getActivity(
                    context, item.getNotificationId() + 500000, showIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M ? PendingIntent.FLAG_IMMUTABLE : 0)
            );

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                am.setAlarmClock(new AlarmManager.AlarmClockInfo(triggerAt, showPi), pi);
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi);
            } else {
                am.setExact(AlarmManager.RTC_WAKEUP, triggerAt, pi);
            }
        }
    }

    private void createNotificationChannel(Context context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm != null) {
                NotificationChannel chan = new NotificationChannel(
                        CHANNEL_ID,
                        "Urgent Eye Drop Alarms",
                        NotificationManager.IMPORTANCE_HIGH
                );
                chan.setDescription("Rings high-priority alarms for scheduled eye drops");
                chan.enableLights(true);
                chan.setLightColor(Color.MAGENTA);
                chan.enableVibration(true);
                chan.setVibrationPattern(new long[]{0, 600, 300, 600, 1000});
                chan.setBypassDnd(true);
                nm.createNotificationChannel(chan);
            }
        }
    }
}
EOF

# ------------------------------------------------------------------------------
# 8. NotificationActionReceiver.java
# ------------------------------------------------------------------------------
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
        if (intent == null || intent.getAction() == null) return;

        int notifId = intent.getIntExtra(AlarmReceiver.EXTRA_NOTIF_ID, 0);
        AlarmSoundService.stopRinging(context);

        if (ACTION_MARK_TAKEN.equals(intent.getAction())) {
            long medId = intent.getLongExtra(AlarmReceiver.EXTRA_MED_ID, 0);
            String dateStr = intent.getStringExtra(AlarmReceiver.EXTRA_DATE_STR);
            int doseIndex = intent.getIntExtra(AlarmReceiver.EXTRA_DOSE_INDEX, 1);
            int scheduledMinute = intent.getIntExtra(AlarmReceiver.EXTRA_SCHEDULED_MINUTE, 0);

            if (medId > 0 && dateStr != null) {
                DatabaseHelper.getInstance(context).markDoseTaken(medId, dateStr, doseIndex, scheduledMinute, System.currentTimeMillis());
            }

            NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm != null && notifId > 0) {
                nm.cancel(notifId);
            }
            AlarmReceiver.rescheduleAllAlarms(context);

        } else if (ACTION_DISMISS.equals(intent.getAction()) || ACTION_SILENCE.equals(intent.getAction())) {
            if (ACTION_DISMISS.equals(intent.getAction())) {
                NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
                if (nm != null && notifId > 0) {
                    nm.cancel(notifId);
                }
            }
        }
    }
}
EOF

# ------------------------------------------------------------------------------
# 9. BootReceiver.java
# ------------------------------------------------------------------------------
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/BootReceiver.java
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class BootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        if (intent != null) {
            String action = intent.getAction();
            if (Intent.ACTION_BOOT_COMPLETED.equals(action) ||
                Intent.ACTION_MY_PACKAGE_REPLACED.equals(action) ||
                Intent.ACTION_TIME_CHANGED.equals(action) ||
                Intent.ACTION_TIMEZONE_CHANGED.equals(action)) {
                
                AlarmReceiver.rescheduleAllAlarms(context);
            }
        }
    }
}
EOF

echo "========================================================"
echo " Part 2 Setup Complete! Data Models & Alarms Created.  "
echo "========================================================"
exit 0
```

4. Click **Commit changes...** and commit to `main`.

---

### Step 2: Update `.github/workflows/setup_ui_main.sh`

1. Open `.github/workflows/setup_ui_main.sh` in GitHub.
2. Click the **Pencil icon** (Edit this file).
3. Select everything (`Ctrl + A`) and replace it with:

```bash
#!/usr/bin/env bash
set -euo pipefail

echo "========================================================"
echo " Setting up Eye Drop Reminder - Part 3: UI & MainActivity"
echo "========================================================"

mkdir -p app/src/main/res/layout
mkdir -p app/src/main/java/com/example/eyedropreminder

# ------------------------------------------------------------------------------
# 1. activity_main.xml (1-Page Unified Vertical Scroll Layout)
# ------------------------------------------------------------------------------
cat << 'EOF' > app/src/main/res/layout/activity_main.xml
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/root_layout"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:orientation="vertical"
    android:background="#121212">

    <!-- Header App Bar -->
    <LinearLayout
        android:id="@+id/app_bar"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="horizontal"
        android:paddingStart="16dp"
        android:paddingEnd="16dp"
        android:paddingTop="12dp"
        android:paddingBottom="12dp"
        android:gravity="center_vertical"
        android:background="#1E1E1E">

        <LinearLayout
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:orientation="vertical">

            <TextView
                android:id="@+id/app_title"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="👁 Eye Drop Reminder"
                android:textSize="20sp"
                android:textStyle="bold"
                android:textColor="#FFFFFF" />

            <TextView
                android:id="@+id/app_subtitle"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="Cataract Recovery Schedule"
                android:textSize="12sp"
                android:textColor="#94A3B8" />
        </LinearLayout>

        <Button
            android:id="@+id/btn_settings_stagger"
            android:layout_width="wrap_content"
            android:layout_height="38dp"
            android:text="⏱ Anti-Washout"
            android:textSize="12sp"
            android:textStyle="bold"
            android:textColor="#FFFFFF"
            android:background="#262626"
            android:paddingStart="12dp"
            android:paddingEnd="12dp" />

        <Button
            android:id="@+id/btn_add_medication_top"
            android:layout_width="wrap_content"
            android:layout_height="38dp"
            android:layout_marginStart="8dp"
            android:text="+ Add Drop"
            android:textSize="12sp"
            android:textStyle="bold"
            android:textColor="#FFFFFF"
            android:background="#1565C0"
            android:paddingStart="12dp"
            android:paddingEnd="12dp" />
    </LinearLayout>

    <!-- Filter Bar (ALL, LEFT EYE, RIGHT EYE) -->
    <LinearLayout
        android:id="@+id/filter_bar"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="horizontal"
        android:paddingStart="12dp"
        android:paddingEnd="12dp"
        android:paddingTop="10dp"
        android:paddingBottom="10dp"
        android:background="#181818">

        <Button
            android:id="@+id/btn_filter_all"
            android:layout_width="0dp"
            android:layout_height="44dp"
            android:layout_weight="1"
            android:layout_marginEnd="4dp"
            android:text="ALL DOSES"
            android:textSize="13sp"
            android:textStyle="bold"
            android:textColor="#FFFFFF"
            android:background="#1565C0" />

        <Button
            android:id="@+id/btn_filter_left"
            android:layout_width="0dp"
            android:layout_height="44dp"
            android:layout_weight="1"
            android:layout_marginStart="4dp"
            android:layout_marginEnd="4dp"
            android:text="👁 LEFT EYE"
            android:textSize="13sp"
            android:textStyle="bold"
            android:textColor="#FFFFFF"
            android:background="#332228" />

        <Button
            android:id="@+id/btn_filter_right"
            android:layout_width="0dp"
            android:layout_height="44dp"
            android:layout_weight="1"
            android:layout_marginStart="4dp"
            android:text="👁 RIGHT EYE"
            android:textSize="13sp"
            android:textStyle="bold"
            android:textColor="#FFFFFF"
            android:background="#1B2E21" />
    </LinearLayout>

    <!-- Scrollable Unified Dashboard -->
    <ScrollView
        android:layout_width="match_parent"
        android:layout_height="match_parent"
        android:fillViewport="true">

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical"
            android:padding="12dp">

            <!-- Next Dose Due Hero Banner Container -->
            <LinearLayout
                android:id="@+id/container_hero_next_dose"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:layout_marginBottom="16dp" />

            <!-- Today's Schedule Timeline Section -->
            <TextView
                android:id="@+id/tv_timeline_header"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="TODAY'S SCHEDULE"
                android:textSize="14sp"
                android:textStyle="bold"
                android:textColor="#94A3B8"
                android:layout_marginStart="4dp"
                android:layout_marginBottom="8dp" />

            <LinearLayout
                android:id="@+id/container_timeline"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:layout_marginBottom="24dp" />

            <!-- Active Medications Section -->
            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="horizontal"
                android:gravity="center_vertical"
                android:layout_marginBottom="8dp">

                <TextView
                    android:id="@+id/tv_meds_header"
                    android:layout_width="0dp"
                    android:layout_height="wrap_content"
                    android:layout_weight="1"
                    android:text="ACTIVE MEDICATIONS"
                    android:textSize="14sp"
                    android:textStyle="bold"
                    android:textColor="#94A3B8"
                    android:layout_marginStart="4dp" />

                <TextView
                    android:id="@+id/tv_meds_count"
                    android:layout_width="wrap_content"
                    android:layout_height="wrap_content"
                    android:text="0 drops active"
                    android:textSize="12sp"
                    android:textColor="#64748B"
                    android:layout_marginEnd="4dp" />
            </LinearLayout>

            <LinearLayout
                android:id="@+id/container_active_meds"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:layout_marginBottom="32dp" />

        </LinearLayout>
    </ScrollView>
</LinearLayout>
EOF

# ------------------------------------------------------------------------------
# 2. MainActivity.java
# ------------------------------------------------------------------------------
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/MainActivity.java
package com.example.eyedropreminder;

import android.Manifest;
import android.app.AlertDialog;
import android.app.DatePickerDialog;
import android.app.TimePickerDialog;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.res.Configuration;
import android.graphics.Color;
import android.graphics.drawable.GradientDrawable;
import android.os.Build;
import android.os.Bundle;
import android.text.TextUtils;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.NonNull;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.List;
import java.util.Locale;

public class MainActivity extends AppCompatActivity {
    private static final int REQ_POST_NOTIF = 101;
    public static final String COLOR_LEFT_EYE = "#D81B60";
    public static final String COLOR_RIGHT_EYE = "#2E7D32";

    private DatabaseHelper db;
    private DatabaseHelper dbHelper;
    private String currentEyeFilter = "ALL";

    private LinearLayout rootLayout;
    private LinearLayout appBar;
    private TextView appTitle;
    private TextView appSubtitle;
    private Button btnSettingsStagger;
    private Button btnAddMedicationTop;

    private Button btnFilterAll;
    private Button btnFilterLeft;
    private Button btnFilterRight;

    private LinearLayout containerHeroNextDose;
    private LinearLayout containerTimeline;
    private LinearLayout containerActiveMeds;
    private TextView tvTimelineHeader;
    private TextView tvMedsHeader;
    private TextView tvMedsCount;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        db = DatabaseHelper.getInstance(this);
        dbHelper = db;

        initViews();
        setupListeners();
        requestNotificationPermission();

        handleIncomingIntent(getIntent());
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        handleIncomingIntent(intent);
    }

    private void handleIncomingIntent(Intent intent) {
        if (intent != null) {
            String eye = null;
            if (intent.hasExtra("NAV_EYE")) {
                eye = intent.getStringExtra("NAV_EYE");
            } else if (intent.hasExtra(AlarmReceiver.EXTRA_EYE)) {
                eye = intent.getStringExtra(AlarmReceiver.EXTRA_EYE);
            }
            if (eye != null && ("LEFT".equalsIgnoreCase(eye) || "RIGHT".equalsIgnoreCase(eye))) {
                currentEyeFilter = eye.toUpperCase(Locale.US);
            }
        }
    }

    @Override
    protected void onResume() {
        super.onResume();
        AlarmSoundService.stopRinging(this);
        refreshAllUI();
    }

    private void initViews() {
        rootLayout = findViewById(R.id.root_layout);
        appBar = findViewById(R.id.app_bar);
        appTitle = findViewById(R.id.app_title);
        appSubtitle = findViewById(R.id.app_subtitle);
        btnSettingsStagger = findViewById(R.id.btn_settings_stagger);
        btnAddMedicationTop = findViewById(R.id.btn_add_medication_top);

        btnFilterAll = findViewById(R.id.btn_filter_all);
        btnFilterLeft = findViewById(R.id.btn_filter_left);
        btnFilterRight = findViewById(R.id.btn_filter_right);

        containerHeroNextDose = findViewById(R.id.container_hero_next_dose);
        containerTimeline = findViewById(R.id.container_timeline);
        containerActiveMeds = findViewById(R.id.container_active_meds);
        tvTimelineHeader = findViewById(R.id.tv_timeline_header);
        tvMedsHeader = findViewById(R.id.tv_meds_header);
        tvMedsCount = findViewById(R.id.tv_meds_count);
    }

    private void setupListeners() {
        btnFilterAll.setOnClickListener(v -> {
            currentEyeFilter = "ALL";
            refreshAllUI();
        });
        btnFilterLeft.setOnClickListener(v -> {
            currentEyeFilter = "LEFT";
            refreshAllUI();
        });
        btnFilterRight.setOnClickListener(v -> {
            currentEyeFilter = "RIGHT";
            refreshAllUI();
        });

        btnAddMedicationTop.setOnClickListener(v -> showAddEditMedicationDialog(null));
        btnSettingsStagger.setOnClickListener(v -> showStaggerSettingsDialog());
    }

    private boolean isDark() {
        int nightModeFlags = getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK;
        return nightModeFlags == Configuration.UI_MODE_NIGHT_YES;
    }

    private void refreshAllUI() {
        updateThemeSurfaces();
        updateFilterBarButtons();
        populateHeroCard();
        populateTimeline();
        populateActiveMeds();
    }

    private void updateThemeSurfaces() {
        boolean dark = isDark();
        rootLayout.setBackgroundColor(dark ? Color.parseColor("#121212") : Color.parseColor("#F1F5F9"));
        appBar.setBackgroundColor(dark ? Color.parseColor("#1E1E1E") : Color.parseColor("#FFFFFF"));
        appTitle.setTextColor(dark ? Color.parseColor("#FFFFFF") : Color.parseColor("#0F172A"));
        appSubtitle.setTextColor(dark ? Color.parseColor("#94A3B8") : Color.parseColor("#64748B"));
        tvTimelineHeader.setTextColor(dark ? Color.parseColor("#94A3B8") : Color.parseColor("#475569"));
        tvMedsHeader.setTextColor(dark ? Color.parseColor("#94A3B8") : Color.parseColor("#475569"));
    }

    private void updateFilterBarButtons() {
        boolean dark = isDark();
        if ("ALL".equals(currentEyeFilter)) {
            setBtnStyle(btnFilterAll, Color.parseColor("#1565C0"), Color.WHITE, 2.5f, Color.parseColor("#64B5F6"));
        } else {
            setBtnStyle(btnFilterAll, dark ? Color.parseColor("#1E293B") : Color.parseColor("#E2E8F0"),
                    dark ? Color.parseColor("#94A3B8") : Color.parseColor("#475569"), 1f, dark ? Color.parseColor("#334155") : Color.parseColor("#CBD5E1"));
        }

        if ("LEFT".equals(currentEyeFilter)) {
            setBtnStyle(btnFilterLeft, Color.parseColor(COLOR_LEFT_EYE), Color.WHITE, 2.5f, Color.parseColor("#F48FB1"));
        } else {
            setBtnStyle(btnFilterLeft, dark ? Color.parseColor("#2E1A22") : Color.parseColor("#FCE4EC"),
                    dark ? Color.parseColor("#F48FB1") : Color.parseColor("#AD1457"), 1f, dark ? Color.parseColor("#4A2231") : Color.parseColor("#F8BBD0"));
        }

        if ("RIGHT".equals(currentEyeFilter)) {
            setBtnStyle(btnFilterRight, Color.parseColor(COLOR_RIGHT_EYE), Color.WHITE, 2.5f, Color.parseColor("#81C784"));
        } else {
            setBtnStyle(btnFilterRight, dark ? Color.parseColor("#17291B") : Color.parseColor("#E8F5E9"),
                    dark ? Color.parseColor("#81C784") : Color.parseColor("#1B5E20"), 1f, dark ? Color.parseColor("#25422B") : Color.parseColor("#C8E6C9"));
        }
    }

    private void setBtnStyle(Button btn, int bg, int text, float strokeDp, int strokeColor) {
        GradientDrawable gd = new GradientDrawable();
        gd.setColor(bg);
        gd.setCornerRadius(dpToPx(8));
        gd.setStroke((int) dpToPx(strokeDp), strokeColor);
        btn.setBackground(gd);
        btn.setTextColor(text);
    }

    private void populateHeroCard() {
        containerHeroNextDose.removeAllViews();
        DailyReminderItem nextDose = db.getNextDueDose(currentEyeFilter);

        boolean dark = isDark();
        int cardBg = dark ? Color.parseColor("#1E1E1E") : Color.parseColor("#FFFFFF");
        int cardStroke = dark ? Color.parseColor("#383838") : Color.parseColor("#CBD5E1");

        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setPadding(dpToPx(16), dpToPx(16), dpToPx(16), dpToPx(16));

        GradientDrawable cardGd = new GradientDrawable();
        cardGd.setColor(cardBg);
        cardGd.setCornerRadius(dpToPx(12));
        cardGd.setStroke(dpToPx(1.5f), cardStroke);
        card.setBackground(cardGd);

        if (nextDose == null) {
            TextView tvEmpty = new TextView(this);
            tvEmpty.setText("🎉 All scheduled drops for today are completed!");
            tvEmpty.setTextSize(15);
            tvEmpty.setTextStyle(android.graphics.Typeface.BOLD);
            tvEmpty.setTextColor(Color.parseColor("#4CAF50"));
            tvEmpty.setGravity(Gravity.CENTER);
            card.addView(tvEmpty);
            containerHeroNextDose.addView(card);
            return;
        }

        boolean isLeft = "LEFT".equalsIgnoreCase(nextDose.getEye());
        int eyeColor = isLeft ? Color.parseColor(COLOR_LEFT_EYE) : Color.parseColor(COLOR_RIGHT_EYE);
        String eyeText = isLeft ? "👁 LEFT EYE" : "👁 RIGHT EYE";

        LinearLayout topRow = new LinearLayout(this);
        topRow.setOrientation(LinearLayout.HORIZONTAL);
        topRow.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvNextTag = new TextView(this);
        tvNextTag.setText("NEXT DOSE DUE");
        tvNextTag.setTextSize(12);
        tvNextTag.setTextStyle(android.graphics.Typeface.BOLD);
        tvNextTag.setTextColor(Color.parseColor("#FF9800"));
        LinearLayout.LayoutParams tagLp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
        topRow.addView(tvNextTag, tagLp);

        TextView tvEyePill = new TextView(this);
        tvEyePill.setText(eyeText);
        tvEyePill.setTextSize(12);
        tvEyePill.setTextStyle(android.graphics.Typeface.BOLD);
        tvEyePill.setTextColor(Color.WHITE);
        tvEyePill.setPadding(dpToPx(8), dpToPx(3), dpToPx(8), dpToPx(3));
        GradientDrawable eyeGd = new GradientDrawable();
        eyeGd.setColor(eyeColor);
        eyeGd.setCornerRadius(dpToPx(6));
        tvEyePill.setBackground(eyeGd);
        topRow.addView(tvEyePill);

        card.addView(topRow);

        TextView tvMedName = new TextView(this);
        tvMedName.setText(nextDose.getMedName());
        tvMedName.setTextSize(20);
        tvMedName.setTextStyle(android.graphics.Typeface.BOLD);
        tvMedName.setTextColor(dark ? Color.WHITE : Color.parseColor("#0F172A"));
        tvMedName.setPadding(0, dpToPx(6), 0, 0);
        card.addView(tvMedName);

        TextView tvTime = new TextView(this);
        String timeStr = "⏰ " + nextDose.getFormattedStaggeredTime() + " (Dose " + nextDose.getDoseIndex() + " of " + nextDose.getTotalDosesToday() + ")";
        if (nextDose.isStaggered()) {
            timeStr += " • ⏱ +" + nextDose.getStaggerDelayMinutes() + "m stagger delay";
        }
        tvTime.setText(timeStr);
        tvTime.setTextSize(14);
        tvTime.setTextColor(dark ? Color.parseColor("#CBD5E1") : Color.parseColor("#475569"));
        tvTime.setPadding(0, dpToPx(4), 0, dpToPx(12));
        card.addView(tvTime);

        Button btnTake = new Button(this);
        btnTake.setText("✓ MARK AS TAKEN");
        btnTake.setTextSize(15);
        btnTake.setTextStyle(android.graphics.Typeface.BOLD);
        btnTake.setTextColor(Color.WHITE);

        GradientDrawable takeGd = new GradientDrawable();
        takeGd.setColor(Color.parseColor("#1565C0"));
        takeGd.setCornerRadius(dpToPx(8));
        btnTake.setBackground(takeGd);

        LinearLayout.LayoutParams btnLp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(52));
        btnTake.setLayoutParams(btnLp);

        btnTake.setOnClickListener(v -> {
            db.markDoseTaken(nextDose.getMedId(), nextDose.getDateStr(), nextDose.getDoseIndex(), nextDose.getScheduledMinute(), System.currentTimeMillis());
            db.rescheduleAllAlarms(this);
            Toast.makeText(this, "Marked as taken: " + nextDose.getMedName(), Toast.LENGTH_SHORT).show();
            refreshAllUI();
        });

        card.addView(btnTake);
        containerHeroNextDose.addView(card);
    }

    private void populateTimeline() {
        containerTimeline.removeAllViews();
        List<DailyReminderItem> items = db.getTodayTimelineItems(currentEyeFilter);

        boolean dark = isDark();
        int cardBg = dark ? Color.parseColor("#1E1E1E") : Color.parseColor("#FFFFFF");
        int cardStroke = dark ? Color.parseColor("#2E2E2E") : Color.parseColor("#E2E8F0");

        if (items.isEmpty()) {
            TextView tvEmpty = new TextView(this);
            tvEmpty.setText("No doses scheduled for today for " + currentEyeFilter + " filter.\nTap '+ Add Drop' above to add medication.");
            tvEmpty.setTextSize(14);
            tvEmpty.setTextColor(dark ? Color.parseColor("#94A3B8") : Color.parseColor("#64748B"));
            tvEmpty.setPadding(dpToPx(8), dpToPx(12), dpToPx(8), dpToPx(12));
            containerTimeline.addView(tvEmpty);
            return;
        }

        for (DailyReminderItem item : items) {
            LinearLayout itemCard = new LinearLayout(this);
            itemCard.setOrientation(LinearLayout.VERTICAL);
            itemCard.setPadding(dpToPx(14), dpToPx(12), dpToPx(14), dpToPx(12));

            GradientDrawable cardGd = new GradientDrawable();
            cardGd.setColor(cardBg);
            cardGd.setCornerRadius(dpToPx(10));
            cardGd.setStroke(dpToPx(1.2f), cardStroke);
            itemCard.setBackground(cardGd);

            LinearLayout.LayoutParams cardLp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            cardLp.setMargins(0, 0, 0, dpToPx(10));
            itemCard.setLayoutParams(cardLp);

            LinearLayout headerRow = new LinearLayout(this);
            headerRow.setOrientation(LinearLayout.HORIZONTAL);
            headerRow.setGravity(Gravity.CENTER_VERTICAL);

            boolean isLeft = "LEFT".equalsIgnoreCase(item.getEye());
            int eyeColor = isLeft ? Color.parseColor(COLOR_LEFT_EYE) : Color.parseColor(COLOR_RIGHT_EYE);
            String eyeText = isLeft ? "👁 LEFT" : "👁 RIGHT";

            TextView tvEye = new TextView(this);
            tvEye.setText(eyeText);
            tvEye.setTextSize(11);
            tvEye.setTextStyle(android.graphics.Typeface.BOLD);
            tvEye.setTextColor(Color.WHITE);
            tvEye.setPadding(dpToPx(6), dpToPx(2), dpToPx(6), dpToPx(2));
            GradientDrawable eyeGd = new GradientDrawable();
            eyeGd.setColor(eyeColor);
            eyeGd.setCornerRadius(dpToPx(4));
            tvEye.setBackground(eyeGd);
            headerRow.addView(tvEye);

            TextView tvStatus = new TextView(this);
            String status = item.getStatus();
            tvStatus.setText(status);
            tvStatus.setTextSize(11);
            tvStatus.setTextStyle(android.graphics.Typeface.BOLD);
            int statusColor = "TAKEN".equals(status) ? Color.parseColor("#2E7D32") :
                              "MISSED".equals(status) ? Color.parseColor("#E65100") : Color.parseColor("#1565C0");
            tvStatus.setTextColor(statusColor);
            tvStatus.setPadding(dpToPx(8), 0, 0, 0);
            headerRow.addView(tvStatus);

            View spacer = new View(this);
            headerRow.addView(spacer, new LinearLayout.LayoutParams(0, 1, 1));

            TextView tvTime = new TextView(this);
            tvTime.setText(item.getFormattedStaggeredTime());
            tvTime.setTextSize(14);
            tvTime.setTextStyle(android.graphics.Typeface.BOLD);
            tvTime.setTextColor(dark ? Color.WHITE : Color.parseColor("#0F172A"));
            headerRow.addView(tvTime);

            itemCard.addView(headerRow);

            TextView tvMed = new TextView(this);
            tvMed.setText(item.getMedName());
            tvMed.setTextSize(16);
            tvMed.setTextStyle(android.graphics.Typeface.BOLD);
            tvMed.setTextColor(dark ? Color.WHITE : Color.parseColor("#0F172A"));
            tvMed.setPadding(0, dpToPx(4), 0, 0);
            itemCard.addView(tvMed);

            TextView tvSub = new TextView(this);
            String subText = "Dose " + item.getDoseIndex() + " of " + item.getTotalDosesToday() + " • Day " + item.getDayNumber() + " of " + item.getTotalDays();
            if (item.isStaggered()) {
                subText += " • ⏱ Staggered (+" + item.getStaggerDelayMinutes() + "m delay)";
            }
            tvSub.setText(subText);
            tvSub.setTextSize(12);
            tvSub.setTextColor(dark ? Color.parseColor("#94A3B8") : Color.parseColor("#64748B"));
            itemCard.addView(tvSub);

            Button btnAction = new Button(this);
            btnAction.setTextSize(14);
            btnAction.setTextStyle(android.graphics.Typeface.BOLD);

            LinearLayout.LayoutParams actLp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(48));
            actLp.setMargins(0, dpToPx(8), 0, 0);
            btnAction.setLayoutParams(actLp);

            if (item.isTaken()) {
                btnAction.setText("✓ TAKEN (Tap to undo)");
                btnAction.setTextColor(Color.parseColor("#81C784"));
                GradientDrawable takenGd = new GradientDrawable();
                takenGd.setColor(dark ? Color.parseColor("#1B3320") : Color.parseColor("#E8F5E9"));
                takenGd.setCornerRadius(dpToPx(6));
                takenGd.setStroke(dpToPx(1f), Color.parseColor("#2E7D32"));
                btnAction.setBackground(takenGd);

                btnAction.setOnClickListener(v -> {
                    db.unmarkDoseTaken(item.getMedId(), item.getDateStr(), item.getDoseIndex(), item.getScheduledMinute());
                    db.rescheduleAllAlarms(this);
                    Toast.makeText(this, "Dose unmarked: " + item.getMedName(), Toast.LENGTH_SHORT).show();
                    refreshAllUI();
                });
            } else {
                btnAction.setText("✓ MARK AS TAKEN");
                btnAction.setTextColor(Color.WHITE);
                GradientDrawable takeGd = new GradientDrawable();
                takeGd.setColor(Color.parseColor("#1565C0"));
                takeGd.setCornerRadius(dpToPx(6));
                btnAction.setBackground(takeGd);

                btnAction.setOnClickListener(v -> {
                    db.markDoseTaken(item.getMedId(), item.getDateStr(), item.getDoseIndex(), item.getScheduledMinute(), System.currentTimeMillis());
                    db.rescheduleAllAlarms(this);
                    Toast.makeText(this, "Dose recorded: " + item.getMedName(), Toast.LENGTH_SHORT).show();
                    refreshAllUI();
                });
            }

            itemCard.addView(btnAction);
            containerTimeline.addView(itemCard);
        }
    }

    private void populateActiveMeds() {
        containerActiveMeds.removeAllViews();
        List<Medication> meds = db.getMedicationsForEye(currentEyeFilter);
        tvMedsCount.setText(meds.size() + " drops active");

        boolean dark = isDark();
        int cardBg = dark ? Color.parseColor("#1E1E1E") : Color.parseColor("#FFFFFF");
        int cardStroke = dark ? Color.parseColor("#2E2E2E") : Color.parseColor("#E2E8F0");

        if (meds.isEmpty()) {
            TextView tvEmpty = new TextView(this);
            tvEmpty.setText("No medications found. Tap '+ Add Drop' to create a treatment schedule.");
            tvEmpty.setTextSize(14);
            tvEmpty.setTextColor(dark ? Color.parseColor("#94A3B8") : Color.parseColor("#64748B"));
            tvEmpty.setPadding(dpToPx(8), dpToPx(8), dpToPx(8), dpToPx(8));
            containerActiveMeds.addView(tvEmpty);
            return;
        }

        for (Medication med : meds) {
            LinearLayout medCard = new LinearLayout(this);
            medCard.setOrientation(LinearLayout.VERTICAL);
            medCard.setPadding(dpToPx(14), dpToPx(12), dpToPx(14), dpToPx(12));

            GradientDrawable cardGd = new GradientDrawable();
            cardGd.setColor(cardBg);
            cardGd.setCornerRadius(dpToPx(10));
            cardGd.setStroke(dpToPx(1.2f), cardStroke);
            medCard.setBackground(cardGd);

            LinearLayout.LayoutParams cardLp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            cardLp.setMargins(0, 0, 0, dpToPx(10));
            medCard.setLayoutParams(cardLp);

            LinearLayout topRow = new LinearLayout(this);
            topRow.setOrientation(LinearLayout.HORIZONTAL);
            topRow.setGravity(Gravity.CENTER_VERTICAL);

            boolean isLeft = "LEFT".equalsIgnoreCase(med.getEye());
            int eyeColor = isLeft ? Color.parseColor(COLOR_LEFT_EYE) : Color.parseColor(COLOR_RIGHT_EYE);
            String eyeText = isLeft ? "👁 LEFT EYE" : "👁 RIGHT EYE";

            TextView tvEye = new TextView(this);
            tvEye.setText(eyeText);
            tvEye.setTextSize(11);
            tvEye.setTextStyle(android.graphics.Typeface.BOLD);
            tvEye.setTextColor(Color.WHITE);
            tvEye.setPadding(dpToPx(6), dpToPx(2), dpToPx(6), dpToPx(2));
            GradientDrawable eyeGd = new GradientDrawable();
            eyeGd.setColor(eyeColor);
            eyeGd.setCornerRadius(dpToPx(4));
            tvEye.setBackground(eyeGd);
            topRow.addView(tvEye);

            TextView tvTitle = new TextView(this);
            tvTitle.setText(med.getName());
            tvTitle.setTextSize(16);
            tvTitle.setTextStyle(android.graphics.Typeface.BOLD);
            tvTitle.setTextColor(dark ? Color.WHITE : Color.parseColor("#0F172A"));
            tvTitle.setPadding(dpToPx(8), 0, dpToPx(8), 0);
            LinearLayout.LayoutParams titleLp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
            topRow.addView(tvTitle, titleLp);

            Button btnEdit = new Button(this);
            btnEdit.setText("✏");
            btnEdit.setTextSize(14);
            btnEdit.setTextColor(dark ? Color.WHITE : Color.parseColor("#0F172A"));
            btnEdit.setBackgroundColor(Color.TRANSPARENT);
            btnEdit.setOnClickListener(v -> showAddEditMedicationDialog(med));
            topRow.addView(btnEdit, new LinearLayout.LayoutParams(dpToPx(38), dpToPx(38)));

            Button btnDelete = new Button(this);
            btnDelete.setText("🗑");
            btnDelete.setTextSize(14);
            btnDelete.setTextColor(Color.parseColor("#E53935"));
            btnDelete.setBackgroundColor(Color.TRANSPARENT);
            btnDelete.setOnClickListener(v -> confirmDeleteMedication(med));
            topRow.addView(btnDelete, new LinearLayout.LayoutParams(dpToPx(38), dpToPx(38)));

            medCard.addView(topRow);

            TextView tvDates = new TextView(this);
            tvDates.setText("📅 " + DateUtils.getDisplayDate(med.getStartDate()) + "  ➔  " + DateUtils.getDisplayDate(med.getEndDate()) + " (" + med.getTotalDurationDays() + " days total)");
            tvDates.setTextSize(12);
            tvDates.setTextColor(dark ? Color.parseColor("#CBD5E1") : Color.parseColor("#475569"));
            tvDates.setPadding(0, dpToPx(4), 0, 0);
            medCard.addView(tvDates);

            TextView tvSchedule = new TextView(this);
            tvSchedule.setText(med.getDropsPerDaySummary());
            tvSchedule.setTextSize(12);
            tvSchedule.setTextColor(dark ? Color.parseColor("#94A3B8") : Color.parseColor("#64748B"));
            tvSchedule.setPadding(0, dpToPx(2), 0, 0);
            medCard.addView(tvSchedule);

            if (med.getPhases() != null && !med.getPhases().isEmpty()) {
                TextView tvTimes = new TextView(this);
                tvTimes.setText("⏰ Times: " + med.getPhases().get(0).getFormattedTimesSummary());
                tvTimes.setTextSize(12);
                tvTimes.setTextColor(Color.parseColor("#1565C0"));
                tvTimes.setPadding(0, dpToPx(2), 0, 0);
                medCard.addView(tvTimes);
            }

            containerActiveMeds.addView(medCard);
        }
    }

    private void showAddEditMedicationDialog(final Medication existingMed) {
        boolean dark = isDark();
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle(existingMed == null ? "Add Eye Drop Medication" : "Edit Medication");

        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(dpToPx(20), dpToPx(12), dpToPx(20), dpToPx(12));

        TextView tvName = new TextView(this);
        tvName.setText("Medicine Name:");
        tvName.setTextStyle(android.graphics.Typeface.BOLD);
        layout.addView(tvName);

        final EditText etName = new EditText(this);
        etName.setHint("e.g. Moxifloxacin, Prednisolone");
        if (existingMed != null) etName.setText(existingMed.getName());
        layout.addView(etName);

        TextView tvEye = new TextView(this);
        tvEye.setText("Target Eye:");
        tvEye.setTextStyle(android.graphics.Typeface.BOLD);
        tvEye.setPadding(0, dpToPx(8), 0, dpToPx(4));
        layout.addView(tvEye);

        final String[] selectedEye = {existingMed != null ? existingMed.getEye() : "LEFT"};
        LinearLayout eyeRow = new LinearLayout(this);
        eyeRow.setOrientation(LinearLayout.HORIZONTAL);

        Button btnLeftEye = new Button(this);
        btnLeftEye.setText("👁 LEFT EYE");
        Button btnRightEye = new Button(this);
        btnRightEye.setText("👁 RIGHT EYE");

        Runnable updateEyeButtons = () -> {
            if ("LEFT".equalsIgnoreCase(selectedEye[0])) {
                setBtnStyle(btnLeftEye, Color.parseColor(COLOR_LEFT_EYE), Color.WHITE, 2f, Color.parseColor("#F48FB1"));
                setBtnStyle(btnRightEye, dark ? Color.parseColor("#17291B") : Color.parseColor("#E8F5E9"), Color.parseColor(COLOR_RIGHT_EYE), 1f, Color.parseColor("#81C784"));
            } else {
                setBtnStyle(btnRightEye, Color.parseColor(COLOR_RIGHT_EYE), Color.WHITE, 2f, Color.parseColor("#81C784"));
                setBtnStyle(btnLeftEye, dark ? Color.parseColor("#2E1A22") : Color.parseColor("#FCE4EC"), Color.parseColor(COLOR_LEFT_EYE), 1f, Color.parseColor("#F48FB1"));
            }
        };

        btnLeftEye.setOnClickListener(v -> { selectedEye[0] = "LEFT"; updateEyeButtons.run(); });
        btnRightEye.setOnClickListener(v -> { selectedEye[0] = "RIGHT"; updateEyeButtons.run(); });
        updateEyeButtons.run();

        eyeRow.addView(btnLeftEye, new LinearLayout.LayoutParams(0, dpToPx(40), 1));
        View eyeSpacer = new View(this);
        eyeRow.addView(eyeSpacer, new LinearLayout.LayoutParams(dpToPx(8), 1));
        eyeRow.addView(btnRightEye, new LinearLayout.LayoutParams(0, dpToPx(40), 1));
        layout.addView(eyeRow);

        final String[] selectedStartDate = {existingMed != null ? existingMed.getStartDate() : DateUtils.getTodayDateStr()};
        TextView tvStartDateHeader = new TextView(this);
        tvStartDateHeader.setText("Start Date:");
        tvStartDateHeader.setTextStyle(android.graphics.Typeface.BOLD);
        tvStartDateHeader.setPadding(0, dpToPx(10), 0, dpToPx(4));
        layout.addView(tvStartDateHeader);

        Button btnPickDate = new Button(this);
        btnPickDate.setText("📅 " + DateUtils.getDisplayDate(selectedStartDate[0]));
        btnPickDate.setOnClickListener(v -> {
            Calendar cal = Calendar.getInstance();
            cal.setTime(DateUtils.parseDate(selectedStartDate[0]));
            new DatePickerDialog(this, (view, year, month, dayOfMonth) -> {
                Calendar chosen = Calendar.getInstance();
                chosen.set(year, month, dayOfMonth);
                selectedStartDate[0] = DateUtils.formatDate(chosen.getTime());
                btnPickDate.setText("📅 " + DateUtils.getDisplayDate(selectedStartDate[0]));
            }, cal.get(Calendar.YEAR), cal.get(Calendar.MONTH), cal.get(Calendar.DAY_OF_MONTH)).show();
        });
        layout.addView(btnPickDate);

        final int[] selectedDays = {existingMed != null ? existingMed.getTotalDurationDays() : 14};
        if (selectedDays[0] <= 0) selectedDays[0] = 14;

        TextView tvDurationHeader = new TextView(this);
        tvDurationHeader.setText("Duration (Treatment Length):");
        tvDurationHeader.setTextStyle(android.graphics.Typeface.BOLD);
        tvDurationHeader.setPadding(0, dpToPx(10), 0, dpToPx(4));
        layout.addView(tvDurationHeader);

        LinearLayout daysChipRow1 = new LinearLayout(this);
        daysChipRow1.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout daysChipRow2 = new LinearLayout(this);
        daysChipRow2.setOrientation(LinearLayout.HORIZONTAL);
        daysChipRow2.setPadding(0, dpToPx(4), 0, 0);

        int[] dayPresets = {5, 7, 10, 14, 21, 28, 30};
        List<Button> dayButtons = new ArrayList<>();

        TextView tvCustomDaysDisplay = new TextView(this);
        tvCustomDaysDisplay.setText("Selected: " + selectedDays[0] + " days total");
        tvCustomDaysDisplay.setTextSize(12);
        tvCustomDaysDisplay.setTextColor(Color.parseColor("#1565C0"));
        tvCustomDaysDisplay.setPadding(0, dpToPx(4), 0, 0);

        Runnable updateDayChips = () -> {
            tvCustomDaysDisplay.setText("Selected: " + selectedDays[0] + " days total");
            for (Button b : dayButtons) {
                int d = (int) b.getTag();
                if (d == selectedDays[0]) {
                    setBtnStyle(b, Color.parseColor("#1565C0"), Color.WHITE, 2f, Color.parseColor("#64B5F6"));
                } else {
                    setBtnStyle(b, dark ? Color.parseColor("#262626") : Color.parseColor("#E2E8F0"),
                            dark ? Color.WHITE : Color.parseColor("#0F172A"), 1f, dark ? Color.parseColor("#404040") : Color.parseColor("#CBD5E1"));
                }
            }
        };

        for (int i = 0; i < dayPresets.length; i++) {
            final int d = dayPresets[i];
            Button b = new Button(this);
            b.setText(d + "d");
            b.setTextSize(12);
            b.setTag(d);
            b.setOnClickListener(v -> { selectedDays[0] = d; updateDayChips.run(); });
            dayButtons.add(b);
            if (i < 4) {
                daysChipRow1.addView(b, new LinearLayout.LayoutParams(0, dpToPx(36), 1));
            } else {
                daysChipRow2.addView(b, new LinearLayout.LayoutParams(0, dpToPx(36), 1));
            }
        }

        Button btnCustom = new Button(this);
        btnCustom.setText("Custom");
        btnCustom.setTextSize(12);
        btnCustom.setTag(-1);
        btnCustom.setOnClickListener(v -> {
            final EditText etCustom = new EditText(this);
            etCustom.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
            etCustom.setText(String.valueOf(selectedDays[0]));
            new AlertDialog.Builder(this)
                    .setTitle("Enter Number of Days")
                    .setView(etCustom)
                    .setPositiveButton("OK", (d, w) -> {
                        try {
                            int val = Integer.parseInt(etCustom.getText().toString().trim());
                            if (val > 0) {
                                selectedDays[0] = val;
                                updateDayChips.run();
                            }
                        } catch (Exception ignored) {}
                    })
                    .setNegativeButton("Cancel", null)
                    .show();
        });
        dayButtons.add(btnCustom);
        daysChipRow2.addView(btnCustom, new LinearLayout.LayoutParams(0, dpToPx(36), 1));

        updateDayChips.run();
        layout.addView(daysChipRow1);
        layout.addView(daysChipRow2);
        layout.addView(tvCustomDaysDisplay);

        final int[] selectedFreq = {existingMed != null && existingMed.getFixedPhase() != null ? existingMed.getFixedPhase().getDropsPerDay() : 4};
        final List<Integer> currentDoseMinutes = new ArrayList<>();
        if (existingMed != null && existingMed.getFixedPhase() != null) {
            currentDoseMinutes.addAll(existingMed.getFixedPhase().getDoseMinutes());
        } else {
            currentDoseMinutes.addAll(Medication.generateStandardDoseTimes(selectedFreq[0]));
        }

        TextView tvFreqHeader = new TextView(this);
        tvFreqHeader.setText("Daily Frequency:");
        tvFreqHeader.setTextStyle(android.graphics.Typeface.BOLD);
        tvFreqHeader.setPadding(0, dpToPx(10), 0, dpToPx(4));
        layout.addView(tvFreqHeader);

        LinearLayout freqRow = new LinearLayout(this);
        freqRow.setOrientation(LinearLayout.HORIZONTAL);
        List<Button> freqButtons = new ArrayList<>();

        LinearLayout timesContainer = new LinearLayout(this);
        timesContainer.setOrientation(LinearLayout.VERTICAL);
        timesContainer.setPadding(0, dpToPx(6), 0, 0);

        Runnable renderTimePickers = () -> {
            timesContainer.removeAllViews();
            TextView tvTimesTitle = new TextView(this);
            tvTimesTitle.setText("Dose Times (Tap to change):");
            tvTimesTitle.setTextSize(12);
            tvTimesTitle.setTextColor(dark ? Color.parseColor("#94A3B8") : Color.parseColor("#64748B"));
            timesContainer.addView(tvTimesTitle);

            LinearLayout timesRow = new LinearLayout(this);
            timesRow.setOrientation(LinearLayout.HORIZONTAL);
            timesRow.setPadding(0, dpToPx(4), 0, 0);

            for (int i = 0; i < currentDoseMinutes.size(); i++) {
                final int idx = i;
                Button timeBtn = new Button(this);
                timeBtn.setText(DateUtils.formatMinute(currentDoseMinutes.get(idx)));
                timeBtn.setTextSize(11);
                timeBtn.setPadding(dpToPx(4), 0, dpToPx(4), 0);
                timeBtn.setOnClickListener(v -> {
                    int minute = currentDoseMinutes.get(idx);
                    new TimePickerDialog(this, (view, hourOfDay, minuteOfHour) -> {
                        currentDoseMinutes.set(idx, (hourOfDay * 60) + minuteOfHour);
                        Collections.sort(currentDoseMinutes);
                        timeBtn.setText(DateUtils.formatMinute(currentDoseMinutes.get(idx)));
                    }, minute / 60, minute % 60, false).show();
                });
                timesRow.addView(timeBtn, new LinearLayout.LayoutParams(0, dpToPx(38), 1));
            }
            timesContainer.addView(timesRow);
        };

        Runnable updateFreqButtons = () -> {
            for (Button b : freqButtons) {
                int f = (int) b.getTag();
                if (f == selectedFreq[0]) {
                    setBtnStyle(b, Color.parseColor("#1565C0"), Color.WHITE, 2f, Color.parseColor("#64B5F6"));
                } else {
                    setBtnStyle(b, dark ? Color.parseColor("#262626") : Color.parseColor("#E2E8F0"),
                            dark ? Color.WHITE : Color.parseColor("#0F172A"), 1f, dark ? Color.parseColor("#404040") : Color.parseColor("#CBD5E1"));
                }
            }
            renderTimePickers.run();
        };

        for (int f = 1; f <= 6; f++) {
            final int freqVal = f;
            Button fb = new Button(this);
            fb.setText(f + "x");
            fb.setTextSize(12);
            fb.setTag(freqVal);
            fb.setOnClickListener(v -> {
                selectedFreq[0] = freqVal;
                currentDoseMinutes.clear();
                currentDoseMinutes.addAll(Medication.generateStandardDoseTimes(freqVal));
                updateFreqButtons.run();
            });
            freqButtons.add(fb);
            freqRow.addView(fb, new LinearLayout.LayoutParams(0, dpToPx(36), 1));
        }

        updateFreqButtons.run();
        layout.addView(freqRow);
        layout.addView(timesContainer);

        builder.setView(layout);
        builder.setPositiveButton("Save Medication", (dialog, which) -> {
            String name = etName.getText().toString().trim();
            if (name.isEmpty()) {
                Toast.makeText(this, "Please enter a medication name", Toast.LENGTH_SHORT).show();
                return;
            }

            Medication med = (existingMed != null) ? existingMed : new Medication();
            med.setName(name);
            med.setTargetEye(selectedEye[0]);
            med.setTapering(false);

            List<MedPhase> phases = new ArrayList<>();
            MedPhase phase = new MedPhase(1, selectedStartDate[0], selectedFreq[0], selectedDays[0], currentDoseMinutes);
            phases.add(phase);
            med.setPhases(phases);

            if (existingMed == null) {
                db.insertMedication(med);
                Toast.makeText(this, "Medication added successfully", Toast.LENGTH_SHORT).show();
            } else {
                db.updateMedication(med);
                Toast.makeText(this, "Medication updated successfully", Toast.LENGTH_SHORT).show();
            }

            db.rescheduleAllAlarms(this);
            refreshAllUI();
        });
        builder.setNegativeButton("Cancel", null);
        builder.show();
    }

    private void confirmDeleteMedication(final Medication med) {
        new AlertDialog.Builder(this)
                .setTitle("Delete Medication")
                .setMessage("Are you sure you want to delete '" + med.getName() + "' and all its schedules?")
                .setPositiveButton("Delete", (dialog, which) -> {
                    db.deleteMedication(med.getId());
                    db.rescheduleAllAlarms(this);
                    Toast.makeText(this, "Deleted: " + med.getName(), Toast.LENGTH_SHORT).show();
                    refreshAllUI();
                })
                .setNegativeButton("Cancel", null)
                .show();
    }

    private void showStaggerSettingsDialog() {
        int currentDelay = db.getStaggerDelayMinutes();
        final int[] delays = {5, 10, 15};
        String[] labels = {"5 minutes (Standard)", "10 minutes", "15 minutes"};
        int selectedIndex = 0;
        for (int i = 0; i < delays.length; i++) {
            if (delays[i] == currentDelay) selectedIndex = i;
        }

        new AlertDialog.Builder(this)
                .setTitle("Anti-Washout Delay")
                .setSingleChoiceItems(labels, selectedIndex, (dialog, which) -> {
                    int chosen = delays[which];
                    db.setStaggerDelayMinutes(chosen);
                    db.rescheduleAllAlarms(this);
                    Toast.makeText(this, "Anti-washout delay set to " + chosen + " minutes", Toast.LENGTH_SHORT).show();
                    dialog.dismiss();
                    refreshAllUI();
                })
                .setNegativeButton("Cancel", null)
                .show();
    }

    private void requestNotificationPermission() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                ActivityCompat.requestPermissions(this, new String[]{Manifest.permission.POST_NOTIFICATIONS}, REQ_POST_NOTIF);
            }
        }
    }

    @Override
    public void onRequestPermissionsResult(int requestCode, @NonNull String[] permissions, @NonNull int[] grantResults) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults);
        if (requestCode == REQ_POST_NOTIF) {
            if (grantResults.length > 0 && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
                db.rescheduleAllAlarms(this);
            }
        }
    }

    private int dpToPx(float dp) {
        return (int) (dp * getResources().getDisplayMetrics().density + 0.5f);
    }
}
EOF

echo "========================================================"
echo " Part 3 Setup Complete! UI & MainActivity Created.     "
echo "========================================================"
exit 0