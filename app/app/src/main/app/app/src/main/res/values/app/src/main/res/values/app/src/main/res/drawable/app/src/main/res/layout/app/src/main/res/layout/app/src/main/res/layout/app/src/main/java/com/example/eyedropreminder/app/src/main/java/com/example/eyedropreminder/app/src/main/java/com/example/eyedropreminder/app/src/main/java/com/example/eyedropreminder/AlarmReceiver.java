package com.example.eyedropreminder;

import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.media.AudioAttributes;
import android.media.RingtoneManager;
import android.os.Build;
import androidx.core.app.NotificationCompat;

public class AlarmReceiver extends BroadcastReceiver {
    public static final String CHANNEL_ID = "EYE_DROP_CRITICAL_ALARM";

    @Override
    public void onReceive(Context context, Intent intent) {
        int id = intent.getIntExtra("ID", (int) System.currentTimeMillis());
        String medicine = intent.getStringExtra("MEDICINE");
        String eye = intent.getStringExtra("EYE");
        String color = intent.getStringExtra("COLOR");

        if (medicine == null) medicine = "Scheduled Eye Drop";
        if (eye == null) eye = "Eye";
        if (color == null) color = "Standard";

        // 1. Play loud physical sound through USAGE_ALARM (bypasses silent/vibrate)
        Intent soundIntent = new Intent(context, AlarmSoundService.class);
        context.startService(soundIntent);

        // 2. Build High-Priority Notification
        NotificationManager manager = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationChannel channel = new NotificationChannel(
                    CHANNEL_ID,
                    "Urgent Eye Drop Alarms",
                    NotificationManager.IMPORTANCE_HIGH
            );
            channel.setDescription("Critical cataract medication reminders");
            channel.setBypassDnd(true); // Bypasses Do Not Disturb
            channel.enableVibration(true);

            AudioAttributes attrs = new AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build();
            channel.setSound(RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM), attrs);

            if (manager != null) manager.createNotificationChannel(channel);
        }

        // Action: Mark as Taken (Stops Sound + Updates Database)
        Intent takenIntent = new Intent(context, NotificationActionReceiver.class);
        takenIntent.setAction("ACTION_MARK_TAKEN");
        takenIntent.putExtra("ID", id);
        PendingIntent takenPendingIntent = PendingIntent.getBroadcast(
                context, id * 10 + 1, takenIntent, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        // Action: Wait 5 Mins (Stops Sound + Schedules 5 min interval)
        Intent waitIntent = new Intent(context, NotificationActionReceiver.class);
        waitIntent.setAction("ACTION_WAIT_5_MINS");
        waitIntent.putExtra("ID", id);
        waitIntent.putExtra("MEDICINE", medicine);
        waitIntent.putExtra("EYE", eye);
        waitIntent.putExtra("COLOR", color);
        PendingIntent waitPendingIntent = PendingIntent.getBroadcast(
                context, id * 10 + 2, waitIntent, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

        NotificationCompat.Builder builder = new NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.drawable.ic_app_icon)
                .setContentTitle("👁️ " + eye + ": " + medicine)
                .setContentText("Cap Color: " + color + " • Wait 5 mins between drops!")
                .setStyle(new NotificationCompat.BigTextStyle()
                        .bigText("Time to apply " + medicine + " to " + eye + ".\nCap Color: " + color + ".\n\n⚠️ Wait 5 minutes before applying other drops!"))
                .setPriority(NotificationCompat.PRIORITY_MAX)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setOngoing(true) // User must interact to dismiss
                .setAutoCancel(true)
                .addAction(android.R.drawable.checkbox_on_background, "✅ MARK TAKEN", takenPendingIntent)
                .addAction(android.R.drawable.ic_lock_idle_alarm, "⏳ WAIT 5 MINS", waitPendingIntent);

        if (manager != null) {
            manager.notify(id, builder.build());
        }

        // Schedule next daily instance
        if (id > 0 && id != 9999) {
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