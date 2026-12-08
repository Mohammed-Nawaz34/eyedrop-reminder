package com.example.eyedropreminder;

public class EyeDropReminder {
    private int id;
    private String medicineName;
    private String targetEye;
    private String capColor;
    private int hour;
    private int minute;
    private String lastTakenDate;

    public EyeDropReminder(int id, String medicineName, String targetEye, String capColor, int hour, int minute, String lastTakenDate) {
        this.id = id;
        this.medicineName = medicineName;
        this.targetEye = targetEye;
        this.capColor = capColor;
        this.hour = hour;
        this.minute = minute;
        this.lastTakenDate = lastTakenDate;
    }

    public int getId() { return id; }
    public String getMedicineName() { return medicineName; }
    public String getTargetEye() { return targetEye; }
    public String getCapColor() { return capColor; }
    public int getHour() { return hour; }
    public int getMinute() { return minute; }
    public String getLastTakenDate() { return lastTakenDate; }

    public String getFormattedTime() {
        int displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
        String amPm = hour >= 12 ? "PM" : "AM";
        return String.format("%02d:%02d %s", displayHour, minute, amPm);
    }
}