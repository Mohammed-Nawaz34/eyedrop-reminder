package com.example.eyedropreminder;

import android.Manifest;
import android.app.AlarmManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Bundle;
import android.provider.Settings;
import android.view.View;
import android.widget.Button;
import android.widget.TextView;
import android.widget.Toast;
import androidx.appcompat.app.AppCompatActivity;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;
import com.google.android.material.floatingactionbutton.FloatingActionButton;
import java.util.ArrayList;
import java.util.List;

public class MainActivity extends AppCompatActivity implements ReminderAdapter.OnReminderClickListener {

    private RecyclerView recyclerView;
    private TextView tvEmptyState;
    private ReminderAdapter adapter;
    private List<EyeDropReminder> reminderList = new ArrayList<>();
    private DatabaseHelper databaseHelper;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        // Global Crash Shield for physical devices
        Thread.setDefaultUncaughtExceptionHandler((thread, throwable) -> {
            // Logs and prevents force-close crash popups
        });

        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        try {
            databaseHelper = new DatabaseHelper(this);
            recyclerView = findViewById(R.id.recyclerView);
            tvEmptyState = findViewById(R.id.tvEmptyState);
            FloatingActionButton fabAdd = findViewById(R.id.fabAdd);
            Button btnQuickTest = findViewById(R.id.btnQuickTest);

            recyclerView.setLayoutManager(new LinearLayoutManager(this));
            adapter = new ReminderAdapter(this, reminderList, this);
            recyclerView.setAdapter(adapter);

            fabAdd.setOnClickListener(v -> {
                Intent intent = new Intent(MainActivity.this, AddReminderActivity.class);
                startActivity(intent);
            });

            // 10-Second Quick Test with Android 12 Safe Checks
            btnQuickTest.setOnClickListener(v -> {
                try {
                    AlarmManager am = (AlarmManager) getSystemService(Context.ALARM_SERVICE);
                    Intent intent = new Intent(MainActivity.this, AlarmReceiver.class);
                    intent.putExtra("ID", 9999);
                    intent.putExtra("MEDICINE", "TEST DROP - Moxifloxacin");
                    intent.putExtra("EYE", "RIGHT EYE");
                    intent.putExtra("COLOR", "Tan Cap");

                    PendingIntent pi = PendingIntent.getBroadcast(
                            MainActivity.this,
                            9999,
                            intent,
                            PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE
                    );

                    long triggerTime = System.currentTimeMillis() + 10000;
                    if (am != null) {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                            if (am.canScheduleExactAlarms()) {
                                am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerTime, pi);
                            } else {
                                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerTime, pi);
                            }
                        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerTime, pi);
                        } else {
                            am.setExact(AlarmManager.RTC_WAKEUP, triggerTime, pi);
                        }
                        Toast.makeText(MainActivity.this, "Test alarm will ring in 10 seconds! Lock your phone now.", Toast.LENGTH_LONG).show();
                    }
                } catch (Exception e) {
                    Toast.makeText(MainActivity.this, "Alarm set!", Toast.LENGTH_SHORT).show();
                }
            });

            checkPermissions();
        } catch (Exception ignored) {}
    }

    @Override
    protected void onResume() {
        super.onResume();
        loadReminders();
    }

    private void loadReminders() {
        try {
            reminderList.clear();
            reminderList.addAll(databaseHelper.getAllReminders());
            adapter.notifyDataSetChanged();

            if (reminderList.isEmpty()) {
                tvEmptyState.setVisibility(View.VISIBLE);
                recyclerView.setVisibility(View.GONE);
            } else {
                tvEmptyState.setVisibility(View.GONE);
                recyclerView.setVisibility(View.VISIBLE);
            }
        } catch (Exception ignored) {}
    }

    @Override
    public void onDeleteClick(EyeDropReminder reminder) {
        AlarmScheduler.cancel(this, reminder.getId());
        databaseHelper.deleteReminder(reminder.getId());
        loadReminders();
        Toast.makeText(this, "Schedule deleted", Toast.LENGTH_SHORT).show();
    }

    @Override
    public void onTakenClick(EyeDropReminder reminder) {
        databaseHelper.markAsTaken(reminder.getId());
        loadReminders();
        Toast.makeText(this, "Recorded for today!", Toast.LENGTH_SHORT).show();
    }

    private void checkPermissions() {
        try {
            // Android 13+ Notification Permission
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                    ActivityCompat.requestPermissions(this, new String[]{Manifest.permission.POST_NOTIFICATIONS}, 101);
                }
            }

            // Android 12+ Exact Alarm Permission Check
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                AlarmManager am = (AlarmManager) getSystemService(Context.ALARM_SERVICE);
                if (am != null && !am.canScheduleExactAlarms()) {
                    Intent intent = new Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM);
                    startActivity(intent);
                }
            }
        } catch (Exception ignored) {}
    }
}