#!/bin/bash
set -e

echo "=== Generating Adaptive MainActivity UI (Dark Mode & Light Mode System Theme) ==="

SRC_DIR="app/src/main/java/com/example/eyedropreminder"
mkdir -p "$SRC_DIR"

cat << 'EOF' > "$SRC_DIR/MainActivity.java"
package com.example.eyedropreminder;

import android.app.AlertDialog;
import android.app.DatePickerDialog;
import android.app.TimePickerDialog;
import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;
import android.content.IntentFilter;
import android.content.res.ColorStateList;
import android.content.res.Configuration;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Build;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.EditText;
import android.widget.HorizontalScrollView;
import android.widget.LinearLayout;
import android.widget.RadioButton;
import android.widget.RadioGroup;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;
import androidx.appcompat.app.AppCompatActivity;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.List;
import java.util.Locale;

public class MainActivity extends AppCompatActivity {

    private String currentEye = "LEFT"; // "LEFT" (Blue) or "RIGHT" (Green)
    private int currentSubView = 0; // 0 = Today's Schedule, 1 = Medication Dashboard
    private String selectedDateStr;

    private Button btnLeftEye, btnRightEye;
    private Button btnSubToday, btnSubDashboard;
    private LinearLayout dateNavLayout, contentContainer;
    private TextView tvDateDisplay;
    private Button btnAddDrop;
    private DatabaseHelper dbHelper;

    // Adaptive Theme Palette (System Dark / Light Mode)
    private boolean isDark;
    private int cScreenBg, cCardBg, cCardBorder, cTextPrimary, cTextSecondary, cNavBg, cBtnInactiveBg, cBtnInactiveText;

    private BroadcastReceiver refreshReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            refreshView();
        }
    };

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

        initThemeColors();
        dbHelper = DatabaseHelper.getInstance(this);
        selectedDateStr = DateUtils.getTodayDateString();

        buildRootView();
        setupTopTabs();
        setupSubTabs();

        AlarmScheduler.rescheduleAllAlarms(this);

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(refreshReceiver, new IntentFilter("com.example.eyedropreminder.REFRESH_SCHEDULE"), Context.RECEIVER_NOT_EXPORTED);
        } else {
            registerReceiver(refreshReceiver, new IntentFilter("com.example.eyedropreminder.REFRESH_SCHEDULE"));
        }

        updateTabColors();
        refreshView();
    }

    private void initThemeColors() {
        int nightMode = getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK;
        isDark = (nightMode == Configuration.UI_MODE_NIGHT_YES);

        cScreenBg = isDark ? Color.parseColor("#121212") : Color.parseColor("#F5F5F5");
        cCardBg = isDark ? Color.parseColor("#1E1E1E") : Color.parseColor("#FFFFFF");
        cCardBorder = isDark ? Color.parseColor("#2E2E2E") : Color.parseColor("#E0E0E0");
        cTextPrimary = isDark ? Color.parseColor("#F5F5F5") : Color.parseColor("#212121");
        cTextSecondary = isDark ? Color.parseColor("#B0BEC5") : Color.parseColor("#616161");
        cNavBg = isDark ? Color.parseColor("#263238") : Color.parseColor("#ECEFF1");
        cBtnInactiveBg = isDark ? Color.parseColor("#2C2C2C") : Color.parseColor("#E0E0E0");
        cBtnInactiveText = isDark ? Color.parseColor("#B0B0B0") : Color.parseColor("#424242");
    }

    @Override
    protected void onDestroy() {
        try {
            unregisterReceiver(refreshReceiver);
        } catch (Exception e) {}
        super.onDestroy();
    }

    private void buildRootView() {
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setLayoutParams(new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));
        root.setBackgroundColor(cScreenBg);

        // Top Eye Tabs
        LinearLayout topTabs = new LinearLayout(this);
        topTabs.setOrientation(LinearLayout.HORIZONTAL);
        topTabs.setPadding(16, 16, 16, 8);
        topTabs.setLayoutParams(new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        btnLeftEye = new Button(this);
        btnLeftEye.setText("LEFT EYE (BLUE)");
        btnLeftEye.setTextSize(14f);
        btnLeftEye.setTypeface(Typeface.DEFAULT_BOLD);
        LinearLayout.LayoutParams lpLeft = new LinearLayout.LayoutParams(0, 130, 1f);
        lpLeft.setMargins(0, 0, 8, 0);
        btnLeftEye.setLayoutParams(lpLeft);
        topTabs.addView(btnLeftEye);

        btnRightEye = new Button(this);
        btnRightEye.setText("RIGHT EYE (GREEN)");
        btnRightEye.setTextSize(14f);
        btnRightEye.setTypeface(Typeface.DEFAULT_BOLD);
        LinearLayout.LayoutParams lpRight = new LinearLayout.LayoutParams(0, 130, 1f);
        lpRight.setMargins(8, 0, 0, 0);
        btnRightEye.setLayoutParams(lpRight);
        topTabs.addView(btnRightEye);
        root.addView(topTabs);

        // Sub Tabs
        LinearLayout subTabs = new LinearLayout(this);
        subTabs.setOrientation(LinearLayout.HORIZONTAL);
        subTabs.setPadding(16, 0, 16, 8);
        subTabs.setLayoutParams(new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        btnSubToday = new Button(this);
        btnSubToday.setText("TODAY'S SCHEDULE");
        btnSubToday.setTextSize(13f);
        btnSubToday.setTypeface(Typeface.DEFAULT_BOLD);
        LinearLayout.LayoutParams lpSub1 = new LinearLayout.LayoutParams(0, 110, 1f);
        lpSub1.setMargins(0, 0, 6, 0);
        btnSubToday.setLayoutParams(lpSub1);
        subTabs.addView(btnSubToday);

        btnSubDashboard = new Button(this);
        btnSubDashboard.setText("MEDICATION DASHBOARD");
        btnSubDashboard.setTextSize(13f);
        btnSubDashboard.setTypeface(Typeface.DEFAULT_BOLD);
        LinearLayout.LayoutParams lpSub2 = new LinearLayout.LayoutParams(0, 110, 1f);
        lpSub2.setMargins(6, 0, 0, 0);
        btnSubDashboard.setLayoutParams(lpSub2);
        subTabs.addView(btnSubDashboard);
        root.addView(subTabs);

        // Date Navigation Row
        dateNavLayout = new LinearLayout(this);
        dateNavLayout.setOrientation(LinearLayout.HORIZONTAL);
        dateNavLayout.setGravity(Gravity.CENTER_VERTICAL);
        dateNavLayout.setPadding(16, 4, 16, 8);
        dateNavLayout.setLayoutParams(new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        Button btnPrevDate = new Button(this);
        btnPrevDate.setText("<");
        btnPrevDate.setTextSize(18f);
        btnPrevDate.setTypeface(Typeface.DEFAULT_BOLD);
        btnPrevDate.setBackgroundTintList(ColorStateList.valueOf(cBtnInactiveBg));
        btnPrevDate.setTextColor(cTextPrimary);
        LinearLayout.LayoutParams lpPrev = new LinearLayout.LayoutParams(120, 100);
        btnPrevDate.setLayoutParams(lpPrev);
        btnPrevDate.setOnClickListener(v -> {
            selectedDateStr = DateUtils.addDaysToDate(selectedDateStr, -1);
            refreshView();
        });
        dateNavLayout.addView(btnPrevDate);

        tvDateDisplay = new TextView(this);
        tvDateDisplay.setTextSize(16f);
        tvDateDisplay.setTypeface(Typeface.DEFAULT_BOLD);
        tvDateDisplay.setGravity(Gravity.CENTER);
        tvDateDisplay.setTextColor(cTextPrimary);
        tvDateDisplay.setBackgroundColor(cNavBg);
        tvDateDisplay.setPadding(12, 16, 12, 16);
        LinearLayout.LayoutParams lpDate = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
        lpDate.setMargins(8, 0, 8, 0);
        tvDateDisplay.setLayoutParams(lpDate);
        tvDateDisplay.setOnClickListener(v -> showDatePicker());
        dateNavLayout.addView(tvDateDisplay);

        Button btnNextDate = new Button(this);
        btnNextDate.setText(">");
        btnNextDate.setTextSize(18f);
        btnNextDate.setTypeface(Typeface.DEFAULT_BOLD);
        btnNextDate.setBackgroundTintList(ColorStateList.valueOf(cBtnInactiveBg));
        btnNextDate.setTextColor(cTextPrimary);
        LinearLayout.LayoutParams lpNext = new LinearLayout.LayoutParams(120, 100);
        btnNextDate.setLayoutParams(lpNext);
        btnNextDate.setOnClickListener(v -> {
            selectedDateStr = DateUtils.addDaysToDate(selectedDateStr, 1);
            refreshView();
        });
        dateNavLayout.addView(btnNextDate);
        root.addView(dateNavLayout);

        // Scroll Container
        ScrollView scrollView = new ScrollView(this);
        LinearLayout.LayoutParams lpScroll = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f);
        scrollView.setLayoutParams(lpScroll);

        contentContainer = new LinearLayout(this);
        contentContainer.setOrientation(LinearLayout.VERTICAL);
        contentContainer.setPadding(16, 12, 16, 12);
        contentContainer.setLayoutParams(new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));
        scrollView.addView(contentContainer);
        root.addView(scrollView);

        // Add Drop Button (130px height)
        btnAddDrop = new Button(this);
        btnAddDrop.setText("+ ADD EYE DROP");
        btnAddDrop.setTextSize(15f);
        btnAddDrop.setTypeface(Typeface.DEFAULT_BOLD);
        btnAddDrop.setTextColor(Color.WHITE);
        btnAddDrop.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#1565C0")));
        LinearLayout.LayoutParams lpAdd = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, 130);
        lpAdd.setMargins(16, 8, 16, 16);
        btnAddDrop.setLayoutParams(lpAdd);
        btnAddDrop.setOnClickListener(v -> showAddEyeDropDialog());
        root.addView(btnAddDrop);

        setContentView(root);
    }

    private void setupTopTabs() {
        btnLeftEye.setOnClickListener(v -> {
            currentEye = "LEFT";
            updateTabColors();
            refreshView();
        });

        btnRightEye.setOnClickListener(v -> {
            currentEye = "RIGHT";
            updateTabColors();
            refreshView();
        });
    }

    private void setupSubTabs() {
        btnSubToday.setOnClickListener(v -> {
            currentSubView = 0;
            updateTabColors();
            refreshView();
        });

        btnSubDashboard.setOnClickListener(v -> {
            currentSubView = 1;
            updateTabColors();
            refreshView();
        });
    }

    private void showDatePicker() {
        try {
            SimpleDateFormat sdf = new SimpleDateFormat(DateUtils.DATE_FORMAT, Locale.US);
            Calendar c = Calendar.getInstance();
            c.setTime(sdf.parse(selectedDateStr));

            DatePickerDialog dpd = new DatePickerDialog(this, (view, year, month, dayOfMonth) -> {
                Calendar chosen = Calendar.getInstance();
                chosen.set(year, month, dayOfMonth);
                selectedDateStr = sdf.format(chosen.getTime());
                refreshView();
            }, c.get(Calendar.YEAR), c.get(Calendar.MONTH), c.get(Calendar.DAY_OF_MONTH));
            dpd.show();
        } catch (Exception e) {}
    }

    private void updateTabColors() {
        int primaryEyeColor = "LEFT".equals(currentEye) ? Color.parseColor("#1976D2") : Color.parseColor("#2E7D32");

        if ("LEFT".equals(currentEye)) {
            btnLeftEye.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#1976D2")));
            btnLeftEye.setTextColor(Color.WHITE);
            btnRightEye.setBackgroundTintList(ColorStateList.valueOf(cBtnInactiveBg));
            btnRightEye.setTextColor(cBtnInactiveText);
        } else {
            btnRightEye.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#2E7D32")));
            btnRightEye.setTextColor(Color.WHITE);
            btnLeftEye.setBackgroundTintList(ColorStateList.valueOf(cBtnInactiveBg));
            btnLeftEye.setTextColor(cBtnInactiveText);
        }

        if (currentSubView == 0) {
            btnSubToday.setBackgroundTintList(ColorStateList.valueOf(primaryEyeColor));
            btnSubToday.setTextColor(Color.WHITE);
            btnSubDashboard.setBackgroundTintList(ColorStateList.valueOf(cBtnInactiveBg));
            btnSubDashboard.setTextColor(cBtnInactiveText);
            dateNavLayout.setVisibility(View.VISIBLE);
        } else {
            btnSubDashboard.setBackgroundTintList(ColorStateList.valueOf(primaryEyeColor));
            btnSubDashboard.setTextColor(Color.WHITE);
            btnSubToday.setBackgroundTintList(ColorStateList.valueOf(cBtnInactiveBg));
            btnSubToday.setTextColor(cBtnInactiveText);
            dateNavLayout.setVisibility(View.GONE);
        }

        btnAddDrop.setBackgroundTintList(ColorStateList.valueOf(primaryEyeColor));
    }

    private void refreshView() {
        tvDateDisplay.setText(DateUtils.formatDisplayDate(selectedDateStr));
        contentContainer.removeAllViews();

        if (currentSubView == 0) {
            renderTodaySchedule();
        } else {
            renderMedicationDashboard();
        }
    }

    private void renderTodaySchedule() {
        List<DailyReminderItem> items = dbHelper.getScheduleForDate(currentEye, selectedDateStr);

        if (items.isEmpty()) {
            TextView tvEmpty = new TextView(this);
            tvEmpty.setText("No eye drops scheduled for this date.\n\nTap '+ ADD EYE DROP' below to configure your schedule.");
            tvEmpty.setTextSize(16f);
            tvEmpty.setGravity(Gravity.CENTER);
            tvEmpty.setTextColor(cTextSecondary);
            tvEmpty.setPadding(32, 80, 32, 32);
            contentContainer.addView(tvEmpty);
            return;
        }

        for (DailyReminderItem item : items) {
            contentContainer.addView(createDailyCard(item));
        }
    }

    private View createDailyCard(DailyReminderItem item) {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setPadding(24, 24, 24, 24);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.setMargins(0, 0, 0, 20);
        card.setLayoutParams(lp);

        GradientDrawable bg = new GradientDrawable();
        bg.setColor(cCardBg);
        bg.setCornerRadius(16f);
        bg.setStroke(2, cCardBorder);
        card.setBackground(bg);

        LinearLayout header = new LinearLayout(this);
        header.setOrientation(LinearLayout.HORIZONTAL);
        header.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvTime = new TextView(this);
        tvTime.setText(DateUtils.formatTo12Hour(item.scheduledTime24));
        tvTime.setTextSize(18f);
        tvTime.setTypeface(Typeface.DEFAULT_BOLD);
        tvTime.setTextColor(cTextPrimary);
        LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f);
        tvTime.setLayoutParams(tlp);
        header.addView(tvTime);

        TextView tvBadge = new TextView(this);
        tvBadge.setTextSize(12f);
        tvBadge.setTypeface(Typeface.DEFAULT_BOLD);
        tvBadge.setPadding(16, 6, 16, 6);

        GradientDrawable badgeBg = new GradientDrawable();
        badgeBg.setCornerRadius(8f);

        if ("TAKEN".equals(item.status)) {
            tvBadge.setText("✓ TAKEN");
            tvBadge.setTextColor(Color.parseColor("#4CAF50"));
            badgeBg.setColor(isDark ? Color.parseColor("#1B5E20") : Color.parseColor("#E8F5E9"));
        } else if ("SKIPPED".equals(item.status)) {
            tvBadge.setText("✕ SKIPPED");
            tvBadge.setTextColor(Color.parseColor("#EF5350"));
            badgeBg.setColor(isDark ? Color.parseColor("#B71C1C") : Color.parseColor("#FFEBEE"));
        } else {
            tvBadge.setText("UPCOMING");
            tvBadge.setTextColor(Color.parseColor("#42A5F5"));
            badgeBg.setColor(isDark ? Color.parseColor("#0D47A1") : Color.parseColor("#E3F2FD"));
        }
        tvBadge.setBackground(badgeBg);
        header.addView(tvBadge);
        card.addView(header);

        TextView tvMed = new TextView(this);
        tvMed.setText(item.medicationName);
        tvMed.setTextSize(18f);
        tvMed.setTypeface(Typeface.DEFAULT_BOLD);
        tvMed.setTextColor("LEFT".equals(currentEye) ? Color.parseColor("#42A5F5") : Color.parseColor("#66BB6A"));
        tvMed.setPadding(0, 8, 0, 4);
        card.addView(tvMed);

        TextView tvPhase = new TextView(this);
        tvPhase.setText(item.phaseName);
        tvPhase.setTextSize(13f);
        tvPhase.setTextColor(cTextSecondary);
        tvPhase.setPadding(0, 0, 0, 16);
        card.addView(tvPhase);

        LinearLayout actions = new LinearLayout(this);
        actions.setOrientation(LinearLayout.HORIZONTAL);

        Button btnTaken = new Button(this);
        btnTaken.setText("✓ MARK TAKEN");
        btnTaken.setTextSize(14f);
        btnTaken.setTypeface(Typeface.DEFAULT_BOLD);
        btnTaken.setTextColor(Color.WHITE);
        btnTaken.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#2E7D32")));
        LinearLayout.LayoutParams blp1 = new LinearLayout.LayoutParams(0, 130, 1f);
        blp1.setMargins(0, 0, 8, 0);
        btnTaken.setLayoutParams(blp1);

        btnTaken.setOnClickListener(v -> {
            dbHelper.setDoseStatus(item.medicationId, item.scheduledDate, item.scheduledTime24, "TAKEN");
            AlarmScheduler.cancelAlarmForDose(MainActivity.this, item.medicationId, item.scheduledTime24);
            refreshView();
        });
        actions.addView(btnTaken);

        Button btnSkip = new Button(this);
        btnSkip.setText("✕ SKIP");
        btnSkip.setTextSize(14f);
        btnSkip.setTypeface(Typeface.DEFAULT_BOLD);
        btnSkip.setTextColor(Color.WHITE);
        btnSkip.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#C62828")));
        LinearLayout.LayoutParams blp2 = new LinearLayout.LayoutParams(0, 130, 1f);
        blp2.setMargins(8, 0, 0, 0);
        btnSkip.setLayoutParams(blp2);

        btnSkip.setOnClickListener(v -> {
            dbHelper.setDoseStatus(item.medicationId, item.scheduledDate, item.scheduledTime24, "SKIPPED");
            AlarmScheduler.cancelAlarmForDose(MainActivity.this, item.medicationId, item.scheduledTime24);
            refreshView();
        });
        actions.addView(btnSkip);

        card.addView(actions);
        return card;
    }

    private void renderMedicationDashboard() {
        List<Medication> meds = dbHelper.getActiveMedicationsForEye(currentEye);

        if (meds.isEmpty()) {
            TextView tvEmpty = new TextView(this);
            tvEmpty.setText("No active medications for " + currentEye + " Eye.\n\nTap '+ ADD EYE DROP' below to configure bottles.");
            tvEmpty.setTextSize(16f);
            tvEmpty.setGravity(Gravity.CENTER);
            tvEmpty.setTextColor(cTextSecondary);
            tvEmpty.setPadding(32, 80, 32, 32);
            contentContainer.addView(tvEmpty);
            return;
        }

        for (Medication med : meds) {
            contentContainer.addView(createDashboardCard(med));
        }
    }

    private View createDashboardCard(Medication med) {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setPadding(24, 24, 24, 24);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        lp.setMargins(0, 0, 0, 20);
        card.setLayoutParams(lp);

        GradientDrawable bg = new GradientDrawable();
        bg.setColor(cCardBg);
        bg.setCornerRadius(16f);
        bg.setStroke(2, cCardBorder);
        card.setBackground(bg);

        TextView tvName = new TextView(this);
        tvName.setText(med.name);
        tvName.setTextSize(20f);
        tvName.setTypeface(Typeface.DEFAULT_BOLD);
        tvName.setTextColor("LEFT".equals(currentEye) ? Color.parseColor("#42A5F5") : Color.parseColor("#66BB6A"));
        card.addView(tvName);

        boolean isTapering = "TAPERING".equals(med.medType);
        TextView tvType = new TextView(this);
        tvType.setText("Type: " + (isTapering ? "Gradual Tapering (" + med.phases.size() + " Phases)" : "Standard Schedule"));
        tvType.setTextSize(14f);
        tvType.setTextColor(cTextPrimary);
        tvType.setPadding(0, 4, 0, 2);
        card.addView(tvType);

        TextView tvDates = new TextView(this);
        tvDates.setText("Dates: " + med.overallStartDate + " to " + med.overallEndDate + " (" + med.durationDays + " total days)");
        tvDates.setTextSize(13f);
        tvDates.setTextColor(cTextSecondary);
        tvDates.setPadding(0, 0, 0, 8);
        card.addView(tvDates);

        String today = DateUtils.getTodayDateString();
        MedPhase activePhase = null;
        for (MedPhase ph : med.phases) {
            if (DateUtils.isDateInRange(today, ph.startDate, ph.endDate)) {
                activePhase = ph;
                break;
            }
        }

        if (activePhase != null) {
            TextView tvActive = new TextView(this);
            tvActive.setText("Active Today: " + activePhase.phaseName);
            tvActive.setTextSize(13f);
            tvActive.setTypeface(Typeface.DEFAULT_BOLD);
            tvActive.setTextColor(Color.parseColor("#66BB6A"));
            card.addView(tvActive);

            StringBuilder timesStr = new StringBuilder("Dose Times: ");
            List<String> tList = activePhase.getTimesList();
            for (int i = 0; i < tList.size(); i++) {
                timesStr.append(DateUtils.formatTo12Hour(tList.get(i)));
                if (i < tList.size() - 1) timesStr.append(", ");
            }
            TextView tvTimes = new TextView(this);
            tvTimes.setText(timesStr.toString());
            tvTimes.setTextSize(13f);
            tvTimes.setTextColor(Color.parseColor("#42A5F5"));
            tvTimes.setPadding(0, 2, 0, 16);
            card.addView(tvTimes);
        } else if (!med.phases.isEmpty()) {
            MedPhase ph = med.phases.get(0);
            StringBuilder timesStr = new StringBuilder("Phase 1 Timings: ");
            List<String> tList = ph.getTimesList();
            for (int i = 0; i < tList.size(); i++) {
                timesStr.append(DateUtils.formatTo12Hour(tList.get(i)));
                if (i < tList.size() - 1) timesStr.append(", ");
            }
            TextView tvTimes = new TextView(this);
            tvTimes.setText(timesStr.toString());
            tvTimes.setTextSize(13f);
            tvTimes.setTextColor(Color.parseColor("#42A5F5"));
            tvTimes.setPadding(0, 2, 0, 16);
            card.addView(tvTimes);
        }

        LinearLayout btnRow = new LinearLayout(this);
        btnRow.setOrientation(LinearLayout.HORIZONTAL);

        Button btnEdit = new Button(this);
        btnEdit.setText("✎ EDIT TIMINGS");
        btnEdit.setTextSize(13f);
        btnEdit.setTypeface(Typeface.DEFAULT_BOLD);
        btnEdit.setTextColor(Color.WHITE);
        btnEdit.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#1976D2")));
        LinearLayout.LayoutParams elp = new LinearLayout.LayoutParams(0, 110, 1f);
        elp.setMargins(0, 0, 8, 0);
        btnEdit.setLayoutParams(elp);
        btnEdit.setOnClickListener(v -> showEditTimingsDialog(med));
        btnRow.addView(btnEdit);

        Button btnRemove = new Button(this);
        btnRemove.setText("✕ REMOVE");
        btnRemove.setTextSize(13f);
        btnRemove.setTypeface(Typeface.DEFAULT_BOLD);
        btnRemove.setTextColor(Color.WHITE);
        btnRemove.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#757575")));
        LinearLayout.LayoutParams rlp = new LinearLayout.LayoutParams(0, 110, 1f);
        rlp.setMargins(8, 0, 0, 0);
        btnRemove.setLayoutParams(rlp);
        btnRemove.setOnClickListener(v -> {
            new AlertDialog.Builder(this)
                    .setTitle("Remove Medication")
                    .setMessage("Stop reminders and remove '" + med.name + "' from " + currentEye + " Eye?")
                    .setPositiveButton("Remove", (dialog, which) -> {
                        dbHelper.deleteMedication(med.id);
                        AlarmScheduler.rescheduleAllAlarms(MainActivity.this);
                        refreshView();
                    })
                    .setNegativeButton("Cancel", null)
                    .show();
        });
        btnRow.addView(btnRemove);

        card.addView(btnRow);
        return card;
    }

    private void showAddEyeDropDialog() {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle("Add Eye Drop (" + currentEye + " Eye)");

        ScrollView scroll = new ScrollView(this);
        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(32, 24, 32, 24);

        TextView lblName = new TextView(this);
        lblName.setText("Medication Name (e.g. AQUUM PF, MAXIM):");
        lblName.setTypeface(Typeface.DEFAULT_BOLD);
        lblName.setTextColor(cTextPrimary);
        layout.addView(lblName);

        EditText etName = new EditText(this);
        etName.setHint("Enter Bottle Name");
        layout.addView(etName);

        TextView lblType = new TextView(this);
        lblType.setText("\nPrescription Type:");
        lblType.setTypeface(Typeface.DEFAULT_BOLD);
        lblType.setTextColor(cTextPrimary);
        layout.addView(lblType);

        RadioGroup rgType = new RadioGroup(this);
        RadioButton rbStandard = new RadioButton(this);
        rbStandard.setText("Standard Drops (Fixed Daily Frequency)");
        rbStandard.setChecked(true);
        rbStandard.setTextColor(cTextPrimary);
        rgType.addView(rbStandard);

        RadioButton rbTapering = new RadioButton(this);
        rbTapering.setText("Gradual Tapering (Customizable Step-down)");
        rbTapering.setTextColor(cTextPrimary);
        rgType.addView(rbTapering);
        layout.addView(rgType);

        TextView lblStart = new TextView(this);
        lblStart.setText("\nStart Date (DD-MM-YYYY):");
        lblStart.setTypeface(Typeface.DEFAULT_BOLD);
        lblStart.setTextColor(cTextPrimary);
        layout.addView(lblStart);

        Button btnStartDate = new Button(this);
        final String[] startDateVal = {DateUtils.getTodayDateString()};
        btnStartDate.setText(startDateVal[0]);
        btnStartDate.setBackgroundTintList(ColorStateList.valueOf(cBtnInactiveBg));
        btnStartDate.setTextColor(cTextPrimary);
        layout.addView(btnStartDate);

        TextView lblFirstTime = new TextView(this);
        lblFirstTime.setText("\nFirst Dose Time of Day:");
        lblFirstTime.setTypeface(Typeface.DEFAULT_BOLD);
        lblFirstTime.setTextColor(cTextPrimary);
        layout.addView(lblFirstTime);

        Button btnFirstTime = new Button(this);
        final String[] firstDose24 = {"09:00"};
        btnFirstTime.setText("09:00 AM (Tap to Change)");
        btnFirstTime.setBackgroundTintList(ColorStateList.valueOf(isDark ? Color.parseColor("#0D47A1") : Color.parseColor("#E3F2FD")));
        btnFirstTime.setTextColor(isDark ? Color.parseColor("#90CAF9") : Color.parseColor("#1565C0"));
        layout.addView(btnFirstTime);

        // Standard Section
        LinearLayout standardSection = new LinearLayout(this);
        standardSection.setOrientation(LinearLayout.VERTICAL);

        TextView lblFreq = new TextView(this);
        lblFreq.setText("\nDaily Frequency:");
        lblFreq.setTypeface(Typeface.DEFAULT_BOLD);
        lblFreq.setTextColor(cTextPrimary);
        standardSection.addView(lblFreq);

        HorizontalScrollView freqScroll = new HorizontalScrollView(this);
        LinearLayout freqChips = new LinearLayout(this);
        freqChips.setOrientation(LinearLayout.HORIZONTAL);

        int[] stdFreqs = {6, 2, 1, 3, 4, 5, 8};
        final int[] selectedStdFreq = {6};
        List<Button> stdFreqBtns = new ArrayList<>();
        final List<String> stdTimesList = new ArrayList<>();

        LinearLayout stdTimeChipsContainer = new LinearLayout(this);
        stdTimeChipsContainer.setOrientation(LinearLayout.VERTICAL);

        Runnable refreshStdChips = () -> {
            stdTimeChipsContainer.removeAllViews();
            TextView lblChips = new TextView(this);
            lblChips.setText("\nScheduled Dose Timings (Tap chip to remove):");
            lblChips.setTypeface(Typeface.DEFAULT_BOLD);
            lblChips.setTextColor(cTextPrimary);
            stdTimeChipsContainer.addView(lblChips);

            LinearLayout chipRow = new LinearLayout(this);
            chipRow.setOrientation(LinearLayout.HORIZONTAL);
            chipRow.setPadding(0, 8, 0, 8);

            for (int i = 0; i < stdTimesList.size(); i++) {
                final int idx = i;
                String t = stdTimesList.get(i);
                Button chip = new Button(this);
                chip.setText(DateUtils.formatTo12Hour(t) + " ✕");
                chip.setTextSize(12f);
                chip.setBackgroundTintList(ColorStateList.valueOf(isDark ? Color.parseColor("#0D47A1") : Color.parseColor("#E3F2FD")));
                chip.setTextColor(isDark ? Color.parseColor("#90CAF9") : Color.parseColor("#1565C0"));
                LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.WRAP_CONTENT, 100);
                clp.setMargins(4, 4, 4, 4);
                chip.setLayoutParams(clp);

                chip.setOnClickListener(v -> {
                    stdTimesList.remove(idx);
                    stdTimeChipsContainer.removeAllViews();
                });
                chipRow.addView(chip);
            }
            stdTimeChipsContainer.addView(chipRow);

            Button btnAddTime = new Button(this);
            btnAddTime.setText("+ Add Another Dose Time");
            btnAddTime.setTextSize(12f);
            btnAddTime.setBackgroundTintList(ColorStateList.valueOf(cBtnInactiveBg));
            btnAddTime.setTextColor(cTextPrimary);
            btnAddTime.setOnClickListener(v -> {
                TimePickerDialog tpd = new TimePickerDialog(this, (view, h, m) -> {
                    String timeStr = String.format(Locale.US, "%02d:%02d", h, m);
                    if (!stdTimesList.contains(timeStr)) {
                        stdTimesList.add(timeStr);
                        Collections.sort(stdTimesList);
                        stdTimeChipsContainer.removeAllViews();
                    }
                }, 12, 0, false);
                tpd.show();
            });
            stdTimeChipsContainer.addView(btnAddTime);
        };

        Runnable generateStdTimes = () -> {
            stdTimesList.clear();
            int count = selectedStdFreq[0];
            String[] parts = firstDose24[0].split(":");
            int startH = Integer.parseInt(parts[0]);
            int startM = Integer.parseInt(parts[1]);

            int interval = (count <= 1) ? 0 : Math.max(1, 12 / (count - 1));
            for (int i = 0; i < count; i++) {
                int h = (startH + (i * interval)) % 24;
                stdTimesList.add(String.format(Locale.US, "%02d:%02d", h, startM));
            }
            refreshStdChips.run();
        };

        for (int f : stdFreqs) {
            Button fb = new Button(this);
            fb.setText(f + "x / day");
            fb.setTextSize(12f);
            fb.setPadding(16, 4, 16, 4);
            if (f == 6) {
                fb.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#1565C0")));
                fb.setTextColor(Color.WHITE);
            } else {
                fb.setBackgroundTintList(ColorStateList.valueOf(cBtnInactiveBg));
                fb.setTextColor(cBtnInactiveText);
            }

            fb.setOnClickListener(v -> {
                selectedStdFreq[0] = f;
                for (Button b : stdFreqBtns) {
                    b.setBackgroundTintList(ColorStateList.valueOf(cBtnInactiveBg));
                    b.setTextColor(cBtnInactiveText);
                }
                fb.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#1565C0")));
                fb.setTextColor(Color.WHITE);
                generateStdTimes.run();
            });
            stdFreqBtns.add(fb);
            freqChips.addView(fb);
        }
        freqScroll.addView(freqChips);
        standardSection.addView(freqScroll);
        standardSection.addView(stdTimeChipsContainer);

        TextView lblDuration = new TextView(this);
        lblDuration.setText("\nDuration (Total Days):");
        lblDuration.setTypeface(Typeface.DEFAULT_BOLD);
        lblDuration.setTextColor(cTextPrimary);
        standardSection.addView(lblDuration);

        EditText etDuration = new EditText(this);
        etDuration.setText("60");
        etDuration.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
        standardSection.addView(etDuration);

        layout.addView(standardSection);

        // Tapering Section
        LinearLayout taperingSection = new LinearLayout(this);
        taperingSection.setOrientation(LinearLayout.VERTICAL);
        taperingSection.setVisibility(View.GONE);

        TextView lblTaperStart = new TextView(this);
        lblTaperStart.setText("\nStarting Frequency for Phase 1:");
        lblTaperStart.setTypeface(Typeface.DEFAULT_BOLD);
        lblTaperStart.setTextColor(cTextPrimary);
        taperingSection.addView(lblTaperStart);

        HorizontalScrollView taperScroll = new HorizontalScrollView(this);
        LinearLayout taperChips = new LinearLayout(this);
        taperChips.setOrientation(LinearLayout.HORIZONTAL);

        int[] taperStartOptions = {6, 5, 4, 3};
        final int[] selectedTaperStart = {6};
        List<Button> taperBtns = new ArrayList<>();

        TextView lblDaysPerPhase = new TextView(this);
        lblDaysPerPhase.setText("\nDays in each step/phase (e.g. 7, 5, 10):");
        lblDaysPerPhase.setTypeface(Typeface.DEFAULT_BOLD);
        lblDaysPerPhase.setTextColor(cTextPrimary);

        EditText etDaysPerPhase = new EditText(this);
        etDaysPerPhase.setText("7");
        etDaysPerPhase.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);

        TextView tvTaperPreview = new TextView(this);
        tvTaperPreview.setPadding(16, 16, 16, 16);
        tvTaperPreview.setTextSize(13f);
        tvTaperPreview.setTextColor(cTextPrimary);
        tvTaperPreview.setBackgroundColor(cNavBg);

        Runnable updateTaperPreview = () -> {
            int startF = selectedTaperStart[0];
            int daysPerP = 7;
            try {
                daysPerP = Integer.parseInt(etDaysPerPhase.getText().toString().trim());
                if (daysPerP < 1) daysPerP = 1;
            } catch (Exception e) {}

            StringBuilder sb = new StringBuilder("Custom Tapering Schedule:\n");
            String curStart = startDateVal[0];
            int totalDays = 0;
            int phaseIdx = 1;

            for (int f = startF; f >= 1; f--) {
                String curEnd = DateUtils.addDaysToDate(curStart, daysPerP - 1);
                sb.append("• Phase ").append(phaseIdx).append(": ")
                  .append(f).append("x daily (")
                  .append(curStart).append(" to ").append(curEnd).append(")\n");
                curStart = DateUtils.addDaysToDate(curEnd, 1);
                totalDays += daysPerP;
                phaseIdx++;
            }
            sb.append("\nTotal Phases: ").append(startF).append(" | Total Duration: ").append(totalDays).append(" days");
            tvTaperPreview.setText(sb.toString());
        };

        for (int opt : taperStartOptions) {
            Button tb = new Button(this);
            tb.setText("Start " + opt + "x -> 1x");
            tb.setTextSize(12f);
            tb.setPadding(16, 4, 16, 4);
            if (opt == 6) {
                tb.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#1565C0")));
                tb.setTextColor(Color.WHITE);
            } else {
                tb.setBackgroundTintList(ColorStateList.valueOf(cBtnInactiveBg));
                tb.setTextColor(cBtnInactiveText);
            }

            tb.setOnClickListener(v -> {
                selectedTaperStart[0] = opt;
                for (Button b : taperBtns) {
                    b.setBackgroundTintList(ColorStateList.valueOf(cBtnInactiveBg));
                    b.setTextColor(cBtnInactiveText);
                }
                tb.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#1565C0")));
                tb.setTextColor(Color.WHITE);
                updateTaperPreview.run();
            });
            taperBtns.add(tb);
            taperChips.addView(tb);
        }
        taperScroll.addView(taperChips);
        taperingSection.addView(taperScroll);

        taperingSection.addView(lblDaysPerPhase);
        taperingSection.addView(etDaysPerPhase);

        TextView lblPreviewTitle = new TextView(this);
        lblPreviewTitle.setText("\nSchedule Preview:");
        lblPreviewTitle.setTypeface(Typeface.DEFAULT_BOLD);
        lblPreviewTitle.setTextColor(cTextPrimary);
        taperingSection.addView(lblPreviewTitle);
        taperingSection.addView(tvTaperPreview);

        layout.addView(taperingSection);

        btnStartDate.setOnClickListener(v -> {
            Calendar c = Calendar.getInstance();
            DatePickerDialog dpd = new DatePickerDialog(this, (view, year, month, dayOfMonth) -> {
                Calendar chosen = Calendar.getInstance();
                chosen.set(year, month, dayOfMonth);
                SimpleDateFormat sdf = new SimpleDateFormat(DateUtils.DATE_FORMAT, Locale.US);
                startDateVal[0] = sdf.format(chosen.getTime());
                btnStartDate.setText(startDateVal[0]);
                updateTaperPreview.run();
            }, c.get(Calendar.YEAR), c.get(Calendar.MONTH), c.get(Calendar.DAY_OF_MONTH));
            dpd.show();
        });

        btnFirstTime.setOnClickListener(v -> {
            TimePickerDialog tpd = new TimePickerDialog(this, (view, h, m) -> {
                firstDose24[0] = String.format(Locale.US, "%02d:%02d", h, m);
                btnFirstTime.setText(DateUtils.formatTo12Hour(firstDose24[0]) + " (Tap to Change)");
                generateStdTimes.run();
            }, 9, 0, false);
            tpd.show();
        });

        etDaysPerPhase.addTextChangedListener(new TextWatcher() {
            @Override
            public void beforeTextChanged(CharSequence s, int start, int count, int after) {}
            @Override
            public void onTextChanged(CharSequence s, int start, int before, int count) {
                updateTaperPreview.run();
            }
            @Override
            public void afterTextChanged(Editable s) {}
        });

        rgType.setOnCheckedChangeListener((group, checkedId) -> {
            if (checkedId == rbTapering.getId()) {
                standardSection.setVisibility(View.GONE);
                taperingSection.setVisibility(View.VISIBLE);
                updateTaperPreview.run();
            } else {
                standardSection.setVisibility(View.VISIBLE);
                taperingSection.setVisibility(View.GONE);
            }
        });

        generateStdTimes.run();
        updateTaperPreview.run();

        scroll.addView(layout);
        builder.setView(scroll);

        builder.setPositiveButton("SAVE EYE DROP", (dialog, which) -> {
            String name = etName.getText().toString().trim();
            if (name.isEmpty()) {
                Toast.makeText(this, "Please enter medication name.", Toast.LENGTH_SHORT).show();
                return;
            }

            boolean isTapering = rbTapering.isChecked();
            if (isTapering) {
                int startF = selectedTaperStart[0];
                int daysPerP = 7;
                try {
                    daysPerP = Integer.parseInt(etDaysPerPhase.getText().toString().trim());
                    if (daysPerP < 1) daysPerP = 1;
                } catch (Exception e) {}

                int totalDays = startF * daysPerP;
                String overallEnd = DateUtils.addDaysToDate(startDateVal[0], totalDays - 1);
                Medication med = new Medication(name, currentEye, "TAPERING", startDateVal[0], overallEnd, totalDays);

                String curStart = startDateVal[0];
                int phaseIdx = 1;

                String[] parts = firstDose24[0].split(":");
                int startH = Integer.parseInt(parts[0]);
                int startM = Integer.parseInt(parts[1]);

                for (int f = startF; f >= 1; f--) {
                    String curEnd = DateUtils.addDaysToDate(curStart, daysPerP - 1);
                    List<String> pTimes = new ArrayList<>();
                    int interval = (f <= 1) ? 0 : Math.max(1, 12 / (f - 1));

                    for (int j = 0; j < f; j++) {
                        int h = (startH + (j * interval)) % 24;
                        pTimes.add(String.format(Locale.US, "%02d:%02d", h, startM));
                    }

                    MedPhase ph = new MedPhase(phaseIdx, "Phase " + phaseIdx + " (" + f + "x/day)", curStart, curEnd, f, pTimes);
                    med.phases.add(ph);
                    curStart = DateUtils.addDaysToDate(curEnd, 1);
                    phaseIdx++;
                }

                dbHelper.insertMedicationWithPhases(med);
            } else {
                int duration = 60;
                try {
                    duration = Integer.parseInt(etDuration.getText().toString().trim());
                } catch (Exception e) {}

                String endDate = DateUtils.addDaysToDate(startDateVal[0], duration - 1);
                Medication med = new Medication(name, currentEye, "STANDARD", startDateVal[0], endDate, duration);

                MedPhase ph = new MedPhase(1, "Standard Schedule (" + stdTimesList.size() + "x/day)", startDateVal[0], endDate, stdTimesList.size(), stdTimesList);
                med.phases.add(ph);
                dbHelper.insertMedicationWithPhases(med);
            }

            AlarmScheduler.rescheduleAllAlarms(this);
            refreshView();
            Toast.makeText(this, "Eye drop scheduled successfully!", Toast.LENGTH_LONG).show();
        });

        builder.setNegativeButton("Cancel", null);
        builder.show();
    }

    private void showEditTimingsDialog(Medication med) {
        if (med.phases.isEmpty()) return;

        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle("Edit Timings: " + med.name);

        ScrollView scroll = new ScrollView(this);
        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(32, 24, 32, 24);

        final int[] selectedPhaseIdx = {0};
        LinearLayout phaseSelectorLayout = new LinearLayout(this);
        phaseSelectorLayout.setOrientation(LinearLayout.VERTICAL);

        if (med.phases.size() > 1) {
            TextView lblChoosePhase = new TextView(this);
            lblChoosePhase.setText("Select Phase to Edit Timings:");
            lblChoosePhase.setTypeface(Typeface.DEFAULT_BOLD);
            lblChoosePhase.setTextColor(cTextPrimary);
            phaseSelectorLayout.addView(lblChoosePhase);

            HorizontalScrollView hsv = new HorizontalScrollView(this);
            LinearLayout phaseBtns = new LinearLayout(this);
            phaseBtns.setOrientation(LinearLayout.HORIZONTAL);

            List<Button> pButtons = new ArrayList<>();
            for (int i = 0; i < med.phases.size(); i++) {
                final int idx = i;
                MedPhase p = med.phases.get(i);
                Button pb = new Button(this);
                pb.setText(p.phaseName);
                pb.setTextSize(11f);
                pb.setPadding(12, 4, 12, 4);

                if (i == 0) {
                    pb.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#1565C0")));
                    pb.setTextColor(Color.WHITE);
                } else {
                    pb.setBackgroundTintList(ColorStateList.valueOf(cBtnInactiveBg));
                    pb.setTextColor(cBtnInactiveText);
                }

                pb.setOnClickListener(v -> {
                    selectedPhaseIdx[0] = idx;
                    for (Button b : pButtons) {
                        b.setBackgroundTintList(ColorStateList.valueOf(cBtnInactiveBg));
                        b.setTextColor(cBtnInactiveText);
                    }
                    pb.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#1565C0")));
                    pb.setTextColor(Color.WHITE);
                    refreshDoseChipsForPhase(layout, med, selectedPhaseIdx[0]);
                });

                pButtons.add(pb);
                phaseBtns.addView(pb);
            }
            hsv.addView(phaseBtns);
            phaseSelectorLayout.addView(hsv);
        }

        layout.addView(phaseSelectorLayout);

        refreshDoseChipsForPhase(layout, med, 0);

        scroll.addView(layout);
        builder.setView(scroll);

        builder.setPositiveButton("SAVE EDITED TIMINGS", (dialog, which) -> {
            dbHelper.updateMedicationPhases(med.id, med.phases);
            AlarmScheduler.rescheduleAllAlarms(this);
            refreshView();
            Toast.makeText(this, "Timings updated successfully!", Toast.LENGTH_SHORT).show();
        });

        builder.setNegativeButton("Cancel", null);
        builder.show();
    }

    private void refreshDoseChipsForPhase(LinearLayout layout, Medication med, int phaseIndex) {
        while (layout.getChildCount() > 1) {
            layout.removeViewAt(1);
        }

        MedPhase ph = med.phases.get(phaseIndex);
        final List<String> currentTimes = ph.getTimesList();

        TextView lblPhaseInfo = new TextView(this);
        lblPhaseInfo.setText("\n" + ph.phaseName + "\nValid: " + ph.startDate + " to " + ph.endDate);
        lblPhaseInfo.setTypeface(Typeface.DEFAULT_BOLD);
        lblPhaseInfo.setTextColor(Color.parseColor("#66BB6A"));
        layout.addView(lblPhaseInfo);

        TextView lblHint = new TextView(this);
        lblHint.setText("Tap a dose chip to remove, or tap '+ Add Dose Time' to add another.");
        lblHint.setTextColor(cTextSecondary);
        lblHint.setPadding(0, 4, 0, 8);
        layout.addView(lblHint);

        LinearLayout chipsRow = new LinearLayout(this);
        chipsRow.setOrientation(LinearLayout.HORIZONTAL);
        chipsRow.setPadding(0, 8, 0, 8);

        for (int i = 0; i < currentTimes.size(); i++) {
            final int idx = i;
            String t = currentTimes.get(i);
            Button chip = new Button(this);
            chip.setText(DateUtils.formatTo12Hour(t) + " ✕");
            chip.setTextSize(12f);
            chip.setBackgroundTintList(ColorStateList.valueOf(isDark ? Color.parseColor("#0D47A1") : Color.parseColor("#E3F2FD")));
            chip.setTextColor(isDark ? Color.parseColor("#90CAF9") : Color.parseColor("#1565C0"));
            LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(
                    LinearLayout.LayoutParams.WRAP_CONTENT, 100);
            clp.setMargins(4, 4, 4, 4);
            chip.setLayoutParams(clp);

            chip.setOnClickListener(v -> {
                if (currentTimes.size() <= 1) {
                    Toast.makeText(this, "Must have at least 1 dose time.", Toast.LENGTH_SHORT).show();
                    return;
                }
                currentTimes.remove(idx);
                ph.setTimesList(currentTimes);
                ph.frequencyPerDay = currentTimes.size();
                refreshDoseChipsForPhase(layout, med, phaseIndex);
            });
            chipsRow.addView(chip);
        }
        layout.addView(chipsRow);

        Button btnAddDose = new Button(this);
        btnAddDose.setText("+ Add Dose Time to " + ph.phaseName);
        btnAddDose.setBackgroundTintList(ColorStateList.valueOf(cBtnInactiveBg));
        btnAddDose.setTextColor(cTextPrimary);
        btnAddDose.setOnClickListener(v -> {
            TimePickerDialog tpd = new TimePickerDialog(this, (view, h, m) -> {
                String timeStr = String.format(Locale.US, "%02d:%02d", h, m);
                if (!currentTimes.contains(timeStr)) {
                    currentTimes.add(timeStr);
                    Collections.sort(currentTimes);
                    ph.setTimesList(currentTimes);
                    ph.frequencyPerDay = currentTimes.size();
                    refreshDoseChipsForPhase(layout, med, phaseIndex);
                }
            }, 9, 0, false);
            tpd.show();
        });
        layout.addView(btnAddDose);
    }
}
EOF

echo "✓ Adaptive MainActivity UI generated successfully with Dark and Light Mode support."
