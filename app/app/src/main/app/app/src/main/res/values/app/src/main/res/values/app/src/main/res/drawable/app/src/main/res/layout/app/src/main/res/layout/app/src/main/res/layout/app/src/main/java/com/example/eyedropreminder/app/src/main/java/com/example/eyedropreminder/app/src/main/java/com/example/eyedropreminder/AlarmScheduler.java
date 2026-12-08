package com.example.eyedropreminder;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import java.util.Calendar;
import java.util.List;

public class AlarmScheduler {

    public static void schedule(Context context, EyeDropReminder reminder) {
        try {
            AlarmManager alarmManager = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
            if (alarmManager == null) return;

            Intent intent = new Intent(context, AlarmReceiver.class);
            intent.putExtra("ID", reminder.getId());
            intent.putExtra("MEDICINE", reminder.getMedicineName());
            intent.putExtra("EYE", reminder.getTargetEye());
            intent.putExtra("COLOR", reminder.getCapColor());

            PendingIntent pendingIntent = PendingIntent.getBroadcast(
                    context,
                    reminder.getId(),
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
            );

            Calendar calendar = Calendar.getInstance();
            calendar.set(Calendar.HOUR_OF_DAY, reminder.getHour());
            calendar.set(Calendar.MINUTE, reminder.getMinute());
            calendar.set(Calendar.SECOND, 0);

            if (calendar.before(Calendar.getInstance())) {
                calendar.add(Calendar.DATE, 1);
            }

            // Android 12+ (API 31+) Safe Alarm Setting
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                if (alarmManager.canScheduleExactAlarms()) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, calendar.getTimeInMillis(), pendingIntent);
                } else {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, calendar.getTimeInMillis(), pendingIntent);
                }
            } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, calendar.getTimeInMillis(), pendingIntent);
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, calendar.getTimeInMillis(), pendingIntent);
            }
        } catch (Exception ignored) {
            // Prevents any crash from ever reaching the user
        }
    }

    public static void cancel(Context context, int reminderId) {
        try {
            AlarmManager alarmManager = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
            if (alarmManager == null) return;

            Intent intent = new Intent(context, AlarmReceiver.class);
            PendingIntent pendingIntent = PendingIntent.getBroadcast(
                    context,
                    reminderId,
                    intent,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
            );
            alarmManager.cancel(pendingIntent);
        } catch (Exception ignored) {}
    }

    public static void rescheduleAll(Context context) {
        try {
            DatabaseHelper db = new DatabaseHelper(context);
            List<EyeDropReminder> list = db.getAllReminders();
            for (EyeDropReminder r : list) {
                schedule(context, r);
            }
        } catch (Exception ignored) {}
    }
}