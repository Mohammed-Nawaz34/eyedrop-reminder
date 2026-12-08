#!/usr/bin/env bash
set -e

echo "=== Setting up UI and MainActivity (Step 2) ==="

PACKAGE_DIR="app/src/main/java/com/example/eyedropreminder"
mkdir -p "$PACKAGE_DIR"

cat << 'EOF' > "$PACKAGE_DIR/MainActivity.java"
package com.example.eyedropreminder;

import android.app.Activity;
import android.app.AlertDialog;
import android.app.DatePickerDialog;
import android.app.TimePickerDialog;
import android.content.Context;
import android.content.DialogInterface;
import android.content.res.Configuration;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.*;

import java.text.SimpleDateFormat;
import java.util.*;

public class MainActivity extends Activity {

    private DatabaseHelper dbHelper;
    private AlarmScheduler alarmScheduler;

    private String currentEye = "LEFT"; // "LEFT" or "RIGHT"
    private int currentSubTab = 0;       // 0: Today's Schedule, 1: Medication Dashboard
    private String selectedDateStr;      // dd-MM-yyyy

    // Root UI containers
    private LinearLayout rootLayout;
    private LinearLayout contentContainer;
    private Button btnLeftEye;
    private Button btnRightEye;
    private Button btnTabSchedule;
    private Button btnTabDashboard;
    private TextView tvDateDisplay;

    // Theme Color Palette (Auto Dark/Light)
    private int colorBg;
    private int colorCardBg;
    private int colorCardBorder;
    private int colorTextPrimary;
    private int colorTextSecondary;
    private int colorLeftPrimary;
    private int colorRightPrimary;
    private int colorAmberMissed;
    private int colorGreenTaken;
    private int colorGraySkipped;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        dbHelper = new DatabaseHelper(this);
        alarmScheduler = new AlarmScheduler(this);
        selectedDateStr = DateUtils.getTodayDate();

        // Immediately stop alarm ringing when app is opened
        AlarmSoundService.stopRinging(this);

        initThemeColors();
        buildBaseLayout();
        refreshUI();
    }

    @Override
    protected void onResume() {
        super.onResume();
        // Silence any ringing sound when app regains focus
        AlarmSoundService.stopRinging(this);
        refreshUI();
    }

    private void initThemeColors() {
        boolean isNight = (getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK) 
                == Configuration.UI_MODE_NIGHT_YES;

        colorBg = isNight ? Color.parseColor("#121212") : Color.parseColor("#F4F6F9");
        colorCardBg = isNight ? Color.parseColor("#1E1E1E") : Color.WHITE;
        colorCardBorder = isNight ? Color.parseColor("#2D2D2D") : Color.parseColor("#E2E8F0");
        colorTextPrimary = isNight ? Color.parseColor("#F1F5F9") : Color.parseColor("#0F172A");
        colorTextSecondary = isNight ? Color.parseColor("#94A3B8") : Color.parseColor("#64748B");

        colorLeftPrimary = isNight ? Color.parseColor("#42A5F5") : Color.parseColor("#1E88E5"); // Blue
        colorRightPrimary = isNight ? Color.parseColor("#66BB6A") : Color.parseColor("#2E7D32"); // Green

        colorAmberMissed = isNight ? Color.parseColor("#FFB74D") : Color.parseColor("#D97706");
        colorGreenTaken = isNight ? Color.parseColor("#81C784") : Color.parseColor("#16A34A");
        colorGraySkipped = isNight ? Color.parseColor("#78909C") : Color.parseColor("#64748B");
    }

    private int dp(int value) {
        return (int) TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, value, getResources().getDisplayMetrics());
    }

    private GradientDrawable makeRoundedDrawable(int bgColor, int cornerRadiusDp, int strokeColor, int strokeWidthDp) {
        GradientDrawable gd = new GradientDrawable();
        gd.setColor(bgColor);
        gd.setCornerRadius(dp(cornerRadiusDp));
        if (strokeWidthDp > 0 && strokeColor != 0) {
            gd.setStroke(dp(strokeWidthDp), strokeColor);
        }
        return gd;
    }

    private void buildBaseLayout() {
        rootLayout = new LinearLayout(this);
        rootLayout.setOrientation(LinearLayout.VERTICAL);
        rootLayout.setBackgroundColor(colorBg);
        rootLayout.setLayoutParams(new ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));

        // 1. Top Bar
        LinearLayout topBar = new LinearLayout(this);
        topBar.setOrientation(LinearLayout.HORIZONTAL);
        topBar.setPadding(dp(16), dp(16), dp(16), dp(8));
        topBar.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvAppTitle = new TextView(this);
        tvAppTitle.setText("Eye Drop Reminder");
        tvAppTitle.setTextSize(TypedValue.COMPLEX_UNIT_SP, 20);
        tvAppTitle.setTypeface(Typeface.DEFAULT_BOLD);
        tvAppTitle.setTextColor(colorTextPrimary);
        topBar.addView(tvAppTitle, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));

        rootLayout.addView(topBar);

        // 2. Eye Selector Tabs (Left Eye vs Right Eye)
        LinearLayout eyeTabs = new LinearLayout(this);
        eyeTabs.setOrientation(LinearLayout.HORIZONTAL);
        eyeTabs.setPadding(dp(16), dp(4), dp(16), dp(8));

        btnLeftEye = new Button(this);
        btnLeftEye.setText("LEFT EYE (BLUE)");
        btnLeftEye.setTypeface(Typeface.DEFAULT_BOLD);
        btnLeftEye.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);

        btnRightEye = new Button(this);
        btnRightEye.setText("RIGHT EYE (GREEN)");
        btnRightEye.setTypeface(Typeface.DEFAULT_BOLD);
        btnRightEye.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);

        LinearLayout.LayoutParams tabParamsL = new LinearLayout.LayoutParams(0, dp(48), 1.0f);
        tabParamsL.setMargins(0, 0, dp(6), 0);
        LinearLayout.LayoutParams tabParamsR = new LinearLayout.LayoutParams(0, dp(48), 1.0f);
        tabParamsR.setMargins(dp(6), 0, 0, 0);

        btnLeftEye.setLayoutParams(tabParamsL);
        btnRightEye.setLayoutParams(tabParamsR);

        btnLeftEye.setOnClickListener(v -> {
            currentEye = "LEFT";
            refreshUI();
        });
        btnRightEye.setOnClickListener(v -> {
            currentEye = "RIGHT";
            refreshUI();
        });

        eyeTabs.addView(btnLeftEye);
        eyeTabs.addView(btnRightEye);
        rootLayout.addView(eyeTabs);

        // 3. Sub-View Navigation (Today's Schedule vs Medication Dashboard)
        LinearLayout subTabs = new LinearLayout(this);
        subTabs.setOrientation(LinearLayout.HORIZONTAL);
        subTabs.setPadding(dp(16), dp(0), dp(16), dp(8));

        btnTabSchedule = new Button(this);
        btnTabSchedule.setText("TODAY'S SCHEDULE");
        btnTabSchedule.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnTabSchedule.setTypeface(Typeface.DEFAULT_BOLD);

        btnTabDashboard = new Button(this);
        btnTabDashboard.setText("MEDICATIONS");
        btnTabDashboard.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnTabDashboard.setTypeface(Typeface.DEFAULT_BOLD);

        LinearLayout.LayoutParams subParamL = new LinearLayout.LayoutParams(0, dp(40), 1.0f);
        subParamL.setMargins(0, 0, dp(4), 0);
        LinearLayout.LayoutParams subParamR = new LinearLayout.LayoutParams(0, dp(40), 1.0f);
        subParamR.setMargins(dp(4), 0, 0, 0);

        btnTabSchedule.setLayoutParams(subParamL);
        btnTabDashboard.setLayoutParams(subParamR);

        btnTabSchedule.setOnClickListener(v -> {
            currentSubTab = 0;
            refreshUI();
        });
        btnTabDashboard.setOnClickListener(v -> {
            currentSubTab = 1;
            refreshUI();
        });

        subTabs.addView(btnTabSchedule);
        subTabs.addView(btnTabDashboard);
        rootLayout.addView(subTabs);

        // 4. Date Navigation Bar (Visible in Schedule View)
        LinearLayout dateNavBar = new LinearLayout(this);
        dateNavBar.setOrientation(LinearLayout.HORIZONTAL);
        dateNavBar.setPadding(dp(16), dp(4), dp(16), dp(8));
        dateNavBar.setGravity(Gravity.CENTER_VERTICAL);
        dateNavBar.setId(View.generateViewId());

        Button btnPrevDay = new Button(this);
        btnPrevDay.setText("◀ Prev");
        btnPrevDay.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnPrevDay.setBackground(makeRoundedDrawable(colorCardBg, 8, colorCardBorder, 1));
        btnPrevDay.setTextColor(colorTextPrimary);
        btnPrevDay.setOnClickListener(v -> {
            selectedDateStr = DateUtils.addDaysToDate(selectedDateStr, -1);
            refreshUI();
        });

        tvDateDisplay = new TextView(this);
        tvDateDisplay.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        tvDateDisplay.setTypeface(Typeface.DEFAULT_BOLD);
        tvDateDisplay.setTextColor(colorTextPrimary);
        tvDateDisplay.setGravity(Gravity.CENTER);
        tvDateDisplay.setOnClickListener(v -> showDatePicker());

        Button btnNextDay = new Button(this);
        btnNextDay.setText("Next ▶");
        btnNextDay.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnNextDay.setBackground(makeRoundedDrawable(colorCardBg, 8, colorCardBorder, 1));
        btnNextDay.setTextColor(colorTextPrimary);
        btnNextDay.setOnClickListener(v -> {
            selectedDateStr = DateUtils.addDaysToDate(selectedDateStr, 1);
            refreshUI();
        });

        dateNavBar.addView(btnPrevDay, new LinearLayout.LayoutParams(dp(75), dp(36)));
        dateNavBar.addView(tvDateDisplay, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));
        dateNavBar.addView(btnNextDay, new LinearLayout.LayoutParams(dp(75), dp(36)));

        rootLayout.addView(dateNavBar);

        // 5. Scrollable Content Area
        ScrollView scrollView = new ScrollView(this);
        scrollView.setLayoutParams(new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, 0, 1.0f));
        scrollView.setFillViewport(true);

        contentContainer = new LinearLayout(this);
        contentContainer.setOrientation(LinearLayout.VERTICAL);
        contentContainer.setPadding(dp(16), dp(8), dp(16), dp(24));
        scrollView.addView(contentContainer);

        rootLayout.addView(scrollView);
        setContentView(rootLayout);
    }

    private void updateTabStyles() {
        int activeEyeColor = currentEye.equals("LEFT") ? colorLeftPrimary : colorRightPrimary;

        // Eye Tabs
        if (currentEye.equals("LEFT")) {
            btnLeftEye.setBackground(makeRoundedDrawable(colorLeftPrimary, 10, 0, 0));
            btnLeftEye.setTextColor(Color.WHITE);
            btnRightEye.setBackground(makeRoundedDrawable(colorCardBg, 10, colorCardBorder, 1));
            btnRightEye.setTextColor(colorTextSecondary);
        } else {
            btnRightEye.setBackground(makeRoundedDrawable(colorRightPrimary, 10, 0, 0));
            btnRightEye.setTextColor(Color.WHITE);
            btnLeftEye.setBackground(makeRoundedDrawable(colorCardBg, 10, colorCardBorder, 1));
            btnLeftEye.setTextColor(colorTextSecondary);
        }

        // Sub Navigation Tabs
        if (currentSubTab == 0) {
            btnTabSchedule.setBackground(makeRoundedDrawable(activeEyeColor, 8, 0, 0));
            btnTabSchedule.setTextColor(Color.WHITE);
            btnTabDashboard.setBackground(makeRoundedDrawable(colorCardBg, 8, colorCardBorder, 1));
            btnTabDashboard.setTextColor(colorTextSecondary);
        } else {
            btnTabDashboard.setBackground(makeRoundedDrawable(activeEyeColor, 8, 0, 0));
            btnTabDashboard.setTextColor(Color.WHITE);
            btnTabSchedule.setBackground(makeRoundedDrawable(colorCardBg, 8, colorCardBorder, 1));
            btnTabSchedule.setTextColor(colorTextSecondary);
        }

        // Date Display text
        String today = DateUtils.getTodayDate();
        if (selectedDateStr.equals(today)) {
            tvDateDisplay.setText("TODAY (" + DateUtils.formatDateForDisplay(selectedDateStr) + ")");
        } else {
            tvDateDisplay.setText(DateUtils.formatDateForDisplay(selectedDateStr));
        }
    }

    private void refreshUI() {
        updateTabStyles();
        contentContainer.removeAllViews();

        if (currentSubTab == 0) {
            renderScheduleView();
        } else {
            renderDashboardView();
        }
    }

    // ==========================================
    // SUB-VIEW 1: TODAY'S SCHEDULE
    // ==========================================
    private void renderScheduleView() {
        List<DailyReminderItem> items = dbHelper.getDailyScheduleForDate(selectedDateStr, currentEye);

        if (items.isEmpty()) {
            renderEmptyScheduleNotice();
            return;
        }

        for (DailyReminderItem item : items) {
            View card = createScheduleCard(item);
            contentContainer.addView(card);
        }
    }

    private void renderEmptyScheduleNotice() {
        LinearLayout emptyBox = new LinearLayout(this);
        emptyBox.setOrientation(LinearLayout.VERTICAL);
        emptyBox.setGravity(Gravity.CENTER);
        emptyBox.setPadding(dp(24), dp(48), dp(24), dp(48));
        emptyBox.setBackground(makeRoundedDrawable(colorCardBg, 12, colorCardBorder, 1));

        TextView tvEmpty = new TextView(this);
        tvEmpty.setText("No doses scheduled for this date.");
        tvEmpty.setTextSize(TypedValue.COMPLEX_UNIT_SP, 16);
        tvEmpty.setTypeface(Typeface.DEFAULT_BOLD);
        tvEmpty.setTextColor(colorTextPrimary);
        tvEmpty.setGravity(Gravity.CENTER);

        TextView tvSub = new TextView(this);
        tvSub.setText("Switch to 'MEDICATIONS' to add drops or view prescriptions.");
        tvSub.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvSub.setTextColor(colorTextSecondary);
        tvSub.setGravity(Gravity.CENTER);
        tvSub.setPadding(0, dp(6), 0, 0);

        emptyBox.addView(tvEmpty);
        emptyBox.addView(tvSub);
        contentContainer.addView(emptyBox);
    }

    private View createScheduleCard(DailyReminderItem item) {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setPadding(dp(16), dp(16), dp(16), dp(16));

        LinearLayout.LayoutParams cardParams = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        cardParams.setMargins(0, 0, 0, dp(12));
        card.setLayoutParams(cardParams);

        // Determine border and accent colors based on status
        int strokeColor = colorCardBorder;
        if ("TAKEN".equals(item.status)) strokeColor = colorGreenTaken;
        else if ("MISSED".equals(item.status)) strokeColor = colorAmberMissed;
        else if ("SKIPPED".equals(item.status)) strokeColor = colorGraySkipped;

        card.setBackground(makeRoundedDrawable(colorCardBg, 12, strokeColor, 2));

        // Time Banner + Status Tag
        LinearLayout headerRow = new LinearLayout(this);
        headerRow.setOrientation(LinearLayout.HORIZONTAL);
        headerRow.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvTime = new TextView(this);
        tvTime.setText(DateUtils.format24to12Hour(item.scheduledTime));
        tvTime.setTextSize(TypedValue.COMPLEX_UNIT_SP, 20);
        tvTime.setTypeface(Typeface.DEFAULT_BOLD);
        tvTime.setTextColor(colorTextPrimary);

        TextView tvStatusBadge = new TextView(this);
        tvStatusBadge.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        tvStatusBadge.setTypeface(Typeface.DEFAULT_BOLD);
        tvStatusBadge.setPadding(dp(8), dp(4), dp(8), dp(4));

        if ("TAKEN".equals(item.status)) {
            tvStatusBadge.setText("✓ TAKEN (" + item.actionTime + ")");
            tvStatusBadge.setTextColor(colorGreenTaken);
            tvStatusBadge.setBackground(makeRoundedDrawable(Color.argb(30, 22, 163, 74), 6, colorGreenTaken, 1));
        } else if ("MISSED".equals(item.status)) {
            tvStatusBadge.setText("! MISSED");
            tvStatusBadge.setTextColor(colorAmberMissed);
            tvStatusBadge.setBackground(makeRoundedDrawable(Color.argb(30, 217, 119, 6), 6, colorAmberMissed, 1));
        } else if ("SKIPPED".equals(item.status)) {
            tvStatusBadge.setText("✕ SKIPPED");
            tvStatusBadge.setTextColor(colorGraySkipped);
            tvStatusBadge.setBackground(makeRoundedDrawable(Color.argb(30, 100, 116, 139), 6, colorGraySkipped, 1));
        } else {
            tvStatusBadge.setText("UPCOMING");
            tvStatusBadge.setTextColor(currentEye.equals("LEFT") ? colorLeftPrimary : colorRightPrimary);
            tvStatusBadge.setBackground(makeRoundedDrawable(Color.argb(20, 30, 136, 229), 6, colorCardBorder, 1));
        }

        headerRow.addView(tvTime, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));
        headerRow.addView(tvStatusBadge);
        card.addView(headerRow);

        // Medication Name
        TextView tvMedName = new TextView(this);
        tvMedName.setText(item.medName);
        tvMedName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 18);
        tvMedName.setTypeface(Typeface.DEFAULT_BOLD);
        tvMedName.setTextColor(colorTextPrimary);
        tvMedName.setPadding(0, dp(6), 0, 0);
        card.addView(tvMedName);

        // Phase & Dose info
        TextView tvPhaseInfo = new TextView(this);
        tvPhaseInfo.setText("Phase " + item.phaseNumber + " (" + item.frequencyPerDay + "x/day) • Dose " + item.doseIndex + " of " + item.frequencyPerDay);
        tvPhaseInfo.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvPhaseInfo.setTextColor(colorTextSecondary);
        tvPhaseInfo.setPadding(0, dp(2), 0, dp(12));
        card.addView(tvPhaseInfo);

        // Action Buttons: Large and Senior-Friendly (Min Height 52dp)
        if ("UPCOMING".equals(item.status) || "MISSED".equals(item.status)) {
            LinearLayout actionRow = new LinearLayout(this);
            actionRow.setOrientation(LinearLayout.HORIZONTAL);

            Button btnTake = new Button(this);
            btnTake.setText("MISSED".equals(item.status) ? "✓ TAKE NOW" : "✓ MARK TAKEN");
            btnTake.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
            btnTake.setTypeface(Typeface.DEFAULT_BOLD);
            btnTake.setTextColor(Color.WHITE);
            btnTake.setBackground(makeRoundedDrawable(colorGreenTaken, 8, 0, 0));

            btnTake.setOnClickListener(v -> {
                dbHelper.logDoseAction(item.medId, item.date, item.scheduledTime, "TAKEN");
                alarmScheduler.scheduleAllUpcomingAlarms();
                refreshUI();
            });

            Button btnSkip = new Button(this);
            btnSkip.setText("✕ SKIP");
            btnSkip.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            btnSkip.setTypeface(Typeface.DEFAULT_BOLD);
            btnSkip.setTextColor(colorTextSecondary);
            btnSkip.setBackground(makeRoundedDrawable(colorCardBg, 8, colorCardBorder, 1));

            btnSkip.setOnClickListener(v -> {
                dbHelper.logDoseAction(item.medId, item.date, item.scheduledTime, "SKIPPED");
                alarmScheduler.scheduleAllUpcomingAlarms();
                refreshUI();
            });

            LinearLayout.LayoutParams takeParams = new LinearLayout.LayoutParams(0, dp(54), 1.6f);
            takeParams.setMargins(0, 0, dp(8), 0);
            LinearLayout.LayoutParams skipParams = new LinearLayout.LayoutParams(0, dp(54), 1.0f);

            actionRow.addView(btnTake, takeParams);
            actionRow.addView(btnSkip, skipParams);
            card.addView(actionRow);
        }

        return card;
    }

    // ==========================================
    // SUB-VIEW 2: MEDICATION DASHBOARD
    // ==========================================
    private void renderDashboardView() {
        // "+ Add Medication" Button at the top
        Button btnAdd = new Button(this);
        btnAdd.setText("+ ADD EYE DROP PRESCRIPTION");
        btnAdd.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        btnAdd.setTypeface(Typeface.DEFAULT_BOLD);
        btnAdd.setTextColor(Color.WHITE);
        int activeEyeColor = currentEye.equals("LEFT") ? colorLeftPrimary : colorRightPrimary;
        btnAdd.setBackground(makeRoundedDrawable(activeEyeColor, 10, 0, 0));

        LinearLayout.LayoutParams btnParams = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, dp(54));
        btnParams.setMargins(0, 0, 0, dp(16));
        btnAdd.setLayoutParams(btnParams);
        btnAdd.setOnClickListener(v -> showAddMedicationDialog());

        contentContainer.addView(btnAdd);

        List<Medication> meds = dbHelper.getMedicationsForEye(currentEye);
        if (meds.isEmpty()) {
            renderEmptyDashboardNotice();
            return;
        }

        for (Medication med : meds) {
            View medCard = createDashboardCard(med);
            contentContainer.addView(medCard);
        }
    }

    private void renderEmptyDashboardNotice() {
        LinearLayout emptyBox = new LinearLayout(this);
        emptyBox.setOrientation(LinearLayout.VERTICAL);
        emptyBox.setGravity(Gravity.CENTER);
        emptyBox.setPadding(dp(24), dp(36), dp(24), dp(36));
        emptyBox.setBackground(makeRoundedDrawable(colorCardBg, 12, colorCardBorder, 1));

        TextView tvEmpty = new TextView(this);
        tvEmpty.setText("No active medications for " + currentEye + " Eye.");
        tvEmpty.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        tvEmpty.setTypeface(Typeface.DEFAULT_BOLD);
        tvEmpty.setTextColor(colorTextPrimary);
        tvEmpty.setGravity(Gravity.CENTER);

        emptyBox.addView(tvEmpty);
        contentContainer.addView(emptyBox);
    }

    private View createDashboardCard(Medication med) {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setPadding(dp(16), dp(16), dp(16), dp(16));
        card.setBackground(makeRoundedDrawable(colorCardBg, 12, colorCardBorder, 1));

        LinearLayout.LayoutParams cardParams = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        cardParams.setMargins(0, 0, 0, dp(12));
        card.setLayoutParams(cardParams);

        // Top: Med Name & Type
        LinearLayout topRow = new LinearLayout(this);
        topRow.setOrientation(LinearLayout.HORIZONTAL);
        topRow.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvName = new TextView(this);
        tvName.setText(med.name);
        tvName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 18);
        tvName.setTypeface(Typeface.DEFAULT_BOLD);
        tvName.setTextColor(colorTextPrimary);

        TextView tvType = new TextView(this);
        tvType.setText(med.isTapering ? "TAPER" : "STANDARD");
        tvType.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
        tvType.setTypeface(Typeface.DEFAULT_BOLD);
        tvType.setTextColor(currentEye.equals("LEFT") ? colorLeftPrimary : colorRightPrimary);
        tvType.setBackground(makeRoundedDrawable(Color.argb(20, 30, 136, 229), 6, colorCardBorder, 1));
        tvType.setPadding(dp(6), dp(3), dp(6), dp(3));

        topRow.addView(tvName, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));
        topRow.addView(tvType);
        card.addView(topRow);

        // Schedule dates
        String endDate = dbHelper.getMedicationEndDate(med.id);
        TextView tvDates = new TextView(this);
        tvDates.setText("Dates: " + DateUtils.formatDateForDisplay(med.startDate) + " to " + DateUtils.formatDateForDisplay(endDate));
        tvDates.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvDates.setTextColor(colorTextSecondary);
        tvDates.setPadding(0, dp(4), 0, dp(8));
        card.addView(tvDates);

        // Phase Summary
        for (MedPhase phase : med.phases) {
            TextView tvPhase = new TextView(this);
            tvPhase.setText("• Phase " + phase.phaseNumber + ": " + phase.frequencyPerDay + "x/day (" + phase.durationDays + " days) - Times: " + phase.doseTimes);
            tvPhase.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            tvPhase.setTextColor(colorTextPrimary);
            tvPhase.setPadding(dp(4), dp(2), 0, dp(2));
            card.addView(tvPhase);
        }

        // Action Buttons (Edit Timings / Remove)
        LinearLayout actionsRow = new LinearLayout(this);
        actionsRow.setOrientation(LinearLayout.HORIZONTAL);
        actionsRow.setPadding(0, dp(12), 0, 0);

        Button btnEdit = new Button(this);
        btnEdit.setText("⏱ Edit Timings");
        btnEdit.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        btnEdit.setTextColor(colorTextPrimary);
        btnEdit.setBackground(makeRoundedDrawable(colorCardBg, 8, colorCardBorder, 1));
        btnEdit.setOnClickListener(v -> showEditTimingsDialog(med));

        Button btnDelete = new Button(this);
        btnDelete.setText("🗑 Remove");
        btnDelete.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        btnDelete.setTextColor(Color.parseColor("#E53935"));
        btnDelete.setBackground(makeRoundedDrawable(colorCardBg, 8, Color.parseColor("#EF9A9A"), 1));
        btnDelete.setOnClickListener(v -> confirmDeleteMedication(med));

        LinearLayout.LayoutParams editParams = new LinearLayout.LayoutParams(0, dp(44), 1.0f);
        editParams.setMargins(0, 0, dp(8), 0);
        LinearLayout.LayoutParams delParams = new LinearLayout.LayoutParams(0, dp(44), 1.0f);

        actionsRow.addView(btnEdit, editParams);
        actionsRow.addView(btnDelete, delParams);
        card.addView(actionsRow);

        return card;
    }

    // ==========================================
    // DIALOG: ADD MEDICATION WITH CUSTOM TAPERING
    // ==========================================
    private void showAddMedicationDialog() {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle("Add Drop for " + currentEye + " Eye");

        ScrollView scroll = new ScrollView(this);
        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(dp(20), dp(10), dp(20), dp(10));
        scroll.addView(layout);

        // Name Input
        TextView tvName = new TextView(this);
        tvName.setText("Medication Name (e.g. Prednisolone / Vigamox):");
        tvName.setTypeface(Typeface.DEFAULT_BOLD);
        layout.addView(tvName);

        EditText etName = new EditText(this);
        etName.setHint("Enter eye drop name");
        layout.addView(etName);

        // Start Date Input
        TextView tvStart = new TextView(this);
        tvStart.setText("Start Date:");
        tvStart.setTypeface(Typeface.DEFAULT_BOLD);
        tvStart.setPadding(0, dp(12), 0, dp(4));
        layout.addView(tvStart);

        Button btnStartDate = new Button(this);
        final String[] chosenStartDate = {DateUtils.getTodayDate()};
        btnStartDate.setText(chosenStartDate[0]);
        btnStartDate.setOnClickListener(v -> {
            String[] parts = chosenStartDate[0].split("-");
            int d = Integer.parseInt(parts[0]);
            int m = Integer.parseInt(parts[1]) - 1;
            int y = Integer.parseInt(parts[2]);
            new DatePickerDialog(this, (dp, year, month, day) -> {
                chosenStartDate[0] = String.format(Locale.US, "%02d-%02d-%04d", day, month + 1, year);
                btnStartDate.setText(chosenStartDate[0]);
            }, y, m, d).show();
        });
        layout.addView(btnStartDate);

        // Schedule Mode Selector (Standard vs Tapering)
        TextView tvType = new TextView(this);
        tvType.setText("Schedule Mode:");
        tvType.setTypeface(Typeface.DEFAULT_BOLD);
        tvType.setPadding(0, dp(12), 0, dp(4));
        layout.addView(tvType);

        RadioGroup rgMode = new RadioGroup(this);
        rgMode.setOrientation(LinearLayout.HORIZONTAL);
        RadioButton rbStandard = new RadioButton(this);
        rbStandard.setText("Standard Fixed");
        RadioButton rbTapering = new RadioButton(this);
        rbTapering.setText("Gradual Tapering");
        rbStandard.setChecked(true);
        rgMode.addView(rbStandard);
        rgMode.addView(rbTapering);
        layout.addView(rgMode);

        // Dynamic Configuration Container
        LinearLayout configContainer = new LinearLayout(this);
        configContainer.setOrientation(LinearLayout.VERTICAL);
        layout.addView(configContainer);

        // Helper to refresh dynamic schedule options
        Runnable updateForm = () -> {
            configContainer.removeAllViews();
            if (rbStandard.isChecked()) {
                // Standard mode inputs
                TextView tvFreq = new TextView(this);
                tvFreq.setText("Times per day (1 to 6):");
                tvFreq.setPadding(0, dp(8), 0, 0);
                configContainer.addView(tvFreq);

                EditText etFreq = new EditText(this);
                etFreq.setText("4");
                etFreq.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
                etFreq.setId(View.generateViewId());
                configContainer.addView(etFreq);

                TextView tvDur = new TextView(this);
                tvDur.setText("Total Duration (Days):");
                tvDur.setPadding(0, dp(8), 0, 0);
                configContainer.addView(tvDur);

                EditText etDur = new EditText(this);
                etDur.setText("30");
                etDur.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
                etDur.setId(View.generateViewId());
                configContainer.addView(etDur);
            } else {
                // Tapering mode inputs
                TextView tvStartFreq = new TextView(this);
                tvStartFreq.setText("Starting Frequency (e.g. 4 for 4x/day down to 1x):");
                tvStartFreq.setPadding(0, dp(8), 0, 0);
                configContainer.addView(tvStartFreq);

                EditText etStartFreq = new EditText(this);
                etStartFreq.setText("4");
                etStartFreq.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
                configContainer.addView(etStartFreq);

                TextView tvDaysPerPhase = new TextView(this);
                tvDaysPerPhase.setText("Days per Tapering Step (e.g. 7):");
                tvDaysPerPhase.setPadding(0, dp(8), 0, 0);
                configContainer.addView(tvDaysPerPhase);

                EditText etDaysPerPhase = new EditText(this);
                etDaysPerPhase.setText("7");
                etDaysPerPhase.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
                configContainer.addView(etDaysPerPhase);
            }
        };

        rgMode.setOnCheckedChangeListener((g, id) -> updateForm.run());
        updateForm.run();

        builder.setView(scroll);
        builder.setPositiveButton("Save Prescription", (dialog, which) -> {
            String name = etName.getText().toString().trim();
            if (name.isEmpty()) name = "Eye Drop";

            long medId = dbHelper.addMedication(name, currentEye, chosenStartDate[0], rbTapering.isChecked());

            if (rbStandard.isChecked()) {
                EditText etFreq = (EditText) configContainer.getChildAt(1);
                EditText etDur = (EditText) configContainer.getChildAt(3);

                int freq = 4;
                try { freq = Math.max(1, Math.min(6, Integer.parseInt(etFreq.getText().toString()))); } catch (Exception ignored) {}
                int dur = 30;
                try { dur = Math.max(1, Integer.parseInt(etDur.getText().toString())); } catch (Exception ignored) {}

                String doseTimes = DateUtils.getDefaultDoseTimesForFrequency(freq);
                dbHelper.addMedPhase(medId, 1, dur, freq, doseTimes);
            } else {
                EditText etStartFreq = (EditText) configContainer.getChildAt(1);
                EditText etDaysPerPhase = (EditText) configContainer.getChildAt(3);

                int startFreq = 4;
                try { startFreq = Math.max(1, Math.min(6, Integer.parseInt(etStartFreq.getText().toString()))); } catch (Exception ignored) {}
                int daysPerStep = 7;
                try { daysPerStep = Math.max(1, Integer.parseInt(etDaysPerPhase.getText().toString())); } catch (Exception ignored) {}

                int phaseNum = 1;
                for (int f = startFreq; f >= 1; f--) {
                    String doseTimes = DateUtils.getDefaultDoseTimesForFrequency(f);
                    dbHelper.addMedPhase(medId, phaseNum, daysPerStep, f, doseTimes);
                    phaseNum++;
                }
            }

            alarmScheduler.scheduleAllUpcomingAlarms();
            refreshUI();
            Toast.makeText(this, "Prescription saved and alarms scheduled.", Toast.LENGTH_SHORT).show();
        });

        builder.setNegativeButton("Cancel", null);
        builder.show();
    }

    // ==========================================
    // DIALOG: EDIT DOSE TIMINGS
    // ==========================================
    private void showEditTimingsDialog(Medication med) {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle("Edit Timings: " + med.name);

        ScrollView scroll = new ScrollView(this);
        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(dp(20), dp(10), dp(20), dp(10));
        scroll.addView(layout);

        List<EditText> timeInputs = new ArrayList<>();
        List<Long> phaseIds = new ArrayList<>();

        for (MedPhase phase : med.phases) {
            TextView tvPhaseLabel = new TextView(this);
            tvPhaseLabel.setText("Phase " + phase.phaseNumber + " (" + phase.frequencyPerDay + "x/day):");
            tvPhaseLabel.setTypeface(Typeface.DEFAULT_BOLD);
            tvPhaseLabel.setPadding(0, dp(8), 0, dp(4));
            layout.addView(tvPhaseLabel);

            EditText etTimes = new EditText(this);
            etTimes.setText(phase.doseTimes);
            etTimes.setHint("e.g. 08:00,14:00,20:00");
            layout.addView(etTimes);

            timeInputs.add(etTimes);
            phaseIds.add(phase.id);
        }

        builder.setView(scroll);
        builder.setPositiveButton("Update Timings", (dialog, which) -> {
            for (int i = 0; i < phaseIds.size(); i++) {
                String updatedTimes = timeInputs.get(i).getText().toString().trim();
                dbHelper.updatePhaseTimes(phaseIds.get(i), updatedTimes);
            }
            alarmScheduler.scheduleAllUpcomingAlarms();
            refreshUI();
            Toast.makeText(this, "Timings updated successfully.", Toast.LENGTH_SHORT).show();
        });

        builder.setNegativeButton("Cancel", null);
        builder.show();
    }

    // ==========================================
    // DIALOG: CONFIRM DELETE
    // ==========================================
    private void confirmDeleteMedication(Medication med) {
        new AlertDialog.Builder(this)
                .setTitle("Delete Prescription")
                .setMessage("Are you sure you want to remove " + med.name + "? All scheduled reminders for this drop will be cancelled.")
                .setPositiveButton("Delete", (dialog, which) -> {
                    dbHelper.deleteMedication(med.id);
                    alarmScheduler.scheduleAllUpcomingAlarms();
                    refreshUI();
                    Toast.makeText(this, med.name + " removed.", Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton("Cancel", null)
                .show();
    }

    private void showDatePicker() {
        String[] parts = selectedDateStr.split("-");
        int d = Integer.parseInt(parts[0]);
        int m = Integer.parseInt(parts[1]) - 1;
        int y = Integer.parseInt(parts[2]);

        new DatePickerDialog(this, (view, year, month, dayOfMonth) -> {
            selectedDateStr = String.format(Locale.US, "%02d-%02d-%04d", dayOfMonth, month + 1, year);
            refreshUI();
        }, y, m, d).show();
    }
}
EOF

echo "MainActivity.java successfully created."