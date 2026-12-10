#!/bin/bash
set -euo pipefail

echo "=========================================="
echo " Setting up Unified 1-Page Layout & UI   "
echo "=========================================="

mkdir -p app/src/main/res/layout
mkdir -p app/src/main/java/com/example/eyedropreminder

# 1. activity_main.xml
cat << 'EOF' > app/src/main/res/layout/activity_main.xml
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    xmlns:app="http://schemas.android.com/apk/res-auto"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:orientation="vertical"
    android:background="#0F172A">

    <!-- Top Sticky Header & Eye Filter Pills -->
    <LinearLayout
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="vertical"
        android:padding="16dp"
        android:background="#1E293B">

        <TextView
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:text="Post-Op Eye Recovery"
            android:textColor="#FFFFFF"
            android:textSize="22sp"
            android:textStyle="bold" />

        <TextView
            android:id="@+id/tvCurrentDateHeader"
            android:layout_width="wrap_content"
            android:layout_height="wrap_content"
            android:text="Today's Drops"
            android:textColor="#94A3B8"
            android:textSize="13sp"
            android:layout_marginTop="2dp" />

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="horizontal"
            android:layout_marginTop="14dp">

            <Button
                android:id="@+id/btnFilterAll"
                android:layout_width="0dp"
                android:layout_height="44dp"
                android:layout_weight="1"
                android:text="ALL DOSES"
                android:textColor="#FFFFFF"
                android:textStyle="bold"
                android:textSize="12sp"
                android:backgroundTint="#1565C0"
                android:layout_marginEnd="4dp" />

            <Button
                android:id="@+id/btnFilterLeft"
                android:layout_width="0dp"
                android:layout_height="44dp"
                android:layout_weight="1"
                android:text="👁 LEFT"
                android:textColor="#CBD5E1"
                android:textStyle="bold"
                android:textSize="12sp"
                android:backgroundTint="#334155"
                android:layout_marginStart="4dp"
                android:layout_marginEnd="4dp" />

            <Button
                android:id="@+id/btnFilterRight"
                android:layout_width="0dp"
                android:layout_height="44dp"
                android:layout_weight="1"
                android:text="👁 RIGHT"
                android:textColor="#CBD5E1"
                android:textStyle="bold"
                android:textSize="12sp"
                android:backgroundTint="#334155"
                android:layout_marginStart="4dp" />
        </LinearLayout>
    </LinearLayout>

    <!-- Scrollable Unified Body -->
    <ScrollView
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:fillViewport="true">

        <LinearLayout
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical"
            android:padding="16dp">

            <!-- SECTION 1: HERO CARD (Next Dose Due) -->
            <androidx.cardview.widget.CardView
                android:id="@+id/cardHero"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                app:cardCornerRadius="16dp"
                app:cardElevation="6dp"
                app:cardBackgroundColor="#1E293B">

                <LinearLayout
                    android:layout_width="match_parent"
                    android:layout_height="wrap_content"
                    android:orientation="vertical"
                    android:padding="18dp">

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
                            android:textSize="11sp"
                            android:textStyle="bold"
                            android:background="#D81B60"
                            android:paddingStart="8dp"
                            android:paddingEnd="8dp"
                            android:paddingTop="4dp"
                            android:paddingBottom="4dp" />

                        <View
                            android:layout_width="0dp"
                            android:layout_height="1dp"
                            android:layout_weight="1" />

                        <TextView
                            android:id="@+id/tvHeroStatus"
                            android:layout_width="wrap_content"
                            android:layout_height="wrap_content"
                            android:text="NEXT DOSE DUE"
                            android:textColor="#38BDF8"
                            android:textStyle="bold"
                            android:textSize="11sp" />
                    </LinearLayout>

                    <TextView
                        android:id="@+id/tvHeroTime"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="8:00 AM"
                        android:textColor="#FFFFFF"
                        android:textSize="32sp"
                        android:textStyle="bold"
                        android:layout_marginTop="8dp" />

                    <TextView
                        android:id="@+id/tvHeroMedName"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="Moxifloxacin (Antibiotic)"
                        android:textColor="#F1F5F9"
                        android:textSize="17sp"
                        android:textStyle="bold"
                        android:layout_marginTop="2dp" />

                    <TextView
                        android:id="@+id/tvHeroDoseProgress"
                        android:layout_width="wrap_content"
                        android:layout_height="wrap_content"
                        android:text="Dose 1 of 3 • Day 1 of 14"
                        android:textColor="#94A3B8"
                        android:textSize="13sp"
                        android:layout_marginTop="2dp" />

                    <Button
                        android:id="@+id/btnHeroMarkTaken"
                        android:layout_width="match_parent"
                        android:layout_height="54dp"
                        android:text="✓ MARK AS TAKEN"
                        android:textColor="#FFFFFF"
                        android:textStyle="bold"
                        android:textSize="15sp"
                        android:backgroundTint="#2E7D32"
                        android:layout_marginTop="14dp" />
                </LinearLayout>
            </androidx.cardview.widget.CardView>

            <!-- SECTION 2: TODAY'S TIMELINE -->
            <TextView
                android:layout_width="wrap_content"
                android:layout_height="wrap_content"
                android:text="TODAY'S TIMELINE"
                android:textColor="#38BDF8"
                android:textSize="12sp"
                android:textStyle="bold"
                android:letterSpacing="0.08"
                android:layout_marginTop="24dp"
                android:layout_marginBottom="10dp" />

            <LinearLayout
                android:id="@+id/layoutTimelineList"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical" />

            <TextView
                android:id="@+id/tvEmptyTimeline"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:text="No doses found for this filter."
                android:textColor="#64748B"
                android:textSize="14sp"
                android:gravity="center"
                android:visibility="gone"
                android:padding="20dp" />

            <!-- SECTION 3: ACTIVE MEDICATIONS -->
            <LinearLayout
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="horizontal"
                android:gravity="center_vertical"
                android:layout_marginTop="26dp"
                android:layout_marginBottom="10dp">

                <TextView
                    android:layout_width="0dp"
                    android:layout_height="wrap_content"
                    android:layout_weight="1"
                    android:text="ACTIVE MEDICATIONS"
                    android:textColor="#38BDF8"
                    android:textSize="12sp"
                    android:textStyle="bold"
                    android:letterSpacing="0.08" />

                <Button
                    android:id="@+id/btnAddMedication"
                    android:layout_width="wrap_content"
                    android:layout_height="38dp"
                    android:text="+ ADD DROP"
                    android:textColor="#FFFFFF"
                    android:textSize="11sp"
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
                android:text="No active medications. Tap [+ ADD DROP] above."
                android:textColor="#64748B"
                android:textSize="14sp"
                android:gravity="center"
                android:visibility="gone"
                android:padding="20dp" />

            <View
                android:layout_width="match_parent"
                android:layout_height="40dp" />

        </LinearLayout>
    </ScrollView>
</LinearLayout>
EOF

# 2. MainActivity.java
cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/MainActivity.java
package com.example.eyedropreminder;

import android.Manifest;
import android.app.AlertDialog;
import android.app.DatePickerDialog;
import android.content.DialogInterface;
import android.content.pm.PackageManager;
import android.graphics.Color;
import android.os.Build;
import android.os.Bundle;
import android.text.InputType;
import android.text.TextUtils;
import android.view.Gravity;
import android.view.View;
import android.widget.Button;
import android.widget.DatePicker;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.RadioButton;
import android.widget.RadioGroup;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;
import androidx.cardview.widget.CardView;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

import java.util.Calendar;
import java.util.Date;
import java.util.List;

public class MainActivity extends AppCompatActivity {
    private DatabaseHelper dbHelper;
    private String selectedFilterEye = "ALL";

    private Button btnFilterAll, btnFilterLeft, btnFilterRight;
    private TextView tvCurrentDateHeader;

    private CardView cardHero;
    private TextView tvHeroEyeBadge, tvHeroStatus, tvHeroTime, tvHeroMedName, tvHeroDoseProgress;
    private Button btnHeroMarkTaken;

    private LinearLayout layoutTimelineList;
    private TextView tvEmptyTimeline;

    private LinearLayout layoutActiveMedsList;
    private TextView tvEmptyMeds;
    private Button btnAddMedication;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        dbHelper = DatabaseHelper.getInstance(this);

        initViews();
        checkPermissions();
        setupFilterTabs();

        btnAddMedication.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                showAddEditMedicationDialog(null);
            }
        });
    }

    @Override
    protected void onResume() {
        super.onResume();
        AlarmSoundService.stopRinging(this);
        refreshAllData();
        AlarmReceiver.scheduleNextAlarms(this);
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
        tvCurrentDateHeader = findViewById(R.id.tvCurrentDateHeader);

        cardHero = findViewById(R.id.cardHero);
        tvHeroEyeBadge = findViewById(R.id.tvHeroEyeBadge);
        tvHeroStatus = findViewById(R.id.tvHeroStatus);
        tvHeroTime = findViewById(R.id.tvHeroTime);
        tvHeroMedName = findViewById(R.id.tvHeroMedName);
        tvHeroDoseProgress = findViewById(R.id.tvHeroDoseProgress);
        btnHeroMarkTaken = findViewById(R.id.btnHeroMarkTaken);

        layoutTimelineList = findViewById(R.id.layoutTimelineList);
        tvEmptyTimeline = findViewById(R.id.tvEmptyTimeline);

        layoutActiveMedsList = findViewById(R.id.layoutActiveMedsList);
        tvEmptyMeds = findViewById(R.id.tvEmptyMeds);
        btnAddMedication = findViewById(R.id.btnAddMedication);

        tvCurrentDateHeader.setText(DateUtils.formatDisplayDate(DateUtils.getTodayDateStr()) + " • Recovery Schedule");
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
        btnFilterAll.setBackgroundColor(Color.parseColor(selectedFilterEye.equals("ALL") ? "#1565C0" : "#334155"));
        btnFilterAll.setTextColor(Color.parseColor(selectedFilterEye.equals("ALL") ? "#FFFFFF" : "#94A3B8"));

        btnFilterLeft.setBackgroundColor(Color.parseColor(selectedFilterEye.equals(Medication.EYE_LEFT) ? "#D81B60" : "#334155"));
        btnFilterLeft.setTextColor(Color.parseColor(selectedFilterEye.equals(Medication.EYE_LEFT) ? "#FFFFFF" : "#94A3B8"));

        btnFilterRight.setBackgroundColor(Color.parseColor(selectedFilterEye.equals(Medication.EYE_RIGHT) ? "#2E7D32" : "#334155"));
        btnFilterRight.setTextColor(Color.parseColor(selectedFilterEye.equals(Medication.EYE_RIGHT) ? "#FFFFFF" : "#94A3B8"));
    }

    private void refreshAllData() {
        loadHeroCard();
        loadTimeline();
        loadActiveMedications();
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
            tvHeroDoseProgress.setText("Dose " + (heroItem.getDoseIndex() + 1) + " of " + heroItem.getTotalDosesToday() +
                    " • Day " + heroItem.getCurrentDayNumber() + " of " + heroItem.getTotalDays());

            if (DailyReminderItem.STATUS_MISSED.equalsIgnoreCase(heroItem.getStatus())) {
                tvHeroStatus.setText("⚠ OVERDUE / MISSED");
                tvHeroStatus.setTextColor(Color.parseColor("#F59E0B"));
            } else {
                tvHeroStatus.setText("⏱ NEXT UPCOMING");
                tvHeroStatus.setTextColor(Color.parseColor("#38BDF8"));
            }

            btnHeroMarkTaken.setText("✓ MARK AS TAKEN");
            btnHeroMarkTaken.setBackgroundColor(Color.parseColor("#2E7D32"));
            btnHeroMarkTaken.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    dbHelper.markDoseTaken(heroItem.getMedId(), today, heroItem.getDoseIndex(), heroItem.getScheduledMinute(), heroItem.getEye());
                    AlarmSoundService.stopRinging(MainActivity.this);
                    refreshAllData();
                    AlarmReceiver.scheduleNextAlarms(MainActivity.this);
                }
            });
        } else {
            if (!items.isEmpty()) {
                cardHero.setVisibility(View.VISIBLE);
                tvHeroEyeBadge.setText("✓ ALL TAKEN");
                tvHeroEyeBadge.setBackgroundColor(Color.parseColor("#2E7D32"));
                tvHeroStatus.setText("DONE FOR TODAY");
                tvHeroStatus.setTextColor(Color.parseColor("#10B981"));
                tvHeroTime.setText("All Set! 🎉");
                tvHeroMedName.setText("All drops completed for today.");
                tvHeroDoseProgress.setText("Great job keeping up with recovery!");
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
            CardView card = new CardView(this);
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
            lp.setMargins(0, 0, 0, 16);
            card.setLayoutParams(lp);
            card.setRadius(12);
            card.setCardElevation(3);
            card.setCardBackgroundColor(Color.parseColor("#1E293B"));

            LinearLayout row = new LinearLayout(this);
            row.setOrientation(LinearLayout.VERTICAL);
            row.setPadding(16, 14, 16, 14);

            LinearLayout topLine = new LinearLayout(this);
            topLine.setOrientation(LinearLayout.HORIZONTAL);
            topLine.setGravity(Gravity.CENTER_VERTICAL);

            boolean isLeft = Medication.EYE_LEFT.equalsIgnoreCase(item.getEye());
            TextView tvEye = new TextView(this);
            tvEye.setText(isLeft ? "👁 LEFT EYE" : "👁 RIGHT EYE");
            tvEye.setTextColor(Color.WHITE);
            tvEye.setTextSize(10);
            tvEye.setTypeface(null, android.graphics.Typeface.BOLD);
            tvEye.setBackgroundColor(Color.parseColor(isLeft ? "#D81B60" : "#2E7D32"));
            tvEye.setPadding(8, 4, 8, 4);
            topLine.addView(tvEye);

            if (item.isStaggered()) {
                TextView tvStagger = new TextView(this);
                tvStagger.setText(" Stagger +" + item.getStaggerMinutes() + "m");
                tvStagger.setTextColor(Color.parseColor("#F59E0B"));
                tvStagger.setTextSize(10);
                tvStagger.setTypeface(null, android.graphics.Typeface.BOLD);
                tvStagger.setPadding(8, 0, 0, 0);
                topLine.addView(tvStagger);
            }

            View spacer = new View(this);
            LinearLayout.LayoutParams spacerLp = new LinearLayout.LayoutParams(0, 1, 1f);
            topLine.addView(spacer, spacerLp);

            TextView tvStatus = new TextView(this);
            tvStatus.setTextSize(11);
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

            TextView tvTime = new TextView(this);
            tvTime.setText(DateUtils.formatMinute(item.getScheduledMinute()));
            tvTime.setTextColor(Color.WHITE);
            tvTime.setTextSize(22);
            tvTime.setTypeface(null, android.graphics.Typeface.BOLD);
            tvTime.setPadding(0, 6, 0, 0);
            row.addView(tvTime);

            TextView tvName = new TextView(this);
            tvName.setText(item.getMedName());
            tvName.setTextColor(Color.parseColor("#F1F5F9"));
            tvName.setTextSize(15);
            tvName.setTypeface(null, android.graphics.Typeface.BOLD);
            row.addView(tvName);

            TextView tvProgress = new TextView(this);
            tvProgress.setText("Dose " + (item.getDoseIndex() + 1) + " of " + item.getTotalDosesToday() +
                    " • Day " + item.getCurrentDayNumber() + " of " + item.getTotalDays());
            tvProgress.setTextColor(Color.parseColor("#94A3B8"));
            tvProgress.setTextSize(12);
            row.addView(tvProgress);

            Button btnAction = new Button(this);
            LinearLayout.LayoutParams btnLp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT, 52 * (int) getResources().getDisplayMetrics().density);
            btnLp.setMargins(0, 10, 0, 0);
            btnAction.setLayoutParams(btnLp);
            btnAction.setTextSize(13);
            btnAction.setTypeface(null, android.graphics.Typeface.BOLD);

            if (DailyReminderItem.STATUS_TAKEN.equalsIgnoreCase(item.getStatus())) {
                btnAction.setText("✓ TAKEN (TAP TO UNDO)");
                btnAction.setBackgroundColor(Color.parseColor("#334155"));
                btnAction.setTextColor(Color.parseColor("#94A3B8"));
                btnAction.setOnClickListener(new View.OnClickListener() {
                    @Override
                    public void onClick(View v) {
                        dbHelper.unmarkDoseTaken(item.getMedId(), today, item.getDoseIndex());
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
                        dbHelper.markDoseTaken(item.getMedId(), today, item.getDoseIndex(), item.getScheduledMinute(), item.getEye());
                        AlarmSoundService.stopRinging(MainActivity.this);
                        refreshAllData();
                        AlarmReceiver.scheduleNextAlarms(MainActivity.this);
                    }
                });
            }

            row.addView(btnAction);
            card.addView(row);
            layoutTimelineList.addView(card);
        }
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
            card.setRadius(12);
            card.setCardElevation(2);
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
            tvEye.setTextSize(10);
            tvEye.setTypeface(null, android.graphics.Typeface.BOLD);
            tvEye.setBackgroundColor(Color.parseColor(isLeft ? "#D81B60" : "#2E7D32"));
            tvEye.setPadding(8, 4, 8, 4);
            topBar.addView(tvEye);

            View s = new View(this);
            LinearLayout.LayoutParams sLp = new LinearLayout.LayoutParams(0, 1, 1f);
            topBar.addView(s, sLp);

            Button btnEdit = new Button(this);
            btnEdit.setText("✏ EDIT");
            btnEdit.setTextSize(10);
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
            btnDelete.setTextSize(10);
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
                            .setTitle("Delete Medication")
                            .setMessage("Are you sure you want to delete " + med.getName() + "?")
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
            tvName.setTextSize(16);
            tvName.setTypeface(null, android.graphics.Typeface.BOLD);
            tvName.setPadding(0, 8, 0, 2);
            row.addView(tvName);

            int currentDay = DateUtils.getDayProgress(med.getStartDate(), today);
            TextView tvDates = new TextView(this);
            tvDates.setText("📅 " + DateUtils.formatDisplayDate(med.getStartDate()) + " ➔ " +
                    DateUtils.formatDisplayDate(med.getEndDate()) + " (" + med.getTotalDays() + " days total)");
            tvDates.setTextColor(Color.parseColor("#38BDF8"));
            tvDates.setTextSize(12);
            tvDates.setTypeface(null, android.graphics.Typeface.BOLD);
            row.addView(tvDates);

            TextView tvProg = new TextView(this);
            tvProg.setText("⏱ Progress: Day " + currentDay + " of " + med.getTotalDays() + " • " +
                    med.getFrequencyPerDay() + "x daily (every " + med.getIntervalHours() + "h)");
            tvProg.setTextColor(Color.parseColor("#94A3B8"));
            tvProg.setTextSize(12);
            row.addView(tvProg);

            card.addView(row);
            layoutActiveMedsList.addView(card);
        }
    }

    private void showAddEditMedicationDialog(final Medication existingMed) {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle(existingMed == null ? "Add Eye Drop" : "Edit Eye Drop");

        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(40, 20, 40, 20);

        final EditText etName = new EditText(this);
        etName.setHint("Medication Name (e.g., Moxifloxacin)");
        if (existingMed != null) etName.setText(existingMed.getName());
        layout.addView(etName);

        final RadioGroup rgEye = new RadioGroup(this);
        rgEye.setOrientation(RadioGroup.HORIZONTAL);
        final RadioButton rbLeft = new RadioButton(this);
        rbLeft.setText("👁 LEFT EYE");
        rbLeft.setTextColor(Color.parseColor("#D81B60"));
        final RadioButton rbRight = new RadioButton(this);
        rbRight.setText("👁 RIGHT EYE");
        rbRight.setTextColor(Color.parseColor("#2E7D32"));
        rgEye.addView(rbLeft);
        rgEye.addView(rbRight);
        if (existingMed == null || Medication.EYE_LEFT.equalsIgnoreCase(existingMed.getTargetEye())) {
            rbLeft.setChecked(true);
        } else {
            rbRight.setChecked(true);
        }
        layout.addView(rgEye);

        final Calendar cal = Calendar.getInstance();
        final String[] startDateHolder = {existingMed != null ? existingMed.getStartDate() : DateUtils.getTodayDateStr()};
        final Button btnStartDate = new Button(this);
        btnStartDate.setText("Start Date: " + DateUtils.formatDisplayDate(startDateHolder[0]));
        btnStartDate.setBackgroundColor(Color.parseColor("#334155"));
        btnStartDate.setTextColor(Color.WHITE);
        layout.addView(btnStartDate);

        TextView tvDurationTitle = new TextView(this);
        tvDurationTitle.setText("TREATMENT DURATION (DAYS):");
        tvDurationTitle.setTextColor(Color.parseColor("#38BDF8"));
        tvDurationTitle.setTextSize(12);
        tvDurationTitle.setTypeface(null, android.graphics.Typeface.BOLD);
        tvDurationTitle.setPadding(0, 16, 0, 8);
        layout.addView(tvDurationTitle);

        final int[] totalDaysHolder = {existingMed != null ? existingMed.getTotalDays() : 14};
        final EditText etCustomDays = new EditText(this);
        etCustomDays.setHint("Enter number of days");
        etCustomDays.setInputType(InputType.TYPE_CLASS_NUMBER);
        etCustomDays.setText(String.valueOf(totalDaysHolder[0]));
        layout.addView(etCustomDays);

        TextView tvFreqTitle = new TextView(this);
        tvFreqTitle.setText("DAILY FREQUENCY:");
        tvFreqTitle.setTextColor(Color.parseColor("#38BDF8"));
        tvFreqTitle.setTextSize(12);
        tvFreqTitle.setTypeface(null, android.graphics.Typeface.BOLD);
        tvFreqTitle.setPadding(0, 16, 0, 8);
        layout.addView(tvFreqTitle);

        final EditText etFreq = new EditText(this);
        etFreq.setHint("Drops per day (e.g. 3)");
        etFreq.setInputType(InputType.TYPE_CLASS_NUMBER);
        etFreq.setText(String.valueOf(existingMed != null ? existingMed.getFrequencyPerDay() : 3));
        layout.addView(etFreq);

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
                        btnStartDate.setText("Start Date: " + DateUtils.formatDisplayDate(startDateHolder[0]));
                    }
                }, cal.get(Calendar.YEAR), cal.get(Calendar.MONTH), cal.get(Calendar.DAY_OF_MONTH)).show();
            }
        });

        builder.setView(layout);
        builder.setPositiveButton("SAVE MEDICATION", new DialogInterface.OnClickListener() {
            @Override
            public void onClick(DialogInterface dialog, int which) {
                String name = etName.getText().toString().trim();
                if (TextUtils.isEmpty(name)) name = "Eye Drop";

                String selectedEye = rbLeft.isChecked() ? Medication.EYE_LEFT : Medication.EYE_RIGHT;
                int durationDays = 14;
                try {
                    durationDays = Integer.parseInt(etCustomDays.getText().toString().trim());
                } catch (Exception ignored) {}

                int dropsPerDay = 3;
                try {
                    dropsPerDay = Integer.parseInt(etFreq.getText().toString().trim());
                } catch (Exception ignored) {}

                int intervalHours = Math.max(2, 14 / Math.max(1, dropsPerDay));

                Medication med = existingMed != null ? existingMed : new Medication();
                med.setName(name);
                med.setTargetEye(selectedEye);
                med.setScheduleType(Medication.TYPE_FIXED);
                med.setStartDate(startDateHolder[0]);
                med.setEndDate(DateUtils.addDays(startDateHolder[0], durationDays - 1));
                med.setTotalDays(durationDays);
                med.setFrequencyPerDay(dropsPerDay);
                med.setIntervalHours(intervalHours);
                med.setDoseTimes(DateUtils.generateStandardDoseTimes(dropsPerDay, 8, intervalHours));
                med.setColorHex(selectedEye.equals(Medication.EYE_LEFT) ? "#D81B60" : "#2E7D32");

                if (existingMed == null) {
                    dbHelper.insertMedication(med);
                } else {
                    dbHelper.updateMedication(med);
                }

                refreshAllData();
                AlarmReceiver.scheduleNextAlarms(MainActivity.this);
                Toast.makeText(MainActivity.this, "Medication saved!", Toast.LENGTH_SHORT).show();
            }
        });
        builder.setNegativeButton("Cancel", null);
        builder.show();
    }
}
EOF

echo "Unified 1-Page Layout and UI setup successfully."