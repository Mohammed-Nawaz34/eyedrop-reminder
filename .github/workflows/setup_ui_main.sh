#!/bin/bash
set -e

echo "=== STEP 2: Setting up Intuitive Dosage, Interval & Badges UI ==="

APP_DIR="app/src/main/java/com/example/eyedropreminder"
mkdir -p "$APP_DIR"

cat << 'EOF' > "$APP_DIR/MainActivity.java"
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
import android.os.Build;
import android.os.Bundle;
import android.util.TypedValue;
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

import java.util.ArrayList;
import java.util.Calendar;
import java.util.List;

public class MainActivity extends Activity {

    private String currentEye = "LEFT"; // "LEFT" or "RIGHT"
    private int currentTab = 0; // 0 = Schedule, 1 = Dashboard

    private LinearLayout rootLayout;
    private Button btnLeftEye;
    private Button btnRightEye;
    private Button btnTabSchedule;
    private Button btnTabDashboard;
    private LinearLayout contentContainer;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        AlarmSoundService.stopRinging(this);
        buildMainLayout();
        refreshUI();
    }

    @Override
    protected void onResume() {
        super.onResume();
        AlarmSoundService.stopRinging(this);
        refreshUI();
    }

    private boolean isDarkMode() {
        int nightMode = getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK;
        return nightMode == Configuration.UI_MODE_NIGHT_YES;
    }

    private int dpToPx(int dp) {
        return (int) TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, dp, getResources().getDisplayMetrics());
    }

    private int getPrimaryEyeColor() {
        return "LEFT".equals(currentEye) ? Color.parseColor("#D81B60") : Color.parseColor("#2E7D32");
    }

    private int getAccentEyeColor() {
        return "LEFT".equals(currentEye) ? Color.parseColor("#EC407A") : Color.parseColor("#66BB6A");
    }

    private void buildMainLayout() {
        boolean isDark = isDarkMode();
        int bgColor = isDark ? Color.parseColor("#121212") : Color.parseColor("#F8F9FA");

        rootLayout = new LinearLayout(this);
        rootLayout.setOrientation(LinearLayout.VERTICAL);
        rootLayout.setBackgroundColor(bgColor);
        rootLayout.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));

        // Top Eye Selector Bar
        LinearLayout eyeBar = new LinearLayout(this);
        eyeBar.setOrientation(LinearLayout.HORIZONTAL);
        eyeBar.setPadding(dpToPx(12), dpToPx(12), dpToPx(12), dpToPx(8));

        btnLeftEye = new Button(this);
        btnLeftEye.setText("LEFT EYE (Pink)");
        btnLeftEye.setTypeface(Typeface.DEFAULT_BOLD);
        btnLeftEye.setTextSize(15);
        LinearLayout.LayoutParams p1 = new LinearLayout.LayoutParams(0, dpToPx(52), 1.0f);
        p1.setMargins(0, 0, dpToPx(6), 0);
        btnLeftEye.setLayoutParams(p1);
        btnLeftEye.setOnClickListener(v -> {
            currentEye = "LEFT";
            refreshUI();
        });

        btnRightEye = new Button(this);
        btnRightEye.setText("RIGHT EYE (Green)");
        btnRightEye.setTypeface(Typeface.DEFAULT_BOLD);
        btnRightEye.setTextSize(15);
        LinearLayout.LayoutParams p2 = new LinearLayout.LayoutParams(0, dpToPx(52), 1.0f);
        p2.setMargins(dpToPx(6), 0, 0, 0);
        btnRightEye.setLayoutParams(p2);
        btnRightEye.setOnClickListener(v -> {
            currentEye = "RIGHT";
            refreshUI();
        });

        eyeBar.addView(btnLeftEye);
        eyeBar.addView(btnRightEye);
        rootLayout.addView(eyeBar);

        // Sub-view Tab Switcher (Schedule vs Dashboard)
        LinearLayout tabBar = new LinearLayout(this);
        tabBar.setOrientation(LinearLayout.HORIZONTAL);
        tabBar.setPadding(dpToPx(12), 0, dpToPx(12), dpToPx(8));

        btnTabSchedule = new Button(this);
        btnTabSchedule.setText("Today's Schedule");
        btnTabSchedule.setTypeface(Typeface.DEFAULT_BOLD);
        btnTabSchedule.setTextSize(14);
        LinearLayout.LayoutParams tp1 = new LinearLayout.LayoutParams(0, dpToPx(46), 1.0f);
        tp1.setMargins(0, 0, dpToPx(4), 0);
        btnTabSchedule.setLayoutParams(tp1);
        btnTabSchedule.setOnClickListener(v -> {
            currentTab = 0;
            refreshUI();
        });

        btnTabDashboard = new Button(this);
        btnTabDashboard.setText("Medication Dashboard");
        btnTabDashboard.setTypeface(Typeface.DEFAULT_BOLD);
        btnTabDashboard.setTextSize(14);
        LinearLayout.LayoutParams tp2 = new LinearLayout.LayoutParams(0, dpToPx(46), 1.0f);
        tp2.setMargins(dpToPx(4), 0, 0, 0);
        btnTabDashboard.setLayoutParams(tp2);
        btnTabDashboard.setOnClickListener(v -> {
            currentTab = 1;
            refreshUI();
        });

        tabBar.addView(btnTabSchedule);
        tabBar.addView(btnTabDashboard);
        rootLayout.addView(tabBar);

        // Scrollable Content
        ScrollView scrollView = new ScrollView(this);
        scrollView.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1.0f));
        contentContainer = new LinearLayout(this);
        contentContainer.setOrientation(LinearLayout.VERTICAL);
        contentContainer.setPadding(dpToPx(12), dpToPx(4), dpToPx(12), dpToPx(24));
        scrollView.addView(contentContainer);
        rootLayout.addView(scrollView);

        setContentView(rootLayout);
    }

    private void refreshUI() {
        boolean isDark = isDarkMode();
        int activeEyeColor = getPrimaryEyeColor();
        int defaultBtnColor = isDark ? Color.parseColor("#2C2C2C") : Color.parseColor("#E0E0E0");
        int defaultTextColor = isDark ? Color.parseColor("#CCCCCC") : Color.parseColor("#444444");

        // Style Eye Buttons
        if ("LEFT".equals(currentEye)) {
            styleRoundedButton(btnLeftEye, Color.parseColor("#D81B60"), Color.WHITE);
            styleRoundedButton(btnRightEye, defaultBtnColor, defaultTextColor);
        } else {
            styleRoundedButton(btnLeftEye, defaultBtnColor, defaultTextColor);
            styleRoundedButton(btnRightEye, Color.parseColor("#2E7D32"), Color.WHITE);
        }

        // Style Tab Buttons
        if (currentTab == 0) {
            styleRoundedButton(btnTabSchedule, activeEyeColor, Color.WHITE);
            styleRoundedButton(btnTabDashboard, defaultBtnColor, defaultTextColor);
        } else {
            styleRoundedButton(btnTabSchedule, defaultBtnColor, defaultTextColor);
            styleRoundedButton(btnTabDashboard, activeEyeColor, Color.WHITE);
        }

        contentContainer.removeAllViews();

        if (currentTab == 0) {
            renderScheduleView();
        } else {
            renderDashboardView();
        }
    }

    private void styleRoundedButton(Button btn, int bgColor, int textColor) {
        GradientDrawable gd = new GradientDrawable();
        gd.setColor(bgColor);
        gd.setCornerRadius(dpToPx(10));
        btn.setBackground(gd);
        btn.setTextColor(textColor);
    }

    // ==========================================
    // SCHEDULE VIEW
    // ==========================================
    private void renderScheduleView() {
        boolean isDark = isDarkMode();
        int cardBg = isDark ? Color.parseColor("#1E1E1E") : Color.WHITE;
        int textPrimary = isDark ? Color.WHITE : Color.parseColor("#111827");
        int textSecondary = isDark ? Color.parseColor("#9CA3AF") : Color.parseColor("#6B7280");

        List<DailyReminderItem> schedule = AlarmScheduler.getTodayScheduleForEye(this, currentEye);

        if (schedule.isEmpty()) {
            TextView emptyTv = new TextView(this);
            emptyTv.setText("No drops scheduled for " + ("LEFT".equals(currentEye) ? "Left Eye" : "Right Eye") + " today.\n\nGo to 'Medication Dashboard' to add your eye drop prescription.");
            emptyTv.setTextSize(16);
            emptyTv.setGravity(Gravity.CENTER);
            emptyTv.setTextColor(textSecondary);
            emptyTv.setPadding(dpToPx(24), dpToPx(48), dpToPx(24), dpToPx(24));
            contentContainer.addView(emptyTv);
            return;
        }

        for (DailyReminderItem item : schedule) {
            LinearLayout card = new LinearLayout(this);
            card.setOrientation(LinearLayout.VERTICAL);
            card.setPadding(dpToPx(16), dpToPx(16), dpToPx(16), dpToPx(16));
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.setMargins(0, 0, 0, dpToPx(12));
            card.setLayoutParams(lp);

            GradientDrawable gd = new GradientDrawable();
            gd.setColor(cardBg);
            gd.setCornerRadius(dpToPx(14));
            if (!isDark) gd.setStroke(dpToPx(1), Color.parseColor("#E5E7EB"));
            card.setBackground(gd);

            // Row 1: Time + Status Badge
            LinearLayout topRow = new LinearLayout(this);
            topRow.setOrientation(LinearLayout.HORIZONTAL);
            topRow.setGravity(Gravity.CENTER_VERTICAL);

            TextView tvTime = new TextView(this);
            tvTime.setText("⏰ " + DateUtils.format12Hour(item.getScheduledTime()));
            tvTime.setTextSize(20);
            tvTime.setTypeface(Typeface.DEFAULT_BOLD);
            tvTime.setTextColor(textPrimary);
            LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f);
            tvTime.setLayoutParams(tlp);
            topRow.addView(tvTime);

            TextView tvStatus = new TextView(this);
            tvStatus.setTextSize(12);
            tvStatus.setTypeface(Typeface.DEFAULT_BOLD);
            tvStatus.setPadding(dpToPx(10), dpToPx(4), dpToPx(10), dpToPx(4));

            GradientDrawable statusGd = new GradientDrawable();
            statusGd.setCornerRadius(dpToPx(6));

            if (item.isTaken()) {
                statusGd.setColor(Color.parseColor("#16A34A"));
                tvStatus.setText("✓ TAKEN (" + (item.getTakenTimestamp() != null ? item.getTakenTimestamp() : "") + ")");
                tvStatus.setTextColor(Color.WHITE);
            } else if (item.isMissed()) {
                statusGd.setColor(Color.parseColor("#D97706"));
                tvStatus.setText("! MISSED");
                tvStatus.setTextColor(Color.WHITE);
            } else {
                statusGd.setColor(Color.parseColor("#2563EB"));
                tvStatus.setText("UPCOMING");
                tvStatus.setTextColor(Color.WHITE);
            }
            tvStatus.setBackground(statusGd);
            topRow.addView(tvStatus);
            card.addView(topRow);

            // Row 2: Medication Name
            TextView tvMedName = new TextView(this);
            tvMedName.setText("💧 " + item.getMedName());
            tvMedName.setTextSize(17);
            tvMedName.setTypeface(Typeface.DEFAULT_BOLD);
            tvMedName.setTextColor(getPrimaryEyeColor());
            tvMedName.setPadding(0, dpToPx(6), 0, dpToPx(2));
            card.addView(tvMedName);

            // Row 3: Phase Info / Dose Count
            TextView tvSub = new TextView(this);
            tvSub.setText("Dose " + (item.getDoseIndex() + 1) + " of " + item.getTotalDosesToday() + " • " + item.getPhaseInfo());
            tvSub.setTextSize(13);
            tvSub.setTextColor(textSecondary);
            card.addView(tvSub);

            // Row 4: Stagger badge if applicable
            if (item.getStaggerOffsetMinutes() > 0) {
                TextView tvStagger = new TextView(this);
                tvStagger.setText("⏳ +" + item.getStaggerOffsetMinutes() + "m Staggered to prevent washout");
                tvStagger.setTextSize(12);
                tvStagger.setTypeface(Typeface.DEFAULT_BOLD);
                tvStagger.setTextColor(Color.parseColor("#D97706"));
                tvStagger.setPadding(0, dpToPx(4), 0, 0);
                card.addView(tvStagger);
            }

            // Row 5: Action Button (MARK AS TAKEN / UNDO)
            Button btnAction = new Button(this);
            LinearLayout.LayoutParams blp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(52));
            blp.setMargins(0, dpToPx(12), 0, 0);
            btnAction.setLayoutParams(blp);
            btnAction.setTextSize(15);
            btnAction.setTypeface(Typeface.DEFAULT_BOLD);

            if (item.isTaken()) {
                styleRoundedButton(btnAction, isDark ? Color.parseColor("#374151") : Color.parseColor("#E5E7EB"), textSecondary);
                btnAction.setText("✓ DOSE COMPLETED (Tap to undo)");
            } else {
                styleRoundedButton(btnAction, Color.parseColor("#16A34A"), Color.WHITE);
                btnAction.setText("✓ MARK AS TAKEN");
            }

            btnAction.setOnClickListener(v -> {
                String todayStr = DateUtils.getTodayDateString();
                DatabaseHelper.getInstance(this).setDoseTaken(todayStr, item.getMedId(), item.getDoseIndex(), item.getScheduledTime(), !item.isTaken());
                AlarmScheduler.rescheduleAll(this);
                refreshUI();
            });

            card.addView(btnAction);
            contentContainer.addView(card);
        }
    }

    // ==========================================
    // DASHBOARD VIEW
    // ==========================================
    private void renderDashboardView() {
        boolean isDark = isDarkMode();
        int cardBg = isDark ? Color.parseColor("#1E1E1E") : Color.WHITE;
        int textPrimary = isDark ? Color.WHITE : Color.parseColor("#111827");
        int textSecondary = isDark ? Color.parseColor("#9CA3AF") : Color.parseColor("#6B7280");

        // Top Action Bar: Add Medication + Stagger Delay Settings
        LinearLayout topControls = new LinearLayout(this);
        topControls.setOrientation(LinearLayout.HORIZONTAL);
        topControls.setPadding(0, 0, 0, dpToPx(12));

        Button btnAdd = new Button(this);
        btnAdd.setText("+ Add Eye Drop");
        btnAdd.setTypeface(Typeface.DEFAULT_BOLD);
        styleRoundedButton(btnAdd, getPrimaryEyeColor(), Color.WHITE);
        LinearLayout.LayoutParams ap1 = new LinearLayout.LayoutParams(0, dpToPx(50), 1.0f);
        ap1.setMargins(0, 0, dpToPx(6), 0);
        btnAdd.setLayoutParams(ap1);
        btnAdd.setOnClickListener(v -> showAddEditMedicationDialog(null));

        Button btnStagger = new Button(this);
        int currentDelay = DatabaseHelper.getInstance(this).getStaggerDelayMinutes();
        btnStagger.setText("⏳ Delay: " + currentDelay + "m");
        btnStagger.setTypeface(Typeface.DEFAULT_BOLD);
        styleRoundedButton(btnStagger, isDark ? Color.parseColor("#2C2C2C") : Color.parseColor("#E0E0E0"), textPrimary);
        LinearLayout.LayoutParams ap2 = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, dpToPx(50));
        btnStagger.setLayoutParams(ap2);
        btnStagger.setOnClickListener(v -> showStaggerDelayDialog());

        topControls.addView(btnAdd);
        topControls.addView(btnStagger);
        contentContainer.addView(topControls);

        List<Medication> meds = DatabaseHelper.getInstance(this).getMedicationsByEye(currentEye);
        if (meds.isEmpty()) {
            TextView emptyTv = new TextView(this);
            emptyTv.setText("No medications added for " + ("LEFT".equals(currentEye) ? "Left Eye" : "Right Eye") + " yet.\n\nTap '+ Add Eye Drop' to configure your prescription.");
            emptyTv.setTextSize(15);
            emptyTv.setGravity(Gravity.CENTER);
            emptyTv.setTextColor(textSecondary);
            emptyTv.setPadding(dpToPx(24), dpToPx(48), dpToPx(24), dpToPx(24));
            contentContainer.addView(emptyTv);
            return;
        }

        for (Medication med : meds) {
            LinearLayout card = new LinearLayout(this);
            card.setOrientation(LinearLayout.VERTICAL);
            card.setPadding(dpToPx(16), dpToPx(16), dpToPx(16), dpToPx(16));
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.setMargins(0, 0, 0, dpToPx(12));
            card.setLayoutParams(lp);

            GradientDrawable gd = new GradientDrawable();
            gd.setColor(cardBg);
            gd.setCornerRadius(dpToPx(14));
            if (!isDark) gd.setStroke(dpToPx(1), Color.parseColor("#E5E7EB"));
            card.setBackground(gd);

            // Title + Type
            TextView tvName = new TextView(this);
            tvName.setText("💧 " + med.getName());
            tvName.setTextSize(18);
            tvName.setTypeface(Typeface.DEFAULT_BOLD);
            tvName.setTextColor(getPrimaryEyeColor());
            card.addView(tvName);

            TextView tvType = new TextView(this);
            tvType.setText(med.isTapering() ? "Regimen: Gradual Tapering" : "Regimen: Standard Fixed (" + med.getFixedFrequency() + " drops/day)");
            tvType.setTextSize(14);
            tvType.setTextColor(textPrimary);
            tvType.setPadding(0, dpToPx(4), 0, 0);
            card.addView(tvType);

            TextView tvStart = new TextView(this);
            tvStart.setText("Started: " + med.getStartDate() + (med.getDurationDays() > 0 ? " • Duration: " + med.getDurationDays() + " days" : ""));
            tvStart.setTextSize(13);
            tvStart.setTextColor(textSecondary);
            tvStart.setPadding(0, dpToPx(2), 0, dpToPx(8));
            card.addView(tvStart);

            // Timing breakdown
            if (!med.isTapering()) {
                TextView tvTimes = new TextView(this);
                StringBuilder sb = new StringBuilder("Dose Times: ");
                List<String> times = med.getFixedDoseTimesList();
                for (int i = 0; i < times.size(); i++) {
                    sb.append(DateUtils.format12Hour(times.get(i)));
                    if (i < times.size() - 1) sb.append("  ➔  ");
                }
                tvTimes.setText(sb.toString());
                tvTimes.setTextSize(13);
                tvTimes.setTypeface(Typeface.DEFAULT_BOLD);
                tvTimes.setTextColor(textPrimary);
                card.addView(tvTimes);
            } else {
                LinearLayout phasesBox = new LinearLayout(this);
                phasesBox.setOrientation(LinearLayout.VERTICAL);
                phasesBox.setPadding(dpToPx(8), dpToPx(6), dpToPx(8), dpToPx(6));
                GradientDrawable pbg = new GradientDrawable();
                pbg.setColor(isDark ? Color.parseColor("#2A2A2A") : Color.parseColor("#F3F4F6"));
                pbg.setCornerRadius(dpToPx(8));
                phasesBox.setBackground(pbg);

                List<MedPhase> phases = med.getPhases();
                for (int i = 0; i < phases.size(); i++) {
                    MedPhase p = phases.get(i);
                    TextView tvPhase = new TextView(this);
                    tvPhase.setText("Phase " + (i + 1) + ": " + p.getDropsPerDay() + "x daily (" + p.getDurationDays() + " days)");
                    tvPhase.setTextSize(12);
                    tvPhase.setTypeface(Typeface.DEFAULT_BOLD);
                    tvPhase.setTextColor(textPrimary);
                    phasesBox.addView(tvPhase);
                }
                card.addView(phasesBox);
            }

            // Action Buttons: Edit, Delete
            LinearLayout actions = new LinearLayout(this);
            actions.setOrientation(LinearLayout.HORIZONTAL);
            actions.setPadding(0, dpToPx(12), 0, 0);

            Button btnEdit = new Button(this);
            btnEdit.setText("Edit");
            styleRoundedButton(btnEdit, isDark ? Color.parseColor("#374151") : Color.parseColor("#E5E7EB"), textPrimary);
            LinearLayout.LayoutParams pEdit = new LinearLayout.LayoutParams(0, dpToPx(44), 1.0f);
            pEdit.setMargins(0, 0, dpToPx(4), 0);
            btnEdit.setLayoutParams(pEdit);
            btnEdit.setOnClickListener(v -> showAddEditMedicationDialog(med));

            Button btnDelete = new Button(this);
            btnDelete.setText("Delete");
            styleRoundedButton(btnDelete, Color.parseColor("#EF4444"), Color.WHITE);
            LinearLayout.LayoutParams pDel = new LinearLayout.LayoutParams(0, dpToPx(44), 1.0f);
            pDel.setMargins(dpToPx(4), 0, 0, 0);
            btnDelete.setLayoutParams(pDel);
            btnDelete.setOnClickListener(v -> confirmDeleteMedication(med));

            actions.addView(btnEdit);
            actions.addView(btnDelete);
            card.addView(actions);

            contentContainer.addView(card);
        }
    }

    private void confirmDeleteMedication(Medication med) {
        new AlertDialog.Builder(this)
                .setTitle("Delete Medication")
                .setMessage("Are you sure you want to delete '" + med.getName() + "' and its scheduled doses?")
                .setPositiveButton("Delete", (d, w) -> {
                    DatabaseHelper.getInstance(this).deleteMedication(med.getId());
                    AlarmScheduler.rescheduleAll(this);
                    refreshUI();
                })
                .setNegativeButton("Cancel", null)
                .show();
    }

    private void showStaggerDelayDialog() {
        int current = DatabaseHelper.getInstance(this).getStaggerDelayMinutes();
        String[] options = {"5 Minutes (Recommended)", "10 Minutes", "15 Minutes"};
        int[] values = {5, 10, 15};
        int selectedIndex = 0;
        if (current == 10) selectedIndex = 1;
        if (current == 15) selectedIndex = 2;

        new AlertDialog.Builder(this)
                .setTitle("Anti-Washout Delay")
                .setSingleChoiceItems(options, selectedIndex, (dialog, which) -> {
                    DatabaseHelper.getInstance(this).setStaggerDelayMinutes(values[which]);
                    AlarmScheduler.rescheduleAll(this);
                    dialog.dismiss();
                    refreshUI();
                })
                .setNegativeButton("Cancel", null)
                .show();
    }
        // =========================================================================
    // REVOLUTIONIZED TIMING BUILDER DIALOG (Dosage, Interval Presets, Badges)
    // =========================================================================
    private void showAddEditMedicationDialog(Medication existingMed) {
        boolean isDark = isDarkMode();
        int primaryColor = getPrimaryEyeColor();
        int textPrimary = isDark ? Color.WHITE : Color.parseColor("#111827");
        int textSecondary = isDark ? Color.parseColor("#9CA3AF") : Color.parseColor("#6B7280");

        ScrollView dialogScroll = new ScrollView(this);
        LinearLayout form = new LinearLayout(this);
        form.setOrientation(LinearLayout.VERTICAL);
        form.setPadding(dpToPx(20), dpToPx(16), dpToPx(20), dpToPx(16));
        dialogScroll.addView(form);

        // 1. Medication Name
        TextView lblName = createFormLabel("Medication Name:", textPrimary);
        form.addView(lblName);

        EditText etName = new EditText(this);
        etName.setHint("e.g., Prednisolone, Vigamox");
        if (existingMed != null) etName.setText(existingMed.getName());
        form.addView(etName);

        // 2. Start Date
        TextView lblDate = createFormLabel("Start Date (Recovery Day 1):", textPrimary);
        form.addView(lblDate);

        Button btnStartDate = new Button(this);
        final String[] selectedStartDate = {existingMed != null ? existingMed.getStartDate() : DateUtils.getTodayDateString()};
        btnStartDate.setText("📅 " + selectedStartDate[0]);
        styleRoundedButton(btnStartDate, isDark ? Color.parseColor("#2C2C2C") : Color.parseColor("#E0E0E0"), textPrimary);
        btnStartDate.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(48)));
        btnStartDate.setOnClickListener(v -> {
            Calendar cal = Calendar.getInstance();
            new DatePickerDialog(this, (dp, y, m, d) -> {
                selectedStartDate[0] = String.format(java.util.Locale.US, "%04d-%02d-%02d", y, m + 1, d);
                btnStartDate.setText("📅 " + selectedStartDate[0]);
            }, cal.get(Calendar.YEAR), cal.get(Calendar.MONTH), cal.get(Calendar.DAY_OF_MONTH)).show();
        });
        form.addView(btnStartDate);

        // 3. Regimen Type Toggle (Radio Group)
        TextView lblType = createFormLabel("Prescription Type:", textPrimary);
        form.addView(lblType);

        RadioGroup rgType = new RadioGroup(this);
        rgType.setOrientation(RadioGroup.HORIZONTAL);

        RadioButton rbFixed = new RadioButton(this);
        rbFixed.setId(View.generateViewId());
        rbFixed.setText("Standard Fixed");
        rbFixed.setTextColor(textPrimary);

        RadioButton rbTaper = new RadioButton(this);
        rbTaper.setId(View.generateViewId());
        rbTaper.setText("Gradual Tapering");
        rbTaper.setTextColor(textPrimary);

        rgType.addView(rbFixed);
        rgType.addView(rbTaper);
        form.addView(rgType);

        // Containers for Standard vs Tapering
        LinearLayout fixedContainer = new LinearLayout(this);
        fixedContainer.setOrientation(LinearLayout.VERTICAL);

        LinearLayout taperContainer = new LinearLayout(this);
        taperContainer.setOrientation(LinearLayout.VERTICAL);

        form.addView(fixedContainer);
        form.addView(taperContainer);

        // ---------------------------------------------------------
        // STATE FOR STANDARD FIXED
        // ---------------------------------------------------------
        final int[] fixedFrequency = {existingMed != null && !existingMed.isTapering() ? existingMed.getFixedFrequency() : 4};
        final int[] startHour = {8};
        final int[] startMinute = {0};
        final int[] activeInterval = {4};
        final List<int[]> fixedDoseTimes = new ArrayList<>();

        if (existingMed != null && !existingMed.isTapering()) {
            List<String> tList = existingMed.getFixedDoseTimesList();
            for (String t : tList) {
                int mins = DateUtils.parseTimeToMinutes(t);
                fixedDoseTimes.add(new int[]{mins / 60, mins % 60});
            }
            if (!fixedDoseTimes.isEmpty()) {
                startHour[0] = fixedDoseTimes.get(0)[0];
                startMinute[0] = fixedDoseTimes.get(0)[1];
            }
        } else {
            // Default 4x daily @ 4h: 08:00, 12:00, 16:00, 20:00
            recalcDoseTimes(fixedDoseTimes, startHour[0], startMinute[0], activeInterval[0], fixedFrequency[0]);
        }

        // Build Fixed Container UI
        buildFixedTimingUI(fixedContainer, fixedFrequency, startHour, startMinute, activeInterval, fixedDoseTimes, isDark, primaryColor, textPrimary, textSecondary);

        // ---------------------------------------------------------
        // STATE FOR GRADUAL TAPERING
        // ---------------------------------------------------------
        final List<TaperPhaseState> taperPhasesList = new ArrayList<>();
        if (existingMed != null && existingMed.isTapering() && existingMed.getPhases() != null && !existingMed.getPhases().isEmpty()) {
            for (MedPhase mp : existingMed.getPhases()) {
                TaperPhaseState ps = new TaperPhaseState();
                ps.frequency = mp.getDropsPerDay();
                ps.durationDays = mp.getDurationDays();
                for (String t : mp.getDoseTimesList()) {
                    int m = DateUtils.parseTimeToMinutes(t);
                    ps.doseTimes.add(new int[]{m / 60, m % 60});
                }
                taperPhasesList.add(ps);
            }
        } else {
            // Default 4 standard tapering phases: 4x (7d), 3x (7d), 2x (7d), 1x (7d)
            int[] defaultFreqs = {4, 3, 2, 1};
            for (int f : defaultFreqs) {
                TaperPhaseState ps = new TaperPhaseState();
                ps.frequency = f;
                ps.durationDays = 7;
                recalcDoseTimes(ps.doseTimes, 8, 0, (14 / Math.max(1, f)), f);
                taperPhasesList.add(ps);
            }
        }

        buildTaperTimingUI(taperContainer, taperPhasesList, isDark, primaryColor, textPrimary, textSecondary);

        // Radio Toggle Logic
        boolean initialTaper = existingMed != null && existingMed.isTapering();
        if (initialTaper) {
            rbTaper.setChecked(true);
            taperContainer.setVisibility(View.VISIBLE);
            fixedContainer.setVisibility(View.GONE);
        } else {
            rbFixed.setChecked(true);
            fixedContainer.setVisibility(View.VISIBLE);
            taperContainer.setVisibility(View.GONE);
        }

        rgType.setOnCheckedChangeListener((group, checkedId) -> {
            if (checkedId == rbTaper.getId()) {
                taperContainer.setVisibility(View.VISIBLE);
                fixedContainer.setVisibility(View.GONE);
            } else {
                fixedContainer.setVisibility(View.VISIBLE);
                taperContainer.setVisibility(View.GONE);
            }
        });

        // Dialog Builder
        AlertDialog dialog = new AlertDialog.Builder(this)
                .setTitle(existingMed != null ? "Edit Eye Drop" : "Add New Eye Drop")
                .setView(dialogScroll)
                .setPositiveButton("Save", null)
                .setNegativeButton("Cancel", null)
                .create();

        dialog.setOnShowListener(d -> {
            Button saveBtn = dialog.getButton(DialogInterface.BUTTON_POSITIVE);
            saveBtn.setOnClickListener(v -> {
                String name = etName.getText().toString().trim();
                if (name.isEmpty()) {
                    Toast.makeText(this, "Please enter a medication name", Toast.LENGTH_SHORT).show();
                    return;
                }

                boolean isTapering = rbTaper.isChecked();
                Medication med = existingMed != null ? existingMed : new Medication();
                med.setName(name);
                med.setEye(currentEye);
                med.setStartDate(selectedStartDate[0]);
                med.setTapering(isTapering);

                if (!isTapering) {
                    med.setFixedFrequency(fixedFrequency[0]);
                    List<String> tStrs = new ArrayList<>();
                    for (int[] dt : fixedDoseTimes) {
                        tStrs.add(DateUtils.format24Hour(dt[0], dt[1]));
                    }
                    med.setFixedDoseTimesList(tStrs);
                    med.setDurationDays(0);
                } else {
                    List<MedPhase> phases = new ArrayList<>();
                    for (int i = 0; i < taperPhasesList.size(); i++) {
                        TaperPhaseState ps = taperPhasesList.get(i);
                        MedPhase mp = new MedPhase();
                        mp.setPhaseOrder(i + 1);
                        mp.setDropsPerDay(ps.frequency);
                        mp.setDurationDays(ps.durationDays);
                        List<String> tStrs = new ArrayList<>();
                        for (int[] dt : ps.doseTimes) {
                            tStrs.add(DateUtils.format24Hour(dt[0], dt[1]));
                        }
                        mp.setDoseTimesList(tStrs);
                        phases.add(mp);
                    }
                    med.setPhases(phases);
                }

                if (existingMed != null) {
                    DatabaseHelper.getInstance(this).updateMedication(med);
                } else {
                    DatabaseHelper.getInstance(this).insertMedication(med);
                }

                AlarmScheduler.rescheduleAll(this);
                dialog.dismiss();
                refreshUI();
            });
        });

        dialog.show();
    }

    private TextView createFormLabel(String text, int color) {
        TextView tv = new TextView(this);
        tv.setText(text);
        tv.setTextSize(14);
        tv.setTypeface(Typeface.DEFAULT_BOLD);
        tv.setTextColor(color);
        tv.setPadding(0, dpToPx(12), 0, dpToPx(4));
        return tv;
    }

    // Helper: Recalculate dose times evenly
    private void recalcDoseTimes(List<int[]> targetList, int startH, int startM, int intervalHours, int count) {
        targetList.clear();
        for (int i = 0; i < count; i++) {
            int totalMins = (startH * 60 + startM) + (i * intervalHours * 60);
            int h = (totalMins / 60) % 24;
            int m = totalMins % 60;
            targetList.add(new int[]{h, m});
        }
    }

    // =========================================================================
    // FIXED TIMING UI BUILDER
    // =========================================================================
    private void buildFixedTimingUI(LinearLayout container, int[] fixedFrequency, int[] startHour, int[] startMinute,
                                    int[] activeInterval, List<int[]> fixedDoseTimes,
                                    boolean isDark, int primaryColor, int textPrimary, int textSecondary) {
        container.removeAllViews();

        // 1. Frequency Selector (1x - 6x)
        container.addView(createFormLabel("Daily Dosage (Times per day):", textPrimary));
        HorizontalScrollView freqScroll = new HorizontalScrollView(this);
        LinearLayout freqRow = new LinearLayout(this);
        freqRow.setOrientation(LinearLayout.HORIZONTAL);
        freqScroll.addView(freqRow);

        List<Button> freqBtns = new ArrayList<>();
        int[] freqs = {1, 2, 3, 4, 5, 6};

        LinearLayout badgesContainer = new LinearLayout(this);
        badgesContainer.setOrientation(LinearLayout.VERTICAL);

        for (int f : freqs) {
            Button fb = new Button(this);
            fb.setText(f + "x daily");
            fb.setTextSize(13);
            fb.setTypeface(Typeface.DEFAULT_BOLD);
            LinearLayout.LayoutParams flp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, dpToPx(44));
            flp.setMargins(0, 0, dpToPx(6), 0);
            fb.setLayoutParams(flp);

            fb.setOnClickListener(v -> {
                fixedFrequency[0] = f;
                for (int i = 0; i < freqs.length; i++) {
                    boolean sel = (freqs[i] == f);
                    styleRoundedButton(freqBtns.get(i), sel ? primaryColor : (isDark ? Color.parseColor("#2C2C2C") : Color.parseColor("#E0E0E0")), sel ? Color.WHITE : textPrimary);
                }
                recalcDoseTimes(fixedDoseTimes, startHour[0], startMinute[0], activeInterval[0], fixedFrequency[0]);
                renderClickableBadges(badgesContainer, fixedDoseTimes, isDark, primaryColor, textPrimary, textSecondary);
            });

            freqBtns.add(fb);
            freqRow.addView(fb);
        }

        // Highlight initial frequency button
        for (int i = 0; i < freqs.length; i++) {
            boolean sel = (freqs[i] == fixedFrequency[0]);
            styleRoundedButton(freqBtns.get(i), sel ? primaryColor : (isDark ? Color.parseColor("#2C2C2C") : Color.parseColor("#E0E0E0")), sel ? Color.WHITE : textPrimary);
        }
        container.addView(freqScroll);

        // 2. Start Time Button
        container.addView(createFormLabel("First Dose / Start Time:", textPrimary));
        Button btnStartTime = new Button(this);
        btnStartTime.setText("⏰ First Dose: " + DateUtils.format12Hour(DateUtils.format24Hour(startHour[0], startMinute[0])));
        styleRoundedButton(btnStartTime, isDark ? Color.parseColor("#2C2C2C") : Color.parseColor("#E0E0E0"), textPrimary);
        btnStartTime.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(48)));
        btnStartTime.setOnClickListener(v -> {
            new TimePickerDialog(this, (tp, h, m) -> {
                startHour[0] = h;
                startMinute[0] = m;
                btnStartTime.setText("⏰ First Dose: " + DateUtils.format12Hour(DateUtils.format24Hour(h, m)));
                recalcDoseTimes(fixedDoseTimes, startHour[0], startMinute[0], activeInterval[0], fixedFrequency[0]);
                renderClickableBadges(badgesContainer, fixedDoseTimes, isDark, primaryColor, textPrimary, textSecondary);
            }, startHour[0], startMinute[0], false).show();
        });
        container.addView(btnStartTime);

        // 3. Preset Interval Buttons (1h, 2h, 3h, 4h, 6h, 8h)
        container.addView(createFormLabel("Interval Spacing Preset:", textPrimary));
        HorizontalScrollView intScroll = new HorizontalScrollView(this);
        LinearLayout intRow = new LinearLayout(this);
        intRow.setOrientation(LinearLayout.HORIZONTAL);
        intScroll.addView(intRow);

        int[] intervalOptions = {1, 2, 3, 4, 6, 8};
        List<Button> intervalBtns = new ArrayList<>();

        for (int iv : intervalOptions) {
            Button ib = new Button(this);
            ib.setText(iv + " hrs");
            ib.setTextSize(13);
            ib.setTypeface(Typeface.DEFAULT_BOLD);
            LinearLayout.LayoutParams ilp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, dpToPx(44));
            ilp.setMargins(0, 0, dpToPx(6), 0);
            ib.setLayoutParams(ilp);

            ib.setOnClickListener(v -> {
                activeInterval[0] = iv;
                for (int i = 0; i < intervalOptions.length; i++) {
                    boolean sel = (intervalOptions[i] == iv);
                    styleRoundedButton(intervalBtns.get(i), sel ? primaryColor : (isDark ? Color.parseColor("#2C2C2C") : Color.parseColor("#E0E0E0")), sel ? Color.WHITE : textPrimary);
                }
                recalcDoseTimes(fixedDoseTimes, startHour[0], startMinute[0], activeInterval[0], fixedFrequency[0]);
                renderClickableBadges(badgesContainer, fixedDoseTimes, isDark, primaryColor, textPrimary, textSecondary);
            });

            intervalBtns.add(ib);
            intRow.addView(ib);
        }

        // Highlight initial interval button
        for (int i = 0; i < intervalOptions.length; i++) {
            boolean sel = (intervalOptions[i] == activeInterval[0]);
            styleRoundedButton(intervalBtns.get(i), sel ? primaryColor : (isDark ? Color.parseColor("#2C2C2C") : Color.parseColor("#E0E0E0")), sel ? Color.WHITE : textPrimary);
        }
        container.addView(intScroll);

        // 4. Clickable Dose Badges Section
        TextView lblBadges = createFormLabel("Generated Dose Schedule (Tap ANY to edit time):", textPrimary);
        container.addView(lblBadges);
        container.addView(badgesContainer);

        renderClickableBadges(badgesContainer, fixedDoseTimes, isDark, primaryColor, textPrimary, textSecondary);
    }

    private void renderClickableBadges(LinearLayout container, List<int[]> doseTimes, boolean isDark, int primaryColor, int textPrimary, int textSecondary) {
        container.removeAllViews();

        for (int i = 0; i < doseTimes.size(); i++) {
            final int doseIdx = i;
            int[] dt = doseTimes.get(i);

            LinearLayout badge = new LinearLayout(this);
            badge.setOrientation(LinearLayout.HORIZONTAL);
            badge.setGravity(Gravity.CENTER_VERTICAL);
            badge.setPadding(dpToPx(14), dpToPx(10), dpToPx(14), dpToPx(10));
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(50));
            lp.setMargins(0, 0, 0, dpToPx(8));
            badge.setLayoutParams(lp);

            GradientDrawable bgd = new GradientDrawable();
            bgd.setColor(isDark ? Color.parseColor("#222222") : Color.parseColor("#F3F4F6"));
            bgd.setCornerRadius(dpToPx(10));
            bgd.setStroke(dpToPx(1), isDark ? Color.parseColor("#374151") : Color.parseColor("#D1D5DB"));
            badge.setBackground(bgd);

            TextView tvDoseLabel = new TextView(this);
            tvDoseLabel.setText("💧 Dose " + (doseIdx + 1) + ":");
            tvDoseLabel.setTextSize(14);
            tvDoseLabel.setTypeface(Typeface.DEFAULT_BOLD);
            tvDoseLabel.setTextColor(textSecondary);
            badge.addView(tvDoseLabel);

            TextView tvDoseTime = new TextView(this);
            tvDoseTime.setText("  " + DateUtils.format12Hour(DateUtils.format24Hour(dt[0], dt[1])));
            tvDoseTime.setTextSize(16);
            tvDoseTime.setTypeface(Typeface.DEFAULT_BOLD);
            tvDoseTime.setTextColor(primaryColor);
            LinearLayout.LayoutParams tlp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f);
            tvDoseTime.setLayoutParams(tlp);
            badge.addView(tvDoseTime);

            TextView tvEditHint = new TextView(this);
            tvEditHint.setText("✏️ Change");
            tvEditHint.setTextSize(13);
            tvEditHint.setTextColor(textSecondary);
            badge.addView(tvEditHint);

            // Tapping badge opens clock picker for just this dose
            badge.setOnClickListener(v -> {
                new TimePickerDialog(this, (tp, h, m) -> {
                    dt[0] = h;
                    dt[1] = m;
                    renderClickableBadges(container, doseTimes, isDark, primaryColor, textPrimary, textSecondary);
                }, dt[0], dt[1], false).show();
            });

            container.addView(badge);
        }
    }

    // =========================================================================
    // GRADUAL TAPERING UI BUILDER
    // =========================================================================
    private static class TaperPhaseState {
        int frequency = 4;
        int durationDays = 7;
        List<int[]> doseTimes = new ArrayList<>();
    }

    private void buildTaperTimingUI(LinearLayout container, List<TaperPhaseState> taperPhases,
                                    boolean isDark, int primaryColor, int textPrimary, int textSecondary) {
        container.removeAllViews();

        TextView lblPhases = createFormLabel("Tapering Phases Schedule:", textPrimary);
        container.addView(lblPhases);

        LinearLayout phaseListContainer = new LinearLayout(this);
        phaseListContainer.setOrientation(LinearLayout.VERTICAL);
        container.addView(phaseListContainer);

        renderTaperPhases(phaseListContainer, taperPhases, isDark, primaryColor, textPrimary, textSecondary);

        // Add Phase Button
        Button btnAddPhase = new Button(this);
        btnAddPhase.setText("+ Add Tapering Phase");
        styleRoundedButton(btnAddPhase, isDark ? Color.parseColor("#2C2C2C") : Color.parseColor("#E0E0E0"), textPrimary);
        LinearLayout.LayoutParams aplp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(48));
        aplp.setMargins(0, dpToPx(8), 0, 0);
        btnAddPhase.setLayoutParams(aplp);
        btnAddPhase.setOnClickListener(v -> {
            int prevFreq = taperPhases.isEmpty() ? 4 : taperPhases.get(taperPhases.size() - 1).frequency;
            int nextFreq = Math.max(1, prevFreq - 1);
            TaperPhaseState newPhase = new TaperPhaseState();
            newPhase.frequency = nextFreq;
            newPhase.durationDays = 7;
            recalcDoseTimes(newPhase.doseTimes, 8, 0, (14 / Math.max(1, nextFreq)), nextFreq);
            taperPhases.add(newPhase);
            renderTaperPhases(phaseListContainer, taperPhases, isDark, primaryColor, textPrimary, textSecondary);
        });
        container.addView(btnAddPhase);
    }

    private void renderTaperPhases(LinearLayout container, List<TaperPhaseState> taperPhases,
                                   boolean isDark, int primaryColor, int textPrimary, int textSecondary) {
        container.removeAllViews();

        for (int pIdx = 0; pIdx < taperPhases.size(); pIdx++) {
            final int phaseIndex = pIdx;
            TaperPhaseState phase = taperPhases.get(pIdx);

            LinearLayout phaseCard = new LinearLayout(this);
            phaseCard.setOrientation(LinearLayout.VERTICAL);
            phaseCard.setPadding(dpToPx(12), dpToPx(12), dpToPx(12), dpToPx(12));
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.setMargins(0, 0, 0, dpToPx(10));
            phaseCard.setLayoutParams(lp);

            GradientDrawable pd = new GradientDrawable();
            pd.setColor(isDark ? Color.parseColor("#1E1E1E") : Color.parseColor("#F9FAFB"));
            pd.setCornerRadius(dpToPx(10));
            pd.setStroke(dpToPx(1), isDark ? Color.parseColor("#374151") : Color.parseColor("#E5E7EB"));
            phaseCard.setBackground(pd);

            // Header: Phase X title + Delete button
            LinearLayout header = new LinearLayout(this);
            header.setOrientation(LinearLayout.HORIZONTAL);
            header.setGravity(Gravity.CENTER_VERTICAL);

            TextView tvPhaseTitle = new TextView(this);
            tvPhaseTitle.setText("Phase " + (phaseIndex + 1));
            tvPhaseTitle.setTextSize(15);
            tvPhaseTitle.setTypeface(Typeface.DEFAULT_BOLD);
            tvPhaseTitle.setTextColor(primaryColor);
            LinearLayout.LayoutParams hlp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f);
            tvPhaseTitle.setLayoutParams(hlp);
            header.addView(tvPhaseTitle);

            if (taperPhases.size() > 1) {
                Button btnRemove = new Button(this);
                btnRemove.setText("✕ Remove");
                btnRemove.setTextSize(11);
                styleRoundedButton(btnRemove, Color.parseColor("#EF4444"), Color.WHITE);
                btnRemove.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, dpToPx(36)));
                btnRemove.setOnClickListener(v -> {
                    taperPhases.remove(phaseIndex);
                    renderTaperPhases(container, taperPhases, isDark, primaryColor, textPrimary, textSecondary);
                });
                header.addView(btnRemove);
            }
            phaseCard.addView(header);

            // Duration input
            LinearLayout durRow = new LinearLayout(this);
            durRow.setOrientation(LinearLayout.HORIZONTAL);
            durRow.setGravity(Gravity.CENTER_VERTICAL);
            durRow.setPadding(0, dpToPx(6), 0, dpToPx(4));

            TextView tvDurLbl = new TextView(this);
            tvDurLbl.setText("Duration (Days): ");
            tvDurLbl.setTextColor(textPrimary);
            tvDurLbl.setTextSize(13);
            durRow.addView(tvDurLbl);

            EditText etDays = new EditText(this);
            etDays.setText(String.valueOf(phase.durationDays));
            etDays.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
            etDays.setTextSize(13);
            etDays.setLayoutParams(new LinearLayout.LayoutParams(dpToPx(60), ViewGroup.LayoutParams.WRAP_CONTENT));
            etDays.setOnFocusChangeListener((v, hasFocus) -> {
                if (!hasFocus) {
                    try { phase.durationDays = Integer.parseInt(etDays.getText().toString()); } catch (Exception ignored) {}
                }
            });
            durRow.addView(etDays);
            phaseCard.addView(durRow);

            // Frequency buttons for this phase
            HorizontalScrollView pFreqScroll = new HorizontalScrollView(this);
            LinearLayout pFreqRow = new LinearLayout(this);
            pFreqRow.setOrientation(LinearLayout.HORIZONTAL);
            pFreqScroll.addView(pFreqRow);

            int[] freqs = {1, 2, 3, 4, 5, 6};
            List<Button> pfBtns = new ArrayList<>();
            LinearLayout pBadgesContainer = new LinearLayout(this);
            pBadgesContainer.setOrientation(LinearLayout.VERTICAL);

            for (int f : freqs) {
                Button pfb = new Button(this);
                pfb.setText(f + "x");
                pfb.setTextSize(12);
                pfb.setTypeface(Typeface.DEFAULT_BOLD);
                LinearLayout.LayoutParams pflp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, dpToPx(38));
                pflp.setMargins(0, 0, dpToPx(4), 0);
                pfb.setLayoutParams(pflp);

                pfb.setOnClickListener(v -> {
                    phase.frequency = f;
                    for (int i = 0; i < freqs.length; i++) {
                        boolean sel = (freqs[i] == f);
                        styleRoundedButton(pfBtns.get(i), sel ? primaryColor : (isDark ? Color.parseColor("#2C2C2C") : Color.parseColor("#E0E0E0")), sel ? Color.WHITE : textPrimary);
                    }
                    recalcDoseTimes(phase.doseTimes, 8, 0, (14 / Math.max(1, f)), f);
                    renderClickableBadges(pBadgesContainer, phase.doseTimes, isDark, primaryColor, textPrimary, textSecondary);
                });

                pfBtns.add(pfb);
                pFreqRow.addView(pfb);
            }

            for (int i = 0; i < freqs.length; i++) {
                boolean sel = (freqs[i] == phase.frequency);
                styleRoundedButton(pfBtns.get(i), sel ? primaryColor : (isDark ? Color.parseColor("#2C2C2C") : Color.parseColor("#E0E0E0")), sel ? Color.WHITE : textPrimary);
            }
            phaseCard.addView(pFreqScroll);

            // Dose badges for this phase
            phaseCard.addView(pBadgesContainer);
            renderClickableBadges(pBadgesContainer, phase.doseTimes, isDark, primaryColor, textPrimary, textSecondary);

            container.addView(phaseCard);
        }
    }
}
EOF

echo "STEP 2 COMPLETE: Intuitive Dosage, Interval Presets & Clickable Badge UI installed successfully."