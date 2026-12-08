#!/bin/bash
set -e

cat << 'EOF' > app/src/main/java/com/example/eyedropreminder/MainActivity.java
package com.example.eyedropreminder;

import android.Manifest;
import android.app.AlertDialog;
import android.app.DatePickerDialog;
import android.app.NotificationManager;
import android.app.TimePickerDialog;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.pm.PackageManager;
import android.content.res.ColorStateList;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Build;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.view.Gravity;
import android.view.View;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.Button;
import android.widget.CheckBox;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.Spinner;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AppCompatActivity;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.List;
import java.util.Locale;

public class MainActivity extends AppCompatActivity {

    private DatabaseHelper db;
    private String currentEye = "LEFT"; // "LEFT" or "RIGHT"
    private String selectedDateYmd = DateUtils.getTodayYmd();
    private boolean isScheduleView = true;

    // Header & Tabs
    private LinearLayout headerBar;
    private TextView tvAppTitle, tvTodayHeaderDate;
    private Button btnTabLeftEye, btnTabRightEye;
    private Button btnNavSchedule, btnNavDrops;

    // Active Alarm Banner
    private LinearLayout bannerActiveAlarm;
    private TextView tvAlarmTitle, tvAlarmSubtitle;
    private Button btnBannerTaken, btnBannerSkip, btnBannerMute;

    // View 1: Schedule View
    private LinearLayout sectionScheduleView;
    private Button btnPrevDay, btnNextDay;
    private LinearLayout layoutDateCenter;
    private TextView tvSelectedDateTitle, tvSelectedDateSummary;
    private LinearLayout containerDailyReminders;

    // View 2: Drops & Setup View
    private LinearLayout sectionDropsView;
    private Button btnOpenAddDropDialog;
    private TextView tvMedDashboardHeader;
    private LinearLayout containerMedications;

    private final String[] CAP_COLORS = {"Pink", "Tan", "White", "Yellow", "Green", "Blue", "Red", "Purple", "Orange", "Grey"};
    private final String[] FREQUENCY_OPTIONS = {
            "6 times a day (e.g. Every 2 hours)",
            "2 times a day (Morning & Night)",
            "1 time a day (Morning)",
            "3 times a day (Every 4-6 hours)",
            "4 times a day (Every 3-4 hours)",
            "5 times a day",
            "8 times a day",
            "Custom Times (Manual)"
    };
    private final int[] FREQUENCY_COUNTS = {6, 2, 1, 3, 4, 5, 8, 0};

    private final Handler tickHandler = new Handler(Looper.getMainLooper());
    private final Runnable tickRunnable = new Runnable() {
        @Override
        public void run() {
            updateActiveAlarmBanner();
            tickHandler.postDelayed(this, 1000L);
        }
    };

    private final BroadcastReceiver uiRefreshReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            refreshAllViews();
        }
    };

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        db = new DatabaseHelper(this);
        requestNotificationPermissionIfNeeded();

        if (getIntent() != null && getIntent().hasExtra("target_eye")) {
            String target = getIntent().getStringExtra("target_eye");
            if ("RIGHT".equals(target) || "LEFT".equals(target)) {
                currentEye = target;
            }
        }

        bindViews();
        setupListeners();
        switchEyeTab(currentEye);
        AlarmScheduler.rescheduleAll(this);
    }

    @Override
    protected void onResume() {
        super.onResume();
        IntentFilter filter = new IntentFilter(AlarmReceiver.ACTION_UI_REFRESH);
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(uiRefreshReceiver, filter, Context.RECEIVER_NOT_EXPORTED);
        } else {
            registerReceiver(uiRefreshReceiver, filter);
        }
        refreshAllViews();
        tickHandler.post(tickRunnable);
    }

    @Override
    protected void onPause() {
        super.onPause();
        try {
            unregisterReceiver(uiRefreshReceiver);
        } catch (Exception ignored) {}
        tickHandler.removeCallbacks(tickRunnable);
    }

    private void bindViews() {
        headerBar = findViewById(R.id.headerBar);
        tvAppTitle = findViewById(R.id.tvAppTitle);
        tvTodayHeaderDate = findViewById(R.id.tvTodayHeaderDate);
        btnTabLeftEye = findViewById(R.id.btnTabLeftEye);
        btnTabRightEye = findViewById(R.id.btnTabRightEye);
        btnNavSchedule = findViewById(R.id.btnNavSchedule);
        btnNavDrops = findViewById(R.id.btnNavDrops);

        bannerActiveAlarm = findViewById(R.id.bannerActiveAlarm);
        tvAlarmTitle = findViewById(R.id.tvAlarmTitle);
        tvAlarmSubtitle = findViewById(R.id.tvAlarmSubtitle);
        btnBannerTaken = findViewById(R.id.btnBannerTaken);
        btnBannerSkip = findViewById(R.id.btnBannerSkip);
        btnBannerMute = findViewById(R.id.btnBannerMute);

        sectionScheduleView = findViewById(R.id.sectionScheduleView);
        btnPrevDay = findViewById(R.id.btnPrevDay);
        btnNextDay = findViewById(R.id.btnNextDay);
        layoutDateCenter = findViewById(R.id.layoutDateCenter);
        tvSelectedDateTitle = findViewById(R.id.tvSelectedDateTitle);
        tvSelectedDateSummary = findViewById(R.id.tvSelectedDateSummary);
        containerDailyReminders = findViewById(R.id.containerDailyReminders);

        sectionDropsView = findViewById(R.id.sectionDropsView);
        btnOpenAddDropDialog = findViewById(R.id.btnOpenAddDropDialog);
        tvMedDashboardHeader = findViewById(R.id.tvMedDashboardHeader);
        containerMedications = findViewById(R.id.containerMedications);
    }

    private void setupListeners() {
        btnTabLeftEye.setOnClickListener(v -> switchEyeTab("LEFT"));
        btnTabRightEye.setOnClickListener(v -> switchEyeTab("RIGHT"));

        btnNavSchedule.setOnClickListener(v -> switchSubNav(true));
        btnNavDrops.setOnClickListener(v -> switchSubNav(false));

        btnPrevDay.setOnClickListener(v -> {
            selectedDateYmd = DateUtils.addDaysYmd(selectedDateYmd, -1);
            refreshAllViews();
        });

        btnNextDay.setOnClickListener(v -> {
            selectedDateYmd = DateUtils.addDaysYmd(selectedDateYmd, 1);
            refreshAllViews();
        });

        layoutDateCenter.setOnClickListener(v -> {
            selectedDateYmd = DateUtils.getTodayYmd();
            refreshAllViews();
        });

        btnOpenAddDropDialog.setOnClickListener(v -> showAddMedicationDialog());

        btnBannerMute.setOnClickListener(v -> {
            stopRingingService();
            updateActiveAlarmBanner();
        });
    }

    private void switchEyeTab(String eye) {
        currentEye = eye;
        int activeBlue = Color.parseColor("#0288D1");
        int activeGreen = Color.parseColor("#2E7D32");
        int inactiveGray = Color.parseColor("#78909C");

        if ("LEFT".equals(eye)) {
            headerBar.setBackgroundColor(activeBlue);
            tvAppTitle.setText("LEFT EYE CARE");
            btnTabLeftEye.setBackgroundTintList(ColorStateList.valueOf(activeBlue));
            btnTabRightEye.setBackgroundTintList(ColorStateList.valueOf(inactiveGray));
            btnOpenAddDropDialog.setBackgroundTintList(ColorStateList.valueOf(activeBlue));
            tvMedDashboardHeader.setText("1. Left Eye Drops");
        } else {
            headerBar.setBackgroundColor(activeGreen);
            tvAppTitle.setText("RIGHT EYE CARE");
            btnTabLeftEye.setBackgroundTintList(ColorStateList.valueOf(inactiveGray));
            btnTabRightEye.setBackgroundTintList(ColorStateList.valueOf(activeGreen));
            btnOpenAddDropDialog.setBackgroundTintList(ColorStateList.valueOf(activeGreen));
            tvMedDashboardHeader.setText("1. Right Eye Drops");
        }

        refreshAllViews();
    }

    private void switchSubNav(boolean scheduleView) {
        isScheduleView = scheduleView;
        int activeTeal = Color.parseColor("#00897B");
        int inactiveGray = Color.parseColor("#546E7A");

        if (isScheduleView) {
            btnNavSchedule.setBackgroundTintList(ColorStateList.valueOf(activeTeal));
            btnNavDrops.setBackgroundTintList(ColorStateList.valueOf(inactiveGray));
            sectionScheduleView.setVisibility(View.VISIBLE);
            sectionDropsView.setVisibility(View.GONE);
        } else {
            btnNavSchedule.setBackgroundTintList(ColorStateList.valueOf(inactiveGray));
            btnNavDrops.setBackgroundTintList(ColorStateList.valueOf(activeTeal));
            sectionScheduleView.setVisibility(View.GONE);
            sectionDropsView.setVisibility(View.VISIBLE);
        }
        refreshAllViews();
    }

    private void refreshAllViews() {
        tvTodayHeaderDate.setText("Today: " + DateUtils.ymdToDmy(DateUtils.getTodayYmd()));
        updateDateNavigatorHeader();
        if (isScheduleView) {
            renderDailyScheduleView();
        } else {
            renderMedicationDashboard();
        }
        updateActiveAlarmBanner();
    }

    private void updateDateNavigatorHeader() {
        String todayYmd = DateUtils.getTodayYmd();
        String dateDmy = DateUtils.ymdToDmy(selectedDateYmd);

        if (selectedDateYmd.equals(todayYmd)) {
            tvSelectedDateTitle.setText("★ TODAY (" + dateDmy + ") ★");
            tvSelectedDateSummary.setText("Showing today's live prescription schedule");
        } else {
            int diff = DateUtils.daysBetweenYmd(todayYmd, selectedDateYmd);
            String dayOffset = diff > 0 ? "(+" + diff + " days ahead)" : "(" + Math.abs(diff) + " days ago)";
            tvSelectedDateTitle.setText("Date: " + dateDmy + " " + dayOffset);
            tvSelectedDateSummary.setText("Tap here to jump back to TODAY");
        }
    }

    // --- VIEW 1: CHRONOLOGICAL DAILY SCHEDULE ---
    private void renderDailyScheduleView() {
        containerDailyReminders.removeAllViews();
        List<DailyReminderItem> items = db.getRemindersForEyeAndDate(currentEye, selectedDateYmd);

        if (items.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText("No eye drops scheduled for " + DateUtils.ymdToDmy(selectedDateYmd) + " on " + currentEye + " EYE.\n\nTap 'EYE DROPS (+ ADD)' above to add your prescribed drops.");
            empty.setTextColor(ContextCompat.getColor(this, R.color.text_light));
            empty.setTextSize(14f);
            empty.setPadding(16, 24, 16, 24);
            empty.setGravity(Gravity.CENTER);
            containerDailyReminders.addView(empty);
            return;
        }

        for (final DailyReminderItem item : items) {
            LinearLayout card = new LinearLayout(this);
            card.setOrientation(LinearLayout.VERTICAL);
            card.setPadding(16, 16, 16, 16);
            LinearLayout.LayoutParams cardLp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
            );
            cardLp.setMargins(0, 0, 0, 16);
            card.setLayoutParams(cardLp);

            GradientDrawable cardBg = new GradientDrawable();
            cardBg.setCornerRadius(16f);
            cardBg.setColor(ContextCompat.getColor(this, R.color.card_bg));
            cardBg.setStroke(2, ContextCompat.getColor(this, R.color.divider));
            card.setBackground(cardBg);

            // Row 1: Time + Status Badge
            LinearLayout topRow = new LinearLayout(this);
            topRow.setOrientation(LinearLayout.HORIZONTAL);
            topRow.setGravity(Gravity.CENTER_VERTICAL);

            TextView tvTime = new TextView(this);
            tvTime.setText("⏰ " + DateUtils.format12Hour(item.time24h));
            tvTime.setTextSize(17f);
            tvTime.setTypeface(null, Typeface.BOLD);
            tvTime.setTextColor(ContextCompat.getColor(this, R.color.text_dark));
            LinearLayout.LayoutParams timeLp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
            tvTime.setLayoutParams(timeLp);
            topRow.addView(tvTime);

            TextView tvStatus = new TextView(this);
            tvStatus.setTextSize(12f);
            tvStatus.setTypeface(null, Typeface.BOLD);
            tvStatus.setPadding(14, 6, 14, 6);

            GradientDrawable statusBg = new GradientDrawable();
            statusBg.setCornerRadius(12f);

            if ("TAKEN".equals(item.status)) {
                tvStatus.setText("✓ TAKEN (" + item.actionTime12h + ")");
                tvStatus.setTextColor(Color.WHITE);
                statusBg.setColor(Color.parseColor("#2E7D32"));
            } else if ("SKIPPED".equals(item.status)) {
                tvStatus.setText("✕ SKIPPED");
                tvStatus.setTextColor(Color.WHITE);
                statusBg.setColor(Color.parseColor("#78909C"));
            } else if (item.isMissed()) {
                tvStatus.setText("⚠ MISSED");
                tvStatus.setTextColor(Color.WHITE);
                statusBg.setColor(Color.parseColor("#D32F2F"));
            } else {
                tvStatus.setText("UPCOMING");
                tvStatus.setTextColor(Color.WHITE);
                statusBg.setColor(Color.parseColor("#0288D1"));
            }
            tvStatus.setBackground(statusBg);
            topRow.addView(tvStatus);

            card.addView(topRow);

            // Row 2: Cap Color Pill + Medicine Name + Dosage
            LinearLayout medRow = new LinearLayout(this);
            medRow.setOrientation(LinearLayout.HORIZONTAL);
            medRow.setGravity(Gravity.CENTER_VERTICAL);
            medRow.setPadding(0, 10, 0, 8);

            TextView capPill = new TextView(this);
            capPill.setText(item.medication.capColor.toUpperCase(Locale.US) + " CAP");
            capPill.setTextSize(11f);
            capPill.setTypeface(null, Typeface.BOLD);
            capPill.setPadding(14, 6, 14, 6);
            capPill.setTextColor(getContrastTextColor(item.medication.capColor));
            GradientDrawable pillBg = new GradientDrawable();
            pillBg.setCornerRadius(12f);
            pillBg.setColor(getCapColorInt(item.medication.capColor));
            pillBg.setStroke(2, Color.parseColor("#44000000"));
            capPill.setBackground(pillBg);
            medRow.addView(capPill);

            TextView tvMedName = new TextView(this);
            String phaseSuffix = item.medication.isTapering
                    ? " (Phase " + item.activePhase.phaseNumber + ": " + item.activePhase.times24h.size() + "x/day)"
                    : "";
            tvMedName.setText(item.medication.name + " • " + item.medication.dosage + phaseSuffix);
            tvMedName.setTextSize(14f);
            tvMedName.setTypeface(null, Typeface.BOLD);
            tvMedName.setTextColor(ContextCompat.getColor(this, R.color.text_dark));
            tvMedName.setPadding(12, 0, 0, 0);
            medRow.addView(tvMedName);

            card.addView(medRow);

            // Row 3: Action Buttons
            LinearLayout actionRow = new LinearLayout(this);
            actionRow.setOrientation(LinearLayout.HORIZONTAL);
            actionRow.setPadding(0, 6, 0, 0);

            Button btnTake = new Button(this);
            btnTake.setText("✓ MARK TAKEN");
            btnTake.setTextSize(14f);
            btnTake.setTypeface(null, Typeface.BOLD);
            btnTake.setTextColor(Color.WHITE);
            LinearLayout.LayoutParams takeLp = new LinearLayout.LayoutParams(0, 130, 1.2f);
            takeLp.setMargins(0, 0, 8, 0);
            btnTake.setLayoutParams(takeLp);

            Button btnSkip = new Button(this);
            btnSkip.setText("✕ SKIP");
            btnSkip.setTextSize(14f);
            btnSkip.setTypeface(null, Typeface.BOLD);
            btnSkip.setTextColor(Color.WHITE);
            LinearLayout.LayoutParams skipLp = new LinearLayout.LayoutParams(0, 130, 0.9f);
            btnSkip.setLayoutParams(skipLp);

            if ("TAKEN".equals(item.status)) {
                btnTake.setText("✓ TAKEN");
                btnTake.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#2E7D32")));
                btnTake.setOnClickListener(v -> {
                    db.setDoseStatus(item.medication.id, item.dateYmd, item.time24h, "PENDING");
                    AlarmScheduler.rescheduleAll(this);
                    refreshAllViews();
                });
                btnSkip.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#546E7A")));
                btnSkip.setOnClickListener(v -> {
                    db.setDoseStatus(item.medication.id, item.dateYmd, item.time24h, "SKIPPED");
                    AlarmScheduler.rescheduleAll(this);
                    refreshAllViews();
                });
            } else if ("SKIPPED".equals(item.status)) {
                btnSkip.setText("✕ SKIPPED");
                btnSkip.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#78909C")));
                btnSkip.setOnClickListener(v -> {
                    db.setDoseStatus(item.medication.id, item.dateYmd, item.time24h, "PENDING");
                    AlarmScheduler.rescheduleAll(this);
                    refreshAllViews();
                });
                btnTake.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#0288D1")));
                btnTake.setOnClickListener(v -> {
                    stopRingingService();
                    NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
                    if (nm != null) nm.cancel(AlarmScheduler.buildUniqueId(item.medication.id, item.time24h));
                    db.setDoseStatus(item.medication.id, item.dateYmd, item.time24h, "TAKEN");
                    AlarmScheduler.rescheduleAll(this);
                    refreshAllViews();
                });
            } else {
                btnTake.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#2E7D32")));
                btnTake.setOnClickListener(v -> {
                    stopRingingService();
                    NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
                    if (nm != null) nm.cancel(AlarmScheduler.buildUniqueId(item.medication.id, item.time24h));
                    db.setDoseStatus(item.medication.id, item.dateYmd, item.time24h, "TAKEN");
                    AlarmScheduler.rescheduleAll(this);
                    refreshAllViews();
                    Toast.makeText(this, "Marked " + item.medication.name + " as Taken", Toast.LENGTH_SHORT).show();
                });

                btnSkip.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#455A64")));
                btnSkip.setOnClickListener(v -> {
                    stopRingingService();
                    NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
                    if (nm != null) nm.cancel(AlarmScheduler.buildUniqueId(item.medication.id, item.time24h));
                    db.setDoseStatus(item.medication.id, item.dateYmd, item.time24h, "SKIPPED");
                    AlarmScheduler.rescheduleAll(this);
                    refreshAllViews();
                });
            }

            actionRow.addView(btnTake);
            actionRow.addView(btnSkip);
            card.addView(actionRow);

            containerDailyReminders.addView(card);
        }
    }

    // --- VIEW 2: MEDICATION DASHBOARD ---
    private void renderMedicationDashboard() {
        containerMedications.removeAllViews();
        List<Medication> meds = db.getMedicationsForEye(currentEye);

        if (meds.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText("No medications added for " + currentEye + " EYE yet.\n\nTap '+ ADD NEW EYE DROP' above to enter your prescribed drops.");
            empty.setTextColor(ContextCompat.getColor(this, R.color.text_light));
            empty.setTextSize(14f);
            empty.setPadding(16, 24, 16, 24);
            empty.setGravity(Gravity.CENTER);
            containerMedications.addView(empty);
            return;
        }

        String todayYmd = DateUtils.getTodayYmd();

        for (final Medication med : meds) {
            LinearLayout card = new LinearLayout(this);
            card.setOrientation(LinearLayout.VERTICAL);
            card.setPadding(16, 16, 16, 16);
            LinearLayout.LayoutParams cardLp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.MATCH_PARENT,
                    LinearLayout.LayoutParams.WRAP_CONTENT
            );
            cardLp.setMargins(0, 0, 0, 16);
            card.setLayoutParams(cardLp);

            GradientDrawable cardBg = new GradientDrawable();
            cardBg.setCornerRadius(16f);
            cardBg.setColor(ContextCompat.getColor(this, R.color.card_bg));
            cardBg.setStroke(2, ContextCompat.getColor(this, R.color.divider));
            card.setBackground(cardBg);

            // Top Row: Cap Pill + Name + Delete Button
            LinearLayout topRow = new LinearLayout(this);
            topRow.setOrientation(LinearLayout.HORIZONTAL);
            topRow.setGravity(Gravity.CENTER_VERTICAL);

            TextView capPill = new TextView(this);
            capPill.setText(med.capColor.toUpperCase(Locale.US));
            capPill.setTextSize(11f);
            capPill.setTypeface(null, Typeface.BOLD);
            capPill.setPadding(14, 6, 14, 6);
            capPill.setTextColor(getContrastTextColor(med.capColor));
            GradientDrawable pillBg = new GradientDrawable();
            pillBg.setCornerRadius(12f);
            pillBg.setColor(getCapColorInt(med.capColor));
            pillBg.setStroke(2, Color.parseColor("#44000000"));
            capPill.setBackground(pillBg);
            topRow.addView(capPill);

            TextView tvName = new TextView(this);
            tvName.setText(med.name);
            tvName.setTextSize(16f);
            tvName.setTypeface(null, Typeface.BOLD);
            tvName.setTextColor(ContextCompat.getColor(this, R.color.text_dark));
            tvName.setPadding(12, 0, 8, 0);
            LinearLayout.LayoutParams nameLp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
            tvName.setLayoutParams(nameLp);
            topRow.addView(tvName);

            Button btnDel = new Button(this);
            btnDel.setText("✕ Remove");
            btnDel.setTextSize(12f);
            btnDel.setTextColor(Color.WHITE);
            btnDel.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#C62828")));
            btnDel.setOnClickListener(v -> {
                new AlertDialog.Builder(this)
                        .setTitle("Remove Medication?")
                        .setMessage("Delete '" + med.name + "' from " + currentEye + " EYE?")
                        .setPositiveButton("Delete", (d, w) -> {
                            AlarmScheduler.cancelMedicationAlarms(this, med);
                            db.deleteMedication(med.id);
                            refreshAllViews();
                        })
                        .setNegativeButton("Cancel", null)
                        .show();
            });
            topRow.addView(btnDel);

            card.addView(topRow);

            // Details: Dates & Remaining Duration
            TextView tvDates = new TextView(this);
            String startDmy = DateUtils.ymdToDmy(med.getOverallStartDateYmd());
            String endDmy = DateUtils.ymdToDmy(med.getOverallEndDateYmd());
            int remDays = DateUtils.daysBetweenYmd(todayYmd, med.getOverallEndDateYmd());

            String statusDuration;
            if (med.isCompleted(todayYmd)) {
                statusDuration = "• Status: Course Completed (Ended " + endDmy + ")";
                tvDates.setTextColor(Color.parseColor("#C62828"));
            } else if (med.isNotStartedYet(todayYmd)) {
                statusDuration = "• Starts on " + startDmy + " (In " + DateUtils.daysBetweenYmd(todayYmd, med.getOverallStartDateYmd()) + " days)";
                tvDates.setTextColor(Color.parseColor("#0288D1"));
            } else {
                statusDuration = "• Active: " + startDmy + " to " + endDmy + " (" + remDays + " days remaining)";
                tvDates.setTextColor(ContextCompat.getColor(this, R.color.text_light));
            }

            tvDates.setText("Dosage: " + med.dosage + "\n" + statusDuration);
            tvDates.setTextSize(13f);
            tvDates.setPadding(0, 8, 0, 6);
            card.addView(tvDates);

            // Next Reminder Info
            TextView tvNext = new TextView(this);
            tvNext.setText("Next Reminder: " + db.getNextReminderTextForMedication(med));
            tvNext.setTextSize(13f);
            tvNext.setTypeface(null, Typeface.BOLD);
            tvNext.setTextColor(Color.parseColor("#00897B"));
            card.addView(tvNext);

            // Phase Breakdown
            if (med.isTapering) {
                TextView tvPhasesHeader = new TextView(this);
                tvPhasesHeader.setText("Tapering Schedule (" + med.phases.size() + " Phases):");
                tvPhasesHeader.setTextSize(12f);
                tvPhasesHeader.setTypeface(null, Typeface.BOLD);
                tvPhasesHeader.setPadding(0, 8, 0, 4);
                card.addView(tvPhasesHeader);

                for (MedPhase p : med.phases) {
                    boolean isActive = (todayYmd.compareTo(p.startDateYmd) >= 0 && todayYmd.compareTo(p.endDateYmd) <= 0);
                    TextView tvPhaseRow = new TextView(this);
                    String prefix = isActive ? "▶ CURRENT Phase " : "  Phase ";
                    tvPhaseRow.setText(prefix + p.phaseNumber + ": " + p.times24h.size() + "x/day (" +
                            DateUtils.ymdToDmy(p.startDateYmd) + " to " + DateUtils.ymdToDmy(p.endDateYmd) + ")\n    Times: " + p.getFormattedTimesList());
                    tvPhaseRow.setTextSize(11f);
                    if (isActive) {
                        tvPhaseRow.setTypeface(null, Typeface.BOLD);
                        tvPhaseRow.setTextColor(Color.parseColor("#0288D1"));
                    } else {
                        tvPhaseRow.setTextColor(ContextCompat.getColor(this, R.color.text_light));
                    }
                    card.addView(tvPhaseRow);
                }
            } else if (!med.phases.isEmpty()) {
                TextView tvTimes = new TextView(this);
                MedPhase p = med.phases.get(0);
                tvTimes.setText("Daily Reminder Times (" + p.times24h.size() + "x/day):\n" + p.getFormattedTimesList());
                tvTimes.setTextSize(12f);
                tvTimes.setTextColor(ContextCompat.getColor(this, R.color.text_dark));
                tvTimes.setPadding(0, 4, 0, 0);
                card.addView(tvTimes);
            }

            containerMedications.addView(card);
        }
    }

    // --- ADD MEDICATION DIALOG (With Frequency / Times per Day Selector) ---
    private void showAddMedicationDialog() {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle("Add Prescribed Eye Drop (" + currentEye + " EYE)");

        ScrollView scroll = new ScrollView(this);
        LinearLayout form = new LinearLayout(this);
        form.setOrientation(LinearLayout.VERTICAL);
        form.setPadding(24, 16, 24, 16);

        // 1. Medicine Name
        TextView lblName = new TextView(this);
        lblName.setText("1. Eye Drop Name:");
        lblName.setTypeface(null, Typeface.BOLD);
        form.addView(lblName);

        final EditText etName = new EditText(this);
        etName.setHint("e.g. AQUUM PF, ACCUNAC, MAXIM");
        form.addView(etName);

        // 2. Cap Color
        TextView lblColor = new TextView(this);
        lblColor.setText("2. Bottle Cap Color:");
        lblColor.setTypeface(null, Typeface.BOLD);
        lblColor.setPadding(0, 10, 0, 0);
        form.addView(lblColor);

        final Spinner spColor = new Spinner(this);
        ArrayAdapter<String> colorAdapter = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, CAP_COLORS);
        colorAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spColor.setAdapter(colorAdapter);
        form.addView(spColor);

        // 3. Mode Selection (Standard vs Tapering)
        final CheckBox cbTapering = new CheckBox(this);
        cbTapering.setText("This drop uses a Gradual Tapering Reduction Schedule (like PREDFORTE / PREDINA)");
        cbTapering.setTypeface(null, Typeface.BOLD);
        cbTapering.setPadding(0, 12, 0, 12);
        form.addView(cbTapering);

        // --- SUB-CONTAINER A: STANDARD MODE ---
        final LinearLayout layoutStandard = new LinearLayout(this);
        layoutStandard.setOrientation(LinearLayout.VERTICAL);

        // Start Date
        TextView lblStart = new TextView(this);
        lblStart.setText("Start Date (DD-MM-YYYY):");
        lblStart.setTypeface(null, Typeface.BOLD);
        layoutStandard.addView(lblStart);

        final Button btnStartDate = new Button(this);
        final String[] standardStartYmd = {DateUtils.getTodayYmd()};
        btnStartDate.setText("Start: " + DateUtils.ymdToDmy(standardStartYmd[0]));
        btnStartDate.setOnClickListener(v -> {
            Calendar c = Calendar.getInstance();
            new DatePickerDialog(this, (view, year, month, dayOfMonth) -> {
                String ymd = String.format(Locale.US, "%04d-%02d-%02d", year, month + 1, dayOfMonth);
                standardStartYmd[0] = ymd;
                btnStartDate.setText("Start: " + DateUtils.ymdToDmy(ymd));
            }, c.get(Calendar.YEAR), c.get(Calendar.MONTH), c.get(Calendar.DAY_OF_MONTH)).show();
        });
        layoutStandard.addView(btnStartDate);

        // Duration / End Date
        TextView lblDur = new TextView(this);
        lblDur.setText("Duration / End Date:");
        lblDur.setTypeface(null, Typeface.BOLD);
        lblDur.setPadding(0, 10, 0, 0);
        layoutStandard.addView(lblDur);

        final String[] standardEndYmd = {DateUtils.addDaysYmd(standardStartYmd[0], 60)}; // Default 2 months
        final Button btnEndDate = new Button(this);
        btnEndDate.setText("End: " + DateUtils.ymdToDmy(standardEndYmd[0]));

        LinearLayout quickDurRow = new LinearLayout(this);
        quickDurRow.setOrientation(LinearLayout.HORIZONTAL);

        Button btn10d = createSmallDurButton("10 Days", () -> {
            standardEndYmd[0] = DateUtils.addDaysYmd(standardStartYmd[0], 10);
            btnEndDate.setText("End: " + DateUtils.ymdToDmy(standardEndYmd[0]));
        });
        Button btn2w = createSmallDurButton("2 Weeks", () -> {
            standardEndYmd[0] = DateUtils.addDaysYmd(standardStartYmd[0], 14);
            btnEndDate.setText("End: " + DateUtils.ymdToDmy(standardEndYmd[0]));
        });
        Button btn1m = createSmallDurButton("1 Month", () -> {
            standardEndYmd[0] = DateUtils.addDaysYmd(standardStartYmd[0], 30);
            btnEndDate.setText("End: " + DateUtils.ymdToDmy(standardEndYmd[0]));
        });
        Button btn2m = createSmallDurButton("2 Months", () -> {
            standardEndYmd[0] = DateUtils.addDaysYmd(standardStartYmd[0], 60);
            btnEndDate.setText("End: " + DateUtils.ymdToDmy(standardEndYmd[0]));
        });

        quickDurRow.addView(btn10d);
        quickDurRow.addView(btn2w);
        quickDurRow.addView(btn1m);
        quickDurRow.addView(btn2m);
        layoutStandard.addView(quickDurRow);

        btnEndDate.setOnClickListener(v -> {
            Calendar c = Calendar.getInstance();
            new DatePickerDialog(this, (view, year, month, dayOfMonth) -> {
                String ymd = String.format(Locale.US, "%04d-%02d-%02d", year, month + 1, dayOfMonth);
                standardEndYmd[0] = ymd;
                btnEndDate.setText("End: " + DateUtils.ymdToDmy(ymd));
            }, c.get(Calendar.YEAR), c.get(Calendar.MONTH), c.get(Calendar.DAY_OF_MONTH)).show();
        });
        layoutStandard.addView(btnEndDate);

        // --- FREQUENCY / TIMES PER DAY SELECTOR ---
        TextView lblFreq = new TextView(this);
        lblFreq.setText("How Many Times a Day (Frequency):");
        lblFreq.setTypeface(null, Typeface.BOLD);
        lblFreq.setPadding(0, 12, 0, 0);
        layoutStandard.addView(lblFreq);

        final Spinner spFreq = new Spinner(this);
        ArrayAdapter<String> freqAdapter = new ArrayAdapter<>(this, android.R.layout.simple_spinner_item, FREQUENCY_OPTIONS);
        freqAdapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spFreq.setAdapter(freqAdapter);
        layoutStandard.addView(spFreq);

        // First Dose Time Picker (Defaults to 09:00 AM)
        final int[] startHourMinute = {9, 0};
        final Button btnFirstDoseTime = new Button(this);
        btnFirstDoseTime.setText("First Dose Time: " + DateUtils.format12Hour(String.format(Locale.US, "%02d:%02d", startHourMinute[0], startHourMinute[1])));

        final List<String> standardTimes = new ArrayList<>();
        final LinearLayout containerTimeChips = new LinearLayout(this);
        containerTimeChips.setOrientation(LinearLayout.VERTICAL);
        containerTimeChips.setPadding(0, 6, 0, 6);

        Runnable regenerateTimes = () -> {
            int selectedIdx = spFreq.getSelectedItemPosition();
            int count = FREQUENCY_COUNTS[selectedIdx];
            standardTimes.clear();

            int baseMins = startHourMinute[0] * 60 + startHourMinute[1];

            if (count == 6) {
                // 6x daily: every 2 hours (e.g. 9:00, 11:00, 13:00, 15:00, 17:00, 19:00)
                for (int i = 0; i < 6; i++) {
                    int m = (baseMins + i * 120) % 1440;
                    standardTimes.add(String.format(Locale.US, "%02d:%02d", m / 60, m % 60));
                }
            } else if (count == 2) {
                // 2x daily: Morning & Night (12 hours apart e.g. 9:05 AM and 9:05 PM)
                standardTimes.add(String.format(Locale.US, "%02d:%02d", startHourMinute[0], startHourMinute[1]));
                int nightMins = (baseMins + 720) % 1440;
                standardTimes.add(String.format(Locale.US, "%02d:%02d", nightMins / 60, nightMins % 60));
            } else if (count == 1) {
                // 1x daily: Morning only
                standardTimes.add(String.format(Locale.US, "%02d:%02d", startHourMinute[0], startHourMinute[1]));
            } else if (count == 3) {
                // 3x daily: every 4 hours (e.g. 9:00 AM, 1:00 PM, 5:00 PM)
                for (int i = 0; i < 3; i++) {
                    int m = (baseMins + i * 240) % 1440;
                    standardTimes.add(String.format(Locale.US, "%02d:%02d", m / 60, m % 60));
                }
            } else if (count == 4) {
                // 4x daily: every 3 hours (e.g. 9:00 AM, 12:00 PM, 3:00 PM, 6:00 PM)
                for (int i = 0; i < 4; i++) {
                    int m = (baseMins + i * 180) % 1440;
                    standardTimes.add(String.format(Locale.US, "%02d:%02d", m / 60, m % 60));
                }
            } else if (count == 5) {
                // 5x daily: every 2.5 hours
                for (int i = 0; i < 5; i++) {
                    int m = (baseMins + i * 150) % 1440;
                    standardTimes.add(String.format(Locale.US, "%02d:%02d", m / 60, m % 60));
                }
            } else if (count == 8) {
                for (int i = 0; i < 8; i++) {
                    int m = (baseMins + i * 90) % 1440;
                    standardTimes.add(String.format(Locale.US, "%02d:%02d", m / 60, m % 60));
                }
            }
            Collections.sort(standardTimes);
            renderTimeChips(containerTimeChips, standardTimes);
        };

        btnFirstDoseTime.setOnClickListener(v -> {
            new TimePickerDialog(this, (view, hourOfDay, minute) -> {
                startHourMinute[0] = hourOfDay;
                startHourMinute[1] = minute;
                btnFirstDoseTime.setText("First Dose Time: " + DateUtils.format12Hour(String.format(Locale.US, "%02d:%02d", hourOfDay, minute)));
                regenerateTimes.run();
            }, startHourMinute[0], startHourMinute[1], false).show();
        });
        layoutStandard.addView(btnFirstDoseTime);

        spFreq.setOnItemSelectedListener(new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                regenerateTimes.run();
            }
            @Override
            public void onNothingSelected(AdapterView<?> parent) {}
        });

        // Times List Title + Chips Container
        TextView lblTimes = new TextView(this);
        lblTimes.setText("Scheduled Daily Times (Tap any time to edit):");
        lblTimes.setTypeface(null, Typeface.BOLD);
        lblTimes.setPadding(0, 10, 0, 0);
        layoutStandard.addView(lblTimes);
        layoutStandard.addView(containerTimeChips);

        LinearLayout timesActionRow = new LinearLayout(this);
        timesActionRow.setOrientation(LinearLayout.HORIZONTAL);

        Button btnAddExactTime = new Button(this);
        btnAddExactTime.setText("+ Add Single Time");
        btnAddExactTime.setOnClickListener(v -> {
            new TimePickerDialog(this, (view, hourOfDay, minute) -> {
                String t = String.format(Locale.US, "%02d:%02d", hourOfDay, minute);
                if (!standardTimes.contains(t)) {
                    standardTimes.add(t);
                    Collections.sort(standardTimes);
                    renderTimeChips(containerTimeChips, standardTimes);
                }
            }, 9, 0, false).show();
        });

        Button btnClearTimes = new Button(this);
        btnClearTimes.setText("Clear All");
        btnClearTimes.setOnClickListener(v -> {
            standardTimes.clear();
            renderTimeChips(containerTimeChips, standardTimes);
        });

        timesActionRow.addView(btnAddExactTime);
        timesActionRow.addView(btnClearTimes);
        layoutStandard.addView(timesActionRow);

        form.addView(layoutStandard);

        // --- SUB-CONTAINER B: TAPERING MODE ---
        final LinearLayout layoutTapering = new LinearLayout(this);
        layoutTapering.setOrientation(LinearLayout.VERTICAL);
        layoutTapering.setVisibility(View.GONE);

        TextView lblTapStart = new TextView(this);
        lblTapStart.setText("Tapering Phase 1 Start Date (DD-MM-YYYY):");
        lblTapStart.setTypeface(null, Typeface.BOLD);
        layoutTapering.addView(lblTapStart);

        final String[] tapStartYmd = {DateUtils.getTodayYmd()};
        final Button btnTapStartDate = new Button(this);
        btnTapStartDate.setText("Start Date: " + DateUtils.ymdToDmy(tapStartYmd[0]));

        final List<MedPhase> taperingPhases = new ArrayList<>();
        final TextView tvTaperingPreview = new TextView(this);

        btnTapStartDate.setOnClickListener(v -> {
            Calendar c = Calendar.getInstance();
            new DatePickerDialog(this, (view, year, month, dayOfMonth) -> {
                String ymd = String.format(Locale.US, "%04d-%02d-%02d", year, month + 1, dayOfMonth);
                tapStartYmd[0] = ymd;
                btnTapStartDate.setText("Start Date: " + DateUtils.ymdToDmy(ymd));
                buildStandard7DayTaperingPhases(tapStartYmd[0], taperingPhases);
                updateTaperingPreviewText(tvTaperingPreview, taperingPhases);
            }, c.get(Calendar.YEAR), c.get(Calendar.MONTH), c.get(Calendar.DAY_OF_MONTH)).show();
        });
        layoutTapering.addView(btnTapStartDate);

        buildStandard7DayTaperingPhases(tapStartYmd[0], taperingPhases);
        updateTaperingPreviewText(tvTaperingPreview, taperingPhases);
        layoutTapering.addView(tvTaperingPreview);

        form.addView(layoutTapering);

        // Toggle Standard vs Tapering
        cbTapering.setOnCheckedChangeListener((buttonView, isChecked) -> {
            if (isChecked) {
                layoutStandard.setVisibility(View.GONE);
                layoutTapering.setVisibility(View.VISIBLE);
            } else {
                layoutStandard.setVisibility(View.VISIBLE);
                layoutTapering.setVisibility(View.GONE);
            }
        });

        regenerateTimes.run();

        scroll.addView(form);
        builder.setView(scroll);

        builder.setPositiveButton("Save Eye Drop", (dialog, which) -> {
            String name = etName.getText().toString().trim();
            if (name.isEmpty()) {
                name = "Drop " + (db.getMedicationsForEye(currentEye).size() + 1);
            }
            String capColor = CAP_COLORS[spColor.getSelectedItemPosition()];
            boolean isTapering = cbTapering.isChecked();

            List<MedPhase> phasesToSave = new ArrayList<>();
            if (isTapering) {
                phasesToSave.addAll(taperingPhases);
            } else {
                if (standardTimes.isEmpty()) {
                    standardTimes.add("09:00");
                }
                MedPhase single = new MedPhase(0, 0, 1, standardStartYmd[0], standardEndYmd[0], "");
                single.times24h.addAll(standardTimes);
                phasesToSave.add(single);
            }

            db.addMedicationWithPhases(currentEye, name, capColor, "1 drop", isTapering, phasesToSave);
            AlarmScheduler.rescheduleAll(this);
            refreshAllViews();
            Toast.makeText(this, "Added " + name + " (" + capColor + " Cap)", Toast.LENGTH_SHORT).show();
        });

        builder.setNegativeButton("Cancel", null);
        builder.show();
    }

    private void renderTimeChips(LinearLayout container, List<String> times) {
        container.removeAllViews();
        if (times.isEmpty()) {
            TextView empty = new TextView(this);
            empty.setText("No times selected. Tap '+ Add Single Time'.");
            empty.setTextColor(ContextCompat.getColor(this, R.color.text_light));
            empty.setPadding(0, 4, 0, 4);
            container.addView(empty);
            return;
        }

        for (int i = 0; i < times.size(); i++) {
            final int idx = i;
            final String time24h = times.get(i);

            LinearLayout row = new LinearLayout(this);
            row.setOrientation(LinearLayout.HORIZONTAL);
            row.setGravity(Gravity.CENTER_VERTICAL);
            row.setPadding(0, 2, 0, 2);

            Button btnTimeChip = new Button(this);
            btnTimeChip.setText("⏰ Dose #" + (i + 1) + ": " + DateUtils.format12Hour(time24h) + " ✎");
            btnTimeChip.setTextSize(12f);
            btnTimeChip.setAllCaps(false);
            btnTimeChip.setTextColor(Color.WHITE);
            btnTimeChip.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#455A64")));
            LinearLayout.LayoutParams chipLp = new LinearLayout.LayoutParams(0, 100, 1f);
            chipLp.setMargins(0, 2, 6, 2);
            btnTimeChip.setLayoutParams(chipLp);

            btnTimeChip.setOnClickListener(v -> {
                int curMins = DateUtils.hhmmToMinutes(time24h);
                new TimePickerDialog(this, (view, hourOfDay, minute) -> {
                    String newT = String.format(Locale.US, "%02d:%02d", hourOfDay, minute);
                    times.set(idx, newT);
                    Collections.sort(times);
                    renderTimeChips(container, times);
                }, curMins / 60, curMins % 60, false).show();
            });

            Button btnRemoveTime = new Button(this);
            btnRemoveTime.setText("✕");
            btnRemoveTime.setTextSize(12f);
            btnRemoveTime.setTextColor(Color.WHITE);
            btnRemoveTime.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#C62828")));
            LinearLayout.LayoutParams remLp = new LinearLayout.LayoutParams(110, 100);
            btnRemoveTime.setLayoutParams(remLp);

            btnRemoveTime.setOnClickListener(v -> {
                times.remove(idx);
                renderTimeChips(container, times);
            });

            row.addView(btnTimeChip);
            row.addView(btnRemoveTime);
            container.addView(row);
        }
    }

    private void buildStandard7DayTaperingPhases(String startYmd, List<MedPhase> phases) {
        phases.clear();
        String curStart = startYmd;

        // Phase 1: 6x daily (09:15, 11:15, 13:15, 15:15, 17:15, 19:15) - 7 days
        String curEnd = DateUtils.addDaysYmd(curStart, 6);
        phases.add(new MedPhase(0, 0, 1, curStart, curEnd, "09:15,11:15,13:15,15:15,17:15,19:15"));

        // Phase 2: 5x daily (09:15, 13:15, 15:15, 17:15, 19:15) - 7 days
        curStart = DateUtils.addDaysYmd(curEnd, 1);
        curEnd = DateUtils.addDaysYmd(curStart, 6);
        phases.add(new MedPhase(0, 0, 2, curStart, curEnd, "09:15,13:15,15:15,17:15,19:15"));

        // Phase 3: 4x daily (09:15, 13:15, 17:15, 20:15) - 7 days
        curStart = DateUtils.addDaysYmd(curEnd, 1);
        curEnd = DateUtils.addDaysYmd(curStart, 6);
        phases.add(new MedPhase(0, 0, 3, curStart, curEnd, "09:15,13:15,17:15,20:15"));

        // Phase 4: 3x daily (09:15, 15:15, 21:15) - 7 days
        curStart = DateUtils.addDaysYmd(curEnd, 1);
        curEnd = DateUtils.addDaysYmd(curStart, 6);
        phases.add(new MedPhase(0, 0, 4, curStart, curEnd, "09:15,15:15,21:15"));

        // Phase 5: 2x daily (09:15, 21:15) - 7 days
        curStart = DateUtils.addDaysYmd(curEnd, 1);
        curEnd = DateUtils.addDaysYmd(curStart, 6);
        phases.add(new MedPhase(0, 0, 5, curStart, curEnd, "09:15,21:15"));

        // Phase 6: 1x daily (09:15) - 7 days
        curStart = DateUtils.addDaysYmd(curEnd, 1);
        curEnd = DateUtils.addDaysYmd(curStart, 6);
        phases.add(new MedPhase(0, 0, 6, curStart, curEnd, "09:15"));
    }

    private void updateTaperingPreviewText(TextView tv, List<MedPhase> phases) {
        StringBuilder sb = new StringBuilder("\nAuto-Generated 7-Day Tapering Schedule:\n");
        for (MedPhase p : phases) {
            sb.append("• Phase ").append(p.phaseNumber).append(": ").append(p.times24h.size())
                    .append("x/day (").append(DateUtils.ymdToDmy(p.startDateYmd)).append(" to ")
                    .append(DateUtils.ymdToDmy(p.endDateYmd)).append(")\n  Times: ")
                    .append(p.getFormattedTimesList()).append("\n\n");
        }
        tv.setText(sb.toString());
    }

    private Button createSmallDurButton(String text, Runnable onClick) {
        Button b = new Button(this);
        b.setText(text);
        b.setTextSize(11f);
        b.setPadding(4, 0, 4, 0);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, 100, 1f);
        lp.setMargins(2, 4, 2, 4);
        b.setLayoutParams(lp);
        b.setOnClickListener(v -> onClick.run());
        return b;
    }

    private void updateActiveAlarmBanner() {
        if (AlarmSoundService.isRinging && AlarmSoundService.activeMedId != -1) {
            final Medication med = db.getMedicationById(AlarmSoundService.activeMedId);
            if (med != null) {
                bannerActiveAlarm.setVisibility(View.VISIBLE);
                tvAlarmTitle.setText("⏰ ALARM RINGING: " + med.eye + " EYE • " + DateUtils.format12Hour(AlarmSoundService.activeTime24h));
                tvAlarmSubtitle.setText("Apply " + med.dosage + " of " + med.name + " [" + med.capColor + " Cap]");

                btnBannerTaken.setOnClickListener(v -> {
                    stopRingingService();
                    NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
                    if (nm != null) nm.cancel(AlarmScheduler.buildUniqueId(med.id, AlarmSoundService.activeTime24h));
                    db.setDoseStatus(med.id, AlarmSoundService.activeDateYmd, AlarmSoundService.activeTime24h, "TAKEN");
                    AlarmScheduler.rescheduleAll(this);
                    refreshAllViews();
                });

                btnBannerSkip.setOnClickListener(v -> {
                    stopRingingService();
                    NotificationManager nm = (NotificationManager) getSystemService(Context.NOTIFICATION_SERVICE);
                    if (nm != null) nm.cancel(AlarmScheduler.buildUniqueId(med.id, AlarmSoundService.activeTime24h));
                    db.setDoseStatus(med.id, AlarmSoundService.activeDateYmd, AlarmSoundService.activeTime24h, "SKIPPED");
                    AlarmScheduler.rescheduleAll(this);
                    refreshAllViews();
                });
                return;
            }
        }
        bannerActiveAlarm.setVisibility(View.GONE);
    }

    private void stopRingingService() {
        Intent stopSound = new Intent(this, AlarmSoundService.class);
        stopSound.setAction("STOP_ALARM");
        startService(stopSound);
    }

    private int getCapColorInt(String colorName) {
        if (colorName == null) return Color.LTGRAY;
        switch (colorName) {
            case "Pink": return Color.parseColor("#F48FB1");
            case "Tan": return Color.parseColor("#D7CCC8");
            case "White": return Color.parseColor("#FFFFFF");
            case "Yellow": return Color.parseColor("#FFF59D");
            case "Green": return Color.parseColor("#81C784");
            case "Blue": return Color.parseColor("#64B5F6");
            case "Red": return Color.parseColor("#E57373");
            case "Purple": return Color.parseColor("#BA68C8");
            case "Orange": return Color.parseColor("#FFB74D");
            case "Grey": return Color.parseColor("#B0BEC5");
            default: return Color.LTGRAY;
        }
    }

    private int getContrastTextColor(String colorName) {
        if ("Purple".equals(colorName) || "Red".equals(colorName)) {
            return Color.WHITE;
        }
        return Color.parseColor("#1C252C");
    }

    private void requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
                    != PackageManager.PERMISSION_GRANTED) {
                ActivityCompat.requestPermissions(this,
                        new String[]{Manifest.permission.POST_NOTIFICATIONS}, 101);
            }
        }
    }
}
EOF