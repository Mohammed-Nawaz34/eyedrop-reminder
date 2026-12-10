#!/usr/bin/env bash
set -e

echo "========================================================"
echo " Setting up Eye Drop Reminder - Part 3: UI & Theming"
echo "========================================================"

mkdir -p app/src/main/java/com/example/eyedropreminder
mkdir -p app/src/main/res/layout
mkdir -p app/src/main/res/drawable

# -----------------------------------------------------------------------------
# 1. Base Activity Layout (activity_main.xml)
# -----------------------------------------------------------------------------
cat <<'EOF' > app/src/main/res/layout/activity_main.xml
<?xml version="1.0" encoding="utf-8"?>
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/rootContainer"
    android:layout_width="match_parent"
    android:layout_height="match_parent"
    android:orientation="vertical">

    <!-- Top App Bar -->
    <LinearLayout
        android:id="@+id/layoutTopBar"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:orientation="horizontal"
        android:gravity="center_vertical"
        android:paddingStart="16dp"
        android:paddingEnd="16dp"
        android:paddingTop="12dp"
        android:paddingBottom="12dp"
        android:elevation="4dp">

        <TextView
            android:id="@+id/tvAppTitle"
            android:layout_width="0dp"
            android:layout_height="wrap_content"
            android:layout_weight="1"
            android:text="Eye Drop Recovery"
            android:textColor="#FFFFFF"
            android:textSize="20sp"
            android:textStyle="bold" />

        <Button
            android:id="@+id/btnStaggerSettings"
            android:layout_width="wrap_content"
            android:layout_height="36dp"
            android:text="⚙ Stagger: 5m"
            android:textColor="#FFFFFF"
            android:textSize="12sp"
            android:textStyle="bold"
            android:background="?android:attr/selectableItemBackground"
            android:paddingStart="10dp"
            android:paddingEnd="10dp" />
    </LinearLayout>

    <!-- Main Eye Selector Segmented Tabs -->
    <LinearLayout
        android:id="@+id/layoutEyeTabs"
        android:layout_width="match_parent"
        android:layout_height="52dp"
        android:orientation="horizontal"
        android:padding="4dp">

        <Button
            android:id="@+id/tabLeftEye"
            android:layout_width="0dp"
            android:layout_height="match_parent"
            android:layout_weight="1"
            android:text="👁 LEFT EYE"
            android:textSize="14sp"
            android:textStyle="bold"
            android:layout_marginEnd="2dp" />

        <Button
            android:id="@+id/tabRightEye"
            android:layout_width="0dp"
            android:layout_height="match_parent"
            android:layout_weight="1"
            android:text="👁 RIGHT EYE"
            android:textSize="14sp"
            android:textStyle="bold"
            android:layout_marginStart="2dp" />
    </LinearLayout>

    <!-- Sub-View Navigation (Today's Schedule vs Medications) -->
    <LinearLayout
        android:id="@+id/layoutSubNav"
        android:layout_width="match_parent"
        android:layout_height="44dp"
        android:orientation="horizontal"
        android:paddingStart="12dp"
        android:paddingEnd="12dp"
        android:paddingTop="4dp"
        android:paddingBottom="4dp">

        <Button
            android:id="@+id/btnSubSchedule"
            android:layout_width="0dp"
            android:layout_height="match_parent"
            android:layout_weight="1"
            android:text="📅 Today's Schedule"
            android:textSize="13sp"
            android:textStyle="bold"
            android:layout_marginEnd="4dp" />

        <Button
            android:id="@+id/btnSubMedications"
            android:layout_width="0dp"
            android:layout_height="match_parent"
            android:layout_weight="1"
            android:text="💊 Medications"
            android:textSize="13sp"
            android:textStyle="bold"
            android:layout_marginStart="4dp" />
    </LinearLayout>

    <!-- Dynamic Container for Active Sub-View -->
    <FrameLayout
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1">

        <!-- 1. Schedule View Container -->
        <ScrollView
            android:id="@+id/viewScheduleContainer"
            android:layout_width="match_parent"
            android:layout_height="match_parent"
            android:visibility="visible">

            <LinearLayout
                android:id="@+id/layoutScheduleList"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:padding="14dp" />
        </ScrollView>

        <!-- 2. Medications View Container -->
        <ScrollView
            android:id="@+id/viewMedicationsContainer"
            android:layout_width="match_parent"
            android:layout_height="match_parent"
            android:visibility="gone">

            <LinearLayout
                android:id="@+id/layoutMedicationsList"
                android:layout_width="match_parent"
                android:layout_height="wrap_content"
                android:orientation="vertical"
                android:padding="14dp" />
        </ScrollView>
    </FrameLayout>

    <!-- Bottom Action Button for Adding Drops -->
    <LinearLayout
        android:id="@+id/layoutBottomBar"
        android:layout_width="match_parent"
        android:layout_height="wrap_content"
        android:padding="12dp"
        android:elevation="6dp">

        <Button
            android:id="@+id/btnAddMedication"
            android:layout_width="match_parent"
            android:layout_height="52dp"
            android:text="+ ADD MEDICATION"
            android:textColor="#FFFFFF"
            android:textSize="15sp"
            android:textStyle="bold" />
    </LinearLayout>

</LinearLayout>
EOF

# -----------------------------------------------------------------------------
# 2. MainActivity.java with High-Contrast Theme Engine
# -----------------------------------------------------------------------------
cat <<'EOF' > app/src/main/java/com/example/eyedropreminder/MainActivity.java
package com.example.eyedropreminder;

import android.Manifest;
import android.app.Activity;
import android.app.AlertDialog;
import android.app.DatePickerDialog;
import android.app.TimePickerDialog;
import android.content.DialogInterface;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.content.res.Configuration;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Build;
import android.os.Bundle;
import android.text.TextUtils;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.EditText;
import android.widget.FrameLayout;
import android.widget.HorizontalScrollView;
import android.widget.LinearLayout;
import android.widget.RadioButton;
import android.widget.RadioGroup;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.List;

public class MainActivity extends Activity {

    // Left Eye Pink / Right Eye Green
    public static final String COLOR_LEFT_PRIMARY = "#D81B60";
    public static final String COLOR_RIGHT_PRIMARY = "#2E7D32";

    // Status Badges
    public static final String COLOR_STATUS_TAKEN = "#2E7D32";
    public static final String COLOR_STATUS_MISSED = "#E65100";
    public static final String COLOR_STATUS_UPCOMING = "#1976D2";

    private DatabaseHelper dbHelper;
    private String currentEye = "LEFT"; // "LEFT" or "RIGHT"
    private int currentSubView = 0;     // 0: Schedule, 1: Medications

    private LinearLayout rootContainer;
    private LinearLayout layoutTopBar;
    private TextView tvAppTitle;
    private Button btnStaggerSettings;
    private LinearLayout layoutEyeTabs;
    private Button tabLeftEye;
    private Button tabRightEye;
    private LinearLayout layoutSubNav;
    private Button btnSubSchedule;
    private Button btnSubMedications;
    private LinearLayout layoutBottomBar;
    private Button btnAddMedication;

    private ScrollView viewScheduleContainer;
    private LinearLayout layoutScheduleList;
    private ScrollView viewMedicationsContainer;
    private LinearLayout layoutMedicationsList;

    // --- Dynamic Theme Helpers ---
    private boolean isDark() {
        int nightMode = getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK;
        return nightMode == Configuration.UI_MODE_NIGHT_YES;
    }

    private int getSurfaceBgColor() {
        return isDark() ? Color.parseColor("#121212") : Color.parseColor("#F4F6F9");
    }

    private int getCardBgColor() {
        return isDark() ? Color.parseColor("#1E1E1E") : Color.parseColor("#FFFFFF");
    }

    private int getCardStrokeColor() {
        return isDark() ? Color.parseColor("#2E2E2E") : Color.parseColor("#E0E4E8");
    }

    private int getTextPrimaryColor() {
        return isDark() ? Color.parseColor("#FFFFFF") : Color.parseColor("#1A202C");
    }

    private int getTextSecondaryColor() {
        return isDark() ? Color.parseColor("#B0B0B0") : Color.parseColor("#5A6A7E");
    }

    private int getInactiveBgColor() {
        return isDark() ? Color.parseColor("#272727") : Color.parseColor("#E2E6EA");
    }

    private int getInactiveTextColor() {
        return isDark() ? Color.parseColor("#888888") : Color.parseColor("#4A5568");
    }

    private int getEyePrimaryColor() {
        return "LEFT".equals(currentEye) ? Color.parseColor(COLOR_LEFT_PRIMARY) : Color.parseColor(COLOR_RIGHT_PRIMARY);
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        dbHelper = DatabaseHelper.getInstance(this);

        initViews();
        checkPermissions();
        handleIntentData(getIntent());
        updateEyeTheme();
        renderActiveView();
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        handleIntentData(intent);
        updateEyeTheme();
        renderActiveView();
    }

    @Override
    protected void onResume() {
        super.onResume();
        AlarmSoundService.stopRinging(this);
        updateStaggerButtonLabel();
        updateEyeTheme();
        renderActiveView();
    }

    private void handleIntentData(Intent intent) {
        AlarmSoundService.stopRinging(this);
        if (intent != null && intent.hasExtra(AlarmReceiver.EXTRA_EYE)) {
            String eye = intent.getStringExtra(AlarmReceiver.EXTRA_EYE);
            currentEye = "RIGHT".equalsIgnoreCase(eye) ? "RIGHT" : "LEFT";
            currentSubView = 0; // Default to Today's Schedule on notification click
        }
    }

    private void initViews() {
        rootContainer = findViewById(R.id.rootContainer);
        layoutTopBar = findViewById(R.id.layoutTopBar);
        tvAppTitle = findViewById(R.id.tvAppTitle);
        btnStaggerSettings = findViewById(R.id.btnStaggerSettings);
        layoutEyeTabs = findViewById(R.id.layoutEyeTabs);
        tabLeftEye = findViewById(R.id.tabLeftEye);
        tabRightEye = findViewById(R.id.tabRightEye);
        layoutSubNav = findViewById(R.id.layoutSubNav);
        btnSubSchedule = findViewById(R.id.btnSubSchedule);
        btnSubMedications = findViewById(R.id.btnSubMedications);
        layoutBottomBar = findViewById(R.id.layoutBottomBar);
        btnAddMedication = findViewById(R.id.btnAddMedication);

        viewScheduleContainer = findViewById(R.id.viewScheduleContainer);
        layoutScheduleList = findViewById(R.id.layoutScheduleList);
        viewMedicationsContainer = findViewById(R.id.viewMedicationsContainer);
        layoutMedicationsList = findViewById(R.id.layoutMedicationsList);

        tabLeftEye.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                currentEye = "LEFT";
                updateEyeTheme();
                renderActiveView();
            }
        });

        tabRightEye.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                currentEye = "RIGHT";
                updateEyeTheme();
                renderActiveView();
            }
        });

        btnSubSchedule.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                currentSubView = 0;
                renderActiveView();
            }
        });

        btnSubMedications.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                currentSubView = 1;
                renderActiveView();
            }
        });

        btnStaggerSettings.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                showStaggerSettingsDialog();
            }
        });

        btnAddMedication.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                showAddOrEditMedicationDialog(null);
            }
        });

        updateStaggerButtonLabel();
    }

    private void updateStaggerButtonLabel() {
        int delay = dbHelper.getStaggerDelayMinutes();
        btnStaggerSettings.setText("⚙ Stagger: " + delay + "m");
    }

    private void updateEyeTheme() {
        int primary = getEyePrimaryColor();
        int surface = getSurfaceBgColor();
        int inactiveBg = getInactiveBgColor();
        int inactiveText = getInactiveTextColor();

        rootContainer.setBackgroundColor(surface);
        layoutTopBar.setBackgroundColor(primary);
        layoutBottomBar.setBackgroundColor(surface);

        // Stagger pill button in toolbar
        GradientDrawable staggerPill = new GradientDrawable();
        staggerPill.setColor(Color.parseColor("#33FFFFFF"));
        staggerPill.setCornerRadius(16);
        btnStaggerSettings.setBackground(staggerPill);

        // Add Medication button
        GradientDrawable addBtnBg = new GradientDrawable();
        addBtnBg.setColor(primary);
        addBtnBg.setCornerRadius(12);
        btnAddMedication.setBackground(addBtnBg);
        btnAddMedication.setText("+ ADD " + currentEye + " EYE MEDICATION");

        // Segmented Eye Switcher Tabs
        layoutEyeTabs.setBackgroundColor(surface);

        GradientDrawable leftTabBg = new GradientDrawable();
        leftTabBg.setCornerRadius(10);
        GradientDrawable rightTabBg = new GradientDrawable();
        rightTabBg.setCornerRadius(10);

        if ("LEFT".equals(currentEye)) {
            leftTabBg.setColor(Color.parseColor(COLOR_LEFT_PRIMARY));
            tabLeftEye.setBackground(leftTabBg);
            tabLeftEye.setTextColor(Color.WHITE);

            rightTabBg.setColor(inactiveBg);
            tabRightEye.setBackground(rightTabBg);
            tabRightEye.setTextColor(inactiveText);
        } else {
            rightTabBg.setColor(Color.parseColor(COLOR_RIGHT_PRIMARY));
            tabRightEye.setBackground(rightTabBg);
            tabRightEye.setTextColor(Color.WHITE);

            leftTabBg.setColor(inactiveBg);
            tabLeftEye.setBackground(leftTabBg);
            tabLeftEye.setTextColor(inactiveText);
        }

        updateSubNavTheme();
    }

    private void updateSubNavTheme() {
        int primary = getEyePrimaryColor();
        int inactiveBg = getInactiveBgColor();
        int inactiveText = getInactiveTextColor();

        GradientDrawable schedBg = new GradientDrawable();
        schedBg.setCornerRadius(8);
        GradientDrawable medsBg = new GradientDrawable();
        medsBg.setCornerRadius(8);

        if (currentSubView == 0) {
            schedBg.setColor(primary);
            btnSubSchedule.setBackground(schedBg);
            btnSubSchedule.setTextColor(Color.WHITE);

            medsBg.setColor(inactiveBg);
            btnSubMedications.setBackground(medsBg);
            btnSubMedications.setTextColor(inactiveText);

            viewScheduleContainer.setVisibility(View.VISIBLE);
            viewMedicationsContainer.setVisibility(View.GONE);
        } else {
            medsBg.setColor(primary);
            btnSubMedications.setBackground(medsBg);
            btnSubMedications.setTextColor(Color.WHITE);

            schedBg.setColor(inactiveBg);
            btnSubSchedule.setBackground(schedBg);
            btnSubSchedule.setTextColor(inactiveText);

            viewScheduleContainer.setVisibility(View.GONE);
            viewMedicationsContainer.setVisibility(View.VISIBLE);
        }
    }

    private void renderActiveView() {
        updateSubNavTheme();
        if (currentSubView == 0) {
            renderTodaySchedule();
        } else {
            renderMedicationsDashboard();
        }
    }

    // =========================================================================
    // VIEW 1: TODAY'S SCHEDULE
    // =========================================================================
    private void renderTodaySchedule() {
        layoutScheduleList.removeAllViews();
        String todayDateStr = DateUtils.getTodayDateString();

        // 1. Header Banner Card
        LinearLayout headerCard = createCardContainer();

        TextView tvDate = new TextView(this);
        tvDate.setText("📅 Schedule for: " + DateUtils.getDisplayDate(todayDateStr) + " (" + currentEye + " EYE)");
        tvDate.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        tvDate.setTypeface(null, Typeface.BOLD);
        tvDate.setTextColor(getEyePrimaryColor());
        headerCard.addView(tvDate);

        int staggerDelay = dbHelper.getStaggerDelayMinutes();
        TextView tvStaggerInfo = new TextView(this);
        tvStaggerInfo.setText("ℹ Anti-washout: +" + staggerDelay + " mins delay automatically spaced between same-eye drops.");
        tvStaggerInfo.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        tvStaggerInfo.setTextColor(getTextSecondaryColor());
        tvStaggerInfo.setPadding(0, 6, 0, 0);
        headerCard.addView(tvStaggerInfo);

        layoutScheduleList.addView(headerCard);

        // 2. Fetch Doses
        List<DailyReminderItem> schedule = dbHelper.getDailyScheduleForEye(currentEye, todayDateStr);
        if (schedule.isEmpty()) {
            LinearLayout emptyCard = createCardContainer();
            TextView tvEmpty = new TextView(this);
            tvEmpty.setText("No medications scheduled for the " + currentEye.toLowerCase() + " eye today.\n\nTap '+ ADD " + currentEye + " EYE MEDICATION' below to configure your drops.");
            tvEmpty.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            tvEmpty.setTextColor(getTextSecondaryColor());
            tvEmpty.setGravity(Gravity.CENTER);
            tvEmpty.setPadding(16, 24, 16, 24);
            emptyCard.addView(tvEmpty);
            layoutScheduleList.addView(emptyCard);
            return;
        }

        // Summary stats
        int takenCount = 0;
        for (DailyReminderItem item : schedule) {
            if (item.isTaken()) takenCount++;
        }

        TextView tvProgress = new TextView(this);
        tvProgress.setText("Progress: " + takenCount + " of " + schedule.size() + " doses completed today");
        tvProgress.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvProgress.setTypeface(null, Typeface.BOLD);
        tvProgress.setTextColor(getTextPrimaryColor());
        tvProgress.setPadding(4, 8, 4, 10);
        layoutScheduleList.addView(tvProgress);

        int currentMinuteToday = DateUtils.getCurrentMinuteOfDay();

        // 3. Render Each Scheduled Dose Card
        for (final DailyReminderItem item : schedule) {
            LinearLayout card = createCardContainer();

            // Top Row: Time + Status Badge
            LinearLayout topRow = new LinearLayout(this);
            topRow.setOrientation(LinearLayout.HORIZONTAL);
            topRow.setGravity(Gravity.CENTER_VERTICAL);

            TextView tvTime = new TextView(this);
            String timeText = item.getFormattedStaggeredTime();
            if (item.getScheduledMinute() != item.getStaggeredMinute()) {
                timeText += " (Staggered +" + (item.getStaggeredMinute() - item.getScheduledMinute()) + "m)";
            }
            tvTime.setText(timeText);
            tvTime.setTextSize(TypedValue.COMPLEX_UNIT_SP, 18);
            tvTime.setTypeface(null, Typeface.BOLD);
            tvTime.setTextColor(getTextPrimaryColor());
            LinearLayout.LayoutParams lpTime = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
            topRow.addView(tvTime, lpTime);

            String status = item.getStatus(currentMinuteToday);
            TextView badge = new TextView(this);
            badge.setText(" " + status + " ");
            badge.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
            badge.setTypeface(null, Typeface.BOLD);
            badge.setTextColor(Color.WHITE);
            badge.setPadding(14, 6, 14, 6);

            GradientDrawable badgeBg = new GradientDrawable();
            badgeBg.setCornerRadius(12);
            if (DailyReminderItem.STATUS_TAKEN.equals(status)) {
                badgeBg.setColor(Color.parseColor(COLOR_STATUS_TAKEN));
            } else if (DailyReminderItem.STATUS_MISSED.equals(status)) {
                badgeBg.setColor(Color.parseColor(COLOR_STATUS_MISSED));
            } else {
                badgeBg.setColor(Color.parseColor(COLOR_STATUS_UPCOMING));
            }
            badge.setBackground(badgeBg);
            topRow.addView(badge);
            card.addView(topRow);

            // Middle: Medication Name & Phase
            TextView tvMedName = new TextView(this);
            tvMedName.setText(item.getMedName());
            tvMedName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 16);
            tvMedName.setTypeface(null, Typeface.BOLD);
            tvMedName.setTextColor(getEyePrimaryColor());
            tvMedName.setPadding(0, 6, 0, 2);
            card.addView(tvMedName);

            TextView tvPhase = new TextView(this);
            tvPhase.setText(item.getPhaseDescription() + " (Dose " + (item.getDoseIndex() + 1) + " of " + item.getTotalDosesToday() + ")");
            tvPhase.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            tvPhase.setTextColor(getTextSecondaryColor());
            card.addView(tvPhase);

            if (item.isTaken() && !TextUtils.isEmpty(item.getTakenTimestamp())) {
                TextView tvTakenAt = new TextView(this);
                tvTakenAt.setText("✓ Taken at " + item.getTakenTimestamp());
                tvTakenAt.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
                tvTakenAt.setTextColor(Color.parseColor(COLOR_STATUS_TAKEN));
                tvTakenAt.setTypeface(null, Typeface.ITALIC);
                tvTakenAt.setPadding(0, 4, 0, 4);
                card.addView(tvTakenAt);
            }

            // Bottom Full-Width Action Button (min 52dp height)
            Button btnAction = new Button(this);
            LinearLayout.LayoutParams lpBtn = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    (int) TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, 52, getResources().getDisplayMetrics())
            );
            lpBtn.setMargins(0, 14, 0, 0);
            btnAction.setLayoutParams(lpBtn);
            btnAction.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
            btnAction.setTypeface(null, Typeface.BOLD);

            GradientDrawable btnDrawable = new GradientDrawable();
            btnDrawable.setCornerRadius(12);

            if (item.isTaken()) {
                btnAction.setText("✓ COMPLETED (TAP TO UNDO)");
                btnAction.setTextColor(isDark() ? Color.parseColor("#A5D6A7") : Color.parseColor("#2E7D32"));
                btnDrawable.setColor(isDark() ? Color.parseColor("#1B3320") : Color.parseColor("#E8F5E9"));
                btnDrawable.setStroke(2, Color.parseColor("#2E7D32"));
                btnAction.setBackground(btnDrawable);
                btnAction.setOnClickListener(new View.OnClickListener() {
                    @Override
                    public void onClick(View v) {
                        dbHelper.unmarkDoseTaken(item.getMedId(), item.getEye(), item.getDateStr(), item.getScheduledMinute(), item.getDoseIndex());
                        AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                        renderTodaySchedule();
                    }
                });
            } else {
                btnAction.setText("✓ MARK AS TAKEN");
                btnAction.setTextColor(Color.WHITE);
                btnDrawable.setColor(getEyePrimaryColor());
                btnAction.setBackground(btnDrawable);
                btnAction.setOnClickListener(new View.OnClickListener() {
                    @Override
                    public void onClick(View v) {
                        String nowTimeStr = DateUtils.getFormattedTime(DateUtils.getCurrentMinuteOfDay());
                        dbHelper.markDoseTaken(item.getMedId(), item.getEye(), item.getDateStr(), item.getScheduledMinute(), item.getDoseIndex(), nowTimeStr);
                        AlarmSoundService.stopRinging(MainActivity.this);
                        AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                        renderTodaySchedule();
                    }
                });
            }
            card.addView(btnAction);

            layoutScheduleList.addView(card);
        }
    }

    // =========================================================================
    // VIEW 2: MEDICATIONS DASHBOARD
    // =========================================================================
    private void renderMedicationsDashboard() {
        layoutMedicationsList.removeAllViews();
        List<Medication> meds = dbHelper.getMedicationsForEye(currentEye);

        if (meds.isEmpty()) {
            LinearLayout emptyCard = createCardContainer();
            TextView tvEmpty = new TextView(this);
            tvEmpty.setText("No medications registered for the " + currentEye.toLowerCase() + " eye.\n\nTap '+ ADD " + currentEye + " EYE MEDICATION' below to add drops.");
            tvEmpty.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            tvEmpty.setTextColor(getTextSecondaryColor());
            tvEmpty.setGravity(Gravity.CENTER);
            tvEmpty.setPadding(16, 24, 16, 24);
            emptyCard.addView(tvEmpty);
            layoutMedicationsList.addView(emptyCard);
            return;
        }

        String todayDateStr = DateUtils.getTodayDateString();

        for (final Medication med : meds) {
            LinearLayout card = createCardContainer();

            // Med Name & Eye badge
            LinearLayout titleRow = new LinearLayout(this);
            titleRow.setOrientation(LinearLayout.HORIZONTAL);
            titleRow.setGravity(Gravity.CENTER_VERTICAL);

            TextView tvName = new TextView(this);
            tvName.setText(med.getName());
            tvName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 18);
            tvName.setTypeface(null, Typeface.BOLD);
            tvName.setTextColor(getTextPrimaryColor());
            titleRow.addView(tvName, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));

            TextView badgeType = new TextView(this);
            badgeType.setText(med.isTapering() ? " GRADUAL TAPER " : " STANDARD FIXED ");
            badgeType.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
            badgeType.setTypeface(null, Typeface.BOLD);
            badgeType.setTextColor(Color.WHITE);
            badgeType.setPadding(10, 4, 10, 4);

            GradientDrawable typeBg = new GradientDrawable();
            typeBg.setCornerRadius(8);
            typeBg.setColor(getEyePrimaryColor());
            badgeType.setBackground(typeBg);
            titleRow.addView(badgeType);
            card.addView(titleRow);

            // Phase / Schedule Info
            TextView tvDetails = new TextView(this);
            tvDetails.setPadding(0, 8, 0, 8);
            tvDetails.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
            tvDetails.setTextColor(getTextSecondaryColor());

            if (med.isTapering()) {
                MedPhase activePhase = med.getActivePhaseForDate(todayDateStr);
                StringBuilder sb = new StringBuilder();
                if (activePhase != null) {
                    sb.append("Current Status: ").append(activePhase.getPhaseName())
                            .append(" (").append(activePhase.getDropsPerDay()).append("x daily)\n");
                    sb.append("Dose Times: ").append(activePhase.getFormattedTimesSummary()).append("\n");
                } else {
                    sb.append("Taper Schedule: Not currently active today\n");
                }
                sb.append("Total Taper Phases: ").append(med.getPhases().size());
                tvDetails.setText(sb.toString());
            } else {
                MedPhase fixedPhase = med.getFixedPhase();
                if (fixedPhase != null) {
                    tvDetails.setText("Fixed Frequency: " + fixedPhase.getDropsPerDay() + "x daily\n" +
                            "Scheduled Times: " + fixedPhase.getFormattedTimesSummary());
                } else {
                    tvDetails.setText("Fixed Schedule configured");
                }
            }
            card.addView(tvDetails);

            // Action Buttons: Edit & Delete
            LinearLayout actionsRow = new LinearLayout(this);
            actionsRow.setOrientation(LinearLayout.HORIZONTAL);
            actionsRow.setPadding(0, 8, 0, 0);

            Button btnEdit = new Button(this);
            btnEdit.setText("✏ EDIT");
            btnEdit.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
            btnEdit.setTextColor(getEyePrimaryColor());

            GradientDrawable editBg = new GradientDrawable();
            editBg.setColor(getInactiveBgColor());
            editBg.setCornerRadius(8);
            btnEdit.setBackground(editBg);

            LinearLayout.LayoutParams lpEdit = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
            lpEdit.setMarginEnd(6);
            actionsRow.addView(btnEdit, lpEdit);

            btnEdit.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    showAddOrEditMedicationDialog(med);
                }
            });

            Button btnDelete = new Button(this);
            btnDelete.setText("🗑 DELETE");
            btnDelete.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
            btnDelete.setTextColor(Color.parseColor("#FF5252"));

            GradientDrawable delBg = new GradientDrawable();
            delBg.setColor(isDark() ? Color.parseColor("#2C1515") : Color.parseColor("#FFEBEE"));
            delBg.setCornerRadius(8);
            btnDelete.setBackground(delBg);

            LinearLayout.LayoutParams lpDel = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
            lpDel.setMarginStart(6);
            actionsRow.addView(btnDelete, lpDel);

            btnDelete.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    confirmDeleteMedication(med);
                }
            });

            card.addView(actionsRow);
            layoutMedicationsList.addView(card);
        }
    }

    private void confirmDeleteMedication(final Medication med) {
        new AlertDialog.Builder(this)
                .setTitle("Delete Medication")
                .setMessage("Are you sure you want to delete '" + med.getName() + "'? All scheduled reminders and logs for this drop will be removed.")
                .setPositiveButton("Delete", new DialogInterface.OnClickListener() {
                    @Override
                    public void onClick(DialogInterface dialog, int which) {
                        dbHelper.deleteMedication(med.getId());
                        AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                        renderActiveView();
                        Toast.makeText(MainActivity.this, "Medication deleted", Toast.LENGTH_SHORT).show();
                    }
                })
                .setNegativeButton("Cancel", null)
                .show();
    }

    // =========================================================================
    // ADD / EDIT MEDICATION DIALOG
    // =========================================================================
    private void showAddOrEditMedicationDialog(final Medication existingMed) {
        final boolean isEdit = (existingMed != null);
        final AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle(isEdit ? "Edit " + currentEye + " Eye Drop" : "Add " + currentEye + " Eye Drop");

        ScrollView scroll = new ScrollView(this);
        final LinearLayout container = new LinearLayout(this);
        container.setOrientation(LinearLayout.VERTICAL);
        container.setPadding(32, 20, 32, 20);
        scroll.addView(container);

        // Name input
        TextView lblName = new TextView(this);
        lblName.setText("Medication Name:");
        lblName.setTypeface(null, Typeface.BOLD);
        lblName.setTextColor(getTextPrimaryColor());
        container.addView(lblName);

        final EditText etName = new EditText(this);
        etName.setHint("e.g., Prednisolone, Moxifloxacin");
        etName.setTextColor(getTextPrimaryColor());
        etName.setHintTextColor(getTextSecondaryColor());
        if (isEdit) etName.setText(existingMed.getName());
        container.addView(etName);

        // Eye indicator
        TextView tvEyeInfo = new TextView(this);
        tvEyeInfo.setText("Target: " + currentEye + " EYE");
        tvEyeInfo.setTypeface(null, Typeface.BOLD);
        tvEyeInfo.setTextColor(getEyePrimaryColor());
        tvEyeInfo.setPadding(0, 10, 0, 10);
        container.addView(tvEyeInfo);

        // Regime Type Selection
        TextView lblType = new TextView(this);
        lblType.setText("Schedule Type:");
        lblType.setTypeface(null, Typeface.BOLD);
        lblType.setTextColor(getTextPrimaryColor());
        lblType.setPadding(0, 10, 0, 4);
        container.addView(lblType);

        final RadioGroup rgType = new RadioGroup(this);
        rgType.setOrientation(RadioGroup.HORIZONTAL);

        final RadioButton rbFixed = new RadioButton(this);
        rbFixed.setId(View.generateViewId());
        rbFixed.setText("Standard Fixed");
        rbFixed.setTextColor(getTextPrimaryColor());

        final RadioButton rbTaper = new RadioButton(this);
        rbTaper.setId(View.generateViewId());
        rbTaper.setText("Gradual Tapering");
        rbTaper.setTextColor(getTextPrimaryColor());

        rgType.addView(rbFixed);
        rgType.addView(rbTaper);
        container.addView(rgType);

        // Dynamic Sub-Containers
        final LinearLayout layoutFixed = new LinearLayout(this);
        layoutFixed.setOrientation(LinearLayout.VERTICAL);
        layoutFixed.setPadding(0, 12, 0, 0);

        final LinearLayout layoutTaper = new LinearLayout(this);
        layoutTaper.setOrientation(LinearLayout.VERTICAL);
        layoutTaper.setPadding(0, 12, 0, 0);

        container.addView(layoutFixed);
        container.addView(layoutTaper);

        // Fixed Schedule State
        final int[] fixedFrequency = {4};
        final List<Integer> fixedDoseMinutes = new ArrayList<>();
        if (isEdit && !existingMed.isTapering() && existingMed.getFixedPhase() != null) {
            fixedFrequency[0] = existingMed.getFixedPhase().getDropsPerDay();
            fixedDoseMinutes.addAll(existingMed.getFixedPhase().getDoseMinutesList());
        } else {
            fixedDoseMinutes.addAll(DateUtils.generateStandardDoseTimes(4, 480, 240));
        }

        final LinearLayout layoutDoseBadges = new LinearLayout(this);
        layoutDoseBadges.setOrientation(LinearLayout.VERTICAL);

        setupFixedScheduleUI(layoutFixed, fixedFrequency, fixedDoseMinutes, layoutDoseBadges);

        // Tapering Schedule State
        final List<MedPhase> taperPhases = new ArrayList<>();
        final String[] taperStartDate = {DateUtils.getTodayDateString()};

        if (isEdit && existingMed.isTapering()) {
            taperPhases.addAll(existingMed.getPhases());
            if (!taperPhases.isEmpty()) {
                taperStartDate[0] = taperPhases.get(0).getStartDate();
            }
        } else {
            taperPhases.add(new MedPhase(1, "Week 1", taperStartDate[0], 7, 4, DateUtils.generateStandardDoseTimes(4, 480, 240)));
            String w2Start = DateUtils.addDaysToDate(taperStartDate[0], 7);
            taperPhases.add(new MedPhase(2, "Week 2", w2Start, 7, 3, DateUtils.generateStandardDoseTimes(3, 480, 360)));
            String w3Start = DateUtils.addDaysToDate(taperStartDate[0], 14);
            taperPhases.add(new MedPhase(3, "Week 3", w3Start, 7, 2, DateUtils.generateStandardDoseTimes(2, 480, 480)));
            String w4Start = DateUtils.addDaysToDate(taperStartDate[0], 21);
            taperPhases.add(new MedPhase(4, "Week 4", w4Start, 7, 1, DateUtils.generateStandardDoseTimes(1, 480, 0)));
        }

        final LinearLayout layoutTaperPhasesContainer = new LinearLayout(this);
        layoutTaperPhasesContainer.setOrientation(LinearLayout.VERTICAL);

        setupTaperingScheduleUI(layoutTaper, taperStartDate, taperPhases, layoutTaperPhasesContainer);

        rgType.setOnCheckedChangeListener(new RadioGroup.OnCheckedChangeListener() {
            @Override
            public void onCheckedChanged(RadioGroup group, int checkedId) {
                if (checkedId == rbFixed.getId()) {
                    layoutFixed.setVisibility(View.VISIBLE);
                    layoutTaper.setVisibility(View.GONE);
                } else {
                    layoutFixed.setVisibility(View.GONE);
                    layoutTaper.setVisibility(View.VISIBLE);
                }
            }
        });

        if (isEdit && existingMed.isTapering()) {
            rbTaper.setChecked(true);
            layoutFixed.setVisibility(View.GONE);
            layoutTaper.setVisibility(View.VISIBLE);
        } else {
            rbFixed.setChecked(true);
            layoutFixed.setVisibility(View.VISIBLE);
            layoutTaper.setVisibility(View.GONE);
        }

        builder.setView(scroll);
        builder.setPositiveButton("Save", null);
        builder.setNegativeButton("Cancel", null);

        final AlertDialog dialog = builder.create();
        dialog.show();

        dialog.getButton(AlertDialog.BUTTON_POSITIVE).setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                String name = etName.getText().toString().trim();
                if (TextUtils.isEmpty(name)) {
                    etName.setError("Medication name is required");
                    return;
                }

                boolean isTapering = rbTaper.isChecked();
                long medId = isEdit ? existingMed.getId() : -1;
                Medication medToSave = new Medication(medId, name, currentEye, isTapering);

                if (isTapering) {
                    if (taperPhases.isEmpty()) {
                        Toast.makeText(MainActivity.this, "Please add at least one taper phase", Toast.LENGTH_SHORT).show();
                        return;
                    }
                    medToSave.setPhases(taperPhases);
                } else {
                    MedPhase fixed = new MedPhase(1, "Fixed", DateUtils.getTodayDateString(), 365, fixedFrequency[0], fixedDoseMinutes);
                    medToSave.addPhase(fixed);
                }

                if (isEdit) {
                    dbHelper.updateMedication(medToSave);
                    Toast.makeText(MainActivity.this, "Medication updated", Toast.LENGTH_SHORT).show();
                } else {
                    dbHelper.insertMedication(medToSave);
                    Toast.makeText(MainActivity.this, "Medication added", Toast.LENGTH_SHORT).show();
                }

                AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                renderActiveView();
                dialog.dismiss();
            }
        });
    }

    // Fixed Schedule UI Setup Helper
    private void setupFixedScheduleUI(final LinearLayout layoutFixed, final int[] fixedFrequency,
                                      final List<Integer> fixedDoseMinutes, final LinearLayout layoutDoseBadges) {
        TextView lblFreq = new TextView(this);
        lblFreq.setText("Daily Frequency:");
        lblFreq.setTypeface(null, Typeface.BOLD);
        lblFreq.setTextColor(getTextPrimaryColor());
        layoutFixed.addView(lblFreq);

        HorizontalScrollView hsv = new HorizontalScrollView(this);
        LinearLayout chipContainer = new LinearLayout(this);
        chipContainer.setOrientation(LinearLayout.HORIZONTAL);
        chipContainer.setPadding(0, 6, 0, 10);
        hsv.addView(chipContainer);

        final List<Button> chipButtons = new ArrayList<>();
        for (int i = 1; i <= 6; i++) {
            final int freq = i;
            final Button chip = new Button(this);
            chip.setText(freq + "x");
            chip.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            chip.setPadding(16, 4, 16, 4);
            chipButtons.add(chip);

            applyChipStyle(chip, freq == fixedFrequency[0]);

            chip.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    fixedFrequency[0] = freq;
                    for (int j = 0; j < chipButtons.size(); j++) {
                        applyChipStyle(chipButtons.get(j), (j + 1) == freq);
                    }
                    int interval = (freq > 1) ? Math.max(60, (720 / (freq - 1))) : 0;
                    fixedDoseMinutes.clear();
                    fixedDoseMinutes.addAll(DateUtils.generateStandardDoseTimes(freq, 480, interval));
                    renderDoseTimeBadges(layoutDoseBadges, fixedDoseMinutes);
                }
            });
            chipContainer.addView(chip);
        }
        layoutFixed.addView(hsv);

        // Interval Preset Buttons
        TextView lblInterval = new TextView(this);
        lblInterval.setText("Quick Spacing Calculation:");
        lblInterval.setTypeface(null, Typeface.BOLD);
        lblInterval.setTextColor(getTextPrimaryColor());
        lblInterval.setPadding(0, 6, 0, 4);
        layoutFixed.addView(lblInterval);

        LinearLayout intervalContainer = new LinearLayout(this);
        intervalContainer.setOrientation(LinearLayout.HORIZONTAL);

        int[] intervalHours = {1, 2, 3, 4, 6, 8};
        for (final int hrs : intervalHours) {
            Button btnInt = new Button(this);
            btnInt.setText(hrs + "h");
            btnInt.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
            btnInt.setTextColor(getTextPrimaryColor());

            GradientDrawable intBg = new GradientDrawable();
            intBg.setColor(getInactiveBgColor());
            intBg.setCornerRadius(6);
            btnInt.setBackground(intBg);

            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
            lp.setMargins(2, 0, 2, 0);
            btnInt.setLayoutParams(lp);

            btnInt.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    int startMin = fixedDoseMinutes.isEmpty() ? 480 : fixedDoseMinutes.get(0);
                    fixedDoseMinutes.clear();
                    fixedDoseMinutes.addAll(DateUtils.generateStandardDoseTimes(fixedFrequency[0], startMin, hrs * 60));
                    renderDoseTimeBadges(layoutDoseBadges, fixedDoseMinutes);
                }
            });
            intervalContainer.addView(btnInt);
        }
        layoutFixed.addView(intervalContainer);

        // Dose Badges
        TextView lblBadges = new TextView(this);
        lblBadges.setText("Scheduled Times (Tap any dose to change time):");
        lblBadges.setTypeface(null, Typeface.BOLD);
        lblBadges.setTextColor(getTextPrimaryColor());
        lblBadges.setPadding(0, 12, 0, 6);
        layoutFixed.addView(lblBadges);

        layoutFixed.addView(layoutDoseBadges);
        renderDoseTimeBadges(layoutDoseBadges, fixedDoseMinutes);
    }

    private void applyChipStyle(Button chip, boolean isSelected) {
        GradientDrawable gd = new GradientDrawable();
        gd.setCornerRadius(8);
        if (isSelected) {
            gd.setColor(getEyePrimaryColor());
            chip.setTextColor(Color.WHITE);
        } else {
            gd.setColor(getInactiveBgColor());
            chip.setTextColor(getInactiveTextColor());
        }
        chip.setBackground(gd);
    }

    private void renderDoseTimeBadges(final LinearLayout container, final List<Integer> doseMinutes) {
        container.removeAllViews();
        for (int i = 0; i < doseMinutes.size(); i++) {
            final int index = i;
            final int minute = doseMinutes.get(i);

            Button badge = new Button(this);
            badge.setText("🕒 Dose " + (index + 1) + ": " + DateUtils.getFormattedTime(minute));
            badge.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
            badge.setTextColor(Color.WHITE);

            GradientDrawable bg = new GradientDrawable();
            bg.setColor(getEyePrimaryColor());
            bg.setCornerRadius(10);
            badge.setBackground(bg);

            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.setMargins(0, 4, 0, 4);
            badge.setLayoutParams(lp);

            badge.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    int hour = minute / 60;
                    int min = minute % 60;
                    new TimePickerDialog(MainActivity.this, new TimePickerDialog.OnTimeSetListener() {
                        @Override
                        public void onTimeSet(android.widget.TimePicker view, int hourOfDay, int minuteOfHour) {
                            doseMinutes.set(index, (hourOfDay * 60) + minuteOfHour);
                            Collections.sort(doseMinutes);
                            renderDoseTimeBadges(container, doseMinutes);
                        }
                    }, hour, min, false).show();
                }
            });

            container.addView(badge);
        }
    }

    // Tapering Schedule UI Setup Helper
    private void setupTaperingScheduleUI(final LinearLayout layoutTaper, final String[] taperStartDate,
                                         final List<MedPhase> taperPhases, final LinearLayout phasesContainer) {
        LinearLayout dateRow = new LinearLayout(this);
        dateRow.setOrientation(LinearLayout.HORIZONTAL);
        dateRow.setGravity(Gravity.CENTER_VERTICAL);
        dateRow.setPadding(0, 0, 0, 10);

        final TextView tvStartDate = new TextView(this);
        tvStartDate.setText("Start Date: " + DateUtils.getDisplayDate(taperStartDate[0]));
        tvStartDate.setTypeface(null, Typeface.BOLD);
        tvStartDate.setTextColor(getTextPrimaryColor());
        dateRow.addView(tvStartDate, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));

        Button btnPickDate = new Button(this);
        btnPickDate.setText("📅 Change");
        btnPickDate.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnPickDate.setTextColor(getTextPrimaryColor());

        GradientDrawable pickBg = new GradientDrawable();
        pickBg.setColor(getInactiveBgColor());
        pickBg.setCornerRadius(6);
        btnPickDate.setBackground(pickBg);

        btnPickDate.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                Calendar cal = Calendar.getInstance();
                new DatePickerDialog(MainActivity.this, new DatePickerDialog.OnDateSetListener() {
                    @Override
                    public void onDateSet(android.widget.DatePicker view, int year, int month, int dayOfMonth) {
                        taperStartDate[0] = String.format("%04d-%02d-%02d", year, month + 1, dayOfMonth);
                        tvStartDate.setText("Start Date: " + DateUtils.getDisplayDate(taperStartDate[0]));
                        recalculateTaperPhaseDates(taperStartDate[0], taperPhases);
                        renderTaperPhasesUI(phasesContainer, taperStartDate[0], taperPhases);
                    }
                }, cal.get(Calendar.YEAR), cal.get(Calendar.MONTH), cal.get(Calendar.DAY_OF_MONTH)).show();
            }
        });
        dateRow.addView(btnPickDate);
        layoutTaper.addView(dateRow);

        layoutTaper.addView(phasesContainer);
        renderTaperPhasesUI(phasesContainer, taperStartDate[0], taperPhases);

        Button btnAddPhase = new Button(this);
        btnAddPhase.setText("+ ADD NEXT TAPER PHASE");
        btnAddPhase.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        btnAddPhase.setTextColor(getEyePrimaryColor());

        GradientDrawable addPhBg = new GradientDrawable();
        addPhBg.setColor(getInactiveBgColor());
        addPhBg.setCornerRadius(8);
        btnAddPhase.setBackground(addPhBg);

        btnAddPhase.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                int nextIndex = taperPhases.size() + 1;
                int prevFreq = taperPhases.isEmpty() ? 4 : taperPhases.get(taperPhases.size() - 1).getDropsPerDay();
                int nextFreq = Math.max(1, prevFreq - 1);
                String startDate = taperStartDate[0];
                if (!taperPhases.isEmpty()) {
                    MedPhase last = taperPhases.get(taperPhases.size() - 1);
                    startDate = DateUtils.addDaysToDate(last.getStartDate(), last.getDurationDays());
                }
                MedPhase newPhase = new MedPhase(nextIndex, "Phase " + nextIndex, startDate, 7, nextFreq, DateUtils.generateStandardDoseTimes(nextFreq, 480, (nextFreq > 1 ? 720 / (nextFreq - 1) : 0)));
                taperPhases.add(newPhase);
                renderTaperPhasesUI(phasesContainer, taperStartDate[0], taperPhases);
            }
        });
        layoutTaper.addView(btnAddPhase);
    }

    private void recalculateTaperPhaseDates(String initialStartDate, List<MedPhase> phases) {
        String cur = initialStartDate;
        for (int i = 0; i < phases.size(); i++) {
            MedPhase p = phases.get(i);
            p.setPhaseNumber(i + 1);
            p.setStartDate(cur);
            cur = DateUtils.addDaysToDate(cur, p.getDurationDays());
        }
    }

    private void renderTaperPhasesUI(final LinearLayout container, final String initialStartDate, final List<MedPhase> phases) {
        container.removeAllViews();
        recalculateTaperPhaseDates(initialStartDate, phases);

        for (int i = 0; i < phases.size(); i++) {
            final int index = i;
            final MedPhase phase = phases.get(i);

            LinearLayout phaseCard = createCardContainer();

            LinearLayout header = new LinearLayout(this);
            header.setOrientation(LinearLayout.HORIZONTAL);
            header.setGravity(Gravity.CENTER_VERTICAL);

            TextView tvTitle = new TextView(this);
            tvTitle.setText(phase.getPhaseName() + " (" + phase.getDropsPerDay() + "x daily for " + phase.getDurationDays() + " days)");
            tvTitle.setTypeface(null, Typeface.BOLD);
            tvTitle.setTextColor(getEyePrimaryColor());
            header.addView(tvTitle, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));

            if (phases.size() > 1) {
                Button btnDelPhase = new Button(this);
                btnDelPhase.setText("✕");
                btnDelPhase.setTextColor(Color.parseColor("#FF5252"));
                btnDelPhase.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
                btnDelPhase.setBackgroundColor(Color.TRANSPARENT);
                btnDelPhase.setOnClickListener(new View.OnClickListener() {
                    @Override
                    public void onClick(View v) {
                        phases.remove(index);
                        renderTaperPhasesUI(container, initialStartDate, phases);
                    }
                });
                header.addView(btnDelPhase);
            }
            phaseCard.addView(header);

            TextView tvDates = new TextView(this);
            String endD = DateUtils.addDaysToDate(phase.getStartDate(), phase.getDurationDays() - 1);
            tvDates.setText("Dates: " + DateUtils.getDisplayDate(phase.getStartDate()) + " to " + DateUtils.getDisplayDate(endD));
            tvDates.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            tvDates.setTextColor(getTextSecondaryColor());
            phaseCard.addView(tvDates);

            LinearLayout controls = new LinearLayout(this);
            controls.setOrientation(LinearLayout.HORIZONTAL);
            controls.setPadding(0, 6, 0, 6);

            Button btnFreq = new Button(this);
            btnFreq.setText("Drops: " + phase.getDropsPerDay() + "x");
            btnFreq.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            btnFreq.setTextColor(getTextPrimaryColor());

            GradientDrawable freqBg = new GradientDrawable();
            freqBg.setColor(getInactiveBgColor());
            freqBg.setCornerRadius(6);
            btnFreq.setBackground(freqBg);

            LinearLayout.LayoutParams lpF = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
            lpF.setMarginEnd(4);
            controls.addView(btnFreq, lpF);
            btnFreq.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    final String[] freqChoices = {"1x daily", "2x daily", "3x daily", "4x daily", "5x daily", "6x daily"};
                    new AlertDialog.Builder(MainActivity.this)
                            .setTitle("Select Drops per Day")
                            .setItems(freqChoices, new DialogInterface.OnClickListener() {
                                @Override
                                public void onClick(DialogInterface d, int which) {
                                    int f = which + 1;
                                    phase.setDropsPerDay(f);
                                    int interval = (f > 1) ? 720 / (f - 1) : 0;
                                    phase.setDoseMinutesList(DateUtils.generateStandardDoseTimes(f, 480, interval));
                                    renderTaperPhasesUI(container, initialStartDate, phases);
                                }
                            }).show();
                }
            });

            Button btnDays = new Button(this);
            btnDays.setText("Duration: " + phase.getDurationDays() + " days");
            btnDays.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            btnDays.setTextColor(getTextPrimaryColor());

            GradientDrawable daysBg = new GradientDrawable();
            daysBg.setColor(getInactiveBgColor());
            daysBg.setCornerRadius(6);
            btnDays.setBackground(daysBg);

            LinearLayout.LayoutParams lpD = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
            lpD.setMarginStart(4);
            controls.addView(btnDays, lpD);
            btnDays.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    final String[] dayChoices = {"3 days", "5 days", "7 days (1 wk)", "10 days", "14 days (2 wks)", "21 days (3 wks)", "28 days (4 wks)"};
                    final int[] dayVals = {3, 5, 7, 10, 14, 21, 28};
                    new AlertDialog.Builder(MainActivity.this)
                            .setTitle("Select Phase Duration")
                            .setItems(dayChoices, new DialogInterface.OnClickListener() {
                                @Override
                                public void onClick(DialogInterface d, int which) {
                                    phase.setDurationDays(dayVals[which]);
                                    renderTaperPhasesUI(container, initialStartDate, phases);
                                }
                            }).show();
                }
            });

            phaseCard.addView(controls);

            LinearLayout phaseBadgesLayout = new LinearLayout(this);
            phaseBadgesLayout.setOrientation(LinearLayout.VERTICAL);
            renderDoseTimeBadges(phaseBadgesLayout, phase.getDoseMinutesList());
            phaseCard.addView(phaseBadgesLayout);

            container.addView(phaseCard);
        }
    }

    // =========================================================================
    // ANTI-WASHOUT STAGGERING SETTINGS DIALOG
    // =========================================================================
    private void showStaggerSettingsDialog() {
        int currentDelay = dbHelper.getStaggerDelayMinutes();
        final String[] options = {"5 minutes", "10 minutes", "15 minutes"};
        final int[] values = {5, 10, 15};
        int selectedIndex = 0;
        for (int i = 0; i < values.length; i++) {
            if (values[i] == currentDelay) {
                selectedIndex = i;
                break;
            }
        }

        new AlertDialog.Builder(this)
                .setTitle("Anti-Washout Delay")
                .setSingleChoiceItems(options, selectedIndex, new DialogInterface.OnClickListener() {
                    @Override
                    public void onClick(DialogInterface dialog, int which) {
                        int chosenDelay = values[which];
                        dbHelper.setStaggerDelayMinutes(chosenDelay);
                        updateStaggerButtonLabel();
                        AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                        renderActiveView();
                        dialog.dismiss();
                        Toast.makeText(MainActivity.this, "Stagger delay updated to " + chosenDelay + " minutes", Toast.LENGTH_SHORT).show();
                    }
                })
                .setNegativeButton("Cancel", null)
                .show();
    }

    // =========================================================================
    // UI CARD CONTAINER HELPER
    // =========================================================================
    private LinearLayout createCardContainer() {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setPadding(20, 18, 20, 18);

        GradientDrawable bg = new GradientDrawable();
        bg.setColor(getCardBgColor());
        bg.setCornerRadius(16);
        bg.setStroke(2, getCardStrokeColor());
        card.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT
        );
        lp.setMargins(0, 0, 0, 14);
        card.setLayoutParams(lp);
        card.setElevation(isDark() ? 0 : 2);
        return card;
    }

    // =========================================================================
    // PERMISSION CHECKS (Android 13+ Notifications)
    // =========================================================================
    private void checkPermissions() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) {
                requestPermissions(new String[]{Manifest.permission.POST_NOTIFICATIONS}, 101);
            }
        }
    }
}
EOF

chmod +x .github/workflows/setup_ui_main.sh

echo "========================================================"
echo " Part 3 Theme Engine & UI Setup Complete!"
echo "========================================================"