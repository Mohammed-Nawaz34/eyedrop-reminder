#!/usr/bin/env bash
set -e

echo "=== [Step 2] Building Complete Native UI (MainActivity.java) ==="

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
import android.content.Intent;
import android.content.res.ColorStateList;
import android.content.res.Configuration;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.RippleDrawable;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.PowerManager;
import android.provider.Settings;
import android.text.InputType;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.EditText;
import android.widget.HorizontalScrollView;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.RadioButton;
import android.widget.RadioGroup;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

import com.example.eyedropreminder.alarms.AlarmScheduler;
import com.example.eyedropreminder.alarms.AlarmSoundService;
import com.example.eyedropreminder.db.DatabaseHelper;
import com.example.eyedropreminder.models.DailyReminderItem;
import com.example.eyedropreminder.models.MedPhase;
import com.example.eyedropreminder.models.Medication;
import com.example.eyedropreminder.utils.DateUtils;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Calendar;
import java.util.List;
import java.util.Locale;

public class MainActivity extends Activity {

    // Brand Colors
    private static final int COLOR_LEFT_PINK_PRIMARY = Color.parseColor("#D81B60");
    private static final int COLOR_LEFT_PINK_ACCENT  = Color.parseColor("#EC407A");
    private static final int COLOR_RIGHT_GREEN_PRIMARY = Color.parseColor("#2E7D32");
    private static final int COLOR_RIGHT_GREEN_ACCENT  = Color.parseColor("#66BB6A");

    // Status Colors
    private static final int COLOR_STATUS_TAKEN_BG   = Color.parseColor("#16A34A");
    private static final int COLOR_STATUS_MISSED_BG  = Color.parseColor("#D97706");
    private static final int COLOR_STATUS_UPCOMING_BG = Color.parseColor("#2563EB");

    // State Variables
    private DatabaseHelper dbHelper;
    private String selectedEye = "LEFT"; // "LEFT" or "RIGHT"
    private int selectedTab = 0; // 0 = Schedule, 1 = Dashboard
    private Calendar currentDate = Calendar.getInstance();

    // UI Root Containers
    private LinearLayout rootLayout;
    private LinearLayout headerLayout;
    private LinearLayout eyeTabContainer;
    private LinearLayout subTabContainer;
    private LinearLayout dateNavContainer;
    private ScrollView contentScrollView;
    private LinearLayout contentContainer;

    // Tab Buttons
    private TextView btnLeftEyeTab;
    private TextView btnRightEyeTab;
    private TextView btnScheduleTab;
    private TextView btnDashboardTab;
    private TextView tvDateDisplay;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        dbHelper = DatabaseHelper.getInstance(this);

        // Stop any ringing alarm immediately when patient opens or resumes the app
        AlarmSoundService.stopRinging(this);

        buildProgrammaticUI();
        checkBatteryOptimization();
    }

    @Override
    protected void onResume() {
        super.onResume();
        AlarmSoundService.stopRinging(this);
        refreshCurrentView();
    }

    private boolean isNightMode() {
        return (getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES;
    }

    private int getSurfaceColor() {
        return isNightMode() ? Color.parseColor("#121212") : Color.parseColor("#F8F9FA");
    }

    private int getCardBgColor() {
        return isNightMode() ? Color.parseColor("#1E1E1E") : Color.parseColor("#FFFFFF");
    }

    private int getCardBorderColor() {
        return isNightMode() ? Color.parseColor("#2D2D2D") : Color.parseColor("#E2E8F0");
    }

    private int getPrimaryTextColor() {
        return isNightMode() ? Color.parseColor("#F1F5F9") : Color.parseColor("#0F172A");
    }

    private int getSecondaryTextColor() {
        return isNightMode() ? Color.parseColor("#94A3B8") : Color.parseColor("#64748B");
    }

    private int getActiveEyePrimaryColor() {
        return "LEFT".equals(selectedEye) ? COLOR_LEFT_PINK_PRIMARY : COLOR_RIGHT_GREEN_PRIMARY;
    }

    private int getActiveEyeAccentColor() {
        return "LEFT".equals(selectedEye) ? COLOR_LEFT_PINK_ACCENT : COLOR_RIGHT_GREEN_ACCENT;
    }

    private void buildProgrammaticUI() {
        rootLayout = new LinearLayout(this);
        rootLayout.setOrientation(LinearLayout.VERTICAL);
        rootLayout.setBackgroundColor(getSurfaceColor());
        rootLayout.setLayoutParams(new ViewGroup.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT));

        // 1. Top Bar
        buildHeader();
        rootLayout.addView(headerLayout);

        // 2. Eye Selector Tabs (Left Pink / Right Green)
        buildEyeTabs();
        rootLayout.addView(eyeTabContainer);

        // 3. Sub Tabs (Today's Schedule vs Medication Dashboard)
        buildSubTabs();
        rootLayout.addView(subTabContainer);

        // 4. Date Navigator (Only for Schedule tab)
        buildDateNavigator();
        rootLayout.addView(dateNavContainer);

        // 5. Scrollable Content Area
        contentScrollView = new ScrollView(this);
        contentScrollView.setLayoutParams(new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, 0, 1.0f));
        contentScrollView.setFillViewport(true);

        contentContainer = new LinearLayout(this);
        contentContainer.setOrientation(LinearLayout.VERTICAL);
        contentContainer.setPadding(dpToPx(16), dpToPx(12), dpToPx(16), dpToPx(32));
        contentScrollView.addView(contentContainer);

        rootLayout.addView(contentScrollView);
        setContentView(rootLayout);

        refreshCurrentView();
    }

    private void buildHeader() {
        headerLayout = new LinearLayout(this);
        headerLayout.setOrientation(LinearLayout.HORIZONTAL);
        headerLayout.setGravity(Gravity.CENTER_VERTICAL);
        headerLayout.setPadding(dpToPx(16), dpToPx(12), dpToPx(16), dpToPx(12));
        headerLayout.setBackgroundColor(getCardBgColor());

        LinearLayout titleCol = new LinearLayout(this);
        titleCol.setOrientation(LinearLayout.VERTICAL);
        titleCol.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));

        TextView tvTitle = new TextView(this);
        tvTitle.setText("Eye Drop Recovery");
        tvTitle.setTextSize(TypedValue.COMPLEX_UNIT_SP, 20);
        tvTitle.setTypeface(Typeface.DEFAULT_BOLD);
        tvTitle.setTextColor(getPrimaryTextColor());
        titleCol.addView(tvTitle);

        TextView tvSub = new TextView(this);
        tvSub.setText("Post-Cataract Surgery Manager");
        tvSub.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        tvSub.setTextColor(getSecondaryTextColor());
        titleCol.addView(tvSub);

        headerLayout.addView(titleCol);

        // Anti-Washout Stagger Settings Button
        Button btnStagger = new Button(this);
        btnStagger.setText("⚙ Anti-Washout");
        btnStagger.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnStagger.setTypeface(Typeface.DEFAULT_BOLD);
        btnStagger.setTextColor(getPrimaryTextColor());
        btnStagger.setBackground(createPillDrawable(getCardBorderColor(), dpToPx(16)));
        btnStagger.setPadding(dpToPx(12), dpToPx(6), dpToPx(12), dpToPx(6));
        btnStagger.setOnClickListener(v -> showStaggerDelayDialog());
        headerLayout.addView(btnStagger);
    }

    private void buildEyeTabs() {
        eyeTabContainer = new LinearLayout(this);
        eyeTabContainer.setOrientation(LinearLayout.HORIZONTAL);
        eyeTabContainer.setPadding(dpToPx(16), dpToPx(10), dpToPx(16), dpToPx(6));

        btnLeftEyeTab = new TextView(this);
        btnLeftEyeTab.setText("LEFT EYE (Pink)");
        btnLeftEyeTab.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        btnLeftEyeTab.setTypeface(Typeface.DEFAULT_BOLD);
        btnLeftEyeTab.setGravity(Gravity.CENTER);
        btnLeftEyeTab.setPadding(0, dpToPx(12), 0, dpToPx(12));
        LinearLayout.LayoutParams lpLeft = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f);
        lpLeft.setMarginEnd(dpToPx(8));
        btnLeftEyeTab.setLayoutParams(lpLeft);
        btnLeftEyeTab.setOnClickListener(v -> {
            selectedEye = "LEFT";
            updateTabStyles();
            refreshCurrentView();
        });
        eyeTabContainer.addView(btnLeftEyeTab);

        btnRightEyeTab = new TextView(this);
        btnRightEyeTab.setText("RIGHT EYE (Green)");
        btnRightEyeTab.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        btnRightEyeTab.setTypeface(Typeface.DEFAULT_BOLD);
        btnRightEyeTab.setGravity(Gravity.CENTER);
        btnRightEyeTab.setPadding(0, dpToPx(12), 0, dpToPx(12));
        LinearLayout.LayoutParams lpRight = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f);
        btnRightEyeTab.setLayoutParams(lpRight);
        btnRightEyeTab.setOnClickListener(v -> {
            selectedEye = "RIGHT";
            updateTabStyles();
            refreshCurrentView();
        });
        eyeTabContainer.addView(btnRightEyeTab);
    }

    private void buildSubTabs() {
        subTabContainer = new LinearLayout(this);
        subTabContainer.setOrientation(LinearLayout.HORIZONTAL);
        subTabContainer.setPadding(dpToPx(16), dpToPx(4), dpToPx(16), dpToPx(8));

        btnScheduleTab = new TextView(this);
        btnScheduleTab.setText("Today's Schedule");
        btnScheduleTab.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        btnScheduleTab.setTypeface(Typeface.DEFAULT_BOLD);
        btnScheduleTab.setGravity(Gravity.CENTER);
        btnScheduleTab.setPadding(0, dpToPx(8), 0, dpToPx(8));
        LinearLayout.LayoutParams lpSched = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f);
        lpSched.setMarginEnd(dpToPx(8));
        btnScheduleTab.setLayoutParams(lpSched);
        btnScheduleTab.setOnClickListener(v -> {
            selectedTab = 0;
            updateTabStyles();
            refreshCurrentView();
        });
        subTabContainer.addView(btnScheduleTab);

        btnDashboardTab = new TextView(this);
        btnDashboardTab.setText("Medication Dashboard");
        btnDashboardTab.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        btnDashboardTab.setTypeface(Typeface.DEFAULT_BOLD);
        btnDashboardTab.setGravity(Gravity.CENTER);
        btnDashboardTab.setPadding(0, dpToPx(8), 0, dpToPx(8));
        LinearLayout.LayoutParams lpDash = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f);
        btnDashboardTab.setLayoutParams(lpDash);
        btnDashboardTab.setOnClickListener(v -> {
            selectedTab = 1;
            updateTabStyles();
            refreshCurrentView();
        });
        subTabContainer.addView(btnDashboardTab);
    }

    private void buildDateNavigator() {
        dateNavContainer = new LinearLayout(this);
        dateNavContainer.setOrientation(LinearLayout.HORIZONTAL);
        dateNavContainer.setGravity(Gravity.CENTER_VERTICAL);
        dateNavContainer.setPadding(dpToPx(16), dpToPx(4), dpToPx(16), dpToPx(10));

        Button btnPrev = new Button(this);
        btnPrev.setText("◀ PREV");
        btnPrev.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnPrev.setTypeface(Typeface.DEFAULT_BOLD);
        btnPrev.setTextColor(getPrimaryTextColor());
        btnPrev.setBackground(createCardDrawable(getCardBgColor(), getCardBorderColor(), dpToPx(8)));
        btnPrev.setOnClickListener(v -> {
            currentDate.add(Calendar.DAY_OF_MONTH, -1);
            refreshCurrentView();
        });
        dateNavContainer.addView(btnPrev);

        tvDateDisplay = new TextView(this);
        tvDateDisplay.setLayoutParams(new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));
        tvDateDisplay.setGravity(Gravity.CENTER);
        tvDateDisplay.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        tvDateDisplay.setTypeface(Typeface.DEFAULT_BOLD);
        tvDateDisplay.setTextColor(getPrimaryTextColor());
        tvDateDisplay.setOnClickListener(v -> {
            // Jump to Today or open date picker
            currentDate = Calendar.getInstance();
            refreshCurrentView();
        });
        dateNavContainer.addView(tvDateDisplay);

        Button btnNext = new Button(this);
        btnNext.setText("NEXT ▶");
        btnNext.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnNext.setTypeface(Typeface.DEFAULT_BOLD);
        btnNext.setTextColor(getPrimaryTextColor());
        btnNext.setBackground(createCardDrawable(getCardBgColor(), getCardBorderColor(), dpToPx(8)));
        btnNext.setOnClickListener(v -> {
            currentDate.add(Calendar.DAY_OF_MONTH, 1);
            refreshCurrentView();
        });
        dateNavContainer.addView(btnNext);
    }

    private void updateTabStyles() {
        boolean isLeft = "LEFT".equals(selectedEye);

        // Eye Tabs Styling
        if (isLeft) {
            btnLeftEyeTab.setBackground(createPillDrawable(COLOR_LEFT_PINK_PRIMARY, dpToPx(12)));
            btnLeftEyeTab.setTextColor(Color.WHITE);

            btnRightEyeTab.setBackground(createPillDrawable(getCardBgColor(), dpToPx(12)));
            btnRightEyeTab.setTextColor(getSecondaryTextColor());
        } else {
            btnLeftEyeTab.setBackground(createPillDrawable(getCardBgColor(), dpToPx(12)));
            btnLeftEyeTab.setTextColor(getSecondaryTextColor());

            btnRightEyeTab.setBackground(createPillDrawable(COLOR_RIGHT_GREEN_PRIMARY, dpToPx(12)));
            btnRightEyeTab.setTextColor(Color.WHITE);
        }

        // Sub Tabs Styling
        int activeColor = getActiveEyePrimaryColor();
        if (selectedTab == 0) {
            btnScheduleTab.setBackground(createPillDrawable(activeColor, dpToPx(8)));
            btnScheduleTab.setTextColor(Color.WHITE);

            btnDashboardTab.setBackground(createPillDrawable(getCardBgColor(), dpToPx(8)));
            btnDashboardTab.setTextColor(getSecondaryTextColor());
            dateNavContainer.setVisibility(View.VISIBLE);
        } else {
            btnScheduleTab.setBackground(createPillDrawable(getCardBgColor(), dpToPx(8)));
            btnScheduleTab.setTextColor(getSecondaryTextColor());

            btnDashboardTab.setBackground(createPillDrawable(activeColor, dpToPx(8)));
            btnDashboardTab.setTextColor(Color.WHITE);
            dateNavContainer.setVisibility(View.GONE);
        }
    }

    private void refreshCurrentView() {
        updateTabStyles();
        contentContainer.removeAllViews();

        if (selectedTab == 0) {
            renderScheduleView();
        } else {
            renderDashboardView();
        }
    }

    // ==========================================
    // 1. TODAY'S SCHEDULE VIEW
    // ==========================================

    private void renderScheduleView() {
        String yyyyMmDd = DateUtils.formatYyyyMmDd(currentDate);
        String humanDate = DateUtils.formatHumanDate(currentDate);
        boolean isToday = DateUtils.isToday(currentDate);

        tvDateDisplay.setText(humanDate + (isToday ? " (TODAY)" : ""));

        List<DailyReminderItem> items = dbHelper.getDailySchedule(selectedEye, yyyyMmDd);

        if (items.isEmpty()) {
            renderEmptySchedule();
            return;
        }

        int takenCount = 0;
        for (DailyReminderItem item : items) {
            if (item.isTaken()) takenCount++;
        }

        // Progress Pill Card
        LinearLayout progressCard = new LinearLayout(this);
        progressCard.setOrientation(LinearLayout.HORIZONTAL);
        progressCard.setGravity(Gravity.CENTER_VERTICAL);
        progressCard.setPadding(dpToPx(16), dpToPx(12), dpToPx(16), dpToPx(12));
        progressCard.setBackground(createCardDrawable(getCardBgColor(), getCardBorderColor(), dpToPx(12)));
        LinearLayout.LayoutParams lpProgress = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lpProgress.setMargins(0, 0, 0, dpToPx(16));
        progressCard.setLayoutParams(lpProgress);

        TextView tvProg = new TextView(this);
        tvProg.setText("Daily Progress: " + takenCount + " of " + items.size() + " doses completed");
        tvProg.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvProg.setTypeface(Typeface.DEFAULT_BOLD);
        tvProg.setTextColor(getActiveEyePrimaryColor());
        progressCard.addView(tvProg);

        contentContainer.addView(progressCard);

        // Reminder Cards
        for (DailyReminderItem item : items) {
            contentContainer.addView(createScheduleCard(item, yyyyMmDd));
        }
    }

    private void renderEmptySchedule() {
        LinearLayout emptyLayout = new LinearLayout(this);
        emptyLayout.setOrientation(LinearLayout.VERTICAL);
        emptyLayout.setGravity(Gravity.CENTER);
        emptyLayout.setPadding(dpToPx(24), dpToPx(48), dpToPx(24), dpToPx(48));

        TextView tvIcon = new TextView(this);
        tvIcon.setText("💧");
        tvIcon.setTextSize(TypedValue.COMPLEX_UNIT_SP, 48);
        tvIcon.setGravity(Gravity.CENTER);
        emptyLayout.addView(tvIcon);

        TextView tvMsg = new TextView(this);
        tvMsg.setText("No eye drops scheduled for " + selectedEye + " EYE on this date.");
        tvMsg.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
        tvMsg.setTypeface(Typeface.DEFAULT_BOLD);
        tvMsg.setTextColor(getPrimaryTextColor());
        tvMsg.setGravity(Gravity.CENTER);
        tvMsg.setPadding(0, dpToPx(12), 0, dpToPx(16));
        emptyLayout.addView(tvMsg);

        Button btnAdd = new Button(this);
        btnAdd.setText("+ ADD MEDICATION");
        btnAdd.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        btnAdd.setTypeface(Typeface.DEFAULT_BOLD);
        btnAdd.setTextColor(Color.WHITE);
        btnAdd.setBackground(createPillDrawable(getActiveEyePrimaryColor(), dpToPx(10)));
        btnAdd.setPadding(dpToPx(24), dpToPx(12), dpToPx(24), dpToPx(12));
        btnAdd.setOnClickListener(v -> showAddMedicationDialog());
        emptyLayout.addView(btnAdd);

        contentContainer.addView(emptyLayout);
    }

    private View createScheduleCard(DailyReminderItem item, String yyyyMmDd) {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setPadding(dpToPx(16), dpToPx(16), dpToPx(16), dpToPx(16));
        card.setBackground(createCardDrawable(getCardBgColor(), getCardBorderColor(), dpToPx(14)));
        LinearLayout.LayoutParams lpCard = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lpCard.setMargins(0, 0, 0, dpToPx(14));
        card.setLayoutParams(lpCard);

        // Row 1: Time + Status Badge
        LinearLayout topRow = new LinearLayout(this);
        topRow.setOrientation(LinearLayout.HORIZONTAL);
        topRow.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvTime = new TextView(this);
        tvTime.setText(DateUtils.formatDisplayTime(item.getEffectiveScheduledTime()));
        tvTime.setTextSize(TypedValue.COMPLEX_UNIT_SP, 20);
        tvTime.setTypeface(Typeface.DEFAULT_BOLD);
        tvTime.setTextColor(getPrimaryTextColor());
        topRow.addView(tvTime);

        View spacer = new View(this);
        topRow.addView(spacer, new LinearLayout.LayoutParams(0, 1, 1.0f));

        TextView tvBadge = new TextView(this);
        tvBadge.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
        tvBadge.setTypeface(Typeface.DEFAULT_BOLD);
        tvBadge.setPadding(dpToPx(10), dpToPx(4), dpToPx(10), dpToPx(4));

        if (item.isTaken()) {
            tvBadge.setText("✓ TAKEN (" + item.getTakenTime() + ")");
            tvBadge.setTextColor(Color.WHITE);
            tvBadge.setBackground(createPillDrawable(COLOR_STATUS_TAKEN_BG, dpToPx(6)));
        } else if (item.isMissed()) {
            tvBadge.setText("! MISSED");
            tvBadge.setTextColor(Color.WHITE);
            tvBadge.setBackground(createPillDrawable(COLOR_STATUS_MISSED_BG, dpToPx(6)));
        } else {
            tvBadge.setText("UPCOMING");
            tvBadge.setTextColor(Color.WHITE);
            tvBadge.setBackground(createPillDrawable(COLOR_STATUS_UPCOMING_BG, dpToPx(6)));
        }
        topRow.addView(tvBadge);
        card.addView(topRow);

        // Stagger Indicator (if anti-washout was applied)
        if (item.getStaggerOffsetMinutes() > 0) {
            TextView tvStagger = new TextView(this);
            tvStagger.setText("⏳ +" + item.getStaggerOffsetMinutes() + "m Staggered to prevent washout");
            tvStagger.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
            tvStagger.setTextColor(COLOR_STATUS_MISSED_BG);
            tvStagger.setPadding(0, dpToPx(2), 0, dpToPx(2));
            card.addView(tvStagger);
        }

        // Row 2: Medication Name
        TextView tvName = new TextView(this);
        tvName.setText(item.getMedName());
        tvName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 16);
        tvName.setTypeface(Typeface.DEFAULT_BOLD);
        tvName.setTextColor(getActiveEyePrimaryColor());
        tvName.setPadding(0, dpToPx(6), 0, dpToPx(2));
        card.addView(tvName);

        // Row 3: Phase / Dose Info
        TextView tvPhaseInfo = new TextView(this);
        tvPhaseInfo.setText(item.getPhaseName() + " • Dose " + (item.getDoseIndex() + 1));
        tvPhaseInfo.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        tvPhaseInfo.setTextColor(getSecondaryTextColor());
        tvPhaseInfo.setPadding(0, 0, 0, dpToPx(12));
        card.addView(tvPhaseInfo);

        // Row 4: Action Button (Prominent, High-Contrast [ ✓ MARK AS TAKEN ])
        if (!item.isTaken()) {
            Button btnTake = new Button(this);
            btnTake.setText("✓ MARK AS TAKEN");
            btnTake.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            btnTake.setTypeface(Typeface.DEFAULT_BOLD);
            btnTake.setTextColor(Color.WHITE);
            btnTake.setBackground(createPillDrawable(getActiveEyePrimaryColor(), dpToPx(10)));
            btnTake.setPadding(0, dpToPx(14), 0, dpToPx(14));
            LinearLayout.LayoutParams lpBtn = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(52));
            btnTake.setLayoutParams(lpBtn);
            btnTake.setOnClickListener(v -> {
                String nowTime = DateUtils.getCurrentHhMm();
                dbHelper.markDoseTaken(item.getMedId(), item.getDoseIndex(), yyyyMmDd, nowTime);
                AlarmScheduler.scheduleAll(this);
                refreshCurrentView();
                Toast.makeText(this, "Dose marked as taken at " + nowTime, Toast.LENGTH_SHORT).show();
            });
            card.addView(btnTake);
        } else {
            // Option to Untake if pressed accidentally
            TextView tvUndo = new TextView(this);
            tvUndo.setText("Tap to undo taken status");
            tvUndo.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
            tvUndo.setTextColor(getSecondaryTextColor());
            tvUndo.setGravity(Gravity.CENTER);
            tvUndo.setPadding(0, dpToPx(8), 0, 0);
            tvUndo.setOnClickListener(v -> {
                dbHelper.markDoseUntaken(item.getMedId(), item.getDoseIndex(), yyyyMmDd);
                AlarmScheduler.scheduleAll(this);
                refreshCurrentView();
            });
            card.addView(tvUndo);
        }

        return card;
    }

    // ==========================================
    // 2. MEDICATION DASHBOARD VIEW
    // ==========================================

    private void renderDashboardView() {
        // Add Medication Top Action
        Button btnAdd = new Button(this);
        btnAdd.setText("+ ADD NEW MEDICATION (" + selectedEye + " EYE)");
        btnAdd.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        btnAdd.setTypeface(Typeface.DEFAULT_BOLD);
        btnAdd.setTextColor(Color.WHITE);
        btnAdd.setBackground(createPillDrawable(getActiveEyePrimaryColor(), dpToPx(10)));
        btnAdd.setPadding(0, dpToPx(14), 0, dpToPx(14));
        LinearLayout.LayoutParams lpAdd = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(52));
        lpAdd.setMargins(0, 0, 0, dpToPx(16));
        btnAdd.setLayoutParams(lpAdd);
        btnAdd.setOnClickListener(v -> showAddMedicationDialog());
        contentContainer.addView(btnAdd);

        List<Medication> meds = dbHelper.getMedicationsForEye(selectedEye);

        if (meds.isEmpty()) {
            TextView tvEmpty = new TextView(this);
            tvEmpty.setText("No medications added for " + selectedEye + " EYE yet.\nTap the button above to add one.");
            tvEmpty.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            tvEmpty.setTextColor(getSecondaryTextColor());
            tvEmpty.setGravity(Gravity.CENTER);
            tvEmpty.setPadding(dpToPx(24), dpToPx(32), dpToPx(24), dpToPx(32));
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
        card.setPadding(dpToPx(16), dpToPx(16), dpToPx(16), dpToPx(16));
        card.setBackground(createCardDrawable(getCardBgColor(), getCardBorderColor(), dpToPx(14)));
        LinearLayout.LayoutParams lpCard = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lpCard.setMargins(0, 0, 0, dpToPx(14));
        card.setLayoutParams(lpCard);

        // Header: Name + Badge
        LinearLayout header = new LinearLayout(this);
        header.setOrientation(LinearLayout.HORIZONTAL);
        header.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvName = new TextView(this);
        tvName.setText(med.getName());
        tvName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 17);
        tvName.setTypeface(Typeface.DEFAULT_BOLD);
        tvName.setTextColor(getActiveEyePrimaryColor());
        header.addView(tvName);

        View sp = new View(this);
        header.addView(sp, new LinearLayout.LayoutParams(0, 1, 1.0f));

        TextView tvType = new TextView(this);
        tvType.setText(med.isTapering() ? "GRADUAL TAPERING" : "STANDARD FIXED");
        tvType.setTextSize(TypedValue.COMPLEX_UNIT_SP, 10);
        tvType.setTypeface(Typeface.DEFAULT_BOLD);
        tvType.setTextColor(getSecondaryTextColor());
        tvType.setPadding(dpToPx(8), dpToPx(3), dpToPx(8), dpToPx(3));
        tvType.setBackground(createPillDrawable(getCardBorderColor(), dpToPx(4)));
        header.addView(tvType);

        card.addView(header);

        // Start Date
        TextView tvStart = new TextView(this);
        tvStart.setText("Started: " + med.getStartDate());
        tvStart.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        tvStart.setTextColor(getSecondaryTextColor());
        tvStart.setPadding(0, dpToPx(4), 0, dpToPx(8));
        card.addView(tvStart);

        // Phases & Timings List
        List<MedPhase> phases = dbHelper.getPhasesForMedication(med.getId());
        for (int i = 0; i < phases.size(); i++) {
            MedPhase ph = phases.get(i);
            LinearLayout phRow = new LinearLayout(this);
            phRow.setOrientation(LinearLayout.VERTICAL);
            phRow.setPadding(dpToPx(10), dpToPx(8), dpToPx(10), dpToPx(8));
            phRow.setBackground(createCardDrawable(getSurfaceColor(), getCardBorderColor(), dpToPx(8)));
            LinearLayout.LayoutParams lpPh = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lpPh.setMargins(0, 0, 0, dpToPx(6));
            phRow.setLayoutParams(lpPh);

            TextView tvPhTitle = new TextView(this);
            String title = med.isTapering()
                    ? ("Phase " + (i + 1) + ": " + ph.getDropsPerDay() + " drops/day for " + ph.getDurationDays() + " days")
                    : (ph.getDropsPerDay() + " drops/day for " + ph.getDurationDays() + " days");
            tvPhTitle.setText(title);
            tvPhTitle.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            tvPhTitle.setTypeface(Typeface.DEFAULT_BOLD);
            tvPhTitle.setTextColor(getPrimaryTextColor());
            phRow.addView(tvPhTitle);

            // Time chips
            HorizontalScrollView timeScroll = new HorizontalScrollView(this);
            LinearLayout timeContainer = new LinearLayout(this);
            timeContainer.setOrientation(LinearLayout.HORIZONTAL);
            timeContainer.setPadding(0, dpToPx(4), 0, 0);

            for (String t : ph.getScheduledTimesList()) {
                TextView chip = new TextView(this);
                chip.setText(DateUtils.formatDisplayTime(t));
                chip.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
                chip.setTextColor(getPrimaryTextColor());
                chip.setBackground(createPillDrawable(getCardBgColor(), dpToPx(4)));
                chip.setPadding(dpToPx(8), dpToPx(4), dpToPx(8), dpToPx(4));
                LinearLayout.LayoutParams lpChip = new LinearLayout.LayoutParams(
                        ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT);
                lpChip.setMarginEnd(dpToPx(6));
                chip.setLayoutParams(lpChip);
                timeContainer.addView(chip);
            }
            timeScroll.addView(timeContainer);
            phRow.addView(timeScroll);

            card.addView(phRow);
        }

        // Actions: [ Edit Timings ]  [ Delete ]
        LinearLayout actionRow = new LinearLayout(this);
        actionRow.setOrientation(LinearLayout.HORIZONTAL);
        actionRow.setPadding(0, dpToPx(8), 0, 0);

        Button btnEdit = new Button(this);
        btnEdit.setText("⏰ EDIT TIMINGS");
        btnEdit.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnEdit.setTypeface(Typeface.DEFAULT_BOLD);
        btnEdit.setTextColor(getActiveEyePrimaryColor());
        btnEdit.setBackground(createCardDrawable(getCardBgColor(), getActiveEyePrimaryColor(), dpToPx(8)));
        LinearLayout.LayoutParams lpEdit = new LinearLayout.LayoutParams(0, dpToPx(44), 1.0f);
        lpEdit.setMarginEnd(dpToPx(8));
        btnEdit.setLayoutParams(lpEdit);
        btnEdit.setOnClickListener(v -> showEditTimingsDialog(med, phases));
        actionRow.addView(btnEdit);

        Button btnDelete = new Button(this);
        btnDelete.setText("🗑 DELETE");
        btnDelete.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnDelete.setTypeface(Typeface.DEFAULT_BOLD);
        btnDelete.setTextColor(Color.parseColor("#EF4444"));
        btnDelete.setBackground(createCardDrawable(getCardBgColor(), Color.parseColor("#EF4444"), dpToPx(8)));
        LinearLayout.LayoutParams lpDel = new LinearLayout.LayoutParams(0, dpToPx(44), 1.0f);
        btnDelete.setLayoutParams(lpDel);
        btnDelete.setOnClickListener(v -> confirmDeleteMedication(med));
        actionRow.addView(btnDelete);

        card.addView(actionRow);
        return card;
    }

    // ==========================================
    // 3. ADD MEDICATION DIALOG
    // ==========================================

    private void showAddMedicationDialog() {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle("Add Medication (" + selectedEye + " Eye)");

        ScrollView scroll = new ScrollView(this);
        LinearLayout form = new LinearLayout(this);
        form.setOrientation(LinearLayout.VERTICAL);
        form.setPadding(dpToPx(20), dpToPx(12), dpToPx(20), dpToPx(12));
        scroll.addView(form);

        // Name input + Quick Chips
        TextView tvNameLabel = new TextView(this);
        tvNameLabel.setText("Medication Name:");
        tvNameLabel.setTypeface(Typeface.DEFAULT_BOLD);
        tvNameLabel.setTextColor(getPrimaryTextColor());
        form.addView(tvNameLabel);

        EditText etName = new EditText(this);
        etName.setHint("e.g. Prednisolone / Moxifloxacin");
        form.addView(etName);

        // Quick suggestions
        HorizontalScrollView chipScroll = new HorizontalScrollView(this);
        LinearLayout chipContainer = new LinearLayout(this);
        chipContainer.setOrientation(LinearLayout.HORIZONTAL);
        chipContainer.setPadding(0, dpToPx(4), 0, dpToPx(12));

        String[] quickMeds = {"Prednisolone", "Moxifloxacin", "Nevanac", "Ketorolac", "Timolol", "Lubricant"};
        for (String qm : quickMeds) {
            Button chip = new Button(this);
            chip.setText(qm);
            chip.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
            chip.setTextColor(getPrimaryTextColor());
            chip.setBackground(createPillDrawable(getCardBorderColor(), dpToPx(12)));
            chip.setPadding(dpToPx(10), dpToPx(4), dpToPx(10), dpToPx(4));
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.WRAP_CONTENT, dpToPx(34));
            lp.setMarginEnd(dpToPx(6));
            chip.setLayoutParams(lp);
            chip.setOnClickListener(v -> etName.setText(qm));
            chipContainer.addView(chip);
        }
        chipScroll.addView(chipContainer);
        form.addView(chipScroll);

        // Schedule Type Radio (Clean IDs so buttons never stick)
        TextView tvTypeLabel = new TextView(this);
        tvTypeLabel.setText("Schedule Pattern:");
        tvTypeLabel.setTypeface(Typeface.DEFAULT_BOLD);
        tvTypeLabel.setTextColor(getPrimaryTextColor());
        form.addView(tvTypeLabel);

        RadioGroup rgType = new RadioGroup(this);
        rgType.setOrientation(RadioGroup.VERTICAL);

        RadioButton rbFixed = new RadioButton(this);
        rbFixed.setId(View.generateViewId());
        rbFixed.setText("Standard Fixed Schedule (Same frequency every day)");
        rbFixed.setTextColor(getPrimaryTextColor());
        rgType.addView(rbFixed);

        RadioButton rbTapering = new RadioButton(this);
        rbTapering.setId(View.generateViewId());
        rbTapering.setText("Gradual Tapering (e.g. 4x -> 3x -> 2x -> 1x)");
        rbTapering.setTextColor(getPrimaryTextColor());
        rgType.addView(rbTapering);

        rbFixed.setChecked(true);
        form.addView(rgType);

        // Dynamic Sub-container for parameters
        LinearLayout dynamicParams = new LinearLayout(this);
        dynamicParams.setOrientation(LinearLayout.VERTICAL);
        dynamicParams.setPadding(0, dpToPx(12), 0, 0);
        form.addView(dynamicParams);

        // Helper to rebuild dynamic fields
        Runnable rebuildParams = () -> {
            dynamicParams.removeAllViews();
            if (rbFixed.isChecked()) {
                buildFixedScheduleForm(dynamicParams);
            } else {
                buildTaperingScheduleForm(dynamicParams);
            }
        };

        rgType.setOnCheckedChangeListener((group, checkedId) -> rebuildParams.run());
        rebuildParams.run();

        builder.setView(scroll);
        builder.setPositiveButton("SAVE MEDICATION", null);
        builder.setNegativeButton("CANCEL", null);

        AlertDialog dialog = builder.create();
        dialog.show();

        // Override Positive Button to validate inputs
        dialog.getButton(DialogInterface.BUTTON_POSITIVE).setOnClickListener(v -> {
            String name = etName.getText().toString().trim();
            if (name.isEmpty()) {
                etName.setError("Medication name is required");
                return;
            }

            boolean isTaper = rbTapering.isChecked();
            List<MedPhase> phasesToSave = new ArrayList<>();

            if (!isTaper) {
                // Parse Fixed Form
                EditText etDays = dynamicParams.findViewWithTag("fixed_days");
                EditText etDrops = dynamicParams.findViewWithTag("fixed_drops");
                int days = parseIntOrDefault(etDays != null ? etDays.getText().toString() : "21", 21);
                int drops = parseIntOrDefault(etDrops != null ? etDrops.getText().toString() : "4", 4);

                // Collect time blocks
                List<String> times = new ArrayList<>();
                LinearLayout timeBox = dynamicParams.findViewWithTag("fixed_time_box");
                if (timeBox != null) {
                    for (int i = 0; i < timeBox.getChildCount(); i++) {
                        View child = timeBox.getChildAt(i);
                        if (child instanceof Button) {
                            times.add((String) child.getTag());
                        }
                    }
                }

                if (times.isEmpty()) {
                    times = DateUtils.generateEvenlySpacedTimes(drops, "08:00");
                }

                MedPhase phase = new MedPhase(0, 0, 0, days, drops, times);
                phasesToSave.add(phase);
            } else {
                // Parse Tapering Form
                LinearLayout taperList = dynamicParams.findViewWithTag("taper_phase_list");
                if (taperList != null) {
                    for (int i = 0; i < taperList.getChildCount(); i++) {
                        View pView = taperList.getChildAt(i);
                        EditText etPdays = pView.findViewWithTag("p_days_" + i);
                        EditText etPdrops = pView.findViewWithTag("p_drops_" + i);
                        int pDays = parseIntOrDefault(etPdays != null ? etPdays.getText().toString() : "7", 7);
                        int pDrops = parseIntOrDefault(etPdrops != null ? etPdrops.getText().toString() : "4", 4);

                        List<String> times = new ArrayList<>();
                        LinearLayout pTimeBox = pView.findViewWithTag("p_time_box_" + i);
                        if (pTimeBox != null) {
                            for (int k = 0; k < pTimeBox.getChildCount(); k++) {
                                View child = pTimeBox.getChildAt(k);
                                if (child instanceof Button) {
                                    times.add((String) child.getTag());
                                }
                            }
                        }
                        if (times.isEmpty()) {
                            times = DateUtils.generateEvenlySpacedTimes(pDrops, "08:00");
                        }
                        phasesToSave.add(new MedPhase(0, 0, i, pDays, pDrops, times));
                    }
                }
            }

            // Save to DB
            Medication med = new Medication(name, selectedEye, isTaper, DateUtils.getCurrentDateYyyyMmDd(), true, "");
            dbHelper.addMedication(med, phasesToSave);
            AlarmScheduler.scheduleAll(this);

            dialog.dismiss();
            refreshCurrentView();
            Toast.makeText(this, name + " added successfully!", Toast.LENGTH_SHORT).show();
        });
    }

    private void buildFixedScheduleForm(LinearLayout container) {
        TextView tvDays = new TextView(this);
        tvDays.setText("Duration (Days):");
        container.addView(tvDays);

        EditText etDays = new EditText(this);
        etDays.setText("21");
        etDays.setInputType(InputType.TYPE_CLASS_NUMBER);
        etDays.setTag("fixed_days");
        container.addView(etDays);

        TextView tvDrops = new TextView(this);
        tvDrops.setText("Drops Per Day (1x to 6x):");
        tvDrops.setPadding(0, dpToPx(8), 0, 0);
        container.addView(tvDrops);

        EditText etDrops = new EditText(this);
        etDrops.setText("4");
        etDrops.setInputType(InputType.TYPE_CLASS_NUMBER);
        etDrops.setTag("fixed_drops");
        container.addView(etDrops);

        // Dose Timings Section
        TextView tvTimingHeader = new TextView(this);
        tvTimingHeader.setText("Dose Timings (Tap clock blocks to adjust):");
        tvTimingHeader.setTypeface(Typeface.DEFAULT_BOLD);
        tvTimingHeader.setPadding(0, dpToPx(12), 0, dpToPx(4));
        container.addView(tvTimingHeader);

        LinearLayout timeBox = new LinearLayout(this);
        timeBox.setOrientation(LinearLayout.VERTICAL);
        timeBox.setTag("fixed_time_box");
        container.addView(timeBox);

        Runnable refreshTimeBlocks = () -> {
            timeBox.removeAllViews();
            int count = parseIntOrDefault(etDrops.getText().toString(), 4);
            count = Math.max(1, Math.min(6, count));
            List<String> defaultTimes = DateUtils.generateEvenlySpacedTimes(count, "08:00");

            for (int i = 0; i < defaultTimes.size(); i++) {
                final int doseIdx = i;
                String t = defaultTimes.get(i);

                Button btnClock = new Button(this);
                btnClock.setText("Dose " + (doseIdx + 1) + ":  " + DateUtils.formatDisplayTime(t));
                btnClock.setTag(t);
                btnClock.setBackground(createCardDrawable(getSurfaceColor(), getCardBorderColor(), dpToPx(8)));
                btnClock.setPadding(dpToPx(12), dpToPx(8), dpToPx(12), dpToPx(8));
                LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(44));
                lp.setMargins(0, 0, 0, dpToPx(6));
                btnClock.setLayoutParams(lp);

                btnClock.setOnClickListener(v -> {
                    String current = (String) btnClock.getTag();
                    int curH = 8, curM = 0;
                    try {
                        String[] parts = current.split(":");
                        curH = Integer.parseInt(parts[0]);
                        curM = Integer.parseInt(parts[1]);
                    } catch (Exception ignored) {}

                    new TimePickerDialog(this, (view, hourOfDay, minute) -> {
                        String formatted = String.format(Locale.US, "%02d:%02d", hourOfDay, minute);
                        btnClock.setTag(formatted);
                        btnClock.setText("Dose " + (doseIdx + 1) + ":  " + DateUtils.formatDisplayTime(formatted));
                    }, curH, curM, false).show();
                });

                timeBox.addView(btnClock);
            }
        };

        etDrops.setOnFocusChangeListener((v, hasFocus) -> {
            if (!hasFocus) refreshTimeBlocks.run();
        });
        refreshTimeBlocks.run();
    }

    private void buildTaperingScheduleForm(LinearLayout container) {
        TextView tvDesc = new TextView(this);
        tvDesc.setText("Configure each tapering step (e.g. 4 drops -> 3 drops -> 2 drops -> 1 drop):");
        tvDesc.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        tvDesc.setTextColor(getSecondaryTextColor());
        tvDesc.setPadding(0, 0, 0, dpToPx(8));
        container.addView(tvDesc);

        LinearLayout phaseList = new LinearLayout(this);
        phaseList.setOrientation(LinearLayout.VERTICAL);
        phaseList.setTag("taper_phase_list");
        container.addView(phaseList);

        int[] defaultDrops = {4, 3, 2, 1};
        for (int i = 0; i < defaultDrops.length; i++) {
            phaseList.addView(createTaperPhaseView(i, 7, defaultDrops[i]));
        }
    }

    private View createTaperPhaseView(int phaseIndex, int defaultDays, int defaultDrops) {
        LinearLayout pCard = new LinearLayout(this);
        pCard.setOrientation(LinearLayout.VERTICAL);
        pCard.setPadding(dpToPx(12), dpToPx(10), dpToPx(12), dpToPx(10));
        pCard.setBackground(createCardDrawable(getSurfaceColor(), getCardBorderColor(), dpToPx(8)));
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.setMargins(0, 0, 0, dpToPx(8));
        pCard.setLayoutParams(lp);

        TextView tvPhaseTitle = new TextView(this);
        tvPhaseTitle.setText("Phase " + (phaseIndex + 1));
        tvPhaseTitle.setTypeface(Typeface.DEFAULT_BOLD);
        tvPhaseTitle.setTextColor(getActiveEyePrimaryColor());
        pCard.addView(tvPhaseTitle);

        LinearLayout row = new LinearLayout(this);
        row.setOrientation(LinearLayout.HORIZONTAL);

        EditText etDays = new EditText(this);
        etDays.setHint("Days (7)");
        etDays.setText(String.valueOf(defaultDays));
        etDays.setInputType(InputType.TYPE_CLASS_NUMBER);
        etDays.setTag("p_days_" + phaseIndex);
        row.addView(etDays, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));

        EditText etDrops = new EditText(this);
        etDrops.setHint("Drops/day (" + defaultDrops + ")");
        etDrops.setText(String.valueOf(defaultDrops));
        etDrops.setInputType(InputType.TYPE_CLASS_NUMBER);
        etDrops.setTag("p_drops_" + phaseIndex);
        row.addView(etDrops, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f));

        pCard.addView(row);

        // Dose clock blocks for this phase
        LinearLayout pTimeBox = new LinearLayout(this);
        pTimeBox.setOrientation(LinearLayout.VERTICAL);
        pTimeBox.setTag("p_time_box_" + phaseIndex);
        pCard.addView(pTimeBox);

        Runnable refreshPhTimes = () -> {
            pTimeBox.removeAllViews();
            int count = parseIntOrDefault(etDrops.getText().toString(), defaultDrops);
            count = Math.max(1, Math.min(6, count));
            List<String> defaultTimes = DateUtils.generateEvenlySpacedTimes(count, "08:00");

            for (int k = 0; k < defaultTimes.size(); k++) {
                final int doseIdx = k;
                String t = defaultTimes.get(k);

                Button btnClock = new Button(this);
                btnClock.setText("Dose " + (doseIdx + 1) + ": " + DateUtils.formatDisplayTime(t));
                btnClock.setTag(t);
                btnClock.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
                btnClock.setBackground(createCardDrawable(getCardBgColor(), getCardBorderColor(), dpToPx(6)));
                LinearLayout.LayoutParams lpBtn = new LinearLayout.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(38));
                lpBtn.setMargins(0, dpToPx(2), 0, dpToPx(2));
                btnClock.setLayoutParams(lpBtn);

                btnClock.setOnClickListener(v -> {
                    new TimePickerDialog(this, (view, hourOfDay, minute) -> {
                        String formatted = String.format(Locale.US, "%02d:%02d", hourOfDay, minute);
                        btnClock.setTag(formatted);
                        btnClock.setText("Dose " + (doseIdx + 1) + ": " + DateUtils.formatDisplayTime(formatted));
                    }, 8, 0, false).show();
                });

                pTimeBox.addView(btnClock);
            }
        };

        etDrops.setOnFocusChangeListener((v, hasFocus) -> {
            if (!hasFocus) refreshPhTimes.run();
        });
        refreshPhTimes.run();

        return pCard;
    }

    // ==========================================
    // 4. EDIT TIMINGS DIALOG
    // ==========================================

    private void showEditTimingsDialog(Medication med, List<MedPhase> phases) {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle("Edit Timings: " + med.getName());

        ScrollView scroll = new ScrollView(this);
        LinearLayout container = new LinearLayout(this);
        container.setOrientation(LinearLayout.VERTICAL);
        container.setPadding(dpToPx(20), dpToPx(12), dpToPx(20), dpToPx(12));
        scroll.addView(container);

        List<List<Button>> allPhaseClockButtons = new ArrayList<>();

        for (int p = 0; p < phases.size(); p++) {
            MedPhase ph = phases.get(p);
            List<Button> phaseButtons = new ArrayList<>();

            TextView tvPhaseHeader = new TextView(this);
            tvPhaseHeader.setText(med.isTapering()
                    ? ("Phase " + (p + 1) + " (" + ph.getDropsPerDay() + " drops/day)")
                    : "Scheduled Dose Times:");
            tvPhaseHeader.setTypeface(Typeface.DEFAULT_BOLD);
            tvPhaseHeader.setTextColor(getActiveEyePrimaryColor());
            tvPhaseHeader.setPadding(0, dpToPx(8), 0, dpToPx(4));
            container.addView(tvPhaseHeader);

            List<String> currentTimes = ph.getScheduledTimesList();
            for (int d = 0; d < currentTimes.size(); d++) {
                final int doseIdx = d;
                String timeStr = currentTimes.get(d);

                Button btnClock = new Button(this);
                btnClock.setText("Dose " + (doseIdx + 1) + ":  " + DateUtils.formatDisplayTime(timeStr));
                btnClock.setTag(timeStr);
                btnClock.setBackground(createCardDrawable(getSurfaceColor(), getCardBorderColor(), dpToPx(8)));
                btnClock.setPadding(dpToPx(12), dpToPx(8), dpToPx(12), dpToPx(8));
                LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT, dpToPx(44));
                lp.setMargins(0, 0, 0, dpToPx(6));
                btnClock.setLayoutParams(lp);

                btnClock.setOnClickListener(v -> {
                    String cur = (String) btnClock.getTag();
                    int curH = 8, curM = 0;
                    try {
                        String[] parts = cur.split(":");
                        curH = Integer.parseInt(parts[0]);
                        curM = Integer.parseInt(parts[1]);
                    } catch (Exception ignored) {}

                    new TimePickerDialog(this, (view, hourOfDay, minute) -> {
                        String formatted = String.format(Locale.US, "%02d:%02d", hourOfDay, minute);
                        btnClock.setTag(formatted);
                        btnClock.setText("Dose " + (doseIdx + 1) + ":  " + DateUtils.formatDisplayTime(formatted));
                    }, curH, curM, false).show();
                });

                phaseButtons.add(btnClock);
                container.addView(btnClock);
            }
            allPhaseClockButtons.add(phaseButtons);
        }

        builder.setView(scroll);
        builder.setPositiveButton("SAVE CHANGES", (dialog, which) -> {
            for (int p = 0; p < phases.size(); p++) {
                List<Button> buttons = allPhaseClockButtons.get(p);
                List<String> newTimes = new ArrayList<>();
                for (Button b : buttons) {
                    newTimes.add((String) b.getTag());
                }
                phases.get(p).setScheduledTimes(newTimes);
            }

            dbHelper.updatePhases(med.getId(), phases);
            AlarmScheduler.scheduleAll(this);
            refreshCurrentView();
            Toast.makeText(this, "Timings updated successfully!", Toast.LENGTH_SHORT).show();
        });
        builder.setNegativeButton("CANCEL", null);
        builder.show();
    }

    // ==========================================
    // 5. ANTI-WASHOUT STAGGER CONFIGURATION DIALOG
    // ==========================================

    private void showStaggerDelayDialog() {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle("Anti-Washout Delay");

        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(dpToPx(20), dpToPx(12), dpToPx(20), dpToPx(12));

        TextView tvInfo = new TextView(this);
        tvInfo.setText("When multiple drops are scheduled at the same time on the same eye, the app automatically staggers them to prevent medication washout.");
        tvInfo.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvInfo.setTextColor(getSecondaryTextColor());
        tvInfo.setPadding(0, 0, 0, dpToPx(12));
        layout.addView(tvInfo);

        RadioGroup rg = new RadioGroup(this);
        int currentDelay = dbHelper.getStaggerDelayMinutes();

        int[] options = {5, 10, 15};
        for (int opt : options) {
            RadioButton rb = new RadioButton(this);
            rb.setText(opt + " minutes" + (opt == 5 ? " (Standard Recommendation)" : ""));
            rb.setTag(opt);
            rb.setTextColor(getPrimaryTextColor());
            if (currentDelay == opt) rb.setChecked(true);
            rg.addView(rb);
        }

        layout.addView(rg);
        builder.setView(layout);

        builder.setPositiveButton("SAVE", (dialog, which) -> {
            int selectedId = rg.getCheckedRadioButtonId();
            if (selectedId != -1) {
                RadioButton selectedRb = rg.findViewById(selectedId);
                if (selectedRb != null && selectedRb.getTag() instanceof Integer) {
                    int newDelay = (Integer) selectedRb.getTag();
                    dbHelper.setStaggerDelayMinutes(newDelay);
                    AlarmScheduler.scheduleAll(this);
                    refreshCurrentView();
                    Toast.makeText(this, "Anti-washout delay set to " + newDelay + " minutes.", Toast.LENGTH_SHORT).show();
                }
            }
        });
        builder.setNegativeButton("CANCEL", null);
        builder.show();
    }

    private void confirmDeleteMedication(Medication med) {
        new AlertDialog.Builder(this)
                .setTitle("Delete " + med.getName() + "?")
                .setMessage("Are you sure you want to remove this medication and its upcoming reminders?")
                .setPositiveButton("DELETE", (dialog, which) -> {
                    dbHelper.deleteMedication(med.getId());
                    AlarmScheduler.scheduleAll(this);
                    refreshCurrentView();
                    Toast.makeText(this, med.getName() + " deleted.", Toast.LENGTH_SHORT).show();
                })
                .setNegativeButton("CANCEL", null)
                .show();
    }

    private void checkBatteryOptimization() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PowerManager pm = (PowerManager) getSystemService(Context.POWER_SERVICE);
            if (pm != null && !pm.isIgnoringBatteryOptimizations(getPackageName())) {
                new AlertDialog.Builder(this)
                        .setTitle("Ensure Alarms Ring Reliably")
                        .setMessage("To ensure medical alarms ring exactly on time even when your phone is locked or asleep, please allow unrestricted battery usage for Eye Drop Recovery.")
                        .setPositiveButton("ALLOW", (dialog, which) -> {
                            try {
                                Intent intent = new Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS);
                                intent.setData(Uri.parse("package:" + getPackageName()));
                                startActivity(intent);
                            } catch (Exception e) {
                                try {
                                    startActivity(new Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS));
                                } catch (Exception ignored) {}
                            }
                        })
                        .setNegativeButton("LATER", null)
                        .show();
            }
        }
    }

    // ==========================================
    // UI HELPER DRAWABLES & DIMENSIONS
    // ==========================================

    private int dpToPx(int dp) {
        return (int) TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_DIP, dp, getResources().getDisplayMetrics());
    }

    private int parseIntOrDefault(String text, int def) {
        try {
            return Integer.parseInt(text.trim());
        } catch (Exception e) {
            return def;
        }
    }

    private GradientDrawable createPillDrawable(int color, int radiusPx) {
        GradientDrawable gd = new GradientDrawable();
        gd.setShape(GradientDrawable.RECTANGLE);
        gd.setColor(color);
        gd.setCornerRadius(radiusPx);
        return gd;
    }

    private GradientDrawable createCardDrawable(int bgColor, int strokeColor, int radiusPx) {
        GradientDrawable gd = new GradientDrawable();
        gd.setShape(GradientDrawable.RECTANGLE);
        gd.setColor(bgColor);
        gd.setStroke(dpToPx(1), strokeColor);
        gd.setCornerRadius(radiusPx);
        return gd;
    }
}
EOF

chmod +x "$PACKAGE_DIR/MainActivity.java"
echo "=== [Step 2] Complete: MainActivity.java generated successfully ==="