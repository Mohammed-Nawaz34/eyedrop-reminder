#!/bin/bash
set -e

echo "========================================================"
echo " Setting up Eye Drop Reminder - Part 2: Data & Alarms"
echo "========================================================"

mkdir -p app/src/main/java/com/example/eyedropreminder

# ========================================================
# 1. DateUtils.java
# ========================================================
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
    public static final String ISO_FORMAT = "yyyy-MM-dd";
    public static final String DISPLAY_FORMAT = "MMM dd, yyyy";

    public static String getTodayDateString() {
        SimpleDateFormat sdf = new SimpleDateFormat(ISO_FORMAT, Locale.US);
        return sdf.format(new Date());
    }

    public static String formatDisplayDate(String isoDate) {
        if (isoDate == null || isoDate.isEmpty()) return "";
        try {
            SimpleDateFormat in = new SimpleDateFormat(ISO_FORMAT, Locale.US);
            SimpleDateFormat out = new SimpleDateFormat(DISPLAY_FORMAT, Locale.US);
            Date d = in.parse(isoDate);
            return (d != null) ? out.format(d) : isoDate;
        } catch (ParseException e) {
            return isoDate;
        }
    }

    public static String getDisplayDate(String isoDate) {
        return formatDisplayDate(isoDate);
    }

    public static String addDays(String isoDate, int days) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(ISO_FORMAT, Locale.US);
            Date d = sdf.parse(isoDate);
            Calendar cal = Calendar.getInstance();
            if (d != null) cal.setTime(d);
            cal.add(Calendar.DAY_OF_YEAR, days);
            return sdf.format(cal.getTime());
        } catch (ParseException e) {
            return isoDate;
        }
    }

    public static String addDaysToDate(String isoDate, int days) {
        return addDays(isoDate, days);
    }

    public static int daysBetween(String startIso, String endIso) {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(ISO_FORMAT, Locale.US);
            Date d1 = sdf.parse(startIso);
            Date d2 = sdf.parse(endIso);
            if (d1 == null || d2 == null) return 0;
            
            Calendar c1 = Calendar.getInstance();
            c1.setTime(d1);
            c1.set(Calendar.HOUR_OF_DAY, 0);
            c1.set(Calendar.MINUTE, 0);
            c1.set(Calendar.SECOND, 0);
            c1.set(Calendar.MILLISECOND, 0);

            Calendar c2 = Calendar.getInstance();
            c2.setTime(d2);
            c2.set(Calendar.HOUR_OF_DAY, 0);
            c2.set(Calendar.MINUTE, 0);
            c2.set(Calendar.SECOND, 0);
            c2.set(Calendar.MILLISECOND, 0);

            long diff = c2.getTimeInMillis() - c1.getTimeInMillis();
            return (int) (diff / (1000L * 60 * 60 * 24));
        } catch (ParseException e) {
            return 0;
        }
    }

    public static String minuteToTimeString(int totalMinutes) {
        int minutes = (totalMinutes % 1440 + 1440) % 1440;
        int hour = minutes / 60;
        int min = minutes % 60;
        String ampm = (hour >= 12) ? "PM" : "AM";
        int dispHour = hour % 12;
        if (dispHour == 0) dispHour = 12;
        return String.format(Locale.US, "%02d:%02d %s", dispHour, min, ampm);
    }

    public static String getFormattedTime(int totalMinutes) {
        return minuteToTimeString(totalMinutes);
    }

    public static int getCurrentMinuteOfDay() {
        Calendar cal = Calendar.getInstance();
        return cal.get(Calendar.HOUR_OF_DAY) * 60 + cal.get(Calendar.MINUTE);
    }

    public static List<Integer> generateStandardDoseTimes(int freq, int startMin, int intervalMinutes) {
        List<Integer> list = new ArrayList<>();
        if (freq <= 0) return list;
        if (intervalMinutes <= 0) {
            if (freq == 1) intervalMinutes = 0;
            else intervalMinutes = 720 / Math.max(1, freq - 1); // Spread over 12 hours
        }
        for (int i = 0; i < freq; i++) {
            int min = (startMin + (i * intervalMinutes)) % 1440;
            list.add(min);
        }
        return list;
    }
}
EOF

# ========================================================
# 2. MedPhase.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/MedPhase.java
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.List;

public class MedPhase {
    private long id;
    private long medicationId;
    private int phaseOrder;
    private String phaseName;
    private String startDate;
    private int frequency;
    private int durationDays;
    private String doseTimesString;

    public MedPhase() {}

    public MedPhase(int phaseOrder, int frequency, int durationDays, String doseTimesString) {
        this.phaseOrder = phaseOrder;
        this.frequency = frequency;
        this.durationDays = durationDays;
        this.doseTimesString = doseTimesString;
        this.phaseName = "Phase " + phaseOrder;
        this.startDate = DateUtils.getTodayDateString();
    }

    public MedPhase(int phaseNumber, String phaseName, String startDate, int durationDays, int dropsPerDay, List<Integer> doseMinutesList) {
        this.phaseOrder = phaseNumber;
        this.phaseName = phaseName;
        this.startDate = startDate;
        this.durationDays = durationDays;
        this.frequency = dropsPerDay;
        setDoseMinutesList(doseMinutesList);
    }

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public long getMedicationId() { return medicationId; }
    public void setMedicationId(long medicationId) { this.medicationId = medicationId; }

    public int getPhaseOrder() { return phaseOrder; }
    public void setPhaseOrder(int phaseOrder) { this.phaseOrder = phaseOrder; }

    public int getPhaseNumber() { return phaseOrder; }
    public void setPhaseNumber(int phaseNumber) { this.phaseOrder = phaseNumber; }

    public String getPhaseName() {
        return (phaseName != null && !phaseName.isEmpty()) ? phaseName : ("Phase " + phaseOrder);
    }
    public void setPhaseName(String phaseName) { this.phaseName = phaseName; }

    public String getStartDate() {
        return (startDate != null && !startDate.isEmpty()) ? startDate : DateUtils.getTodayDateString();
    }
    public void setStartDate(String startDate) { this.startDate = startDate; }

    public int getFrequency() { return frequency; }
    public void setFrequency(int frequency) { this.frequency = frequency; }

    public int getDropsPerDay() { return frequency; }
    public void setDropsPerDay(int dropsPerDay) { this.frequency = dropsPerDay; }

    public int getDurationDays() { return durationDays; }
    public void setDurationDays(int durationDays) { this.durationDays = durationDays; }

    public String getDoseTimesString() { return doseTimesString; }
    public void setDoseTimesString(String doseTimesString) { this.doseTimesString = doseTimesString; }

    public List<Integer> getDoseTimesList() {
        List<Integer> list = new ArrayList<>();
        if (doseTimesString == null || doseTimesString.trim().isEmpty()) {
            return list;
        }
        String[] parts = doseTimesString.split(",");
        for (String p : parts) {
            try {
                list.add(Integer.parseInt(p.trim()));
            } catch (NumberFormatException ignored) {}
        }
        return list;
    }

    public List<Integer> getDoseMinutesList() {
        return getDoseTimesList();
    }

    public void setDoseTimesFromList(List<Integer> list) {
        if (list == null || list.isEmpty()) {
            this.doseTimesString = "";
            return;
        }
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < list.size(); i++) {
            if (i > 0) sb.append(",");
            sb.append(list.get(i));
        }
        this.doseTimesString = sb.toString();
    }

    public void setDoseMinutesList(List<Integer> list) {
        setDoseTimesFromList(list);
    }

    public String getFormattedTimesSummary() {
        List<Integer> list = getDoseTimesList();
        if (list.isEmpty()) return "None";
        StringBuilder sb = new StringBuilder();
        for (int i = 0; i < list.size(); i++) {
            if (i > 0) sb.append(", ");
            sb.append(DateUtils.minuteToTimeString(list.get(i)));
        }
        return sb.toString();
    }
}
EOF

# ========================================================
# 3. Medication.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/Medication.java
package com.example.eyedropreminder;

import java.util.ArrayList;
import java.util.List;

public class Medication {
    private long id;
    private String name;
    private String eye;
    private boolean isTapering;
    private String startDate;
    private int totalDurationDays;
    private List<MedPhase> phases = new ArrayList<>();

    public Medication() {
        this.startDate = DateUtils.getTodayDateString();
        this.totalDurationDays = 14;
    }

    public Medication(long id, String name, String eye, boolean isTapering) {
        this.id = id;
        this.name = name;
        this.eye = eye;
        this.isTapering = isTapering;
        this.startDate = DateUtils.getTodayDateString();
        this.totalDurationDays = 14;
    }

    public Medication(String name, String eye, boolean isTapering, String startDate, int totalDurationDays) {
        this.name = name;
        this.eye = eye;
        this.isTapering = isTapering;
        this.startDate = startDate;
        this.totalDurationDays = totalDurationDays;
    }

    public long getId() { return id; }
    public void setId(long id) { this.id = id; }

    public String getName() { return name; }
    public void setName(String name) { this.name = name; }

    public String getEye() { return eye; }
    public void setEye(String eye) { this.eye = eye; }

    public boolean isTapering() { return isTapering; }
    public void setTapering(boolean tapering) { isTapering = tapering; }

    public String getStartDate() {
        return (startDate != null && !startDate.isEmpty()) ? startDate : DateUtils.getTodayDateString();
    }
    public void setStartDate(String startDate) { this.startDate = startDate; }

    public int getTotalDurationDays() { return totalDurationDays; }
    public void setTotalDurationDays(int totalDurationDays) { this.totalDurationDays = totalDurationDays; }

    public List<MedPhase> getPhases() { return phases; }
    public void setPhases(List<MedPhase> phases) { this.phases = phases; }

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

        for (MedPhase p : phases) {
            if (p.getStartDate() != null && !p.getStartDate().isEmpty()) {
                int offset = DateUtils.daysBetween(p.getStartDate(), dateStr);
                if (offset >= 0 && offset < p.getDurationDays()) {
                    return p;
                }
            }
        }

        int dayOffset = DateUtils.daysBetween(getStartDate(), dateStr);
        if (dayOffset >= 0) {
            int accum = 0;
            for (MedPhase p : phases) {
                if (dayOffset >= accum && dayOffset < (accum + p.getDurationDays())) {
                    return p;
                }
                accum += p.getDurationDays();
            }
        }
        return phases.get(0);
    }

    public String getEndDate() {
        return DateUtils.addDays(getStartDate(), Math.max(0, totalDurationDays - 1));
    }

    public String getEyeColorHex() {
        if ("LEFT".equalsIgnoreCase(eye)) {
            return "#D81B60";
        } else if ("RIGHT".equalsIgnoreCase(eye)) {
            return "#2E7D32";
        }
        return "#1565C0";
    }

    public String getFormattedDateRange() {
        String startDisp = DateUtils.formatDisplayDate(getStartDate());
        String endDisp = DateUtils.formatDisplayDate(getEndDate());
        return startDisp + " ➔ " + endDisp + " (" + totalDurationDays + " days total)";
    }
}
EOF

# ========================================================
# 4. DailyReminderItem.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DailyReminderItem.java
package com.example.eyedropreminder;

public class DailyReminderItem {
    public static final String EXTRA_EYE = "EXTRA_EYE";
    public static final String STATUS_TAKEN = "TAKEN";
    public static final String STATUS_MISSED = "MISSED";
    public static final String STATUS_UPCOMING = "UPCOMING";

    private long medicationId;
    private String medicationName;
    private String eye;
    private String dateStr;
    private int scheduledMinute;
    private int staggeredMinute;
    private int doseIndex;
    private int totalDosesForDay;
    private int currentDay;
    private int totalDays;
    private String status = STATUS_UPCOMING;
    private String takenTimestamp = "";
    private long logId;
    private int phaseOrder;
    private String phaseDescription = "";

    public DailyReminderItem() {}

    public long getMedicationId() { return medicationId; }
    public void setMedicationId(long medicationId) { this.medicationId = medicationId; }
    public long getMedId() { return medicationId; }
    public void setMedId(long medId) { this.medicationId = medId; }

    public String getMedicationName() { return medicationName; }
    public void setMedicationName(String medicationName) { this.medicationName = medicationName; }
    public String getMedName() { return medicationName; }
    public void setMedName(String medName) { this.medicationName = medName; }

    public String getEye() { return eye; }
    public void setEye(String eye) { this.eye = eye; }

    public String getDateStr() {
        return (dateStr != null && !dateStr.isEmpty()) ? dateStr : DateUtils.getTodayDateString();
    }
    public void setDateStr(String dateStr) { this.dateStr = dateStr; }

    public int getScheduledMinute() { return scheduledMinute; }
    public void setScheduledMinute(int scheduledMinute) { this.scheduledMinute = scheduledMinute; }

    public int getStaggeredMinute() {
        return (staggeredMinute > 0) ? staggeredMinute : scheduledMinute;
    }
    public void setStaggeredMinute(int staggeredMinute) { this.staggeredMinute = staggeredMinute; }

    public int getDoseIndex() { return doseIndex; }
    public void setDoseIndex(int doseIndex) { this.doseIndex = doseIndex; }

    public int getTotalDosesForDay() { return totalDosesForDay; }
    public void setTotalDosesForDay(int totalDosesForDay) { this.totalDosesForDay = totalDosesForDay; }

    public int getTotalDosesToday() { return totalDosesForDay; }
    public void setTotalDosesToday(int total) { this.totalDosesForDay = total; }

    public int getCurrentDay() { return currentDay; }
    public void setCurrentDay(int currentDay) { this.currentDay = currentDay; }

    public int getTotalDays() { return totalDays; }
    public void setTotalDays(int totalDays) { this.totalDays = totalDays; }

    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }

    public String getStatus(int currentMinuteToday) {
        if (isTaken()) return STATUS_TAKEN;
        if (currentMinuteToday > (getStaggeredMinute() + 60)) return STATUS_MISSED;
        return STATUS_UPCOMING;
    }

    public boolean isTaken() {
        return STATUS_TAKEN.equalsIgnoreCase(status);
    }

    public boolean isMissed() {
        return STATUS_MISSED.equalsIgnoreCase(status);
    }

    public boolean isUpcoming() {
        return STATUS_UPCOMING.equalsIgnoreCase(status);
    }

    public String getTakenTimestamp() {
        return takenTimestamp != null ? takenTimestamp : "";
    }
    public void setTakenTimestamp(String takenTimestamp) {
        this.takenTimestamp = takenTimestamp;
    }
    public void setTakenTimestamp(long ts) {
        this.takenTimestamp = String.valueOf(ts);
    }

    public long getLogId() { return logId; }
    public void setLogId(long logId) { this.logId = logId; }

    public int getPhaseOrder() { return phaseOrder; }
    public void setPhaseOrder(int phaseOrder) { this.phaseOrder = phaseOrder; }

    public String getPhaseDescription() {
        return (phaseDescription != null && !phaseDescription.isEmpty()) ? phaseDescription : ("Phase " + phaseOrder);
    }
    public void setPhaseDescription(String phaseDescription) { this.phaseDescription = phaseDescription; }

    public String getTimeFormatted() {
        return DateUtils.minuteToTimeString(getStaggeredMinute());
    }

    public String getFormattedStaggeredTime() {
        return getTimeFormatted();
    }

    public String getEyeColorHex() {
        if ("LEFT".equalsIgnoreCase(eye)) {
            return "#D81B60";
        } else if ("RIGHT".equalsIgnoreCase(eye)) {
            return "#2E7D32";
        }
        return "#1565C0";
    }
}
EOF

# ========================================================
# 5. DatabaseHelper.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/DatabaseHelper.java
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

    public DatabaseHelper(Context context) {
        super(context, DATABASE_NAME, null, DATABASE_VERSION);
    }

    @Override
    public void onCreate(SQLiteDatabase db) {
        db.execSQL("CREATE TABLE medications (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "name TEXT NOT NULL, " +
                "eye TEXT NOT NULL, " +
                "is_tapering INTEGER NOT NULL, " +
                "start_date TEXT NOT NULL, " +
                "duration_days INTEGER NOT NULL, " +
                "created_at INTEGER NOT NULL)");

        db.execSQL("CREATE TABLE med_phases (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "med_id INTEGER NOT NULL, " +
                "phase_order INTEGER NOT NULL, " +
                "phase_name TEXT, " +
                "start_date TEXT, " +
                "frequency INTEGER NOT NULL, " +
                "duration_days INTEGER NOT NULL, " +
                "dose_times TEXT NOT NULL, " +
                "FOREIGN KEY(med_id) REFERENCES medications(id) ON DELETE CASCADE)");

        db.execSQL("CREATE TABLE daily_logs (" +
                "id INTEGER PRIMARY KEY AUTOINCREMENT, " +
                "med_id INTEGER NOT NULL, " +
                "date TEXT NOT NULL, " +
                "scheduled_minute INTEGER NOT NULL, " +
                "staggered_minute INTEGER NOT NULL, " +
                "dose_index INTEGER NOT NULL, " +
                "status TEXT NOT NULL, " +
                "taken_timestamp TEXT NOT NULL)");

        db.execSQL("CREATE TABLE app_settings (" +
                "setting_key TEXT PRIMARY KEY, " +
                "setting_value TEXT NOT NULL)");

        ContentValues cv = new ContentValues();
        cv.put("setting_key", "stagger_delay_minutes");
        cv.put("setting_value", "5");
        db.insert("app_settings", null, cv);
    }

    @Override
    public void onUpgrade(SQLiteDatabase db, int oldVersion, int newVersion) {
        db.execSQL("DROP TABLE IF EXISTS app_settings");
        db.execSQL("DROP TABLE IF EXISTS daily_logs");
        db.execSQL("DROP TABLE IF EXISTS med_phases");
        db.execSQL("DROP TABLE IF EXISTS medications");
        onCreate(db);
    }

    public int getStaggerDelayMinutes() {
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.rawQuery("SELECT setting_value FROM app_settings WHERE setting_key = 'stagger_delay_minutes'", null);
        int delay = 5;
        if (cursor != null) {
            if (cursor.moveToFirst()) {
                try {
                    delay = Integer.parseInt(cursor.getString(0));
                } catch (NumberFormatException ignored) {}
            }
            cursor.close();
        }
        return delay;
    }

    public void setStaggerDelayMinutes(int delayMinutes) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("setting_key", "stagger_delay_minutes");
        cv.put("setting_value", String.valueOf(delayMinutes));
        db.insertWithOnConflict("app_settings", null, cv, SQLiteDatabase.CONFLICT_REPLACE);
    }

    public long insertMedication(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("name", med.getName());
        cv.put("eye", med.getEye());
        cv.put("is_tapering", med.isTapering() ? 1 : 0);
        cv.put("start_date", med.getStartDate());
        cv.put("duration_days", Math.max(1, med.getTotalDurationDays()));
        cv.put("created_at", System.currentTimeMillis());

        long medId = db.insert("medications", null, cv);
        if (medId != -1 && med.getPhases() != null) {
            for (MedPhase phase : med.getPhases()) {
                ContentValues pcv = new ContentValues();
                pcv.put("med_id", medId);
                pcv.put("phase_order", phase.getPhaseOrder());
                pcv.put("phase_name", phase.getPhaseName());
                pcv.put("start_date", phase.getStartDate());
                pcv.put("frequency", phase.getFrequency());
                pcv.put("duration_days", Math.max(1, phase.getDurationDays()));
                pcv.put("dose_times", phase.getDoseTimesString());
                db.insert("med_phases", null, pcv);
            }
        }
        return medId;
    }

    public void updateMedication(Medication med) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("name", med.getName());
        cv.put("eye", med.getEye());
        cv.put("is_tapering", med.isTapering() ? 1 : 0);
        cv.put("start_date", med.getStartDate());
        cv.put("duration_days", Math.max(1, med.getTotalDurationDays()));

        db.update("medications", cv, "id = ?", new String[]{String.valueOf(med.getId())});
        db.delete("med_phases", "med_id = ?", new String[]{String.valueOf(med.getId())});

        if (med.getPhases() != null) {
            for (MedPhase phase : med.getPhases()) {
                ContentValues pcv = new ContentValues();
                pcv.put("med_id", med.getId());
                pcv.put("phase_order", phase.getPhaseOrder());
                pcv.put("phase_name", phase.getPhaseName());
                pcv.put("start_date", phase.getStartDate());
                pcv.put("frequency", phase.getFrequency());
                pcv.put("duration_days", Math.max(1, phase.getDurationDays()));
                pcv.put("dose_times", phase.getDoseTimesString());
                db.insert("med_phases", null, pcv);
            }
        }
    }

    public void deleteMedication(long medId) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete("med_phases", "med_id = ?", new String[]{String.valueOf(medId)});
        db.delete("daily_logs", "med_id = ?", new String[]{String.valueOf(medId)});
        db.delete("medications", "id = ?", new String[]{String.valueOf(medId)});
    }

    public List<Medication> getAllMedications() {
        return getMedicationsForEye("ALL");
    }

    public List<Medication> getMedicationsForEye(String eye) {
        List<Medication> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor;
        if ("ALL".equalsIgnoreCase(eye) || eye == null) {
            cursor = db.rawQuery("SELECT id, name, eye, is_tapering, start_date, duration_days FROM medications ORDER BY id DESC", null);
        } else {
            cursor = db.rawQuery("SELECT id, name, eye, is_tapering, start_date, duration_days FROM medications WHERE UPPER(eye) = ? OR UPPER(eye) = 'BOTH' ORDER BY id DESC", new String[]{eye.toUpperCase()});
        }
        if (cursor != null) {
            while (cursor.moveToNext()) {
                Medication med = new Medication();
                med.setId(cursor.getLong(0));
                med.setName(cursor.getString(1));
                med.setEye(cursor.getString(2));
                med.setTapering(cursor.getInt(3) == 1);
                med.setStartDate(cursor.getString(4));
                med.setTotalDurationDays(cursor.getInt(5));
                med.setPhases(getPhasesForMedication(med.getId()));
                list.add(med);
            }
            cursor.close();
        }
        return list;
    }

    public List<MedPhase> getPhasesForMedication(long medId) {
        List<MedPhase> list = new ArrayList<>();
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.rawQuery("SELECT id, med_id, phase_order, phase_name, start_date, frequency, duration_days, dose_times FROM med_phases WHERE med_id = ? ORDER BY phase_order ASC", new String[]{String.valueOf(medId)});
        if (cursor != null) {
            while (cursor.moveToNext()) {
                MedPhase p = new MedPhase();
                p.setId(cursor.getLong(0));
                p.setMedicationId(cursor.getLong(1));
                p.setPhaseOrder(cursor.getInt(2));
                p.setPhaseName(cursor.getString(3));
                p.setStartDate(cursor.getString(4));
                p.setFrequency(cursor.getInt(5));
                p.setDurationDays(cursor.getInt(6));
                p.setDoseTimesString(cursor.getString(7));
                list.add(p);
            }
            cursor.close();
        }
        return list;
    }

    public void markDoseTaken(long medId, String date, int scheduledMinute, int doseIndex) {
        markDoseTaken(medId, "EYE", date, scheduledMinute, doseIndex, DateUtils.minuteToTimeString(scheduledMinute));
    }

    public void markDoseTaken(long medId, String eye, String date, int scheduledMinute, int doseIndex, String timeStr) {
        SQLiteDatabase db = getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put("med_id", medId);
        cv.put("date", date);
        cv.put("scheduled_minute", scheduledMinute);
        cv.put("staggered_minute", scheduledMinute);
        cv.put("dose_index", doseIndex);
        cv.put("status", DailyReminderItem.STATUS_TAKEN);
        cv.put("taken_timestamp", (timeStr != null ? timeStr : DateUtils.minuteToTimeString(scheduledMinute)));

        db.delete("daily_logs", "med_id = ? AND date = ? AND scheduled_minute = ? AND dose_index = ?",
                new String[]{String.valueOf(medId), date, String.valueOf(scheduledMinute), String.valueOf(doseIndex)});
        db.insert("daily_logs", null, cv);
    }

    public void unmarkDoseTaken(long medId, String eye, String dateStr, int scheduledMinute, int doseIndex) {
        undoDoseTaken(medId, dateStr, scheduledMinute, doseIndex);
    }

    public void undoDoseTaken(long medId, String date, int scheduledMinute, int doseIndex) {
        SQLiteDatabase db = getWritableDatabase();
        db.delete("daily_logs", "med_id = ? AND date = ? AND scheduled_minute = ? AND dose_index = ?",
                new String[]{String.valueOf(medId), date, String.valueOf(scheduledMinute), String.valueOf(doseIndex)});
    }

    public List<DailyReminderItem> getDailySchedule(String date) {
        return getDailyScheduleForEye(date, "ALL");
    }

    public List<DailyReminderItem> getDailyScheduleForEye(String date, String eyeFilter) {
        List<DailyReminderItem> items = new ArrayList<>();
        List<Medication> allMeds = getAllMedications();
        int staggerDelay = getStaggerDelayMinutes();
        int currentMinute = DateUtils.getCurrentMinuteOfDay();

        for (Medication med : allMeds) {
            if (!"ALL".equalsIgnoreCase(eyeFilter) && !med.getEye().equalsIgnoreCase(eyeFilter) && !"BOTH".equalsIgnoreCase(med.getEye())) {
                continue;
            }

            int dayOffset = DateUtils.daysBetween(med.getStartDate(), date);
            if (dayOffset < 0 || dayOffset >= med.getTotalDurationDays()) {
                continue;
            }

            int currentDay = dayOffset + 1;
            MedPhase activePhase = med.getActivePhaseForDate(date);
            if (activePhase == null && !med.getPhases().isEmpty()) {
                activePhase = med.getPhases().get(0);
            }

            if (activePhase != null) {
                List<Integer> times = activePhase.getDoseTimesList();
                if (times.isEmpty() && activePhase.getFrequency() > 0) {
                    times = DateUtils.generateStandardDoseTimes(activePhase.getFrequency(), 480, 0);
                }

                for (int i = 0; i < times.size(); i++) {
                    int scheduledMin = times.get(i);
                    DailyReminderItem item = new DailyReminderItem();
                    item.setMedicationId(med.getId());
                    item.setMedicationName(med.getName());
                    item.setEye(med.getEye());
                    item.setDateStr(date);
                    item.setScheduledMinute(scheduledMin);
                    item.setStaggeredMinute(scheduledMin);
                    item.setDoseIndex(i + 1);
                    item.setTotalDosesForDay(times.size());
                    item.setCurrentDay(currentDay);
                    item.setTotalDays(med.getTotalDurationDays());
                    item.setPhaseOrder(activePhase.getPhaseOrder());
                    item.setPhaseDescription(activePhase.getPhaseName());

                    checkLoggedStatus(item, date, currentMinute);
                    items.add(item);
                }
            }
        }

        applyAntiWashoutStaggering(items, staggerDelay);

        Collections.sort(items, new Comparator<DailyReminderItem>() {
            @Override
            public int compare(DailyReminderItem o1, DailyReminderItem o2) {
                return Integer.compare(o1.getStaggeredMinute(), o2.getStaggeredMinute());
            }
        });

        return items;
    }

    private void checkLoggedStatus(DailyReminderItem item, String date, int currentMinute) {
        SQLiteDatabase db = getReadableDatabase();
        Cursor cursor = db.rawQuery("SELECT id, status, taken_timestamp FROM daily_logs WHERE med_id = ? AND date = ? AND scheduled_minute = ? AND dose_index = ?",
                new String[]{String.valueOf(item.getMedicationId()), date, String.valueOf(item.getScheduledMinute()), String.valueOf(item.getDoseIndex())});
        if (cursor != null) {
            if (cursor.moveToFirst()) {
                item.setLogId(cursor.getLong(0));
                item.setStatus(cursor.getString(1));
                item.setTakenTimestamp(cursor.getString(2));
            } else {
                if (currentMinute > (item.getScheduledMinute() + 60)) {
                    item.setStatus(DailyReminderItem.STATUS_MISSED);
                } else {
                    item.setStatus(DailyReminderItem.STATUS_UPCOMING);
                }
            }
            cursor.close();
        }
    }

    private void applyAntiWashoutStaggering(List<DailyReminderItem> items, int staggerDelay) {
        Map<String, List<DailyReminderItem>> eyeMinMap = new HashMap<>();
        for (DailyReminderItem item : items) {
            String key = item.getEye().toUpperCase() + "_" + item.getScheduledMinute();
            if (!eyeMinMap.containsKey(key)) {
                eyeMinMap.put(key, new ArrayList<DailyReminderItem>());
            }
            eyeMinMap.get(key).add(item);
        }

        for (List<DailyReminderItem> group : eyeMinMap.values()) {
            if (group.size() > 1) {
                for (int i = 0; i < group.size(); i++) {
                    DailyReminderItem item = group.get(i);
                    item.setStaggeredMinute(item.getScheduledMinute() + (i * staggerDelay));
                }
            }
        }
    }
}
EOF

# ========================================================
# 6. AlarmSoundService.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/AlarmSoundService.java
package com.example.eyedropreminder;

import android.content.Context;
import android.media.AudioAttributes;
import android.media.AudioManager;
import android.media.Ringtone;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.PowerManager;
import android.os.VibrationEffect;
import android.os.Vibrator;
import android.util.Log;

public class AlarmSoundService {
    private static final String TAG = "AlarmSoundService";
    private static Ringtone sRingtone;
    private static Vibrator sVibrator;
    private static PowerManager.WakeLock sWakeLock;

    public static synchronized void acquireWakeLock(Context context) {
        if (sWakeLock == null) {
            PowerManager pm = (PowerManager) context.getSystemService(Context.POWER_SERVICE);
            if (pm != null) {
                sWakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "EyeDropReminder:AlarmWakeLock");
            }
        }
        if (sWakeLock != null && !sWakeLock.isHeld()) {
            sWakeLock.acquire(60 * 1000L);
        }
    }

    public static synchronized void releaseWakeLock() {
        if (sWakeLock != null && sWakeLock.isHeld()) {
            try {
                sWakeLock.release();
            } catch (Exception ignored) {}
        }
    }

    public static synchronized void playRingtone(Context context, String medName, String eye) {
        acquireWakeLock(context);
        stopRinging(context);

        try {
            Uri alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
            if (alarmUri == null) {
                alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
            }
            if (alarmUri == null) {
                alarmUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_RINGTONE);
            }

            sRingtone = RingtoneManager.getRingtone(context.getApplicationContext(), alarmUri);
            if (sRingtone != null) {
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.LOLLIPOP) {
                    AudioAttributes attrs = new AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .setLegacyStreamType(AudioManager.STREAM_ALARM)
                            .build();
                    sRingtone.setAudioAttributes(attrs);
                } else {
                    sRingtone.setStreamType(AudioManager.STREAM_ALARM);
                }
                sRingtone.play();
            }

            long[] pattern = {0, 600, 300, 600, 1000};
            sVibrator = (Vibrator) context.getSystemService(Context.VIBRATOR_SERVICE);
            if (sVibrator != null && sVibrator.hasVibrator()) {
                if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
                    sVibrator.vibrate(VibrationEffect.createWaveform(pattern, -1));
                } else {
                    sVibrator.vibrate(pattern, -1);
                }
            }
        } catch (Exception e) {
            Log.e(TAG, "Error playing alarm audio/vibration", e);
        }
    }

    public static synchronized void stopRinging(Context context) {
        try {
            if (sRingtone != null && sRingtone.isPlaying()) {
                sRingtone.stop();
                sRingtone = null;
            }
            if (sVibrator != null) {
                sVibrator.cancel();
                sVibrator = null;
            }
        } catch (Exception e) {
            Log.e(TAG, "Error stopping ringtone", e);
        } finally {
            releaseWakeLock();
        }
    }
}
EOF

# ========================================================
# 7. AlarmReceiver.java
# ========================================================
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
import android.util.Log;

import androidx.core.app.NotificationCompat;
import androidx.core.app.NotificationManagerCompat;

import java.util.Calendar;
import java.util.List;

public class AlarmReceiver extends BroadcastReceiver {
    private static final String TAG = "AlarmReceiver";
    public static final String CHANNEL_ID = "eyedrop_alarm_channel_high";

    public static final String ACTION_ALARM_TRIGGER = "com.example.eyedropreminder.ACTION_ALARM_TRIGGER";
    public static final String EXTRA_MED_ID = "EXTRA_MED_ID";
    public static final String EXTRA_MED_NAME = "EXTRA_MED_NAME";
    public static final String EXTRA_EYE = "EXTRA_EYE";
    public static final String EXTRA_SCHEDULED_MIN = "EXTRA_SCHEDULED_MIN";
    public static final String EXTRA_STAGGERED_MIN = "EXTRA_STAGGERED_MIN";
    public static final String EXTRA_DOSE_INDEX = "EXTRA_DOSE_INDEX";
    public static final String EXTRA_DAY_INDEX = "EXTRA_DAY_INDEX";
    public static final String EXTRA_TOTAL_DAYS = "EXTRA_TOTAL_DAYS";
    public static final String EXTRA_NOTIF_ID = "EXTRA_NOTIF_ID";

    public static int generateNotificationId(String eye, long medId, int minute, int doseIndex) {
        int eyePrefix = "RIGHT".equalsIgnoreCase(eye) ? 200000 : 100000;
        int medPart = (int) ((medId % 100) * 1000);
        int minPart = (minute % 1440) * 10;
        return eyePrefix + medPart + minPart + (doseIndex % 10);
    }

    public static void rescheduleAllAlarms(Context context) {
        scheduleAllAlarms(context);
    }

    @Override
    public void onReceive(Context context, Intent intent) {
        long medId = intent.getLongExtra(EXTRA_MED_ID, 0);
        String medName = intent.getStringExtra(EXTRA_MED_NAME);
        String eye = intent.getStringExtra(EXTRA_EYE);
        int scheduledMin = intent.getIntExtra(EXTRA_SCHEDULED_MIN, 0);
        int staggeredMin = intent.getIntExtra(EXTRA_STAGGERED_MIN, scheduledMin);
        int doseIndex = intent.getIntExtra(EXTRA_DOSE_INDEX, 1);
        int dayIndex = intent.getIntExtra(EXTRA_DAY_INDEX, 1);
        int totalDays = intent.getIntExtra(EXTRA_TOTAL_DAYS, 1);

        if (medName == null) medName = "Eye Drop";
        if (eye == null) eye = "EYE";

        int notifId = generateNotificationId(eye, medId, staggeredMin, doseIndex);

        AlarmSoundService.playRingtone(context, medName, eye);
        createNotificationChannel(context);

        Intent openAppIntent = new Intent(context, MainActivity.class);
        openAppIntent.setAction("ACTION_VIEW_DROP_" + notifId);
        openAppIntent.putExtra(EXTRA_EYE, eye);
        openAppIntent.setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        PendingIntent contentPi = PendingIntent.getActivity(
                context, notifId, openAppIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        Intent takenIntent = new Intent(context, NotificationActionReceiver.class);
        takenIntent.setAction(NotificationActionReceiver.ACTION_MARK_TAKEN);
        takenIntent.putExtra(EXTRA_MED_ID, medId);
        takenIntent.putExtra(EXTRA_EYE, eye);
        takenIntent.putExtra(EXTRA_SCHEDULED_MIN, scheduledMin);
        takenIntent.putExtra(EXTRA_DOSE_INDEX, doseIndex);
        takenIntent.putExtra(EXTRA_NOTIF_ID, notifId);
        PendingIntent takenPi = PendingIntent.getBroadcast(
                context, (notifId * 7) + 1, takenIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        Intent silenceIntent = new Intent(context, NotificationActionReceiver.class);
        silenceIntent.setAction(NotificationActionReceiver.ACTION_SILENCE);
        silenceIntent.putExtra(EXTRA_NOTIF_ID, notifId);
        PendingIntent silencePi = PendingIntent.getBroadcast(
                context, (notifId * 7) + 2, silenceIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        Intent dismissIntent = new Intent(context, NotificationActionReceiver.class);
        dismissIntent.setAction(NotificationActionReceiver.ACTION_DISMISS);
        dismissIntent.putExtra(EXTRA_NOTIF_ID, notifId);
        PendingIntent dismissPi = PendingIntent.getBroadcast(
                context, (notifId * 7) + 3, dismissIntent,
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        int color = "RIGHT".equalsIgnoreCase(eye) ? Color.parseColor("#2E7D32") : Color.parseColor("#D81B60");
        String timeStr = DateUtils.minuteToTimeString(staggeredMin);

        NotificationCompat.Builder builder = new NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.ic_dialog_info)
                .setContentTitle("👁 " + eye.toUpperCase() + " EYE: Time for " + medName)
                .setContentText("Dose " + doseIndex + " • Day " + dayIndex + " of " + totalDays + " (" + timeStr + ")")
                .setColor(color)
                .setColorized(true)
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setAutoCancel(true)
                .setContentIntent(contentPi)
                .setDeleteIntent(dismissPi)
                .addAction(android.R.drawable.checkbox_on_background, "✓ MARK AS TAKEN", takenPi)
                .addAction(android.R.drawable.ic_lock_silent_mode, "🔕 SILENCE", silencePi);

        try {
            NotificationManagerCompat.from(context).notify(notifId, builder.build());
        } catch (SecurityException se) {
            Log.e(TAG, "Notification permission missing", se);
        }
    }

    private static void createNotificationChannel(Context context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationManager nm = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm != null && nm.getNotificationChannel(CHANNEL_ID) == null) {
                NotificationChannel channel = new NotificationChannel(
                        CHANNEL_ID,
                        "Eye Drop Alarms",
                        NotificationManager.IMPORTANCE_HIGH
                );
                channel.setDescription("Critical alerts for cataract recovery eye drop schedule");
                channel.enableLights(true);
                channel.setLightColor(Color.MAGENTA);
                channel.enableVibration(true);
                channel.setBypassDnd(true);
                channel.setLockscreenVisibility(android.app.Notification.VISIBILITY_PUBLIC);
                nm.createNotificationChannel(channel);
            }
        }
    }

    public static void scheduleAllAlarms(Context context) {
        DatabaseHelper db = DatabaseHelper.getInstance(context);
        AlarmManager am = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        if (am == null) return;

        createNotificationChannel(context);

        String today = DateUtils.getTodayDateString();
        String tomorrow = DateUtils.addDays(today, 1);
        int currentMin = DateUtils.getCurrentMinuteOfDay();

        scheduleDayAlarms(context, am, db, today, currentMin);
        scheduleDayAlarms(context, am, db, tomorrow, -1);
    }

    private static void scheduleDayAlarms(Context context, AlarmManager am, DatabaseHelper db, String dateIso, int minFilter) {
        List<DailyReminderItem> items = db.getDailySchedule(dateIso);
        for (DailyReminderItem item : items) {
            if (item.isTaken()) continue;
            if (minFilter >= 0 && item.getStaggeredMinute() <= minFilter) continue;

            Calendar cal = Calendar.getInstance();
            try {
                java.text.SimpleDateFormat sdf = new java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US);
                java.util.Date d = sdf.parse(dateIso);
                if (d != null) cal.setTime(d);
            } catch (Exception ignored) {}

            cal.set(Calendar.HOUR_OF_DAY, item.getStaggeredMinute() / 60);
            cal.set(Calendar.MINUTE, item.getStaggeredMinute() % 60);
            cal.set(Calendar.SECOND, 0);
            cal.set(Calendar.MILLISECOND, 0);

            long triggerAt = cal.getTimeInMillis();
            if (triggerAt <= System.currentTimeMillis()) continue;

            int notifId = generateNotificationId(item.getEye(), item.getMedicationId(), item.getStaggeredMinute(), item.getDoseIndex());

            Intent intent = new Intent(context, AlarmReceiver.class);
            intent.setAction(ACTION_ALARM_TRIGGER);
            intent.putExtra(EXTRA_MED_ID, item.getMedicationId());
            intent.putExtra(EXTRA_MED_NAME, item.getMedicationName());
            intent.putExtra(EXTRA_EYE, item.getEye());
            intent.putExtra(EXTRA_SCHEDULED_MIN, item.getScheduledMinute());
            intent.putExtra(EXTRA_STAGGERED_MIN, item.getStaggeredMinute());
            intent.putExtra(EXTRA_DOSE_INDEX, item.getDoseIndex());
            intent.putExtra(EXTRA_DAY_INDEX, item.getCurrentDay());
            intent.putExtra(EXTRA_TOTAL_DAYS, item.getTotalDays());

            PendingIntent pi = PendingIntent.getBroadcast(
                    context, notifId, intent,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

            Intent showIntent = new Intent(context, MainActivity.class);
            PendingIntent showPi = PendingIntent.getActivity(
                    context, notifId + 500000, showIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                am.setAlarmClock(new AlarmManager.AlarmClockInfo(triggerAt, showPi), pi);
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.KITKAT) {
                am.setExact(AlarmManager.RTC_WAKEUP, triggerAt, pi);
            } else {
                am.set(AlarmManager.RTC_WAKEUP, triggerAt, pi);
            }
        }
    }
}
EOF

# ========================================================
# 8. NotificationActionReceiver.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/NotificationActionReceiver.java
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

import androidx.core.app.NotificationManagerCompat;

public class NotificationActionReceiver extends BroadcastReceiver {
    public static final String ACTION_MARK_TAKEN = "com.example.eyedropreminder.ACTION_MARK_TAKEN";
    public static final String ACTION_SILENCE = "com.example.eyedropreminder.ACTION_SILENCE";
    public static final String ACTION_DISMISS = "com.example.eyedropreminder.ACTION_DISMISS";

    @Override
    public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        int notifId = intent.getIntExtra(AlarmReceiver.EXTRA_NOTIF_ID, 0);

        AlarmSoundService.stopRinging(context);

        if (ACTION_MARK_TAKEN.equals(action)) {
            long medId = intent.getLongExtra(AlarmReceiver.EXTRA_MED_ID, 0);
            int scheduledMin = intent.getIntExtra(AlarmReceiver.EXTRA_SCHEDULED_MIN, 0);
            int doseIndex = intent.getIntExtra(AlarmReceiver.EXTRA_DOSE_INDEX, 1);
            String today = DateUtils.getTodayDateString();

            DatabaseHelper.getInstance(context).markDoseTaken(medId, today, scheduledMin, doseIndex);
            NotificationManagerCompat.from(context).cancel(notifId);
            AlarmReceiver.rescheduleAllAlarms(context);

        } else if (ACTION_SILENCE.equals(action)) {
            // Silence handled above
        } else if (ACTION_DISMISS.equals(action)) {
            NotificationManagerCompat.from(context).cancel(notifId);
        }
    }
}
EOF

# ========================================================
# 9. BootReceiver.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/BootReceiver.java
package com.example.eyedropreminder;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class BootReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        if (Intent.ACTION_BOOT_COMPLETED.equals(action)
                || Intent.ACTION_MY_PACKAGE_REPLACED.equals(action)
                || Intent.ACTION_TIME_CHANGED.equals(action)
                || Intent.ACTION_TIMEZONE_CHANGED.equals(action)) {
            AlarmReceiver.rescheduleAllAlarms(context);
        }
    }
}
EOF

echo "========================================================"
echo " Part 2 Setup Complete! Data Models & Alarms Created.  "
echo "========================================================"
```

---

### STEP 2: Update `.github/workflows/setup_ui_main.sh`

1. Open **`.github/workflows/setup_ui_main.sh`** on GitHub.
2. Click the **Pencil icon** (Edit this file).
3. Select everything (**`Ctrl + A`** or **`Cmd + A`**) and press **`Backspace` / `Delete`** to make it blank.
4. Copy the code block below and paste it into the editor.
5. Click **Commit changes...** -> **Commit directly to the `main` branch**.

```bash
#!/bin/bash
set -e

echo "========================================================"
echo " Setting up Eye Drop Reminder - Part 3: Layouts & UI"
echo "========================================================"

mkdir -p app/src/main/res/layout
mkdir -p app/src/main/java/com/example/eyedropreminder

# ========================================================
# 1. activity_main.xml (1-Page Unified Vertical Scroll)
# ========================================================
cat << 'EOF' > app/src/main/res/layout/activity_main.xml
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/rootLayout"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:orientation="vertical"
    android:background="#121212">

    <!-- Top App Bar -->
    <LinearLayout
        android:id="@+id/headerBar"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="horizontal"
        android:padding="16dp"
        android:gravity="center_vertical"
        android:background="#1E1E1E">

        <LinearLayout
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:orientation="vertical">

            <TextView
                android:id="@+id/tvAppTitle"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="Eye Drop Recovery"
                android:textSize="20sp"
                android:textStyle="bold"
                android:textColor="#FFFFFF" />

            <TextView
                android:id="@+id/tvCurrentDate"
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="Today"
                android:textSize="13sp"
                android:textColor="#94A3B8" />
        </LinearLayout>

        <Button
            android:id="@+id/btnAddMedication"
            android:layout_width="wrap_content"
            android:layout_height="44dp"
            android:text="+ ADD DROP"
            android:textStyle="bold"
            android:textSize="13sp"
            android:textColor="#FFFFFF"
            android:backgroundTint="#1565C0" />
    </LinearLayout>

    <!-- Filter Pill Bar -->
    <LinearLayout
        android:id="@+id/filterBar"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="horizontal"
        android:paddingStart="12dp"
        android:paddingEnd="12dp"
        android:paddingTop="8dp"
        android:paddingBottom="8dp"
        android:background="#181818">

        <Button
            android:id="@+id/btnFilterAll"
            android:layout_width="0dp"
            android:layout_height="40dp"
            android:layout_weight="1"
            android:text="ALL DOSES"
            android:textSize="11sp"
            android:textStyle="bold"
            android:textColor="#FFFFFF"
            android:layout_marginEnd="4dp"
            android:backgroundTint="#1565C0" />

        <Button
            android:id="@+id/btnFilterLeft"
            android:layout_width="0dp"
            android:layout_height="40dp"
            android:layout_weight="1"
            android:text="👁 LEFT"
            android:textSize="11sp"
            android:textStyle="bold"
            android:textColor="#FFFFFF"
            android:layout_marginStart="2dp"
            android:layout_marginEnd="2dp"
            android:backgroundTint="#334155" />

        <Button
            android:id="@+id/btnFilterRight"
            android:layout_width="0dp"
            android:layout_height="40dp"
            android:layout_weight="1"
            android:text="👁 RIGHT"
            android:textSize="11sp"
            android:textStyle="bold"
            android:textColor="#FFFFFF"
            android:layout_marginStart="4dp"
            android:backgroundTint="#334155" />
    </LinearLayout>

    <!-- Main Scrollable Content -->
    <ScrollView
        android:layout_width="match_parent"
        android:layout_height="match_parent"
        android:fillViewport="true">

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical"
            android:padding="16dp">

            <!-- Next Dose Due Hero Card -->
            <LinearLayout
                android:id="@+id/heroCard"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:padding="16dp"
                android:background="#1E1E1E"
                android:elevation="4dp"
                android:layout_marginBottom="18dp">

                <TextView
                    android:id="@+id/tvHeroHeader"
                    android:layout_width="wrap_content"
                    android:layout_height="wrap_content"
                    android:text="NEXT DOSE DUE"
                    android:textSize="12sp"
                    android:textStyle="bold"
                    android:textColor="#38BDF8"
                    android:letterSpacing="0.05" />

                <TextView
                    android:id="@+id/tvHeroTime"
                    android:layout_width="wrap_content"
                    android:layout_height="wrap_content"
                    android:text="--:-- --"
                    android:textSize="32sp"
                    android:textStyle="bold"
                    android:textColor="#FFFFFF"
                    android:layout_marginTop="2dp" />

                <TextView
                    android:id="@+id/tvHeroMed"
                    android:layout_width="wrap_content"
                    android:layout_height="wrap_content"
                    android:text="No upcoming drops scheduled"
                    android:textSize="15sp"
                    android:textStyle="bold"
                    android:textColor="#CBD5E1"
                    android:layout_marginTop="4dp" />

                <Button
                    android:id="@+id/btnHeroMarkTaken"
                    android:layout_width="match_parent"
                    android:layout_height="52dp"
                    android:text="✓ MARK AS TAKEN"
                    android:textSize="14sp"
                    android:textStyle="bold"
                    android:textColor="#FFFFFF"
                    android:backgroundTint="#2E7D32"
                    android:layout_marginTop="12dp"
                    android:visibility="gone" />
            </LinearLayout>

            <!-- Timeline Header -->
            <TextView
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="TODAY'S SCHEDULE"
                android:textSize="13sp"
                android:textStyle="bold"
                android:textColor="#94A3B8"
                android:letterSpacing="0.05"
                android:layout_marginBottom="8dp" />

            <!-- Timeline Container -->
            <LinearLayout
                android:id="@+id/timelineContainer"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:layout_marginBottom="24dp" />

            <!-- Active Medications Header -->
            <TextView
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="ACTIVE MEDICATIONS"
                android:textSize="13sp"
                android:textStyle="bold"
                android:textColor="#94A3B8"
                android:letterSpacing="0.05"
                android:layout_marginBottom="8dp" />

            <!-- Medications Container -->
            <LinearLayout
                android:id="@+id/medsContainer"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:layout_marginBottom="16dp" />

            <!-- Anti-Washout Delay Setting -->
            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="horizontal"
                android:gravity="center_vertical"
                android:padding="12dp"
                android:background="#1E1E1E">

                <TextView
                    android:id="@+id/tvStaggerLabel"
                    android:layout_width="0dp"
                    android:layout_height="wrap_content"
                    android:layout_weight="1"
                    android:text="Anti-Washout Delay:"
                    android:textSize="13sp"
                    android:textColor="#CBD5E1" />

                <Button
                    android:id="@+id/btnStaggerDelay"
                    android:layout_width="wrap_content"
                    android:layout_height="38dp"
                    android:text="5 Minutes"
                    android:textSize="12sp"
                    android:textColor="#FFFFFF"
                    android:backgroundTint="#334155" />
            </LinearLayout>

        </LinearLayout>
    </ScrollView>
</LinearLayout>
EOF

# ========================================================
# 2. MainActivity.java
# ========================================================
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/MainActivity.java
package com.example.eyedropreminder;

import android.Manifest;
import android.app.AlertDialog;
import android.app.DatePickerDialog;
import android.app.TimePickerDialog;
import android.content.Context;
import android.content.DialogInterface;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.graphics.Typeface;
import android.os.Build;
import android.os.Bundle;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.DatePicker;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.TimePicker;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.List;

public class MainActivity extends AppCompatActivity {
    private DatabaseHelper dbHelper;
    private String currentEyeFilter = "ALL";

    private Button btnFilterAll, btnFilterLeft, btnFilterRight, btnAddMedication, btnHeroMarkTaken, btnStaggerDelay;
    private TextView tvCurrentDate, tvHeroTime, tvHeroMed;
    private LinearLayout timelineContainer, medsContainer;

    private DailyReminderItem currentHeroDose = null;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        dbHelper = DatabaseHelper.getInstance(this);

        btnFilterAll = findViewById(R.id.btnFilterAll);
        btnFilterLeft = findViewById(R.id.btnFilterLeft);
        btnFilterRight = findViewById(R.id.btnFilterRight);
        btnAddMedication = findViewById(R.id.btnAddMedication);
        btnHeroMarkTaken = findViewById(R.id.btnHeroMarkTaken);
        btnStaggerDelay = findViewById(R.id.btnStaggerDelay);

        tvCurrentDate = findViewById(R.id.tvCurrentDate);
        tvHeroTime = findViewById(R.id.tvHeroTime);
        tvHeroMed = findViewById(R.id.tvHeroMed);

        timelineContainer = findViewById(R.id.timelineContainer);
        medsContainer = findViewById(R.id.medsContainer);

        tvCurrentDate.setText(DateUtils.formatDisplayDate(DateUtils.getTodayDateString()));

        // Request runtime notification permission on Android 13+
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                ActivityCompat.requestPermissions(this, new String[]{Manifest.permission.POST_NOTIFICATIONS}, 101);
            }
        }

        setupFilterListeners();
        setupHeroButton();
        setupAddButton();
        setupStaggerButton();

        // Handle target eye intent if opened from notification tap
        if (getIntent() != null && getIntent().hasExtra(DailyReminderItem.EXTRA_EYE)) {
            String targetEye = getIntent().getStringExtra(DailyReminderItem.EXTRA_EYE);
            if ("LEFT".equalsIgnoreCase(targetEye)) selectFilter("LEFT");
            else if ("RIGHT".equalsIgnoreCase(targetEye)) selectFilter("RIGHT");
        }
    }

    @Override
    protected void onResume() {
        super.onResume();
        AlarmSoundService.stopRinging(this);
        loadAllData();
        AlarmReceiver.rescheduleAllAlarms(this);
    }

    private void setupFilterListeners() {
        btnFilterAll.setOnClickListener(v -> selectFilter("ALL"));
        btnFilterLeft.setOnClickListener(v -> selectFilter("LEFT"));
        btnFilterRight.setOnClickListener(v -> selectFilter("RIGHT"));
    }

    private void selectFilter(String filter) {
        currentEyeFilter = filter;
        btnFilterAll.setBackgroundColor(filter.equals("ALL") ? Color.parseColor("#1565C0") : Color.parseColor("#334155"));
        btnFilterLeft.setBackgroundColor(filter.equals("LEFT") ? Color.parseColor("#D81B60") : Color.parseColor("#334155"));
        btnFilterRight.setBackgroundColor(filter.equals("RIGHT") ? Color.parseColor("#2E7D32") : Color.parseColor("#334155"));
        loadAllData();
    }

    private void setupHeroButton() {
        btnHeroMarkTaken.setOnClickListener(v -> {
            if (currentHeroDose != null) {
                dbHelper.markDoseTaken(currentHeroDose.getMedId(), currentHeroDose.getDateStr(), currentHeroDose.getScheduledMinute(), currentHeroDose.getDoseIndex());
                AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                loadAllData();
                Toast.makeText(MainActivity.this, "Marked as Taken!", Toast.LENGTH_SHORT).show();
            }
        });
    }

    private void setupAddButton() {
        btnAddMedication.setOnClickListener(v -> showAddEditMedicationDialog(null));
    }

    private void setupStaggerButton() {
        updateStaggerDelayButtonText();
        btnStaggerDelay.setOnClickListener(v -> {
            String[] options = {"5 Minutes", "10 Minutes", "15 Minutes"};
            int[] values = {5, 10, 15};
            int cur = dbHelper.getStaggerDelayMinutes();
            int checked = (cur == 10) ? 1 : (cur == 15 ? 2 : 0);

            new AlertDialog.Builder(MainActivity.this)
                    .setTitle("Anti-Washout Delay")
                    .setSingleChoiceItems(options, checked, (dialog, which) -> {
                        dbHelper.setStaggerDelayMinutes(values[which]);
                        updateStaggerDelayButtonText();
                        AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                        loadAllData();
                        dialog.dismiss();
                    })
                    .show();
        });
    }

    private void updateStaggerDelayButtonText() {
        btnStaggerDelay.setText(dbHelper.getStaggerDelayMinutes() + " Minutes");
    }

    public void loadAllData() {
        String todayIso = DateUtils.getTodayDateString();
        List<DailyReminderItem> timelineItems = dbHelper.getDailyScheduleForEye(todayIso, currentEyeFilter);
        int currentMin = DateUtils.getCurrentMinuteOfDay();

        // 1. Update Hero Card
        currentHeroDose = null;
        for (DailyReminderItem item : timelineItems) {
            if (!item.isTaken()) {
                currentHeroDose = item;
                break;
            }
        }

        if (currentHeroDose != null) {
            tvHeroTime.setText(currentHeroDose.getFormattedStaggeredTime());
            tvHeroMed.setText("👁 " + currentHeroDose.getEye().toUpperCase() + " EYE: " + currentHeroDose.getMedName() + " (Dose " + currentHeroDose.getDoseIndex() + ")");
            btnHeroMarkTaken.setVisibility(View.VISIBLE);
        } else {
            tvHeroTime.setText("--:-- --");
            tvHeroMed.setText("All doses completed for today! 🎉");
            btnHeroMarkTaken.setVisibility(View.GONE);
        }

        // 2. Render Timeline
        renderTimeline(timelineItems, currentMin);

        // 3. Render Active Medications
        renderMedications();
    }

    private void renderTimeline(List<DailyReminderItem> items, int currentMin) {
        timelineContainer.removeAllViews();

        if (items.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText("No drops scheduled for today under this filter.\nTap '+ ADD DROP' to add your medication.");
            empty.setTextColor(Color.parseColor("#94A3B8"));
            empty.setTextSize(14);
            empty.setPadding(16, 24, 16, 24);
            empty.setGravity(Gravity.CENTER);
            timelineContainer.addView(empty);
            return;
        }

        for (DailyReminderItem item : items) {
            LinearLayout card = new LinearLayout(this);
            card.setOrientation(LinearLayout.VERTICAL);
            card.setBackgroundColor(Color.parseColor("#1E1E1E"));
            card.setPadding(20, 16, 20, 16);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.bottomMargin = 14;
            card.setLayoutParams(lp);

            // Row 1: Time, Eye Badge, Status Badge
            LinearLayout row1 = new LinearLayout(this);
            row1.setOrientation(LinearLayout.HORIZONTAL);
            row1.setGravity(Gravity.CENTER_VERTICAL);

            TextView tvTime = new TextView(this);
            tvTime.setText(item.getFormattedStaggeredTime());
            tvTime.setTextSize(18);
            tvTime.setTypeface(null, Typeface.BOLD);
            tvTime.setTextColor(Color.WHITE);

            TextView tvEye = new TextView(this);
            tvEye.setText(" " + item.getEye().toUpperCase() + " ");
            tvEye.setTextSize(11);
            tvEye.setTypeface(null, Typeface.BOLD);
            tvEye.setTextColor(Color.WHITE);
            tvEye.setBackgroundColor(Color.parseColor(item.getEyeColorHex()));
            LinearLayout.LayoutParams eyeLp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            eyeLp.marginStart = 12;
            tvEye.setLayoutParams(eyeLp);
            tvEye.setPadding(8, 4, 8, 4);

            View spacer = new View(this);
            LinearLayout.LayoutParams spLp = new LinearLayout.LayoutParams(0, 1, 1f);
            spacer.setLayoutParams(spLp);

            TextView tvStatus = new TextView(this);
            String status = item.getStatus(currentMin);
            tvStatus.setText(" " + status + " ");
            tvStatus.setTextSize(11);
            tvStatus.setTypeface(null, Typeface.BOLD);
            tvStatus.setPadding(8, 4, 8, 4);

            if (DailyReminderItem.STATUS_TAKEN.equals(status)) {
                tvStatus.setBackgroundColor(Color.parseColor("#2E7D32"));
                tvStatus.setTextColor(Color.WHITE);
            } else if (DailyReminderItem.STATUS_MISSED.equals(status)) {
                tvStatus.setBackgroundColor(Color.parseColor("#D97706"));
                tvStatus.setTextColor(Color.WHITE);
            } else {
                tvStatus.setBackgroundColor(Color.parseColor("#1565C0"));
                tvStatus.setTextColor(Color.WHITE);
            }

            row1.addView(tvTime);
            row1.addView(tvEye);
            row1.addView(spacer);
            row1.addView(tvStatus);
            card.addView(row1);

            // Row 2: Medication Name
            TextView tvMed = new TextView(this);
            tvMed.setText(item.getMedName());
            tvMed.setTextSize(16);
            tvMed.setTypeface(null, Typeface.BOLD);
            tvMed.setTextColor(Color.WHITE);
            tvMed.setPadding(0, 8, 0, 2);
            card.addView(tvMed);

            // Row 3: Progress info
            TextView tvSub = new TextView(this);
            tvSub.setText("Dose " + item.getDoseIndex() + " of " + item.getTotalDosesToday() + " • Day " + item.getCurrentDay() + " of " + item.getTotalDays());
            tvSub.setTextSize(12);
            tvSub.setTextColor(Color.parseColor("#94A3B8"));
            card.addView(tvSub);

            // Row 4: Action Button (52dp)
            Button btnAction = new Button(this);
            LinearLayout.LayoutParams btnLp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, 120);
            btnLp.topMargin = 12;
            btnAction.setLayoutParams(btnLp);
            btnAction.setTextSize(13);
            btnAction.setTypeface(null, Typeface.BOLD);

            if (item.isTaken()) {
                btnAction.setText("✓ TAKEN (Tap to Undo)");
                btnAction.setBackgroundColor(Color.parseColor("#334155"));
                btnAction.setTextColor(Color.parseColor("#CBD5E1"));
                btnAction.setOnClickListener(v -> {
                    dbHelper.unmarkDoseTaken(item.getMedId(), item.getEye(), item.getDateStr(), item.getScheduledMinute(), item.getDoseIndex());
                    AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                    loadAllData();
                });
            } else {
                btnAction.setText("✓ MARK AS TAKEN");
                btnAction.setBackgroundColor(Color.parseColor("#2E7D32"));
                btnAction.setTextColor(Color.WHITE);
                btnAction.setOnClickListener(v -> {
                    dbHelper.markDoseTaken(item.getMedId(), item.getDateStr(), item.getScheduledMinute(), item.getDoseIndex());
                    AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                    loadAllData();
                });
            }
            card.addView(btnAction);

            timelineContainer.addView(card);
        }
    }

    private void renderMedications() {
        medsContainer.removeAllViews();
        List<Medication> list = dbHelper.getMedicationsForEye(currentEyeFilter);

        if (list.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText("No medications found.");
            empty.setTextColor(Color.parseColor("#94A3B8"));
            empty.setTextSize(14);
            empty.setPadding(16, 12, 16, 12);
            medsContainer.addView(empty);
            return;
        }

        for (Medication med : list) {
            LinearLayout card = new LinearLayout(this);
            card.setOrientation(LinearLayout.VERTICAL);
            card.setBackgroundColor(Color.parseColor("#1E1E1E"));
            card.setPadding(18, 14, 18, 14);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.bottomMargin = 12;
            card.setLayoutParams(lp);

            // Title & Eye
            LinearLayout topRow = new LinearLayout(this);
            topRow.setOrientation(LinearLayout.HORIZONTAL);
            topRow.setGravity(Gravity.CENTER_VERTICAL);

            TextView tvName = new TextView(this);
            tvName.setText(med.getName());
            tvName.setTextSize(16);
            tvName.setTypeface(null, Typeface.BOLD);
            tvName.setTextColor(Color.WHITE);

            TextView tvEye = new TextView(this);
            tvEye.setText(" " + med.getEye().toUpperCase() + " ");
            tvEye.setTextSize(11);
            tvEye.setTypeface(null, Typeface.BOLD);
            tvEye.setTextColor(Color.WHITE);
            tvEye.setBackgroundColor(Color.parseColor(med.getEyeColorHex()));
            LinearLayout.LayoutParams eyeLp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            eyeLp.marginStart = 10;
            tvEye.setLayoutParams(eyeLp);
            tvEye.setPadding(6, 2, 6, 2);

            topRow.addView(tvName);
            topRow.addView(tvEye);
            card.addView(topRow);

            // Schedule & Dates
            TextView tvDates = new TextView(this);
            tvDates.setText("📅 " + med.getFormattedDateRange());
            tvDates.setTextSize(12);
            tvDates.setTextColor(Color.parseColor("#38BDF8"));
            tvDates.setPadding(0, 6, 0, 2);
            card.addView(tvDates);

            // Frequency
            TextView tvFreq = new TextView(this);
            if (med.isTapering()) {
                tvFreq.setText("Tapering Schedule (" + med.getPhases().size() + " Phases)");
            } else if (med.getFixedPhase() != null) {
                tvFreq.setText("Fixed: " + med.getFixedPhase().getFrequency() + "x daily (" + med.getFixedPhase().getFormattedTimesSummary() + ")");
            } else {
                tvFreq.setText("Standard Schedule");
            }
            tvFreq.setTextSize(12);
            tvFreq.setTextColor(Color.parseColor("#94A3B8"));
            card.addView(tvFreq);

            // Buttons: Edit / Delete
            LinearLayout btnRow = new LinearLayout(this);
            btnRow.setOrientation(LinearLayout.HORIZONTAL);
            btnRow.setPadding(0, 8, 0, 0);

            Button btnEdit = new Button(this);
            btnEdit.setText("✏ EDIT");
            btnEdit.setTextSize(11);
            btnEdit.setTextColor(Color.WHITE);
            btnEdit.setBackgroundColor(Color.parseColor("#334155"));
            btnEdit.setOnClickListener(v -> showAddEditMedicationDialog(med));

            Button btnDelete = new Button(this);
            btnDelete.setText("🗑 DELETE");
            btnDelete.setTextSize(11);
            btnDelete.setTextColor(Color.WHITE);
            btnDelete.setBackgroundColor(Color.parseColor("#B91C1C"));
            LinearLayout.LayoutParams delLp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            delLp.marginStart = 12;
            btnDelete.setLayoutParams(delLp);

            btnDelete.setOnClickListener(v -> new AlertDialog.Builder(MainActivity.this)
                    .setTitle("Delete Medication?")
                    .setMessage("Are you sure you want to remove " + med.getName() + "?")
                    .setPositiveButton("DELETE", (dialog, which) -> {
                        dbHelper.deleteMedication(med.getId());
                        AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                        loadAllData();
                    })
                    .setNegativeButton("CANCEL", null)
                    .show());

            btnRow.addView(btnEdit);
            btnRow.addView(btnDelete);
            card.addView(btnRow);

            medsContainer.addView(card);
        }
    }

    // ========================================================
    // Comprehensive Add / Edit Medication Dialog
    // Includes: Eye, Fixed/Taper, Start Date, Duration (Days)
    // ========================================================
    private void showAddEditMedicationDialog(Medication existingMed) {
        boolean isEdit = (existingMed != null);
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle(isEdit ? "Edit Eye Drop" : "Add Eye Drop Schedule");

        ScrollView sv = new ScrollView(this);
        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(24, 16, 24, 16);
        sv.addView(layout);

        // 1. Medication Name
        TextView tvNameLabel = new TextView(this);
        tvNameLabel.setText("Medication Name:");
        tvNameLabel.setTypeface(null, Typeface.BOLD);
        layout.addView(tvNameLabel);

        EditText etName = new EditText(this);
        etName.setHint("e.g., Pred Forte, Vigamox");
        if (isEdit) etName.setText(existingMed.getName());
        layout.addView(etName);

        // 2. Target Eye
        TextView tvEyeLabel = new TextView(this);
        tvEyeLabel.setText("Target Eye:");
        tvEyeLabel.setTypeface(null, Typeface.BOLD);
        tvEyeLabel.setPadding(0, 14, 0, 6);
        layout.addView(tvEyeLabel);

        final String[] chosenEye = {isEdit ? existingMed.getEye() : ("RIGHT".equals(currentEyeFilter) ? "RIGHT" : "LEFT")};
        LinearLayout eyeRow = new LinearLayout(this);
        eyeRow.setOrientation(LinearLayout.HORIZONTAL);

        Button btnEyeLeft = new Button(this);
        btnEyeLeft.setText("👁 LEFT");
        btnEyeLeft.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        Button btnEyeRight = new Button(this);
        btnEyeRight.setText("👁 RIGHT");
        btnEyeRight.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));

        Runnable updateEyeStyles = () -> {
            btnEyeLeft.setBackgroundColor("LEFT".equals(chosenEye[0]) ? Color.parseColor("#D81B60") : Color.parseColor("#334155"));
            btnEyeLeft.setTextColor(Color.WHITE);
            btnEyeRight.setBackgroundColor("RIGHT".equals(chosenEye[0]) ? Color.parseColor("#2E7D32") : Color.parseColor("#334155"));
            btnEyeRight.setTextColor(Color.WHITE);
        };
        updateEyeStyles.run();

        btnEyeLeft.setOnClickListener(v -> { chosenEye[0] = "LEFT"; updateEyeStyles.run(); });
        btnEyeRight.setOnClickListener(v -> { chosenEye[0] = "RIGHT"; updateEyeStyles.run(); });

        eyeRow.addView(btnEyeLeft);
        eyeRow.addView(btnEyeRight);
        layout.addView(eyeRow);

        // 3. Start Date Selector
        TextView tvStartLabel = new TextView(this);
        tvStartLabel.setText("Treatment Start Date:");
        tvStartLabel.setTypeface(null, Typeface.BOLD);
        tvStartLabel.setPadding(0, 14, 0, 4);
        layout.addView(tvStartLabel);

        final String[] startDateIso = {isEdit ? existingMed.getStartDate() : DateUtils.getTodayDateString()};
        final int[] totalDuration = {isEdit ? Math.max(1, existingMed.getTotalDurationDays()) : 14};

        Button btnStartDate = new Button(this);
        btnStartDate.setBackgroundColor(Color.parseColor("#1E293B"));
        btnStartDate.setTextColor(Color.WHITE);

        TextView tvDatePreview = new TextView(this);
        tvDatePreview.setTextSize(12);
        tvDatePreview.setTextColor(Color.parseColor("#0284C7"));
        tvDatePreview.setPadding(0, 4, 0, 10);

        Runnable updateDatePreviews = () -> {
            btnStartDate.setText("📅 " + DateUtils.formatDisplayDate(startDateIso[0]));
            String endD = DateUtils.addDays(startDateIso[0], Math.max(0, totalDuration[0] - 1));
            tvDatePreview.setText("Schedule: " + DateUtils.formatDisplayDate(startDateIso[0]) + " ➔ " + DateUtils.formatDisplayDate(endD) + " (" + totalDuration[0] + " days total)");
        };
        updateDatePreviews.run();

        btnStartDate.setOnClickListener(v -> {
            Calendar cal = Calendar.getInstance();
            try {
                SimpleDateFormat sdf = new SimpleDateFormat("yyyy-MM-dd", Locale.US);
                cal.setTime(sdf.parse(startDateIso[0]));
            } catch (Exception ignored) {}

            new DatePickerDialog(MainActivity.this, (view, year, month, dayOfMonth) -> {
                startDateIso[0] = String.format(Locale.US, "%04d-%02d-%02d", year, month + 1, dayOfMonth);
                updateDatePreviews.run();
            }, cal.get(Calendar.YEAR), cal.get(Calendar.MONTH), cal.get(Calendar.DAY_OF_MONTH)).show();
        });

        layout.addView(btnStartDate);

        // 4. Duration Selector (Days)
        TextView tvDurationLabel = new TextView(this);
        tvDurationLabel.setText("Treatment Duration (Total Days):");
        tvDurationLabel.setTypeface(null, Typeface.BOLD);
        tvDurationLabel.setPadding(0, 10, 0, 4);
        layout.addView(tvDurationLabel);

        LinearLayout durationPresets = new LinearLayout(this);
        durationPresets.setOrientation(LinearLayout.HORIZONTAL);

        int[] presets = {5, 7, 10, 14, 21, 28, 30};
        EditText etCustomDays = new EditText(this);
        etCustomDays.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
        etCustomDays.setText(String.valueOf(totalDuration[0]));

        etCustomDays.addTextChangedListener(new android.text.TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {}
            @Override public void afterTextChanged(android.text.Editable s) {
                try {
                    int val = Integer.parseInt(s.toString().trim());
                    if (val > 0) {
                        totalDuration[0] = val;
                        updateDatePreviews.run();
                    }
                } catch (NumberFormatException ignored) {}
            }
        });

        for (int p : presets) {
            Button b = new Button(this);
            b.setText(p + "d");
            b.setTextSize(11);
            b.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
            b.setBackgroundColor(Color.parseColor("#334155"));
            b.setTextColor(Color.WHITE);
            b.setOnClickListener(v -> {
                totalDuration[0] = p;
                etCustomDays.setText(String.valueOf(p));
                updateDatePreviews.run();
            });
            durationPresets.addView(b);
        }
        layout.addView(durationPresets);

        TextView tvCustomDaysLabel = new TextView(this);
        tvCustomDaysLabel.setText("Or Enter Custom Days:");
        tvCustomDaysLabel.setTextSize(11);
        tvCustomDaysLabel.setPadding(0, 6, 0, 0);
        layout.addView(tvCustomDaysLabel);
        layout.addView(etCustomDays);
        layout.addView(tvDatePreview);

        // 5. Daily Frequency Selector (Drops per day)
        TextView tvFreqLabel = new TextView(this);
        tvFreqLabel.setText("Daily Frequency:");
        tvFreqLabel.setTypeface(null, Typeface.BOLD);
        tvFreqLabel.setPadding(0, 8, 0, 4);
        layout.addView(tvFreqLabel);

        final int[] frequency = {isEdit && existingMed.getFixedPhase() != null ? existingMed.getFixedPhase().getFrequency() : 4};
        final List<Integer> doseTimes = new ArrayList<>();
        if (isEdit && existingMed.getFixedPhase() != null && !existingMed.getFixedPhase().getDoseTimesList().isEmpty()) {
            doseTimes.addAll(existingMed.getFixedPhase().getDoseTimesList());
        } else {
            doseTimes.addAll(DateUtils.generateStandardDoseTimes(frequency[0], 480, 0));
        }

        LinearLayout doseBadgesLayout = new LinearLayout(this);
        doseBadgesLayout.setOrientation(LinearLayout.HORIZONTAL);
        doseBadgesLayout.setPadding(0, 4, 0, 10);

        Runnable refreshDoseBadges = () -> {
            doseBadgesLayout.removeAllViews();
            for (int i = 0; i < doseTimes.size(); i++) {
                final int index = i;
                Button timeBtn = new Button(this);
                timeBtn.setText(DateUtils.minuteToTimeString(doseTimes.get(i)));
                timeBtn.setTextSize(10);
                timeBtn.setBackgroundColor(Color.parseColor("#1565C0"));
                timeBtn.setTextColor(Color.WHITE);
                LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);
                lp.marginEnd = 6;
                timeBtn.setLayoutParams(lp);

                timeBtn.setOnClickListener(v -> {
                    int curMin = doseTimes.get(index);
                    new TimePickerDialog(MainActivity.this, (view, hourOfDay, minute) -> {
                        doseTimes.set(index, hourOfDay * 60 + minute);
                        Collections.sort(doseTimes);
                        v.post(() -> doseBadgesLayout.requestLayout());
                    }, curMin / 60, curMin % 60, false).show();
                });
                doseBadgesLayout.addView(timeBtn);
            }
        };

        LinearLayout freqRow = new LinearLayout(this);
        freqRow.setOrientation(LinearLayout.HORIZONTAL);
        int[] freqs = {1, 2, 3, 4, 5, 6};
        for (int f : freqs) {
            Button fb = new Button(this);
            fb.setText(f + "x");
            fb.setLayoutParams(new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f));
            fb.setBackgroundColor(frequency[0] == f ? Color.parseColor("#1565C0") : Color.parseColor("#334155"));
            fb.setTextColor(Color.WHITE);
            fb.setOnClickListener(v -> {
                frequency[0] = f;
                doseTimes.clear();
                doseTimes.addAll(DateUtils.generateStandardDoseTimes(f, 480, 0));
                refreshDoseBadges.run();
                for (int j = 0; j < freqRow.getChildCount(); j++) {
                    View c = freqRow.getChildAt(j);
                    if (c instanceof Button) {
                        c.setBackgroundColor(Color.parseColor("#334155"));
                    }
                }
                fb.setBackgroundColor(Color.parseColor("#1565C0"));
            });
            freqRow.addView(fb);
        }
        layout.addView(freqRow);

        TextView tvTimesHint = new TextView(this);
        tvTimesHint.setText("Scheduled Times (Tap any badge to adjust time):");
        tvTimesHint.setTextSize(11);
        tvTimesHint.setPadding(0, 8, 0, 2);
        layout.addView(tvTimesHint);

        refreshDoseBadges.run();
        layout.addView(doseBadgesLayout);

        builder.setView(sv);

        builder.setPositiveButton("SAVE SCHEDULE", (dialog, which) -> {
            String name = etName.getText().toString().trim();
            if (name.isEmpty()) name = "Eye Drop";

            Medication medToSave = (isEdit) ? existingMed : new Medication();
            medToSave.setName(name);
            medToSave.setEye(chosenEye[0]);
            medToSave.setStartDate(startDateIso[0]);
            medToSave.setTotalDurationDays(Math.max(1, totalDuration[0]));
            medToSave.setTapering(false);

            MedPhase fixedPhase = new MedPhase(1, frequency[0], totalDuration[0], "");
            fixedPhase.setPhaseName("Standard");
            fixedPhase.setStartDate(startDateIso[0]);
            fixedPhase.setDoseTimesFromList(doseTimes);

            List<MedPhase> phases = new ArrayList<>();
            phases.add(fixedPhase);
            medToSave.setPhases(phases);

            if (isEdit) {
                dbHelper.updateMedication(medToSave);
            } else {
                dbHelper.insertMedication(medToSave);
            }

            AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
            loadAllData();
            Toast.makeText(MainActivity.this, "Medication schedule saved!", Toast.LENGTH_SHORT).show();
        });

        builder.setNegativeButton("CANCEL", null);
        builder.show();
    }
}
EOF

echo "========================================================"
echo " Part 3 Setup Complete! MainActivity & Layout Created. "
echo "========================================================"