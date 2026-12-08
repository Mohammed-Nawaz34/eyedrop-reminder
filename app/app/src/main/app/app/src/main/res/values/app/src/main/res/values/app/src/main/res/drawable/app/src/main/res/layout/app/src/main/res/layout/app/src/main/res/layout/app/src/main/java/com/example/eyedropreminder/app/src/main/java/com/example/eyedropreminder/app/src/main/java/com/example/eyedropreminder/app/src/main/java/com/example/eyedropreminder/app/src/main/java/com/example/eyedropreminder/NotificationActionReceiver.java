package com.example.eyedropreminder;

import android.app.AlarmManager;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.os.Build;
import android.widget.Toast;

public class NotificationActionReceiver extends BroadcastReceiver {

    @Override
    public void onReceive(Context context, Intent intent) {
        String action = intent.getAction();
        int id = intent.getIntExtra("ID", 0);

        // 1. Immediately silence loud alarm sound
        Intent stopSound = new Intent(context, AlarmSoundService.class);
        stopSound.setAction("STOP_ALARM");
        context.startService(stopSound);

        // 2. Dismiss notification
        NotificationManager manager = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        if (manager != null) {
            manager.cancel(id);
        }

        if ("ACTION_MARK_TAKEN".equals(action)) {
            DatabaseHelper db = new DatabaseHelper(context);
            db.markAsTaken(id);
            Toast.makeText(context, "Recorded: Marked as taken!", Toast.LENGTH_SHORT).show();

            Intent updateUI = new Intent("com.example.eyedropreminder.REFRESH_UI");
            context.sendBroadcast(updateUI);

        } else if ("ACTION_WAIT_5_MINS".equals(action)) {
            String medicine = intent.getStringExtra("MEDICINE");
            String eye = intent.getStringExtra("EYE");
            String color = intent.getStringExtra("COLOR");

            AlarmManager alarmManager = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
            Intent alarmIntent = new Intent(context, AlarmReceiver.class);
            alarmIntent.putExtra("ID", id);
            alarmIntent.putExtra("MEDICINE", medicine + " (5m Interval)");
            alarmIntent.putExtra("EYE", eye);
            alarmIntent.putExtra("COLOR", color);

            PendingIntent pi = PendingIntent.getBroadcast(
                    context, id * 100 + 99, alarmIntent, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

            long fiveMinsFromNow = System.currentTimeMillis() + (5 * 60 * 1000);

            if (alarmManager != null) {
                AlarmManager.AlarmClockInfo info = new AlarmManager.AlarmClockInfo(fiveMinsFromNow, pi);
                alarmManager.setAlarmClock(info, pi);
            }

            Toast.makeText(context, "5-Minute timer set for next eye drop!", Toast.LENGTH_SHORT).show();
        }
    }
}