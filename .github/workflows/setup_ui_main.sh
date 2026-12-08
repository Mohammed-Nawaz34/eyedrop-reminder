#!/usr/bin/env bash
set -e

echo "=== Setting up UI with Clock Pickers and Interval Selectors ==="

PACKAGE_DIR="app/src/main/java/com/example/eyedropreminder"
mkdir -p "$PACKAGE_DIR"

cat << 'EOF' > "$PACKAGE_DIR/MainActivity.java"
package com.example.eyedropreminder;

import android.app.Activity;
import android.app.AlertDialog;
import android.app.DatePickerDialog;
import android.app.TimePickerDialog;
import android.content.Context;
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
    private int currentSubTab = 0;       // 0: Schedule, 1: Medications
    private String selectedDateStr;      // dd-MM-yyyy

    // UI containers
    private LinearLayout rootLayout;
    private LinearLayout contentContainer;
    private Button btnLeftEye;
    private Button btnRightEye;
    private Button btnTabSchedule;
    private Button btnTabDashboard;
    private TextView tvDateDisplay;

    // Theme Color Palette (Auto Dark / Light)
    private int colorBg;
    private int colorCardBg;
    private int colorCardBorder;
    private int colorTextPrimary;
    private int colorTextSecondary;
    private int colorLeftEyePink;
    private int colorRightEyeGreen;
    private int colorAmberMissed;
    private int colorGreenTaken;
    private int colorGraySkipped;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        dbHelper = new DatabaseHelper(this);
        alarmScheduler = new AlarmScheduler(this);
        selectedDateStr = DateUtils.getTodayDate();

        // Immediately silence alarm when app opens
        AlarmSoundService.stopRinging(this);

        initThemeColors();
        buildBaseLayout();
        refreshUI();
    }

    @Override
    protected void onResume() {
        super.onResume();
        AlarmSoundService.stopRinging(this);
        refreshUI();
    }

    private void initThemeColors() {
        boolean isNight = (getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK)
                == Configuration.UI_MODE_NIGHT_YES;

        colorBg = isNight ? Color.parseColor("#121212") : Color.parseColor("#F8F9FA");
        colorCardBg = isNight ? Color.parseColor("#1E1E1E") : Color.WHITE;
        colorCardBorder = isNight ? Color.parseColor("#333333") : Color.parseColor("#E2E8F0");
        colorTextPrimary = isNight ? Color.parseColor("#F8FAFC") : Color.parseColor("#0F172A");
        colorTextSecondary = isNight ? Color.parseColor("#94A3B8") : Color.parseColor("#64748B");

        // Left Eye = Pink; Right Eye = Green
        colorLeftEyePink = isNight ? Color.parseColor("#EC407A") : Color.parseColor("#D81B60");
        colorRightEyeGreen = isNight ? Color.parseColor("#66BB6A") : Color.parseColor("#2E7D32");

        colorAmberMissed = isNight ? Color.parseColor("#FFB74D") : Color.parseColor("#D97706");
        colorGreenTaken = isNight ? Color.parseColor("#81C784") : Color.parseColor("#16A34A");
        colorGraySkipped = isNight ? Color.parseColor("#90A4AE") : Color.parseColor("#64748B");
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

    private int getActiveEyeColor() {
        return currentEye.equals("LEFT") ? colorLeftEyePink : colorRightEyeGreen;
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

        TextView tvTitle = new TextView(this);
        tvTitle.setText("Eye Drop Recovery");
        tvTitle.setTextSize(TypedValue.COMPLEX_UNIT_SP, 20);
        tvTitle.setTypeface(Typeface.DEFAULT_BOLD);
        tvTitle.setTextColor(colorTextPrimary);
        topBar.addView(tvTitle, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));

        rootLayout.addView(topBar);

        // 2. Eye Selector Tabs (Left Pink vs Right Green)
        LinearLayout eyeTabs = new LinearLayout(this);
        eyeTabs.setOrientation(LinearLayout.HORIZONTAL);
        eyeTabs.setPadding(dp(16), dp(4), dp(16), dp(8));

        btnLeftEye = new Button(this);
        btnLeftEye.setText("LEFT EYE (PINK)");
        btnLeftEye.setTypeface(Typeface.DEFAULT_BOLD);
        btnLeftEye.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);

        btnRightEye = new Button(this);
        btnRightEye.setText("RIGHT EYE (GREEN)");
        btnRightEye.setTypeface(Typeface.DEFAULT_BOLD);
        btnRightEye.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);

        LinearLayout.LayoutParams pL = new LinearLayout.LayoutParams(0, dp(48), 1.0f);
        pL.setMargins(0, 0, dp(6), 0);
        LinearLayout.LayoutParams pR = new LinearLayout.LayoutParams(0, dp(48), 1.0f);
        pR.setMargins(dp(6), 0, 0, 0);

        btnLeftEye.setLayoutParams(pL);
        btnRightEye.setLayoutParams(pR);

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

        // 3. Sub-View Navigation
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

        LinearLayout.LayoutParams sPL = new LinearLayout.LayoutParams(0, dp(40), 1.0f);
        sPL.setMargins(0, 0, dp(4), 0);
        LinearLayout.LayoutParams sPR = new LinearLayout.LayoutParams(0, dp(40), 1.0f);
        sPR.setMargins(dp(4), 0, 0, 0);

        btnTabSchedule.setLayoutParams(sPL);
        btnTabDashboard.setLayoutParams(sPR);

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

        // 4. Date Bar
        LinearLayout dateNavBar = new LinearLayout(this);
        dateNavBar.setOrientation(LinearLayout.HORIZONTAL);
        dateNavBar.setPadding(dp(16), dp(4), dp(16), dp(8));
        dateNavBar.setGravity(Gravity.CENTER_VERTICAL);

        Button btnPrev = new Button(this);
        btnPrev.setText("◀ Prev");
        btnPrev.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnPrev.setBackground(makeRoundedDrawable(colorCardBg, 8, colorCardBorder, 1));
        btnPrev.setTextColor(colorTextPrimary);
        btnPrev.setOnClickListener(v -> {
            selectedDateStr = DateUtils.addDaysToDate(selectedDateStr, -1);
            refreshUI();
        });

        tvDateDisplay = new TextView(this);
        tvDateDisplay.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        tvDateDisplay.setTypeface(Typeface.DEFAULT_BOLD);
        tvDateDisplay.setTextColor(colorTextPrimary);
        tvDateDisplay.setGravity(Gravity.CENTER);
        tvDateDisplay.setOnClickListener(v -> showDatePicker());

        Button btnNext = new Button(this);
        btnNext.setText("Next ▶");
        btnNext.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnNext.setBackground(makeRoundedDrawable(colorCardBg, 8, colorCardBorder, 1));
        btnNext.setTextColor(colorTextPrimary);
        btnNext.setOnClickListener(v -> {
            selectedDateStr = DateUtils.addDaysToDate(selectedDateStr, 1);
            refreshUI();
        });

        dateNavBar.addView(btnPrev, new LinearLayout.LayoutParams(dp(75), dp(36)));
        dateNavBar.addView(tvDateDisplay, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));
        dateNavBar.addView(btnNext, new LinearLayout.LayoutParams(dp(75), dp(36)));

        rootLayout.addView(dateNavBar);

        // 5. Scroll View Container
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
        int activeEyeColor = getActiveEyeColor();

        // Eye Tab Toggle
        if (currentEye.equals("LEFT")) {
            btnLeftEye.setBackground(makeRoundedDrawable(colorLeftEyePink, 10, 0, 0));
            btnLeftEye.setTextColor(Color.WHITE);
            btnRightEye.setBackground(makeRoundedDrawable(colorCardBg, 10, colorCardBorder, 1));
            btnRightEye.setTextColor(colorTextSecondary);
        } else {
            btnRightEye.setBackground(makeRoundedDrawable(colorRightEyeGreen, 10, 0, 0));
            btnRightEye.setTextColor(Color.WHITE);
            btnLeftEye.setBackground(makeRoundedDrawable(colorCardBg, 10, colorCardBorder, 1));
            btnLeftEye.setTextColor(colorTextSecondary);
        }

        // Sub Navigation Toggle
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

        // Date Display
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
    // VIEW 1: TODAY'S SCHEDULE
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
        tvSub.setText("Switch to 'MEDICATIONS' to add drops or view schedule.");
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

        int strokeColor = colorCardBorder;
        if ("TAKEN".equals(item.status)) strokeColor = colorGreenTaken;
        else if ("MISSED".equals(item.status)) strokeColor = colorAmberMissed;
        else if ("SKIPPED".equals(item.status)) strokeColor = colorGraySkipped;

        card.setBackground(makeRoundedDrawable(colorCardBg, 12, strokeColor, 2));

        // Time Banner & Status Badge
        LinearLayout headerRow = new LinearLayout(this);
        headerRow.setOrientation(LinearLayout.HORIZONTAL);
        headerRow.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvTime = new TextView(this);
        tvTime.setText(DateUtils.format24to12Hour(item.scheduledTime));
        tvTime.setTextSize(TypedValue.COMPLEX_UNIT_SP, 20);
        tvTime.setTypeface(Typeface.DEFAULT_BOLD);
        tvTime.setTextColor(colorTextPrimary);

        TextView tvStatus = new TextView(this);
        tvStatus.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        tvStatus.setTypeface(Typeface.DEFAULT_BOLD);
        tvStatus.setPadding(dp(8), dp(4), dp(8), dp(4));

        if ("TAKEN".equals(item.status)) {
            tvStatus.setText("✓ TAKEN (" + item.actionTime + ")");
            tvStatus.setTextColor(colorGreenTaken);
            tvStatus.setBackground(makeRoundedDrawable(Color.argb(30, 22, 163, 74), 6, colorGreenTaken, 1));
        } else if ("MISSED".equals(item.status)) {
            tvStatus.setText("! MISSED");
            tvStatus.setTextColor(colorAmberMissed);
            tvStatus.setBackground(makeRoundedDrawable(Color.argb(30, 217, 119, 6), 6, colorAmberMissed, 1));
        } else if ("SKIPPED".equals(item.status)) {
            tvStatus.setText("✕ SKIPPED");
            tvStatus.setTextColor(colorGraySkipped);
            tvStatus.setBackground(makeRoundedDrawable(Color.argb(30, 100, 116, 139), 6, colorGraySkipped, 1));
        } else {
            tvStatus.setText("UPCOMING");
            tvStatus.setTextColor(getActiveEyeColor());
            tvStatus.setBackground(makeRoundedDrawable(Color.argb(20, 216, 27, 96), 6, colorCardBorder, 1));
        }

        headerRow.addView(tvTime, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));
        headerRow.addView(tvStatus);
        card.addView(headerRow);

        // Drop Name
        TextView tvMedName = new TextView(this);
        tvMedName.setText(item.medName);
        tvMedName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 18);
        tvMedName.setTypeface(Typeface.DEFAULT_BOLD);
        tvMedName.setTextColor(colorTextPrimary);
        tvMedName.setPadding(0, dp(6), 0, 0);
        card.addView(tvMedName);

        // Phase & Dose Progress
        TextView tvPhaseInfo = new TextView(this);
        tvPhaseInfo.setText("Phase " + item.phaseNumber + " (" + item.frequencyPerDay + "x/day) • Dose " + item.doseIndex + " of " + item.frequencyPerDay);
        tvPhaseInfo.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvPhaseInfo.setTextColor(colorTextSecondary);
        tvPhaseInfo.setPadding(0, dp(2), 0, dp(12));
        card.addView(tvPhaseInfo);

        // Senior-friendly Action Buttons (Min Height 54dp)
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
    // VIEW 2: MEDICATION DASHBOARD
    // ==========================================
    private void renderDashboardView() {
        Button btnAdd = new Button(this);
        btnAdd.setText("+ ADD EYE DROP PRESCRIPTION");
        btnAdd.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        btnAdd.setTypeface(Typeface.DEFAULT_BOLD);
        btnAdd.setTextColor(Color.WHITE);
        btnAdd.setBackground(makeRoundedDrawable(getActiveEyeColor(), 10, 0, 0));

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

        // Header: Med Name & Mode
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
        tvType.setTextColor(getActiveEyeColor());
        tvType.setBackground(makeRoundedDrawable(Color.argb(25, 216, 27, 96), 6, colorCardBorder, 1));
        tvType.setPadding(dp(6), dp(3), dp(6), dp(3));

        topRow.addView(tvName, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));
        topRow.addView(tvType);
        card.addView(topRow);

        // Date Range
        String endDate = dbHelper.getMedicationEndDate(med.id);
        TextView tvDates = new TextView(this);
        tvDates.setText("Duration: " + DateUtils.formatDateForDisplay(med.startDate) + " to " + DateUtils.formatDateForDisplay(endDate));
        tvDates.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvDates.setTextColor(colorTextSecondary);
        tvDates.setPadding(0, dp(4), 0, dp(8));
        card.addView(tvDates);

        // Phase Breakdown & Timings
        for (MedPhase phase : med.phases) {
            String[] times = phase.doseTimes.split(",");
            StringBuilder timeStr12 = new StringBuilder();
            for (int i = 0; i < times.length; i++) {
                if (i > 0) timeStr12.append(", ");
                timeStr12.append(DateUtils.format24to12Hour(times[i].trim()));
            }

            TextView tvPhase = new TextView(this);
            tvPhase.setText("• Phase " + phase.phaseNumber + ": " + phase.frequencyPerDay + "x/day (" + phase.durationDays + " days)\n   " + timeStr12);
            tvPhase.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            tvPhase.setTextColor(colorTextPrimary);
            tvPhase.setPadding(dp(4), dp(2), 0, dp(4));
            card.addView(tvPhase);
        }

        // Actions: Edit Timings (with Clock Blocks) & Remove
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
    // DIALOG: ADD DROP WITH FULL INTERVAL & CLOCK CUSTOMIZATION
    // ==========================================
    private void showAddMedicationDialog() {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle("Add Drop for " + currentEye + " Eye");

        ScrollView scroll = new ScrollView(this);
        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(dp(20), dp(10), dp(20), dp(10));
        scroll.addView(layout);

        // 1. Name Input
        TextView tvName = new TextView(this);
        tvName.setText("Medication Name (e.g. Moxifloxacin / Pred Forte):");
        tvName.setTypeface(Typeface.DEFAULT_BOLD);
        layout.addView(tvName);

        EditText etName = new EditText(this);
        etName.setHint("Enter drop name");
        layout.addView(etName);

        // 2. Start Date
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

        // 3. Mode Toggle (Standard vs Gradual Tapering) - Fixed Unique IDs
        TextView tvType = new TextView(this);
        tvType.setText("Schedule Mode:");
        tvType.setTypeface(Typeface.DEFAULT_BOLD);
        tvType.setPadding(0, dp(12), 0, dp(4));
        layout.addView(tvType);

        RadioGroup rgMode = new RadioGroup(this);
        rgMode.setOrientation(LinearLayout.HORIZONTAL);

        RadioButton rbStandard = new RadioButton(this);
        rbStandard.setId(View.generateViewId());
        rbStandard.setText("Standard Fixed");

        RadioButton rbTapering = new RadioButton(this);
        rbTapering.setId(View.generateViewId());
        rbTapering.setText("Gradual Tapering");

        rgMode.addView(rbStandard);
        rgMode.addView(rbTapering);
        layout.addView(rgMode);

        // Dynamic Configuration Container
        LinearLayout configContainer = new LinearLayout(this);
        configContainer.setOrientation(LinearLayout.VERTICAL);
        layout.addView(configContainer);

        // State holder for generated or manual times
        final String[] firstDoseTime = {"08:00"};
        final int[] intervalHours = {4};
        final List<String> manualDosesList = new ArrayList<>();

        // Helper to refresh dynamic view based on selected mode
        Runnable renderForm = () -> {
            configContainer.removeAllViews();
            manualDosesList.clear();

            if (rgMode.getCheckedRadioButtonId() == rbStandard.getId()) {
                // ==================== STANDARD FIXED MODE ====================
                TextView tvFreq = new TextView(this);
                tvFreq.setText("Times per day (1 to 6):");
                tvFreq.setTypeface(Typeface.DEFAULT_BOLD);
                tvFreq.setPadding(0, dp(8), 0, dp(2));
                configContainer.addView(tvFreq);

                EditText etFreq = new EditText(this);
                etFreq.setText("4");
                etFreq.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
                configContainer.addView(etFreq);

                TextView tvDur = new TextView(this);
                tvDur.setText("Total Duration (Days):");
                tvDur.setTypeface(Typeface.DEFAULT_BOLD);
                tvDur.setPadding(0, dp(8), 0, dp(2));
                configContainer.addView(tvDur);

                EditText etDur = new EditText(this);
                etDur.setText("30");
                etDur.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
                configContainer.addView(etDur);

                // Timing Method: Clock Interval vs Manual Clock Blocks
                TextView tvTimingTitle = new TextView(this);
                tvTimingTitle.setText("Timing Setup Method:");
                tvTimingTitle.setTypeface(Typeface.DEFAULT_BOLD);
                tvTimingTitle.setPadding(0, dp(12), 0, dp(4));
                configContainer.addView(tvTimingTitle);

                RadioGroup rgTiming = new RadioGroup(this);
                rgTiming.setOrientation(LinearLayout.HORIZONTAL);
                RadioButton rbClockInterval = new RadioButton(this);
                rbClockInterval.setId(View.generateViewId());
                rbClockInterval.setText("Clock + Interval");
                RadioButton rbManualBlocks = new RadioButton(this);
                rbManualBlocks.setId(View.generateViewId());
                rbManualBlocks.setText("Manual Dose Blocks");
                rgTiming.addView(rbClockInterval);
                rgTiming.addView(rbManualBlocks);
                configContainer.addView(rgTiming);

                LinearLayout timingDetailsContainer = new LinearLayout(this);
                timingDetailsContainer.setOrientation(LinearLayout.VERTICAL);
                configContainer.addView(timingDetailsContainer);

                // Helper to render interval vs manual clock blocks
                Runnable renderTimingDetails = () -> {
                    timingDetailsContainer.removeAllViews();
                    int freq = 4;
                    try { freq = Math.max(1, Math.min(6, Integer.parseInt(etFreq.getText().toString()))); } catch (Exception ignored) {}

                    if (rgTiming.getCheckedRadioButtonId() == rbClockInterval.getId()) {
                        // Clock Picker for First Dose
                        TextView tvStartDose = new TextView(this);
                        tvStartDose.setText("First Dose Time (Tap to Pick Clock Time):");
                        tvStartDose.setPadding(0, dp(6), 0, dp(2));
                        timingDetailsContainer.addView(tvStartDose);

                        Button btnFirstDose = new Button(this);
                        btnFirstDose.setText("🕒 First Dose: " + DateUtils.format24to12Hour(firstDoseTime[0]));
                        btnFirstDose.setOnClickListener(v -> {
                            String[] hm = firstDoseTime[0].split(":");
                            int h = Integer.parseInt(hm[0]);
                            int m = Integer.parseInt(hm[1]);
                            new TimePickerDialog(this, (tp, hour, minute) -> {
                                firstDoseTime[0] = String.format(Locale.US, "%02d:%02d", hour, minute);
                                btnFirstDose.setText("🕒 First Dose: " + DateUtils.format24to12Hour(firstDoseTime[0]));
                            }, h, m, false).show();
                        });
                        timingDetailsContainer.addView(btnFirstDose);

                        // Preset Intervals + Manual Interval
                        TextView tvInterval = new TextView(this);
                        tvInterval.setText("Interval Between Doses:");
                        tvInterval.setPadding(0, dp(8), 0, dp(2));
                        timingDetailsContainer.addView(tvInterval);

                        RadioGroup rgIntervals = new RadioGroup(this);
                        rgIntervals.setOrientation(LinearLayout.HORIZONTAL);
                        int[] presetHours = {1, 2, 3, 4, 6};
                        for (int hours : presetHours) {
                            RadioButton rb = new RadioButton(this);
                            rb.setId(View.generateViewId());
                            rb.setText(hours + "h");
                            if (hours == intervalHours[0]) rb.setChecked(true);
                            rb.setOnClickListener(v -> intervalHours[0] = hours);
                            rgIntervals.addView(rb);
                        }
                        timingDetailsContainer.addView(rgIntervals);

                        // Manual Interval Hours option
                        TextView tvManualHours = new TextView(this);
                        tvManualHours.setText("Or Custom Interval (Hours):");
                        tvManualHours.setPadding(0, dp(6), 0, 0);
                        timingDetailsContainer.addView(tvManualHours);

                        EditText etManualInt = new EditText(this);
                        etManualInt.setHint("e.g. 2, 3, 5");
                        etManualInt.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
                        etManualInt.setOnFocusChangeListener((v, hasFocus) -> {
                            try { intervalHours[0] = Math.max(1, Integer.parseInt(etManualInt.getText().toString())); } catch (Exception ignored) {}
                        });
                        timingDetailsContainer.addView(etManualInt);

                    } else {
                        // Manual Clock Blocks for each dose
                        TextView tvManualHeader = new TextView(this);
                        tvManualHeader.setText("Tap Each Block to Set Time via Clock:");
                        tvManualHeader.setTypeface(Typeface.DEFAULT_BOLD);
                        tvManualHeader.setPadding(0, dp(6), 0, dp(4));
                        timingDetailsContainer.addView(tvManualHeader);

                        String[] defaultTimes = DateUtils.getDefaultDoseTimesForFrequency(freq).split(",");
                        manualDosesList.clear();

                        for (int i = 0; i < freq; i++) {
                            final int index = i;
                            String initTime = (i < defaultTimes.length) ? defaultTimes[i].trim() : "08:00";
                            manualDosesList.add(initTime);

                            LinearLayout doseBlock = new LinearLayout(this);
                            doseBlock.setOrientation(LinearLayout.HORIZONTAL);
                            doseBlock.setGravity(Gravity.CENTER_VERTICAL);
                            doseBlock.setPadding(dp(12), dp(8), dp(12), dp(8));
                            doseBlock.setBackground(makeRoundedDrawable(colorCardBg, 8, colorCardBorder, 1));
                            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
                            lp.setMargins(0, 0, 0, dp(6));
                            doseBlock.setLayoutParams(lp);

                            TextView tvDoseNum = new TextView(this);
                            tvDoseNum.setText("Dose " + (i + 1) + ":");
                            tvDoseNum.setTypeface(Typeface.DEFAULT_BOLD);
                            tvDoseNum.setLayoutParams(new LinearLayout.LayoutParams(dp(80), ViewGroup.LayoutParams.WRAP_CONTENT));

                            Button btnClock = new Button(this);
                            btnClock.setText("🕒 " + DateUtils.format24to12Hour(initTime));
                            btnClock.setOnClickListener(v -> {
                                String[] hm = manualDosesList.get(index).split(":");
                                int h = Integer.parseInt(hm[0]);
                                int m = Integer.parseInt(hm[1]);
                                new TimePickerDialog(this, (tp, hour, minute) -> {
                                    String chosen = String.format(Locale.US, "%02d:%02d", hour, minute);
                                    manualDosesList.set(index, chosen);
                                    btnClock.setText("🕒 " + DateUtils.format24to12Hour(chosen));
                                }, h, m, false).show();
                            });

                            doseBlock.addView(tvDoseNum);
                            doseBlock.addView(btnClock, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));
                            timingDetailsContainer.addView(doseBlock);
                        }
                    }
                };

                rgTiming.setOnCheckedChangeListener((g, id) -> renderTimingDetails.run());
                rbClockInterval.setChecked(true);

            } else {
                // ==================== GRADUAL TAPERING MODE ====================
                TextView tvStartFreq = new TextView(this);
                tvStartFreq.setText("Starting Frequency (e.g. 6x, 5x, 4x down to 1x):");
                tvStartFreq.setTypeface(Typeface.DEFAULT_BOLD);
                tvStartFreq.setPadding(0, dp(8), 0, dp(2));
                configContainer.addView(tvStartFreq);

                EditText etStartFreq = new EditText(this);
                etStartFreq.setText("4");
                etStartFreq.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
                configContainer.addView(etStartFreq);

                TextView tvDays = new TextView(this);
                tvDays.setText("Days per Tapering Step (e.g. 7):");
                tvDays.setTypeface(Typeface.DEFAULT_BOLD);
                tvDays.setPadding(0, dp(8), 0, dp(2));
                configContainer.addView(tvDays);

                EditText etDays = new EditText(this);
                etDays.setText("7");
                etDays.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
                configContainer.addView(etDays);

                TextView tvTaperInfo = new TextView(this);
                tvTaperInfo.setText("ℹ️ Note: Each tapering phase will start with balanced waking hours. You can customize any phase's times via 'Edit Timings' with Clock blocks at any time.");
                tvTaperInfo.setTextColor(colorTextSecondary);
                tvTaperInfo.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
                tvTaperInfo.setPadding(0, dp(6), 0, dp(4));
                configContainer.addView(tvTaperInfo);
            }
        };

        rgMode.setOnCheckedChangeListener((group, checkedId) -> renderForm.run());
        rbStandard.setChecked(true);

        builder.setView(scroll);
        builder.setPositiveButton("Save Prescription", (dialog, which) -> {
            String name = etName.getText().toString().trim();
            if (name.isEmpty()) name = "Eye Drop";

            boolean isTapering = (rgMode.getCheckedRadioButtonId() == rbTapering.getId());
            long medId = dbHelper.addMedication(name, currentEye, chosenStartDate[0], isTapering);

            if (!isTapering) {
                EditText etFreq = (EditText) configContainer.getChildAt(1);
                EditText etDur = (EditText) configContainer.getChildAt(3);

                int freq = 4;
                try { freq = Math.max(1, Math.min(6, Integer.parseInt(etFreq.getText().toString()))); } catch (Exception ignored) {}
                int dur = 30;
                try { dur = Math.max(1, Integer.parseInt(etDur.getText().toString())); } catch (Exception ignored) {}

                String finalTimes;
                RadioGroup rgTiming = (RadioGroup) configContainer.getChildAt(5);
                if (rgTiming.getCheckedRadioButtonId() == rgTiming.getChildAt(1).getId() && !manualDosesList.isEmpty()) {
                    // Manual blocks selected
                    StringBuilder sb = new StringBuilder();
                    for (int i = 0; i < manualDosesList.size(); i++) {
                        if (i > 0) sb.append(",");
                        sb.append(manualDosesList.get(i));
                    }
                    finalTimes = sb.toString();
                } else {
                    // Clock + Interval selected
                    finalTimes = DateUtils.generateIntervalDoseTimes(firstDoseTime[0], freq, intervalHours[0]);
                }

                dbHelper.addMedPhase(medId, 1, dur, freq, finalTimes);
            } else {
                EditText etStartFreq = (EditText) configContainer.getChildAt(1);
                EditText etDays = (EditText) configContainer.getChildAt(3);

                int startFreq = 4;
                try { startFreq = Math.max(1, Math.min(6, Integer.parseInt(etStartFreq.getText().toString()))); } catch (Exception ignored) {}
                int daysPerStep = 7;
                try { daysPerStep = Math.max(1, Integer.parseInt(etDays.getText().toString())); } catch (Exception ignored) {}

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
    // DIALOG: EDIT TIMINGS WITH CLOCK BLOCKS (NO TEXT BOXES)
    // ==========================================
    private void showEditTimingsDialog(Medication med) {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle("Edit Timings: " + med.name);

        ScrollView scroll = new ScrollView(this);
        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(dp(20), dp(10), dp(20), dp(10));
        scroll.addView(layout);

        // Map of phase ID to list of its times
        Map<Long, List<String>> phaseTimesMap = new HashMap<>();

        for (MedPhase phase : med.phases) {
            TextView tvPhaseHeader = new TextView(this);
            tvPhaseHeader.setText("Phase " + phase.phaseNumber + " (" + phase.frequencyPerDay + " doses/day - " + phase.durationDays + " days)");
            tvPhaseHeader.setTypeface(Typeface.DEFAULT_BOLD);
            tvPhaseHeader.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            tvPhaseHeader.setTextColor(getActiveEyeColor());
            tvPhaseHeader.setPadding(0, dp(12), 0, dp(6));
            layout.addView(tvPhaseHeader);

            String[] rawTimes = phase.doseTimes.split(",");
            List<String> timesList = new ArrayList<>();
            for (String t : rawTimes) {
                timesList.add(t.trim());
            }
            phaseTimesMap.put(phase.id, timesList);

            for (int i = 0; i < timesList.size(); i++) {
                final int doseIdx = i;
                final long phaseId = phase.id;

                LinearLayout doseBlock = new LinearLayout(this);
                doseBlock.setOrientation(LinearLayout.HORIZONTAL);
                doseBlock.setGravity(Gravity.CENTER_VERTICAL);
                doseBlock.setPadding(dp(12), dp(8), dp(12), dp(8));
                doseBlock.setBackground(makeRoundedDrawable(colorCardBg, 8, colorCardBorder, 1));
                LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
                lp.setMargins(0, 0, 0, dp(6));
                doseBlock.setLayoutParams(lp);

                TextView tvDoseLabel = new TextView(this);
                tvDoseLabel.setText("Dose " + (doseIdx + 1) + ":");
                tvDoseLabel.setTypeface(Typeface.DEFAULT_BOLD);
                tvDoseLabel.setLayoutParams(new LinearLayout.LayoutParams(dp(75), ViewGroup.LayoutParams.WRAP_CONTENT));

                Button btnClockBlock = new Button(this);
                btnClockBlock.setText("🕒 " + DateUtils.format24to12Hour(timesList.get(doseIdx)));
                btnClockBlock.setOnClickListener(v -> {
                    String[] hm = phaseTimesMap.get(phaseId).get(doseIdx).split(":");
                    int h = Integer.parseInt(hm[0]);
                    int m = Integer.parseInt(hm[1]);

                    new TimePickerDialog(this, (view, hour, minute) -> {
                        String newTime = String.format(Locale.US, "%02d:%02d", hour, minute);
                        phaseTimesMap.get(phaseId).set(doseIdx, newTime);
                        btnClockBlock.setText("🕒 " + DateUtils.format24to12Hour(newTime));
                    }, h, m, false).show();
                });

                doseBlock.addView(tvDoseLabel);
                doseBlock.addView(btnClockBlock, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));
                layout.addView(doseBlock);
            }
        }

        builder.setView(scroll);
        builder.setPositiveButton("Save Timings", (dialog, which) -> {
            for (Map.Entry<Long, List<String>> entry : phaseTimesMap.entrySet()) {
                StringBuilder sb = new StringBuilder();
                List<String> list = entry.getValue();
                for (int i = 0; i < list.size(); i++) {
                    if (i > 0) sb.append(",");
                    sb.append(list.get(i));
                }
                dbHelper.updatePhaseTimes(entry.getKey(), sb.toString());
            }

            alarmScheduler.scheduleAllUpcomingAlarms();
            refreshUI();
            Toast.makeText(this, "Dose timings updated with clock selections.", Toast.LENGTH_SHORT).show();
        });

        builder.setNegativeButton("Cancel", null);
        builder.show();
    }

    // ==========================================
    // CONFIRM DELETE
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

echo "MainActivity.java updated successfully."