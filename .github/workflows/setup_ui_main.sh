#!/bin/bash
set -euo pipefail

echo "=========================================="
echo " Setting up 3-Tab Post-Op UI & Lock Alarm "
echo "=========================================="

mkdir -p app/src/main/res/layout
mkdir -p app/src/main/res/drawable
mkdir -p app/src/main/java/com/example/eyedropreminder

# 1. activity_alarm.xml
cat << 'EOF' > app/src/main/res/layout/activity_alarm.xml
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/layoutAlarmRoot"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:orientation="vertical"
    android:gravity="center"
    android:padding="24dp"
    android:background="#0B1120">

    <TextView
        android:id="@+id/tvAlarmEyeBadge"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="👁 LEFT EYE"
        android:textColor="#FFFFFF"
        android:textSize="22sp"
        android:textStyle="bold"
        android:paddingStart="24dp"
        android:paddingEnd="24dp"
        android:paddingTop="10dp"
        android:paddingBottom="10dp"
        android:background="#D81B60" />

    <TextView
        android:id="@+id/tvAlarmTime"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="9:00 AM"
        android:textColor="#FFFFFF"
        android:textSize="54sp"
        android:textStyle="bold"
        android:layout_marginTop="24dp" />

    <TextView
        android:id="@+id/tvAlarmMedName"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="Pred Forte (Steroid)"
        android:textColor="#F8FAFC"
        android:textSize="26sp"
        android:textStyle="bold"
        android:gravity="center"
        android:layout_marginTop="12dp" />

    <TextView
        android:id="@+id/tvAlarmCapBadge"
        android:layout_width="wrap_content"
        android:layout_height="wrap_content"
        android:text="● PINK CAP BOTTLE"
        android:textColor="#EC4899"
        android:textSize="18sp"
        android:textStyle="bold"
        android:layout_marginTop="10dp" />

    <Button
        android:id="@+id/btnAlarmTaken"
        android:layout_width="match_parent"
        android:layout_height="76dp"
        android:text="✓ MARK AS TAKEN"
        android:textColor="#FFFFFF"
        android:textSize="22sp"
        android:textStyle="bold"
        android:backgroundTint="#16A34A"
        android:layout_marginTop="40dp" />

    <Button
        android:id="@+id/btnAlarmSilence"
        android:layout_width="match_parent"
        android:layout_height="60dp"
        android:text="🔕 SILENCE ALARM"
        android:textColor="#E2E8F0"
        android:textSize="16sp"
        android:textStyle="bold"
        android:backgroundTint="#334155"
        android:layout_marginTop="16dp" />

</LinearLayout>
EOF

# 2. AlarmActivity.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/AlarmActivity.java
package com.example.eyedropreminder;

import android.app.KeyguardManager;
import android.app.NotificationManager;
import android.content.Context;
import android.content.Intent;
import android.graphics.Color;
import android.os.Build;
import android.os.Bundle;
import android.view.View;
import android.view.WindowManager;
import android.widget.Button;
import android.widget.LinearLayout;
import android.widget.TextView;

import androidx.appcompat.app.AppCompatActivity;

import java.util.List;

public class AlarmActivity extends AppCompatActivity {
    private long medId;
    private String eye;
    private int doseIndex;
    private int scheduledMin;
    private int notifId;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true);
            setTurnScreenOn(true);
            KeyguardManager km = (KeyguardManager) getSystemService(Context.KEYGUARD_SERVICE);
            if (km != null) {
                km.requestDismissKeyguard(this, null);
            }
        } else {
            getWindow().addFlags(
                    WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED |
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON |
                    WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
            );
        }

        setContentView(R.layout.activity_alarm);
        bindIntent(getIntent());
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        bindIntent(intent);
    }

    private void bindIntent(Intent intent) {
        medId = intent.getLongExtra(AlarmReceiver.EXTRA_MED_ID, 0);
        eye = intent.getStringExtra(AlarmReceiver.EXTRA_EYE);
        if (eye == null) eye = Medication.EYE_LEFT;
        String medName = intent.getStringExtra(AlarmReceiver.EXTRA_MED_NAME);
        if (medName == null) medName = "Eye Drop";
        String capName = intent.getStringExtra(AlarmReceiver.EXTRA_CAP_NAME);
        String capHex = intent.getStringExtra(AlarmReceiver.EXTRA_CAP_HEX);
        doseIndex = intent.getIntExtra(AlarmReceiver.EXTRA_DOSE_INDEX, 0);
        scheduledMin = intent.getIntExtra(AlarmReceiver.EXTRA_SCHEDULED_MIN, 0);
        notifId = intent.getIntExtra("NOTIF_ID", 0);

        boolean isLeft = Medication.EYE_LEFT.equalsIgnoreCase(eye);
        LinearLayout root = findViewById(R.id.layoutAlarmRoot);
        root.setBackgroundColor(Color.parseColor(isLeft ? "#2A0818" : "#062414"));

        TextView tvEye = findViewById(R.id.tvAlarmEyeBadge);
        tvEye.setText(isLeft ? "👁 LEFT EYE" : "👁 RIGHT EYE");
        tvEye.setBackgroundColor(Color.parseColor(isLeft ? "#D81B60" : "#2E7D32"));

        TextView tvTime = findViewById(R.id.tvAlarmTime);
        tvTime.setText(DateUtils.formatMinute(scheduledMin));

        TextView tvMed = findViewById(R.id.tvAlarmMedName);
        tvMed.setText(medName);

        TextView tvCap = findViewById(R.id.tvAlarmCapBadge);
        if (capName != null && !capName.isEmpty()) {
            tvCap.setText("● " + capName.toUpperCase());
            try {
                tvCap.setTextColor(Color.parseColor(capHex));
            } catch (Exception ignored) {}
            tvCap.setVisibility(View.VISIBLE);
        } else {
            tvCap.setVisibility(View.GONE);
        }

        Button btnTaken = findViewById(R.id.btnAlarmTaken);
        btnTaken.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                AlarmSoundService.stopRinging(AlarmActivity.this);
                if (notifId > 0) {
                    NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
                    if (nm != null) nm.cancel(notifId);
                }

                DatabaseHelper db = DatabaseHelper.getInstance(AlarmActivity.this);
                String today = DateUtils.getTodayDateStr();
                if (medId > 0) {
                    db.markDoseTaken(medId, today, doseIndex, scheduledMin, eye);
                    AlarmReceiver.scheduleNextAlarms(AlarmActivity.this);
                    Intent update = new Intent(AlarmReceiver.ACTION_DOSE_UPDATED);
                    update.setPackage(getPackageName());
                    update.putExtra(AlarmReceiver.EXTRA_EYE, eye);
                    update.putExtra(AlarmReceiver.EXTRA_MED_ID, medId);
                    sendBroadcast(update);
                }

                List<DailyReminderItem> todayItems = db.getDailyScheduleForDate(today, "ALL");
                DailyReminderItem pairedOtherEye = null;
                for (DailyReminderItem item : todayItems) {
                    if (!DailyReminderItem.STATUS_TAKEN.equalsIgnoreCase(item.getStatus())
                            && !item.getEye().equalsIgnoreCase(eye)
                            && Math.abs(item.getScheduledMinute() - scheduledMin) <= 1) {
                        pairedOtherEye = item;
                        break;
                    }
                }

                if (pairedOtherEye != null) {
                    Intent nextEyeIntent = new Intent(AlarmActivity.this, AlarmActivity.class);
                    nextEyeIntent.putExtra(AlarmReceiver.EXTRA_MED_ID, pairedOtherEye.getMedId());
                    nextEyeIntent.putExtra(AlarmReceiver.EXTRA_EYE, pairedOtherEye.getEye());
                    nextEyeIntent.putExtra(AlarmReceiver.EXTRA_MED_NAME, pairedOtherEye.getMedName());
                    nextEyeIntent.putExtra(AlarmReceiver.EXTRA_CAP_NAME, pairedOtherEye.getCapColorName());
                    nextEyeIntent.putExtra(AlarmReceiver.EXTRA_CAP_HEX, pairedOtherEye.getCapColorHex());
                    nextEyeIntent.putExtra(AlarmReceiver.EXTRA_DOSE_INDEX, pairedOtherEye.getDoseIndex());
                    nextEyeIntent.putExtra(AlarmReceiver.EXTRA_SCHEDULED_MIN, pairedOtherEye.getScheduledMinute());
                    nextEyeIntent.putExtra("NOTIF_ID", pairedOtherEye.getNotificationId());
                    bindIntent(nextEyeIntent);
                } else {
                    Intent main = new Intent(AlarmActivity.this, MainActivity.class);
                    main.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
                    startActivity(main);
                    finish();
                }
            }
        });

        Button btnSilence = findViewById(R.id.btnAlarmSilence);
        btnSilence.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                AlarmSoundService.stopRinging(AlarmActivity.this);
                if (notifId > 0) {
                    NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
                    if (nm != null) nm.cancel(notifId);
                }
                finish();
            }
        });
    }
}
EOF

# 3. activity_main.xml
cat << 'EOF' > app/src/main/res/layout/activity_main.xml
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:orientation="vertical"
    android:background="#0B1120">

    <!-- Top Header & Eye Filter Pills (Pink = Left, Green = Right) -->
    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical"
        android:padding="16dp"
        android:background="#0F172A">

        <TextView
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:text="Eye Drop Care"
            android:textColor="#FFFFFF"
            android:textSize="24sp"
            android:textStyle="bold" />

        <TextView
            android:id="@+id/tvCurrentDateHeader"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:text="Post-Cataract Recovery"
            android:textColor="#94A3B8"
            android:textSize="14sp" />

        <LinearLayout
            android:id="@+id/layoutEyeFilterBar"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="horizontal"
            android:layout_marginTop="14dp">

            <Button
                android:id="@+id/btnFilterAll"
                android:layout_width="0dp"
                android:layout_height="48dp"
                android:layout_weight="1"
                android:text="ALL EYES"
                android:textColor="#FFFFFF"
                android:textStyle="bold"
                android:textSize="13sp"
                android:backgroundTint="#1565C0"
                android:layout_marginEnd="4dp" />

            <Button
                android:id="@+id/btnFilterLeft"
                android:layout_width="0dp"
                android:layout_height="48dp"
                android:layout_weight="1"
                android:text="👁 LEFT"
                android:textColor="#FFFFFF"
                android:textStyle="bold"
                android:textSize="13sp"
                android:backgroundTint="#D81B60"
                android:layout_marginStart="4dp"
                android:layout_marginEnd="4dp" />

            <Button
                android:id="@+id/btnFilterRight"
                android:layout_width="0dp"
                android:layout_height="48dp"
                android:layout_weight="1"
                android:text="👁 RIGHT"
                android:textColor="#FFFFFF"
                android:textStyle="bold"
                android:textSize="13sp"
                android:backgroundTint="#2E7D32"
                android:layout_marginStart="4dp" />
        </LinearLayout>
    </LinearLayout>

    <!-- TAB 1: TODAY'S DROPS & WASHOUT TIMER -->
    <ScrollView
        android:id="@+id/tabTodayContainer"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:fillViewport="true">

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical"
            android:padding="16dp">

            <!-- LIVE WASHOUT COUNTDOWN CARD -->
            <androidx.cardview.widget.CardView
                android:id="@+id/cardWashoutTimer"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:visibility="gone"
                android:layout_marginBottom="16dp"
                app:cardCornerRadius="16dp"
                app:cardElevation="6dp"
                app:cardBackgroundColor="#1E293B">

                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:orientation="vertical"
                    android:padding="18dp"
                    android:gravity="center">

                    <TextView
                        android:id="@+id/tvWashoutTitle"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="⏳ SAME-EYE WASHOUT WAIT TIMER"
                        android:textColor="#FBBF24"
                        android:textSize="13sp"
                        android:textStyle="bold" />

                    <TextView
                        android:id="@+id/tvWashoutCountdown"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="05:00"
                        android:textColor="#FFFFFF"
                        android:textSize="44sp"
                        android:textStyle="bold"
                        android:layout_marginTop="4dp" />

                    <ProgressBar
                        android:id="@+id/progressWashout"
                        style="?android:attr/progressBarStyleHorizontal"
                        android:layout_width="match_parent"
                        android:layout_height="12dp"
                        android:max="300"
                        android:progress="300"
                        android:progressTint="#FBBF24"
                        android:layout_marginTop="8dp" />

                    <TextView
                        android:id="@+id/tvWashoutSubtitle"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="Wait before putting the next drop in the same eye."
                        android:textColor="#CBD5E1"
                        android:textSize="13sp"
                        android:gravity="center"
                        android:layout_marginTop="8dp" />

                    <Button
                        android:id="@+id/btnDismissWashout"
                        android:layout_width="wrap_content"
                        android:layout_height="38dp"
                        android:text="DISMISS TIMER"
                        android:textColor="#94A3B8"
                        android:textSize="11sp"
                        android:backgroundTint="#334155"
                        android:layout_marginTop="10dp" />
                </LinearLayout>
            </androidx.cardview.widget.CardView>

            <!-- HERO NEXT DOSE CARD -->
            <androidx.cardview.widget.CardView
                android:id="@+id/cardHero"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                app:cardCornerRadius="18dp"
                app:cardElevation="6dp"
                app:cardBackgroundColor="#1E293B">

                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:orientation="vertical"
                    android:padding="20dp">

                    <LinearLayout
                        android:layout_width="match_parent"
                        android:layout_height="wrap_content"
                        android:orientation="horizontal"
                        android:gravity="center_vertical">

                        <TextView
                            android:id="@+id/tvHeroEyeBadge"
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:text="👁 LEFT EYE"
                            android:textColor="#FFFFFF"
                            android:textSize="13sp"
                            android:textStyle="bold"
                            android:background="#D81B60"
                            android:paddingStart="12dp"
                            android:paddingEnd="12dp"
                            android:paddingTop="5dp"
                            android:paddingBottom="5dp" />

                        <View
                            android:layout_width="0dp"
                            android:layout_height="1dp"
                            android:layout_weight="1" />

                        <TextView
                            android:id="@+id/tvHeroStatus"
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:text="NEXT DOSE"
                            android:textColor="#38BDF8"
                            android:textStyle="bold"
                            android:textSize="12sp" />
                    </LinearLayout>

                    <TextView
                        android:id="@+id/tvHeroTime"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="9:00 AM"
                        android:textColor="#FFFFFF"
                        android:textSize="38sp"
                        android:textStyle="bold"
                        android:layout_marginTop="10dp" />

                    <TextView
                        android:id="@+id/tvHeroMedName"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="Pred Forte (Steroid)"
                        android:textColor="#F8FAFC"
                        android:textSize="20sp"
                        android:textStyle="bold"
                        android:layout_marginTop="4dp" />

                    <TextView
                        android:id="@+id/tvHeroCapAndProgress"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="● Pink Cap • Dose 1 of 6 • Day 1 of 42"
                        android:textColor="#CBD5E1"
                        android:textSize="14sp"
                        android:layout_marginTop="4dp" />

                    <Button
                        android:id="@+id/btnHeroMarkTaken"
                        android:layout_width="match_parent"
                        android:layout_height="60dp"
                        android:text="✓ MARK AS TAKEN"
                        android:textColor="#FFFFFF"
                        android:textStyle="bold"
                        android:textSize="17sp"
                        android:backgroundTint="#16A34A"
                        android:layout_marginTop="16dp" />
                </LinearLayout>
            </androidx.cardview.widget.CardView>

            <TextView
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="TODAY'S SCHEDULE"
                android:textColor="#38BDF8"
                android:textSize="13sp"
                android:textStyle="bold"
                android:letterSpacing="0.08"
                android:layout_marginTop="24dp"
                android:layout_marginBottom="12dp" />

            <LinearLayout
                android:id="@+id/layoutTimelineList"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical" />

            <TextView
                android:id="@+id/tvEmptyTimeline"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:text="No drops scheduled for this eye filter today."
                android:textColor="#94A3B8"
                android:textSize="15sp"
                android:gravity="center"
                android:visibility="gone"
                android:padding="24dp" />

            <View
                android:layout_width="match_parent"
                android:layout_height="24dp" />
        </LinearLayout>
    </ScrollView>

    <!-- TAB 2: MEDICATIONS & TAPER SETUP -->
    <ScrollView
        android:id="@+id/tabMedsContainer"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:visibility="gone"
        android:fillViewport="true">

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical"
            android:padding="16dp">

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="horizontal"
                android:gravity="center_vertical"
                android:layout_marginBottom="14dp">

                <TextView
                    android:layout_width="0dp"
                    android:layout_height="wrap_content"
                    android:layout_weight="1"
                    android:text="MY EYE DROPS"
                    android:textColor="#38BDF8"
                    android:textSize="14sp"
                    android:textStyle="bold" />

                <Button
                    android:id="@+id/btnAddMedication"
                    android:layout_width="wrap_content"
                    android:layout_height="48dp"
                    android:text="+ ADD NEW DROP"
                    android:textColor="#FFFFFF"
                    android:textSize="13sp"
                    android:textStyle="bold"
                    android:backgroundTint="#1565C0" />
            </LinearLayout>

            <LinearLayout
                android:id="@+id/layoutActiveMedsList"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical" />

            <TextView
                android:id="@+id/tvEmptyMeds"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:text="No medications added yet. Tap [+ ADD NEW DROP]."
                android:textColor="#94A3B8"
                android:textSize="15sp"
                android:gravity="center"
                android:visibility="gone"
                android:padding="24dp" />

            <View
                android:layout_width="match_parent"
                android:layout_height="24dp" />
        </LinearLayout>
    </ScrollView>

    <!-- TAB 3: TAKEN / MISSED LOG & FAMILY SHARE -->
    <ScrollView
        android:id="@+id/tabHistoryContainer"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:visibility="gone"
        android:fillViewport="true">

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical"
            android:padding="16dp">

            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="horizontal"
                android:gravity="center_vertical"
                android:background="#1E293B"
                android:padding="10dp">

                <Button
                    android:id="@+id/btnPrevDay"
                    android:layout_width="56dp"
                    android:layout_height="48dp"
                    android:text="◀"
                    android:textColor="#FFFFFF"
                    android:textSize="16sp"
                    android:backgroundTint="#334155" />

                <TextView
                    android:id="@+id/tvHistoryDateLabel"
                    android:layout_width="0dp"
                    android:layout_height="wrap_content"
                    android:layout_weight="1"
                    android:text="Today"
                    android:textColor="#FFFFFF"
                    android:textSize="18sp"
                    android:textStyle="bold"
                    android:gravity="center" />

                <Button
                    android:id="@+id/btnNextDay"
                    android:layout_width="56dp"
                    android:layout_height="48dp"
                    android:text="▶"
                    android:textColor="#FFFFFF"
                    android:textSize="16sp"
                    android:backgroundTint="#334155" />
            </LinearLayout>

            <androidx.cardview.widget.CardView
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:layout_marginTop="14dp"
                app:cardCornerRadius="14dp"
                app:cardBackgroundColor="#1E293B">

                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:orientation="vertical"
                    android:padding="16dp">

                    <TextView
                        android:id="@+id/tvHistorySummaryStats"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="✓ Taken: 0   •   ⚠ Missed: 0   •   ⏱ Upcoming: 0"
                        android:textColor="#F8FAFC"
                        android:textSize="15sp"
                        android:textStyle="bold" />

                    <Button
                        android:id="@+id/btnShareCaregiver"
                        android:layout_width="match_parent"
                        android:layout_height="50dp"
                        android:text="📤 SHARE REPORT WITH FAMILY"
                        android:textColor="#FFFFFF"
                        android:textSize="13sp"
                        android:textStyle="bold"
                        android:backgroundTint="#0284C7"
                        android:layout_marginTop="12dp" />
                </LinearLayout>
            </androidx.cardview.widget.CardView>

            <LinearLayout
                android:id="@+id/layoutHistoryList"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:layout_marginTop="16dp" />

            <View
                android:layout_width="match_parent"
                android:layout_height="24dp" />
        </LinearLayout>
    </ScrollView>

    <!-- Bottom Navigation Bar -->
    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="64dp"
        android:orientation="horizontal"
        android:background="#0F172A"
        android:padding="6dp">

        <Button
            android:id="@+id/btnNavToday"
            android:layout_width="0dp"
            android:layout_height="match_parent"
            android:layout_weight="1"
            android:text="💧 TODAY"
            android:textColor="#FFFFFF"
            android:textSize="13sp"
            android:textStyle="bold"
            android:backgroundTint="#1565C0"
            android:layout_marginEnd="3dp" />

        <Button
            android:id="@+id/btnNavMeds"
            android:layout_width="0dp"
            android:layout_height="match_parent"
            android:layout_weight="1"
            android:text="💊 DROPS &amp; TAPER"
            android:textColor="#94A3B8"
            android:textSize="12sp"
            android:textStyle="bold"
            android:backgroundTint="#1E293B"
            android:layout_marginStart="3dp"
            android:layout_marginEnd="3dp" />

        <Button
            android:id="@+id/btnNavHistory"
            android:layout_width="0dp"
            android:layout_height="match_parent"
            android:layout_weight="1"
            android:text="📋 TAKEN / MISSED"
            android:textColor="#94A3B8"
            android:textSize="12sp"
            android:textStyle="bold"
            android:backgroundTint="#1E293B"
            android:layout_marginStart="3dp" />
    </LinearLayout>

</LinearLayout>
EOF

# 4. MainActivity.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/MainActivity.java
package com.example.eyedropreminder;

import android.Manifest;
import android.app.AlertDialog;
import android.app.DatePickerDialog;
import android.app.TimePickerDialog;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.DialogInterface;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.os.Build;
import android.os.Bundle;
import android.os.CountDownTimer;
import android.text.Editable;
import android.text.InputType;
import android.text.TextUtils;
import android.text.TextWatcher;
import android.view.Gravity;
import android.view.View;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.DatePicker;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ProgressBar;
import android.widget.RadioButton;
import android.widget.RadioGroup;
import android.widget.ScrollView;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.TimePicker;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;
import androidx.cardview.widget.CardView;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

import java.util.ArrayList;
import java.util.Calendar;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class MainActivity extends AppCompatActivity {
    private DatabaseHelper dbHelper;
    private String selectedFilterEye = "ALL";
    private String historyDateStr;

    private Button btnFilterAll, btnFilterLeft, btnFilterRight;
    private LinearLayout layoutEyeFilterBar;
    private TextView tvCurrentDateHeader;

    private ScrollView tabTodayContainer, tabMedsContainer, tabHistoryContainer;
    private Button btnNavToday, btnNavMeds, btnNavHistory;

    private CardView cardWashoutTimer;
    private TextView tvWashoutTitle, tvWashoutCountdown, tvWashoutSubtitle;
    private ProgressBar progressWashout;
    private Button btnDismissWashout;
    private CountDownTimer washoutTimer;

    private CardView cardHero;
    private TextView tvHeroEyeBadge, tvHeroStatus, tvHeroTime, tvHeroMedName, tvHeroCapAndProgress;
    private Button btnHeroMarkTaken;

    private LinearLayout layoutTimelineList;
    private TextView tvEmptyTimeline;

    private LinearLayout layoutActiveMedsList;
    private TextView tvEmptyMeds;
    private Button btnAddMedication;

    private Button btnPrevDay, btnNextDay, btnShareCaregiver;
    private TextView tvHistoryDateLabel, tvHistorySummaryStats;
    private LinearLayout layoutHistoryList;

    private final BroadcastReceiver doseUpdateReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            String eye = intent.getStringExtra(AlarmReceiver.EXTRA_EYE);
            refreshAllData();
            if (eye != null) {
                checkAndStartWashoutTimer(eye);
            }
        }
    };

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        dbHelper = DatabaseHelper.getInstance(this);
        historyDateStr = DateUtils.getTodayDateStr();

        initViews();
        checkPermissions();
        setupFilterTabs();
        setupBottomNavigation();

        btnAddMedication.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                showAddEditMedicationDialog(null);
            }
        });

        btnDismissWashout.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                if (washoutTimer != null) washoutTimer.cancel();
                cardWashoutTimer.setVisibility(View.GONE);
            }
        });

        btnPrevDay.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                historyDateStr = DateUtils.addDays(historyDateStr, -1);
                loadHistoryTab();
            }
        });

        btnNextDay.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                historyDateStr = DateUtils.addDays(historyDateStr, 1);
                loadHistoryTab();
            }
        });

        btnShareCaregiver.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                shareCaregiverReport();
            }
        });
    }

    @Override
    protected void onResume() {
        super.onResume();
        IntentFilter filter = new IntentFilter(AlarmReceiver.ACTION_DOSE_UPDATED);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(doseUpdateReceiver, filter, Context.RECEIVER_NOT_EXPORTED);
        } else {
            registerReceiver(doseUpdateReceiver, filter);
        }
        refreshAllData();
        AlarmReceiver.scheduleNextAlarms(this);
    }

    @Override
    protected void onPause() {
        try {
            unregisterReceiver(doseUpdateReceiver);
        } catch (Exception ignored) {}
        super.onPause();
    }

    private void checkPermissions() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                ActivityCompat.requestPermissions(this, new String[]{Manifest.permission.POST_NOTIFICATIONS}, 101);
            }
        }
    }

    private void initViews() {
        btnFilterAll = findViewById(R.id.btnFilterAll);
        btnFilterLeft = findViewById(R.id.btnFilterLeft);
        btnFilterRight = findViewById(R.id.btnFilterRight);
        layoutEyeFilterBar = findViewById(R.id.layoutEyeFilterBar);
        tvCurrentDateHeader = findViewById(R.id.tvCurrentDateHeader);

        tabTodayContainer = findViewById(R.id.tabTodayContainer);
        tabMedsContainer = findViewById(R.id.tabMedsContainer);
        tabHistoryContainer = findViewById(R.id.tabHistoryContainer);

        btnNavToday = findViewById(R.id.btnNavToday);
        btnNavMeds = findViewById(R.id.btnNavMeds);
        btnNavHistory = findViewById(R.id.btnNavHistory);

        cardWashoutTimer = findViewById(R.id.cardWashoutTimer);
        tvWashoutTitle = findViewById(R.id.tvWashoutTitle);
        tvWashoutCountdown = findViewById(R.id.tvWashoutCountdown);
        tvWashoutSubtitle = findViewById(R.id.tvWashoutSubtitle);
        progressWashout = findViewById(R.id.progressWashout);
        btnDismissWashout = findViewById(R.id.btnDismissWashout);

        cardHero = findViewById(R.id.cardHero);
        tvHeroEyeBadge = findViewById(R.id.tvHeroEyeBadge);
        tvHeroStatus = findViewById(R.id.tvHeroStatus);
        tvHeroTime = findViewById(R.id.tvHeroTime);
        tvHeroMedName = findViewById(R.id.tvHeroMedName);
        tvHeroCapAndProgress = findViewById(R.id.tvHeroCapAndProgress);
        btnHeroMarkTaken = findViewById(R.id.btnHeroMarkTaken);

        layoutTimelineList = findViewById(R.id.layoutTimelineList);
        tvEmptyTimeline = findViewById(R.id.tvEmptyTimeline);

        layoutActiveMedsList = findViewById(R.id.layoutActiveMedsList);
        tvEmptyMeds = findViewById(R.id.tvEmptyMeds);
        btnAddMedication = findViewById(R.id.btnAddMedication);

        btnPrevDay = findViewById(R.id.btnPrevDay);
        btnNextDay = findViewById(R.id.btnNextDay);
        btnShareCaregiver = findViewById(R.id.btnShareCaregiver);
        tvHistoryDateLabel = findViewById(R.id.tvHistoryDateLabel);
        tvHistorySummaryStats = findViewById(R.id.tvHistorySummaryStats);
        layoutHistoryList = findViewById(R.id.layoutHistoryList);

        tvCurrentDateHeader.setText(DateUtils.formatDisplayDate(DateUtils.getTodayDateStr()) + " • Post-Op Recovery");
    }

    private void setupBottomNavigation() {
        btnNavToday.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) { switchTab(0); }
        });
        btnNavMeds.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) { switchTab(1); }
        });
        btnNavHistory.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) { switchTab(2); }
        });
        switchTab(0);
    }

    private void switchTab(int tab) {
        tabTodayContainer.setVisibility(tab == 0 ? View.VISIBLE : View.GONE);
        tabMedsContainer.setVisibility(tab == 1 ? View.VISIBLE : View.GONE);
        tabHistoryContainer.setVisibility(tab == 2 ? View.VISIBLE : View.GONE);
        layoutEyeFilterBar.setVisibility(tab == 1 ? View.GONE : View.VISIBLE);

        btnNavToday.setBackgroundColor(Color.parseColor(tab == 0 ? "#1565C0" : "#1E293B"));
        btnNavToday.setTextColor(Color.parseColor(tab == 0 ? "#FFFFFF" : "#94A3B8"));

        btnNavMeds.setBackgroundColor(Color.parseColor(tab == 1 ? "#1565C0" : "#1E293B"));
        btnNavMeds.setTextColor(Color.parseColor(tab == 1 ? "#FFFFFF" : "#94A3B8"));

        btnNavHistory.setBackgroundColor(Color.parseColor(tab == 2 ? "#1565C0" : "#1E293B"));
        btnNavHistory.setTextColor(Color.parseColor(tab == 2 ? "#FFFFFF" : "#94A3B8"));

        refreshAllData();
    }

    private void setupFilterTabs() {
        btnFilterAll.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                selectedFilterEye = "ALL";
                updateFilterUI();
                refreshAllData();
            }
        });
        btnFilterLeft.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                selectedFilterEye = Medication.EYE_LEFT;
                updateFilterUI();
                refreshAllData();
            }
        });
        btnFilterRight.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                selectedFilterEye = Medication.EYE_RIGHT;
                updateFilterUI();
                refreshAllData();
            }
        });
        updateFilterUI();
    }

    private void updateFilterUI() {
        btnFilterAll.setBackgroundColor(Color.parseColor(selectedFilterEye.equals("ALL") ? "#1565C0" : "#1E293B"));
        btnFilterAll.setTextColor(Color.parseColor(selectedFilterEye.equals("ALL") ? "#FFFFFF" : "#94A3B8"));

        btnFilterLeft.setBackgroundColor(Color.parseColor(selectedFilterEye.equals(Medication.EYE_LEFT) ? "#D81B60" : "#4A152C"));
        btnFilterLeft.setTextColor(Color.parseColor(selectedFilterEye.equals(Medication.EYE_LEFT) ? "#FFFFFF" : "#F472B6"));

        btnFilterRight.setBackgroundColor(Color.parseColor(selectedFilterEye.equals(Medication.EYE_RIGHT) ? "#2E7D32" : "#11381F"));
        btnFilterRight.setTextColor(Color.parseColor(selectedFilterEye.equals(Medication.EYE_RIGHT) ? "#FFFFFF" : "#4ADE80"));
    }

    private void refreshAllData() {
        loadHeroCard();
        loadTimeline();
        loadActiveMedications();
        loadHistoryTab();
    }

    private void checkAndStartWashoutTimer(String eyeTaken) {
        String today = DateUtils.getTodayDateStr();
        List<DailyReminderItem> sameEyeItems = dbHelper.getDailyScheduleForDate(today, eyeTaken);
        int nowMin = Calendar.getInstance().get(Calendar.HOUR_OF_DAY) * 60 + Calendar.getInstance().get(Calendar.MINUTE);

        DailyReminderItem nextQueuedInSameEye = null;
        for (DailyReminderItem item : sameEyeItems) {
            if (!DailyReminderItem.STATUS_TAKEN.equalsIgnoreCase(item.getStatus())) {
                int diff = item.getScheduledMinute() - nowMin;
                if (diff > 0 && diff <= 20) {
                    nextQueuedInSameEye = item;
                    break;
                }
            }
        }

        if (nextQueuedInSameEye != null) {
            int waitMinutes = Math.max(1, nextQueuedInSameEye.getScheduledMinute() - nowMin);
            final long totalMillis = waitMinutes * 60 * 1000L;
            final String nextMedName = nextQueuedInSameEye.getMedName();
            final String eyeLabel = Medication.EYE_LEFT.equalsIgnoreCase(eyeTaken) ? "LEFT EYE (PINK)" : "RIGHT EYE (GREEN)";

            cardWashoutTimer.setVisibility(View.VISIBLE);
            tvWashoutTitle.setText("⏳ WASHOUT TIMER • " + eyeLabel);
            tvWashoutSubtitle.setText("Next drop (" + nextMedName + ") ready when timer reaches 00:00");
            progressWashout.setMax((int) (totalMillis / 1000));

            if (washoutTimer != null) washoutTimer.cancel();
            washoutTimer = new CountDownTimer(totalMillis, 1000) {
                @Override
                public void onTick(long millisUntilFinished) {
                    int secs = (int) (millisUntilFinished / 1000);
                    int m = secs / 60;
                    int s = secs % 60;
                    tvWashoutCountdown.setText(String.format(Locale.US, "%02d:%02d", m, s));
                    progressWashout.setProgress(secs);
                }

                @Override
                public void onFinish() {
                    tvWashoutCountdown.setText("READY!");
                    tvWashoutSubtitle.setText("You can now put " + nextMedName + " in your " + eyeLabel + ".");
                    progressWashout.setProgress(0);
                }
            }.start();
        }
    }

    private void loadHeroCard() {
        String today = DateUtils.getTodayDateStr();
        List<DailyReminderItem> items = dbHelper.getDailyScheduleForDate(today, selectedFilterEye);

        DailyReminderItem nextDue = null;
        for (DailyReminderItem item : items) {
            if (!DailyReminderItem.STATUS_TAKEN.equalsIgnoreCase(item.getStatus())) {
                nextDue = item;
                break;
            }
        }

        if (nextDue != null) {
            final DailyReminderItem heroItem = nextDue;
            cardHero.setVisibility(View.VISIBLE);
            btnHeroMarkTaken.setVisibility(View.VISIBLE);

            boolean isLeft = Medication.EYE_LEFT.equalsIgnoreCase(heroItem.getEye());
            tvHeroEyeBadge.setText(isLeft ? "👁 LEFT EYE" : "👁 RIGHT EYE");
            tvHeroEyeBadge.setBackgroundColor(Color.parseColor(isLeft ? "#D81B60" : "#2E7D32"));

            tvHeroTime.setText(DateUtils.formatMinute(heroItem.getScheduledMinute()));
            tvHeroMedName.setText(heroItem.getMedName());
            String capStr = (heroItem.getCapColorName() != null && !heroItem.getCapColorName().isEmpty())
                    ? "● " + heroItem.getCapColorName() + " • " : "";
            tvHeroCapAndProgress.setText(capStr + "Dose " + (heroItem.getDoseIndex() + 1) + " of " + heroItem.getTotalDosesToday() +
                    " • Day " + heroItem.getCurrentDayNumber() + " of " + heroItem.getTotalDays());

            if (DailyReminderItem.STATUS_MISSED.equalsIgnoreCase(heroItem.getStatus())) {
                tvHeroStatus.setText("⚠ DUE / MISSED");
                tvHeroStatus.setTextColor(Color.parseColor("#F59E0B"));
            } else {
                tvHeroStatus.setText("⏱ NEXT UPCOMING");
                tvHeroStatus.setTextColor(Color.parseColor("#38BDF8"));
            }

            btnHeroMarkTaken.setBackgroundColor(Color.parseColor(isLeft ? "#D81B60" : "#2E7D32"));
            btnHeroMarkTaken.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    dbHelper.markDoseTaken(heroItem.getMedId(), today, heroItem.getDoseIndex(), heroItem.getScheduledMinute(), heroItem.getEye());
                    AlarmSoundService.stopRinging(MainActivity.this);
                    refreshAllData();
                    AlarmReceiver.scheduleNextAlarms(MainActivity.this);
                    checkAndStartWashoutTimer(heroItem.getEye());
                }
            });
        } else {
            if (!items.isEmpty()) {
                cardHero.setVisibility(View.VISIBLE);
                tvHeroEyeBadge.setText("✓ ALL DONE");
                tvHeroEyeBadge.setBackgroundColor(Color.parseColor("#16A34A"));
                tvHeroStatus.setText("COMPLETED TODAY");
                tvHeroStatus.setTextColor(Color.parseColor("#10B981"));
                tvHeroTime.setText("All Set! 🎉");
                tvHeroMedName.setText("All scheduled drops taken for today.");
                tvHeroCapAndProgress.setText("Great job with your post-cataract recovery!");
                btnHeroMarkTaken.setVisibility(View.GONE);
            } else {
                cardHero.setVisibility(View.GONE);
            }
        }
    }

    private void loadTimeline() {
        layoutTimelineList.removeAllViews();
        String today = DateUtils.getTodayDateStr();
        List<DailyReminderItem> items = dbHelper.getDailyScheduleForDate(today, selectedFilterEye);

        if (items.isEmpty()) {
            tvEmptyTimeline.setVisibility(View.VISIBLE);
            return;
        }
        tvEmptyTimeline.setVisibility(View.GONE);

        for (final DailyReminderItem item : items) {
            layoutTimelineList.addView(buildDoseCardView(item, today, true));
        }
    }

    private CardView buildDoseCardView(final DailyReminderItem item, final String targetDate, boolean allowEditTime) {
        CardView card = new CardView(this);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.setMargins(0, 0, 0, 14);
        card.setLayoutParams(lp);
        card.setRadius(14);
        card.setCardElevation(3);

        boolean isLeft = Medication.EYE_LEFT.equalsIgnoreCase(item.getEye());
        card.setCardBackgroundColor(Color.parseColor(isLeft ? "#261322" : "#11241B"));

        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.VERTICAL);
        row.setPadding(16, 14, 16, 14);

        LinearLayout topLine = new LinearLayout(this);
        topLine.setOrientation(LinearLayout.HORIZONTAL);
        topLine.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvEye = new TextView(this);
        tvEye.setText(isLeft ? "👁 LEFT EYE" : "👁 RIGHT EYE");
        tvEye.setTextColor(Color.WHITE);
        tvEye.setTextSize(11);
        tvEye.setTypeface(null, android.graphics.Typeface.BOLD);
        tvEye.setBackgroundColor(Color.parseColor(isLeft ? "#D81B60" : "#2E7D32"));
        tvEye.setPadding(10, 4, 10, 4);
        topLine.addView(tvEye);

        if (item.getCapColorName() != null && !item.getCapColorName().isEmpty()) {
            TextView tvCap = new TextView(this);
            tvCap.setText("  ● " + item.getCapColorName());
            tvCap.setTextSize(11);
            tvCap.setTypeface(null, android.graphics.Typeface.BOLD);
            try {
                tvCap.setTextColor(Color.parseColor(item.getCapColorHex()));
            } catch (Exception e) {
                tvCap.setTextColor(Color.LTGRAY);
            }
            topLine.addView(tvCap);
        }

        if (item.isStaggered()) {
            TextView tvStagger = new TextView(this);
            tvStagger.setText("  +" + item.getStaggerMinutes() + "m delay");
            tvStagger.setTextColor(Color.parseColor("#FBBF24"));
            tvStagger.setTextSize(11);
            tvStagger.setTypeface(null, android.graphics.Typeface.BOLD);
            topLine.addView(tvStagger);
        }

        View spacer = new View(this);
        topLine.addView(spacer, new LinearLayout.LayoutParams(0, 1, 1f));

        TextView tvStatus = new TextView(this);
        tvStatus.setTextSize(12);
        tvStatus.setTypeface(null, android.graphics.Typeface.BOLD);
        if (DailyReminderItem.STATUS_TAKEN.equalsIgnoreCase(item.getStatus())) {
            tvStatus.setText("✓ TAKEN " + (item.getTakenTimestamp() != null ? item.getTakenTimestamp() : ""));
            tvStatus.setTextColor(Color.parseColor("#10B981"));
        } else if (DailyReminderItem.STATUS_MISSED.equalsIgnoreCase(item.getStatus())) {
            tvStatus.setText("⚠ MISSED");
            tvStatus.setTextColor(Color.parseColor("#F59E0B"));
        } else {
            tvStatus.setText("⏱ UPCOMING");
            tvStatus.setTextColor(Color.parseColor("#38BDF8"));
        }
        topLine.addView(tvStatus);
        row.addView(topLine);

        LinearLayout timeRow = new LinearLayout(this);
        timeRow.setOrientation(LinearLayout.HORIZONTAL);
        timeRow.setGravity(Gravity.CENTER_VERTICAL);
        timeRow.setPadding(0, 6, 0, 0);

        TextView tvTime = new TextView(this);
        tvTime.setText(DateUtils.formatMinute(item.getScheduledMinute()));
        tvTime.setTextColor(Color.WHITE);
        tvTime.setTextSize(24);
        tvTime.setTypeface(null, android.graphics.Typeface.BOLD);
        timeRow.addView(tvTime);

        if (allowEditTime) {
            View tSpacer = new View(this);
            timeRow.addView(tSpacer, new LinearLayout.LayoutParams(0, 1, 1f));

            Button btnEditTime = new Button(this);
            btnEditTime.setText("⏰ EDIT TIME");
            btnEditTime.setTextSize(11);
            btnEditTime.setTextColor(Color.parseColor("#38BDF8"));
            btnEditTime.setBackgroundColor(Color.parseColor("#1E293B"));
            btnEditTime.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    int h = item.getScheduledMinute() / 60;
                    int m = item.getScheduledMinute() % 60;
                    new TimePickerDialog(MainActivity.this, new TimePickerDialog.OnTimeSetListener() {
                        @Override
                        public void onTimeSet(TimePicker view, int hourOfDay, int minute) {
                            int newMin = hourOfDay * 60 + minute;
                            dbHelper.setDoseTimeOverride(item.getMedId(), targetDate, item.getDoseIndex(), newMin);
                            refreshAllData();
                            AlarmReceiver.scheduleNextAlarms(MainActivity.this);
                            Toast.makeText(MainActivity.this, "Updated time to " + DateUtils.formatMinute(newMin), Toast.LENGTH_SHORT).show();
                        }
                    }, h, m, false).show();
                }
            });
            timeRow.addView(btnEditTime);
        }
        row.addView(timeRow);

        TextView tvName = new TextView(this);
        tvName.setText(item.getMedName());
        tvName.setTextColor(Color.parseColor("#F8FAFC"));
        tvName.setTextSize(16);
        tvName.setTypeface(null, android.graphics.Typeface.BOLD);
        row.addView(tvName);

        TextView tvProgress = new TextView(this);
        tvProgress.setText("Dose " + (item.getDoseIndex() + 1) + " of " + item.getTotalDosesToday() +
                " • Day " + item.getCurrentDayNumber() + " of " + item.getTotalDays() + " • " + item.getPhaseInfo());
        tvProgress.setTextColor(Color.parseColor("#94A3B8"));
        tvProgress.setTextSize(12);
        row.addView(tvProgress);

        Button btnAction = new Button(this);
        LinearLayout.LayoutParams btnLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, (int) (48 * getResources().getDisplayMetrics().density));
        btnLp.setMargins(0, 10, 0, 0);
        btnAction.setLayoutParams(btnLp);
        btnAction.setTextSize(13);
        btnAction.setTypeface(null, android.graphics.Typeface.BOLD);

        if (DailyReminderItem.STATUS_TAKEN.equalsIgnoreCase(item.getStatus())) {
            btnAction.setText("✓ TAKEN (TAP TO UNDO)");
            btnAction.setBackgroundColor(Color.parseColor("#334155"));
            btnAction.setTextColor(Color.parseColor("#CBD5E1"));
            btnAction.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    dbHelper.unmarkDoseTaken(item.getMedId(), targetDate, item.getDoseIndex());
                    refreshAllData();
                    AlarmReceiver.scheduleNextAlarms(MainActivity.this);
                }
            });
        } else {
            btnAction.setText("✓ MARK AS TAKEN");
            btnAction.setBackgroundColor(Color.parseColor(isLeft ? "#D81B60" : "#2E7D32"));
            btnAction.setTextColor(Color.WHITE);
            btnAction.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    dbHelper.markDoseTaken(item.getMedId(), targetDate, item.getDoseIndex(), item.getScheduledMinute(), item.getEye());
                    AlarmSoundService.stopRinging(MainActivity.this);
                    refreshAllData();
                    AlarmReceiver.scheduleNextAlarms(MainActivity.this);
                    if (DateUtils.getTodayDateStr().equals(targetDate)) {
                        checkAndStartWashoutTimer(item.getEye());
                    }
                }
            });
        }
        row.addView(btnAction);

        card.addView(row);
        return card;
    }

    private void loadActiveMedications() {
        layoutActiveMedsList.removeAllViews();
        List<Medication> list = dbHelper.getAllActiveMedications();

        if (list.isEmpty()) {
            tvEmptyMeds.setVisibility(View.VISIBLE);
            return;
        }
        tvEmptyMeds.setVisibility(View.GONE);

        String today = DateUtils.getTodayDateStr();

        for (final Medication med : list) {
            CardView card = new CardView(this);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.setMargins(0, 0, 0, 14);
            card.setLayoutParams(lp);
            card.setRadius(14);
            card.setCardElevation(3);
            card.setCardBackgroundColor(Color.parseColor("#1E293B"));

            LinearLayout row = new LinearLayout(this);
            row.setOrientation(LinearLayout.VERTICAL);
            row.setPadding(16, 14, 16, 14);

            LinearLayout topBar = new LinearLayout(this);
            topBar.setOrientation(LinearLayout.HORIZONTAL);
            topBar.setGravity(Gravity.CENTER_VERTICAL);

            boolean isLeft = Medication.EYE_LEFT.equalsIgnoreCase(med.getTargetEye());
            TextView tvEye = new TextView(this);
            tvEye.setText(isLeft ? "👁 LEFT EYE" : "👁 RIGHT EYE");
            tvEye.setTextColor(Color.WHITE);
            tvEye.setTextSize(11);
            tvEye.setTypeface(null, android.graphics.Typeface.BOLD);
            tvEye.setBackgroundColor(Color.parseColor(isLeft ? "#D81B60" : "#2E7D32"));
            tvEye.setPadding(10, 4, 10, 4);
            topBar.addView(tvEye);

            TextView tvCap = new TextView(this);
            tvCap.setText("  ● " + med.getCapColorName());
            tvCap.setTextSize(12);
            tvCap.setTypeface(null, android.graphics.Typeface.BOLD);
            try {
                tvCap.setTextColor(Color.parseColor(med.getCapColorHex()));
            } catch (Exception e) {
                tvCap.setTextColor(Color.WHITE);
            }
            topBar.addView(tvCap);

            View s = new View(this);
            topBar.addView(s, new LinearLayout.LayoutParams(0, 1, 1f));

            Button btnEdit = new Button(this);
            btnEdit.setText("✏ EDIT");
            btnEdit.setTextSize(11);
            btnEdit.setTextColor(Color.WHITE);
            btnEdit.setBackgroundColor(Color.parseColor("#334155"));
            btnEdit.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    showAddEditMedicationDialog(med);
                }
            });
            topBar.addView(btnEdit);

            Button btnDelete = new Button(this);
            btnDelete.setText("🗑");
            btnDelete.setTextSize(11);
            btnDelete.setTextColor(Color.parseColor("#EF4444"));
            btnDelete.setBackgroundColor(Color.parseColor("#334155"));
            LinearLayout.LayoutParams delLp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            delLp.setMargins(8, 0, 0, 0);
            btnDelete.setLayoutParams(delLp);
            btnDelete.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    new AlertDialog.Builder(MainActivity.this)
                            .setTitle("Delete Eye Drop")
                            .setMessage("Delete " + med.getName() + "?")
                            .setPositiveButton("Delete", new DialogInterface.OnClickListener() {
                                @Override
                                public void onClick(DialogInterface dialog, int which) {
                                    dbHelper.deleteMedication(med.getId());
                                    refreshAllData();
                                    AlarmReceiver.scheduleNextAlarms(MainActivity.this);
                                }
                            })
                            .setNegativeButton("Cancel", null)
                            .show();
                }
            });
            topBar.addView(btnDelete);
            row.addView(topBar);

            TextView tvName = new TextView(this);
            tvName.setText(med.getName());
            tvName.setTextColor(Color.WHITE);
            tvName.setTextSize(18);
            tvName.setTypeface(null, android.graphics.Typeface.BOLD);
            tvName.setPadding(0, 8, 0, 2);
            row.addView(tvName);

            int currentDay = DateUtils.getDayProgress(med.getStartDate(), today);
            TextView tvDates = new TextView(this);
            tvDates.setText("📅 Day " + currentDay + " of " + med.getTotalDays() +
                    " (" + DateUtils.formatDisplayDate(med.getStartDate()) + " ➔ " + DateUtils.formatDisplayDate(med.getEndDate()) + ")");
            tvDates.setTextColor(Color.parseColor("#38BDF8"));
            tvDates.setTextSize(13);
            tvDates.setTypeface(null, android.graphics.Typeface.BOLD);
            row.addView(tvDates);

            String schedDesc;
            if (Medication.TYPE_TAPER.equalsIgnoreCase(med.getScheduleType())) {
                String modeInfo = (med.getWeeklyIntervalsCsv() != null && !med.getWeeklyIntervalsCsv().trim().isEmpty())
                        ? "Custom intervals (" + DateUtils.minutesCsvToHoursCsv(med.getWeeklyIntervalsCsv()) + "h)"
                        : "Auto-spread " + DateUtils.formatMinute(med.getStartMinute()) + " – " + DateUtils.formatMinute(med.getEndMinute());
                schedDesc = "📉 Taper: " + med.getWeeklyTaperCsv().replace(",", " ➔ ") + " drops/day • " + modeInfo;
            } else {
                schedDesc = "⏱ Fixed: " + med.getFrequencyPerDay() + "x/day every " + (med.getIntervalMinutes() / 60) + "h";
            }

            TextView tvProg = new TextView(this);
            tvProg.setText(schedDesc + " • Same-eye delay: " + med.getStaggerDelayMinutes() + " min");
            tvProg.setTextColor(Color.parseColor("#CBD5E1"));
            tvProg.setTextSize(13);
            row.addView(tvProg);

            card.addView(row);
            layoutActiveMedsList.addView(card);
        }
    }

    private void loadHistoryTab() {
        layoutHistoryList.removeAllViews();
        tvHistoryDateLabel.setText(DateUtils.formatDisplayDate(historyDateStr) + " (" + historyDateStr + ")");

        List<DailyReminderItem> items = dbHelper.getDailyScheduleForDate(historyDateStr, selectedFilterEye);
        int taken = 0, missed = 0, upcoming = 0;

        for (DailyReminderItem item : items) {
            if (DailyReminderItem.STATUS_TAKEN.equalsIgnoreCase(item.getStatus())) taken++;
            else if (DailyReminderItem.STATUS_MISSED.equalsIgnoreCase(item.getStatus())) missed++;
            else upcoming++;

            layoutHistoryList.addView(buildDoseCardView(item, historyDateStr, false));
        }

        tvHistorySummaryStats.setText("✓ Taken: " + taken + "   •   ⚠ Missed: " + missed + "   •   ⏱ Upcoming: " + upcoming);
    }

    private void shareCaregiverReport() {
        List<DailyReminderItem> items = dbHelper.getDailyScheduleForDate(historyDateStr, "ALL");
        StringBuilder sb = new StringBuilder();
        sb.append("👁 Eye Drop Care Report (").append(historyDateStr).append(")\n\n");

        int taken = 0, missed = 0;
        for (DailyReminderItem item : items) {
            String eyeTag = Medication.EYE_LEFT.equalsIgnoreCase(item.getEye()) ? "[LEFT EYE]" : "[RIGHT EYE]";
            String state;
            if (DailyReminderItem.STATUS_TAKEN.equalsIgnoreCase(item.getStatus())) {
                taken++;
                state = "✅ TAKEN at " + (item.getTakenTimestamp() != null ? item.getTakenTimestamp() : "");
            } else if (DailyReminderItem.STATUS_MISSED.equalsIgnoreCase(item.getStatus())) {
                missed++;
                state = "⚠️ MISSED";
            } else {
                state = "⏳ UPCOMING";
            }
            sb.append(DateUtils.formatMinute(item.getScheduledMinute()))
              .append(" - ").append(eyeTag).append(" ")
              .append(item.getMedName()).append(": ").append(state).append("\n");
        }
        sb.append("\nSummary: ").append(taken).append(" Taken, ").append(missed).append(" Missed.");

        Intent shareIntent = new Intent(Intent.ACTION_SEND);
        shareIntent.setType("text/plain");
        shareIntent.putExtra(Intent.EXTRA_SUBJECT, "Eye Drop Log - " + historyDateStr);
        shareIntent.putExtra(Intent.EXTRA_TEXT, sb.toString());
        startActivity(Intent.createChooser(shareIntent, "Send Report to Family / Caregiver"));
    }

    private LinearLayout createPresetBoxRow(String[] labels, final String[] values, final EditText targetInput, final String initialVal, final Runnable onSelectCallback) {
        LinearLayout boxRow = new LinearLayout(this);
        boxRow.setOrientation(LinearLayout.HORIZONTAL);
        boxRow.setPadding(0, 6, 0, 8);

        final List<Button> buttons = new ArrayList<>();
        for (int i = 0; i < labels.length; i++) {
            final String val = values[i];
            final Button btn = new Button(this);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, (int)(44 * getResources().getDisplayMetrics().density), 1f);
            lp.setMargins(2, 0, 2, 0);
            btn.setLayoutParams(lp);
            btn.setText(labels[i]);
            btn.setTextSize(11);
            btn.setPadding(2, 2, 2, 2);
            btn.setTypeface(null, android.graphics.Typeface.BOLD);

            boolean isSelected = initialVal != null && initialVal.equals(val);
            btn.setBackgroundColor(Color.parseColor(isSelected ? "#1565C0" : "#334155"));
            btn.setTextColor(Color.WHITE);

            btn.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    for (Button b : buttons) {
                        b.setBackgroundColor(Color.parseColor("#334155"));
                    }
                    btn.setBackgroundColor(Color.parseColor("#1565C0"));
                    if ("MANUAL".equals(val)) {
                        targetInput.setVisibility(View.VISIBLE);
                        targetInput.requestFocus();
                    } else {
                        targetInput.setText(val);
                        targetInput.setVisibility(View.GONE);
                    }
                    if (onSelectCallback != null) onSelectCallback.run();
                }
            });
            buttons.add(btn);
            boxRow.addView(btn);
        }
        return boxRow;
    }

    private void showAddEditMedicationDialog(final Medication existingMed) {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle(existingMed == null ? "Add Eye Drop" : "Edit Eye Drop");

        ScrollView scroll = new ScrollView(this);
        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(36, 20, 36, 20);
        scroll.addView(layout);

        final EditText etName = new EditText(this);
        etName.setHint("Drop Name (e.g., Pred Forte, Moxifloxacin)");
        if (existingMed != null) etName.setText(existingMed.getName());
        layout.addView(etName);

        final RadioGroup rgEye = new RadioGroup(this);
        rgEye.setOrientation(RadioGroup.HORIZONTAL);
        final RadioButton rbLeft = new RadioButton(this);
        rbLeft.setText("👁 LEFT EYE (Pink)");
        rbLeft.setTextColor(Color.parseColor("#D81B60"));
        final RadioButton rbRight = new RadioButton(this);
        rbRight.setText("👁 RIGHT EYE (Green)");
        rbRight.setTextColor(Color.parseColor("#2E7D32"));
        rgEye.addView(rbLeft);
        rgEye.addView(rbRight);
        if (existingMed == null || Medication.EYE_LEFT.equalsIgnoreCase(existingMed.getTargetEye())) {
            rbLeft.setChecked(true);
        } else {
            rbRight.setChecked(true);
        }
        layout.addView(rgEye);

        TextView tvCapLabel = new TextView(this);
        tvCapLabel.setText("BOTTLE CAP COLOR:");
        tvCapLabel.setTextSize(12);
        tvCapLabel.setTypeface(null, android.graphics.Typeface.BOLD);
        tvCapLabel.setPadding(0, 10, 0, 4);
        layout.addView(tvCapLabel);

        final String[] capNames = {"Pink Cap (Steroid)", "Tan Cap (Antibiotic)", "Grey Cap (NSAID)", "Teal Cap (Pressure)", "White Cap (Lubricant)"};
        final String[] capHexes = {"#EC4899", "#D97706", "#94A3B8", "#14B8A6", "#E2E8F0"};
        final Spinner spCapColor = new Spinner(this);
        ArrayAdapter<String> capAdapter = new ArrayAdapter<>(this, android.R.layout.simple_spinner_dropdown_item, capNames);
        spCapColor.setAdapter(capAdapter);
        if (existingMed != null && existingMed.getCapColorName() != null) {
            for (int i = 0; i < capNames.length; i++) {
                if (capNames[i].startsWith(existingMed.getCapColorName().split(" ")[0])) {
                    spCapColor.setSelection(i);
                    break;
                }
            }
        }
        layout.addView(spCapColor);

        final Calendar cal = Calendar.getInstance();
        final String[] startDateHolder = {existingMed != null ? existingMed.getStartDate() : DateUtils.getTodayDateStr()};
        final int[] startMinHolder = {existingMed != null ? existingMed.getStartMinute() : 540}; // 9:00 AM
        final int[] endMinHolder = {existingMed != null ? existingMed.getEndMinute() : 1260};   // 9:00 PM

        final Button btnStartDate = new Button(this);
        btnStartDate.setText("📅 Start Date: " + startDateHolder[0]);
        layout.addView(btnStartDate);

        final Button btnStartTime = new Button(this);
        btnStartTime.setText("⏰ First Dose Time: " + DateUtils.formatMinute(startMinHolder[0]));
        layout.addView(btnStartTime);

        TextView tvModeTitle = new TextView(this);
        tvModeTitle.setText("SCHEDULE TYPE:");
        tvModeTitle.setTextSize(12);
        tvModeTitle.setTypeface(null, android.graphics.Typeface.BOLD);
        tvModeTitle.setPadding(0, 12, 0, 4);
        layout.addView(tvModeTitle);

        final RadioGroup rgMode = new RadioGroup(this);
        rgMode.setOrientation(RadioGroup.HORIZONTAL);
        final RadioButton rbFixed = new RadioButton(this);
        rbFixed.setText("Fixed Daily");
        final RadioButton rbTaper = new RadioButton(this);
        rbTaper.setText("Weekly Taper");
        rgMode.addView(rbFixed);
        rgMode.addView(rbTaper);
        layout.addView(rgMode);

        // FIXED DAILY LAYOUT
        final LinearLayout layoutFixed = new LinearLayout(this);
        layoutFixed.setOrientation(LinearLayout.VERTICAL);

        TextView tvDaysLbl = new TextView(this);
        tvDaysLbl.setText("TOTAL DAYS (Tap a box or enter manually):");
        tvDaysLbl.setTextSize(11);
        tvDaysLbl.setTypeface(null, android.graphics.Typeface.BOLD);
        tvDaysLbl.setPadding(0, 8, 0, 2);
        layoutFixed.addView(tvDaysLbl);

        final EditText etDays = new EditText(this);
        etDays.setHint("Enter total days (e.g. 14)");
        etDays.setInputType(InputType.TYPE_CLASS_NUMBER);
        if (existingMed != null) etDays.setText(String.valueOf(existingMed.getTotalDays()));
        layoutFixed.addView(createPresetBoxRow(
                new String[]{"7d", "14d", "21d", "30d", "42d"},
                new String[]{"7", "14", "21", "30", "42"},
                etDays,
                existingMed != null ? String.valueOf(existingMed.getTotalDays()) : "",
                null
        ));
        layoutFixed.addView(etDays);

        TextView tvFreqLbl = new TextView(this);
        tvFreqLbl.setText("DROPS PER DAY:");
        tvFreqLbl.setTextSize(11);
        tvFreqLbl.setTypeface(null, android.graphics.Typeface.BOLD);
        tvFreqLbl.setPadding(0, 8, 0, 2);
        layoutFixed.addView(tvFreqLbl);

        final EditText etFreq = new EditText(this);
        etFreq.setHint("Enter drops per day");
        etFreq.setInputType(InputType.TYPE_CLASS_NUMBER);
        etFreq.setVisibility(View.GONE);
        String initFreq = existingMed != null ? String.valueOf(existingMed.getFrequencyPerDay()) : "3";
        etFreq.setText(initFreq);
        layoutFixed.addView(createPresetBoxRow(
                new String[]{"1", "2", "3", "4", "5", "Manual"},
                new String[]{"1", "2", "3", "4", "5", "MANUAL"},
                etFreq,
                initFreq,
                null
        ));
        layoutFixed.addView(etFreq);

        TextView tvHoursLbl = new TextView(this);
        tvHoursLbl.setText("HOURS BETWEEN DROPS:");
        tvHoursLbl.setTextSize(11);
        tvHoursLbl.setTypeface(null, android.graphics.Typeface.BOLD);
        tvHoursLbl.setPadding(0, 8, 0, 2);
        layoutFixed.addView(tvHoursLbl);

        final EditText etIntervalHours = new EditText(this);
        etIntervalHours.setHint("Enter hours between drops");
        etIntervalHours.setInputType(InputType.TYPE_CLASS_NUMBER);
        etIntervalHours.setVisibility(View.GONE);
        String initHours = existingMed != null ? String.valueOf(Math.max(1, existingMed.getIntervalMinutes() / 60)) : "4";
        etIntervalHours.setText(initHours);
        layoutFixed.addView(createPresetBoxRow(
                new String[]{"1h", "2h", "3h", "4h", "5h", "Manual"},
                new String[]{"1", "2", "3", "4", "5", "MANUAL"},
                etIntervalHours,
                initHours,
                null
        ));
        layoutFixed.addView(etIntervalHours);

        layout.addView(layoutFixed);

        // WEEKLY TAPER LAYOUT (WITH AUTO-SPREAD END TIME OR CUSTOM WEEKLY INTERVALS + LIVE PREVIEW)
        final LinearLayout layoutTaper = new LinearLayout(this);
        layoutTaper.setOrientation(LinearLayout.VERTICAL);
        layoutTaper.setVisibility(View.GONE);

        TextView tvTaperLbl = new TextView(this);
        tvTaperLbl.setText("WEEKLY TAPER STEP-DOWN (Drops per day each week):");
        tvTaperLbl.setTextSize(11);
        tvTaperLbl.setTypeface(null, android.graphics.Typeface.BOLD);
        tvTaperLbl.setPadding(0, 8, 0, 2);
        layoutTaper.addView(tvTaperLbl);

        final EditText etTaperCsv = new EditText(this);
        etTaperCsv.setHint("e.g. 6,5,4,3,2,1");
        etTaperCsv.setVisibility(View.GONE);
        String initTaper = (existingMed != null && existingMed.getWeeklyTaperCsv() != null && !existingMed.getWeeklyTaperCsv().isEmpty())
                ? existingMed.getWeeklyTaperCsv() : "6,5,4,3,2,1";
        etTaperCsv.setText(initTaper);

        TextView tvTaperSpacingTitle = new TextView(this);
        tvTaperSpacingTitle.setText("HOW SHOULD INTERVALS WIDEN AS DROPS REDUCE?");
        tvTaperSpacingTitle.setTextSize(11);
        tvTaperSpacingTitle.setTypeface(null, android.graphics.Typeface.BOLD);
        tvTaperSpacingTitle.setPadding(0, 10, 0, 2);

        final RadioGroup rgTaperSpacing = new RadioGroup(this);
        rgTaperSpacing.setOrientation(RadioGroup.VERTICAL);
        final RadioButton rbAutoSpread = new RadioButton(this);
        rbAutoSpread.setText("Auto-Spread between First & Last Dose Time");
        final RadioButton rbCustomWeeklyInt = new RadioButton(this);
        rbCustomWeeklyInt.setText("Set Custom Hours Interval for Each Week");
        rgTaperSpacing.addView(rbAutoSpread);
        rgTaperSpacing.addView(rbCustomWeeklyInt);

        final Button btnEndTime = new Button(this);
        btnEndTime.setText("🌙 Last Dose Time (Day End): " + DateUtils.formatMinute(endMinHolder[0]));

        final LinearLayout layoutCustomWeeklyInt = new LinearLayout(this);
        layoutCustomWeeklyInt.setOrientation(LinearLayout.VERTICAL);
        layoutCustomWeeklyInt.setVisibility(View.GONE);

        TextView tvCustomIntHint = new TextView(this);
        tvCustomIntHint.setText("HOURS BETWEEN DROPS EACH WEEK (e.g. 2, 2.5, 3, 6, 12, 0):");
        tvCustomIntHint.setTextSize(11);
        tvCustomIntHint.setTypeface(null, android.graphics.Typeface.BOLD);
        tvCustomIntHint.setPadding(0, 6, 0, 2);
        layoutCustomWeeklyInt.addView(tvCustomIntHint);

        final EditText etWeeklyIntervalsHours = new EditText(this);
        etWeeklyIntervalsHours.setHint("e.g. 2,2.5,3,6,12,0");
        String initCustomHrs = (existingMed != null && existingMed.getWeeklyIntervalsCsv() != null && !existingMed.getWeeklyIntervalsCsv().isEmpty())
                ? DateUtils.minutesCsvToHoursCsv(existingMed.getWeeklyIntervalsCsv()) : "2,2.5,3,6,12,0";
        etWeeklyIntervalsHours.setText(initCustomHrs);
        layoutCustomWeeklyInt.addView(etWeeklyIntervalsHours);

        // Live Week-by-Week Schedule Preview
        final TextView tvTaperPreview = new TextView(this);
        tvTaperPreview.setTextSize(12);
        tvTaperPreview.setTextColor(Color.parseColor("#E2E8F0"));
        tvTaperPreview.setBackgroundColor(Color.parseColor("#1E293B"));
        tvTaperPreview.setPadding(16, 12, 16, 12);
        LinearLayout.LayoutParams prevLp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        prevLp.setMargins(0, 10, 0, 6);
        tvTaperPreview.setLayoutParams(prevLp);

        final Runnable updateTaperPreview = new Runnable() {
            @Override
            public void run() {
                List<Integer> weeks = DateUtils.csvToMinutes(etTaperCsv.getText().toString().trim());
                if (weeks.isEmpty()) weeks = DateUtils.csvToMinutes("6,5,4,3,2,1");
                List<Integer> customMins = rbCustomWeeklyInt.isChecked()
                        ? DateUtils.hoursCsvToMinutes(etWeeklyIntervalsHours.getText().toString().trim())
                        : new ArrayList<Integer>();

                StringBuilder sb = new StringBuilder("📋 WEEKLY TIMING PREVIEW:\n");
                for (int w = 0; w < weeks.size(); w++) {
                    int drops = Math.max(1, weeks.get(w));
                    List<Integer> times;
                    if (!customMins.isEmpty() && w < customMins.size() && customMins.get(w) > 0) {
                        times = DateUtils.generateDoseTimes(drops, startMinHolder[0], customMins.get(w));
                    } else {
                        times = DateUtils.generateSpreadDoseTimes(drops, startMinHolder[0], endMinHolder[0]);
                    }
                    sb.append("• Wk ").append(w + 1).append(" (").append(drops).append("x): ");
                    for (int t = 0; t < times.size(); t++) {
                        sb.append(DateUtils.formatMinute(times.get(t)));
                        if (t < times.size() - 1) sb.append(", ");
                    }
                    if (w < weeks.size() - 1) sb.append("\n");
                }
                tvTaperPreview.setText(sb.toString());
            }
        };

        layoutTaper.addView(createPresetBoxRow(
                new String[]{"6-5-4-3-2-1", "4-3-2-1", "3-2-1", "Manual"},
                new String[]{"6,5,4,3,2,1", "4,3,2,1", "3,2,1", "MANUAL"},
                etTaperCsv,
                initTaper,
                updateTaperPreview
        ));
        layoutTaper.addView(etTaperCsv);
        layoutTaper.addView(tvTaperSpacingTitle);
        layoutTaper.addView(rgTaperSpacing);
        layoutTaper.addView(btnEndTime);
        layoutTaper.addView(layoutCustomWeeklyInt);
        layoutTaper.addView(tvTaperPreview);

        boolean hasCustomInt = existingMed != null && existingMed.getWeeklyIntervalsCsv() != null && !existingMed.getWeeklyIntervalsCsv().trim().isEmpty();
        if (hasCustomInt) {
            rbCustomWeeklyInt.setChecked(true);
            btnEndTime.setVisibility(View.GONE);
            layoutCustomWeeklyInt.setVisibility(View.VISIBLE);
        } else {
            rbAutoSpread.setChecked(true);
            btnEndTime.setVisibility(View.VISIBLE);
            layoutCustomWeeklyInt.setVisibility(View.GONE);
        }

        rgTaperSpacing.setOnCheckedChangeListener(new RadioGroup.OnCheckedChangeListener() {
            @Override
            public void onCheckedChanged(RadioGroup group, int checkedId) {
                boolean custom = (checkedId == rbCustomWeeklyInt.getId());
                btnEndTime.setVisibility(custom ? View.GONE : View.VISIBLE);
                layoutCustomWeeklyInt.setVisibility(custom ? View.VISIBLE : View.GONE);
                updateTaperPreview.run();
            }
        });

        TextWatcher previewWatcher = new TextWatcher() {
            @Override public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override public void onTextChanged(CharSequence s, int start, int before, int count) {}
            @Override public void afterTextChanged(Editable s) { updateTaperPreview.run(); }
        };
        etTaperCsv.addTextChangedListener(previewWatcher);
        etWeeklyIntervalsHours.addTextChangedListener(previewWatcher);

        layout.addView(layoutTaper);

        btnStartDate.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                Date d = DateUtils.parseDate(startDateHolder[0]);
                cal.setTime(d);
                new DatePickerDialog(MainActivity.this, new DatePickerDialog.OnDateSetListener() {
                    @Override
                    public void onDateSet(DatePicker view, int year, int month, int dayOfMonth) {
                        Calendar chosen = Calendar.getInstance();
                        chosen.set(year, month, dayOfMonth);
                        startDateHolder[0] = DateUtils.formatDate(chosen.getTime());
                        btnStartDate.setText("📅 Start Date: " + startDateHolder[0]);
                    }
                }, cal.get(Calendar.YEAR), cal.get(Calendar.MONTH), cal.get(Calendar.DAY_OF_MONTH)).show();
            }
        });

        btnStartTime.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                new TimePickerDialog(MainActivity.this, new TimePickerDialog.OnTimeSetListener() {
                    @Override
                    public void onTimeSet(TimePicker view, int hourOfDay, int minute) {
                        startMinHolder[0] = hourOfDay * 60 + minute;
                        btnStartTime.setText("⏰ First Dose Time: " + DateUtils.formatMinute(startMinHolder[0]));
                        updateTaperPreview.run();
                    }
                }, startMinHolder[0] / 60, startMinHolder[0] % 60, false).show();
            }
        });

        btnEndTime.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                new TimePickerDialog(MainActivity.this, new TimePickerDialog.OnTimeSetListener() {
                    @Override
                    public void onTimeSet(TimePicker view, int hourOfDay, int minute) {
                        endMinHolder[0] = hourOfDay * 60 + minute;
                        btnEndTime.setText("🌙 Last Dose Time (Day End): " + DateUtils.formatMinute(endMinHolder[0]));
                        updateTaperPreview.run();
                    }
                }, endMinHolder[0] / 60, endMinHolder[0] % 60, false).show();
            }
        });

        boolean isTaperInit = existingMed != null && Medication.TYPE_TAPER.equalsIgnoreCase(existingMed.getScheduleType());
        if (isTaperInit) {
            rbTaper.setChecked(true);
            layoutFixed.setVisibility(View.GONE);
            layoutTaper.setVisibility(View.VISIBLE);
        } else {
            rbFixed.setChecked(true);
        }
        updateTaperPreview.run();

        rgMode.setOnCheckedChangeListener(new RadioGroup.OnCheckedChangeListener() {
            @Override
            public void onCheckedChanged(RadioGroup group, int checkedId) {
                boolean taper = (checkedId == rbTaper.getId());
                layoutFixed.setVisibility(taper ? View.GONE : View.VISIBLE);
                layoutTaper.setVisibility(taper ? View.VISIBLE : View.GONE);
                if (taper) updateTaperPreview.run();
            }
        });

        TextView tvDelayLabel = new TextView(this);
        tvDelayLabel.setText("DELAY BETWEEN DROPS IN SAME EYE (MINUTES):");
        tvDelayLabel.setTextSize(11);
        tvDelayLabel.setTypeface(null, android.graphics.Typeface.BOLD);
        tvDelayLabel.setPadding(0, 10, 0, 2);
        layout.addView(tvDelayLabel);

        final EditText etStaggerDelay = new EditText(this);
        etStaggerDelay.setHint("Minutes delay");
        etStaggerDelay.setInputType(InputType.TYPE_CLASS_NUMBER);
        etStaggerDelay.setVisibility(View.GONE);
        String initDelay = existingMed != null ? String.valueOf(existingMed.getStaggerDelayMinutes()) : "5";
        etStaggerDelay.setText(initDelay);
        layout.addView(createPresetBoxRow(
                new String[]{"3m", "5m", "10m", "15m", "Manual"},
                new String[]{"3", "5", "10", "15", "MANUAL"},
                etStaggerDelay,
                initDelay,
                null
        ));
        layout.addView(etStaggerDelay);

        builder.setView(scroll);
        builder.setPositiveButton("SAVE EYE DROP", new DialogInterface.OnClickListener() {
            @Override
            public void onClick(DialogInterface dialog, int which) {
                String name = etName.getText().toString().trim();
                if (TextUtils.isEmpty(name)) name = "Eye Drop";

                String selectedEye = rbLeft.isChecked() ? Medication.EYE_LEFT : Medication.EYE_RIGHT;
                int capIdx = spCapColor.getSelectedItemPosition();
                String capName = capNames[capIdx].split(" \\(")[0];
                String capHex = capHexes[capIdx];

                int staggerMins = 5;
                try {
                    staggerMins = Math.max(1, Integer.parseInt(etStaggerDelay.getText().toString().trim()));
                } catch (Exception ignored) {}

                Medication med = existingMed != null ? existingMed : new Medication();
                med.setName(name);
                med.setTargetEye(selectedEye);
                med.setStartDate(startDateHolder[0]);
                med.setStartMinute(startMinHolder[0]);
                med.setEndMinute(endMinHolder[0]);
                med.setStaggerDelayMinutes(staggerMins);
                med.setCapColorName(capName);
                med.setCapColorHex(capHex);

                if (rbTaper.isChecked()) {
                    String taperStr = etTaperCsv.getText().toString().trim();
                    List<Integer> weeks = DateUtils.csvToMinutes(taperStr);
                    if (weeks.isEmpty()) {
                        taperStr = "6,5,4,3,2,1";
                        weeks = DateUtils.csvToMinutes(taperStr);
                    }
                    int totalDays = weeks.size() * 7;
                    med.setScheduleType(Medication.TYPE_TAPER);
                    med.setWeeklyTaperCsv(taperStr);
                    if (rbCustomWeeklyInt.isChecked()) {
                        List<Integer> customMins = DateUtils.hoursCsvToMinutes(etWeeklyIntervalsHours.getText().toString().trim());
                        med.setWeeklyIntervalsCsv(DateUtils.minutesToCsv(customMins));
                    } else {
                        med.setWeeklyIntervalsCsv("");
                    }
                    med.setFrequencyPerDay(weeks.get(0));
                    med.setIntervalMinutes(144);
                    med.setTotalDays(totalDays);
                    med.setEndDate(DateUtils.addDays(startDateHolder[0], totalDays - 1));
                } else {
                    int durationDays = 14;
                    try {
                        String dStr = etDays.getText().toString().trim();
                        if (!dStr.isEmpty()) durationDays = Math.max(1, Integer.parseInt(dStr));
                    } catch (Exception ignored) {}

                    int dropsPerDay = 3;
                    try {
                        dropsPerDay = Math.max(1, Integer.parseInt(etFreq.getText().toString().trim()));
                    } catch (Exception ignored) {}

                    int intervalHrs = 4;
                    try {
                        intervalHrs = Math.max(1, Integer.parseInt(etIntervalHours.getText().toString().trim()));
                    } catch (Exception ignored) {}

                    med.setScheduleType(Medication.TYPE_FIXED);
                    med.setWeeklyIntervalsCsv("");
                    med.setFrequencyPerDay(dropsPerDay);
                    med.setIntervalMinutes(intervalHrs * 60);
                    med.setDoseTimesCsv(DateUtils.minutesToCsv(DateUtils.generateDoseTimes(dropsPerDay, startMinHolder[0], intervalHrs * 60)));
                    med.setTotalDays(durationDays);
                    med.setEndDate(DateUtils.addDays(startDateHolder[0], durationDays - 1));
                }

                if (existingMed == null) {
                    dbHelper.insertMedication(med);
                } else {
                    dbHelper.updateMedication(med);
                }

                refreshAllData();
                AlarmReceiver.scheduleNextAlarms(MainActivity.this);
                Toast.makeText(MainActivity.this, "Eye drop schedule saved!", Toast.LENGTH_SHORT).show();
            }
        });
        builder.setNegativeButton("Cancel", null);
        builder.show();
    }
}
EOF

echo "3-Tab Post-Op UI and Lock-Screen Alarm setup successfully."