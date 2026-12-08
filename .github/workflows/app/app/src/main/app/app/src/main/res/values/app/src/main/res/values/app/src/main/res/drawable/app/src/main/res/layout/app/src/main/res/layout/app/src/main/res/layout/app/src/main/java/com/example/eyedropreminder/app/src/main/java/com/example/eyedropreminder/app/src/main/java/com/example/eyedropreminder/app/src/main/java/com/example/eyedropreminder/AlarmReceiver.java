package com.example.eyedropreminder;

import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.media.AudioAttributes;
import android.media.RingtoneManager;
import android.net.Uri;
import android.os.Build;
import androidx.core.app.NotificationCompat;

public class AlarmReceiver extends BroadcastReceiver {
    private static final String CHANNEL_ID = "EYE_DROP_ALARM_CHANNEL";

    @Override
    public void onReceive(Context context, Intent intent) {
        int id = intent.getIntExtra("ID", 0);
        String medicine = intent.getStringExtra("MEDICINE");
        String eye = intent.getStringExtra("EYE");
        String color = intent.getStringExtra("COLOR");

        if (medicine == null) medicine = "Eye Drop";
        if (eye == null) eye = "Eye";
        if (color == null) color = "Drop Bottle";

        NotificationManager manager = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        Uri alarmSound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM);
        if (alarmSound == null) {
            alarmSound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION);
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel channel = new NotificationChannel(
                    CHANNEL_ID,
                    "Eye Drop High Priority Alarms",
                    NotificationManager.IMPORTANCE_HIGH
            );
            AudioAttributes audioAttributes = new AudioAttributes.Builder()
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .build();
            channel.setSound(alarmSound, audioAttributes);
            channel.enableVibration(true);
            channel.setVibrationPattern(new long[]{0, 500, 200, 500, 200, 500});
            if (manager != null) manager.createNotificationChannel(channel);
        }

        // Action 1: Mark as Taken
        Intent takenIntent = new Intent(context, NotificationActionReceiver.class);
        takenIntent.setAction("ACTION_MARK_TAKEN");
        takenIntent.putExtra("ID", id);
        PendingIntent takenPendingIntent = PendingIntent.getBroadcast(
                context, id * 10 + 1, takenIntent, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        // Action 2: 5-Minute Wait Timer
        Intent waitIntent = new Intent(context, NotificationActionReceiver.class);
        waitIntent.setAction("ACTION_WAIT_5_MINS");
        waitIntent.putExtra("ID", id);
        waitIntent.putExtra("MEDICINE", medicine);
        waitIntent.putExtra("EYE", eye);
        waitIntent.putExtra("COLOR", color);
        PendingIntent waitPendingIntent = PendingIntent.getBroadcast(
                context, id * 10 + 2, waitIntent, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        NotificationCompat.Builder builder = new NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.ic_dialog_alert)
                .setContentTitle("👁️ " + eye + ": " + medicine)
                .setContentText("Bottle Cap: " + color)
                .setStyle(new NotificationCompat.BigTextStyle()
                        .bigText("Time to apply " + medicine + " to " + eye + ".\nCap Color: " + color + ".\n\n⚠️ Wait 5 mins before next drop!"))
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setSound(alarmSound)
                .setVibrate(new long[]{0, 500, 200, 500, 200, 500})
                .setAutoCancel(true)
                .addAction(android.R.drawable.checkbox_on_background, "MARK AS TAKEN", takenPendingIntent)
                .addAction(android.R.drawable.ic_lock_idle_alarm, "WAIT 5 MINS", waitPendingIntent);

        if (manager != null) {
            manager.notify(id, builder.build());
        }

        // Re-schedule for tomorrow if it's an existing schedule
        if (id > 0) {
            DatabaseHelper db = new DatabaseHelper(context);
            for (EyeDropReminder r : db.getAllReminders()) {
                if (r.getId() == id) {
                    AlarmScheduler.schedule(context, r);
                    break;
                }
            }
        }
    }
}