#!/usr/bin/env bash
set -e

echo "====================================================="
echo "Generating Adaptive Programmatic UI & Timing Flow..."
echo "====================================================="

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
import android.content.res.ColorStateList;
import android.content.res.Configuration;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.graphics.drawable.RippleDrawable;
import android.os.Build;
import android.os.Bundle;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.DatePicker;
import android.widget.EditText;
import android.widget.HorizontalScrollView;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.RadioButton;
import android.widget.RadioGroup;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.TimePicker;
import android.widget.Toast;

import org.json.JSONArray;
import org.json.JSONException;

import java.util.ArrayList;
import java.util.Calendar;
import java.util.Collections;
import java.util.Comparator;
import java.util.List;

public class MainActivity extends Activity {

    private DatabaseHelper dbHelper;
    private String currentEye = "LEFT"; // "LEFT" (Pink) or "RIGHT" (Green)
    private int currentSubTab = 0; // 0 = Today's Schedule, 1 = Medication Dashboard

    // Colors
    private static final int COLOR_LEFT_PINK = Color.parseColor("#D81B60");
    private static final int COLOR_LEFT_PINK_DARK = Color.parseColor("#AD1457");
    private static final int COLOR_LEFT_PINK_LIGHT = Color.parseColor("#FCE4EC");

    private static final int COLOR_RIGHT_GREEN = Color.parseColor("#2E7D32");
    private static final int COLOR_RIGHT_GREEN_DARK = Color.parseColor("#1B5E20");
    private static final int COLOR_RIGHT_GREEN_LIGHT = Color.parseColor("#E8F5E9");

    private static final int COLOR_STATUS_TAKEN = Color.parseColor("#2E7D32");
    private static final int COLOR_STATUS_MISSED = Color.parseColor("#E65100");
    private static final int COLOR_STATUS_UPCOMING = Color.parseColor("#1565C0");

    private LinearLayout rootLayout;
    private LinearLayout contentContainer;
    private Button btnTabLeft;
    private Button btnTabRight;
    private Button btnSubTabSchedule;
    private Button btnSubTabMeds;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        dbHelper = DatabaseHelper.getInstance(this);

        // Check if intent passed a specific eye
        if (getIntent() != null && getIntent().hasExtra("select_eye")) {
            String eye = getIntent().getStringExtra("select_eye");
            if ("RIGHT".equalsIgnoreCase(eye)) {
                currentEye = "RIGHT";
            } else {
                currentEye = "LEFT";
            }
        }

        // Alarm silencing when app is opened
        AlarmSoundService.stopRinging(this);

        buildMainLayout();
        refreshAll();
    }

    @Override
    protected void onResume() {
        super.onResume();
        AlarmSoundService.stopRinging(this);
        refreshAll();
    }

    private int dp(int value) {
        return (int) TypedValue.applyDimension(
                TypedValue.COMPLEX_UNIT_DIP,
                value,
                getResources().getDisplayMetrics()
        );
    }

    private boolean isDarkMode() {
        return (getResources().getConfiguration().uiMode & Configuration.UI_MODE_NIGHT_MASK) == Configuration.UI_MODE_NIGHT_YES;
    }

    private int getThemeBgColor() {
        return isDarkMode() ? Color.parseColor("#121212") : Color.parseColor("#F5F5F7");
    }

    private int getThemeCardColor() {
        return isDarkMode() ? Color.parseColor("#1E1E1E") : Color.parseColor("#FFFFFF");
    }

    private int getThemeTextColor() {
        return isDarkMode() ? Color.parseColor("#EEEEEE") : Color.parseColor("#212121");
    }

    private int getThemeSubTextColor() {
        return isDarkMode() ? Color.parseColor("#AAAAAA") : Color.parseColor("#666666");
    }

    private int getThemeBorderColor() {
        return isDarkMode() ? Color.parseColor("#333333") : Color.parseColor("#E0E0E0");
    }

    private void buildMainLayout() {
        rootLayout = new LinearLayout(this);
        rootLayout.setOrientation(LinearLayout.VERTICAL);
        rootLayout.setBackgroundColor(getThemeBgColor());

        // 1. Top Bar / Header
        LinearLayout headerBar = new LinearLayout(this);
        headerBar.setOrientation(LinearLayout.HORIZONTAL);
        headerBar.setPadding(dp(16), dp(16), dp(16), dp(12));
        headerBar.setGravity(Gravity.CENTER_VERTICAL);
        headerBar.setBackgroundColor(getThemeCardColor());

        TextView tvTitle = new TextView(this);
        tvTitle.setText("👁️ EyeDrop Recovery");
        tvTitle.setTextSize(TypedValue.COMPLEX_UNIT_SP, 20);
        tvTitle.setTypeface(Typeface.DEFAULT_BOLD);
        tvTitle.setTextColor(getThemeTextColor());
        LinearLayout.LayoutParams titleLp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f);
        headerBar.addView(tvTitle, titleLp);

        // Stagger Settings Button
        Button btnSettings = new Button(this);
        btnSettings.setText("⚙️ Delay");
        btnSettings.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnSettings.setTextColor(getThemeTextColor());
        btnSettings.setBackground(createRoundedBackground(getThemeBgColor(), dp(6), getThemeBorderColor(), dp(1)));
        btnSettings.setPadding(dp(12), dp(6), dp(12), dp(6));
        btnSettings.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                showStaggerSettingsDialog();
            }
        });
        headerBar.addView(btnSettings);

        rootLayout.addView(headerBar);

        // 2. Primary Eye Tabs (Pink Left vs Green Right)
        LinearLayout eyeTabsLayout = new LinearLayout(this);
        eyeTabsLayout.setOrientation(LinearLayout.HORIZONTAL);
        eyeTabsLayout.setPadding(dp(16), dp(8), dp(16), dp(8));
        eyeTabsLayout.setBackgroundColor(getThemeCardColor());

        btnTabLeft = new Button(this);
        btnTabLeft.setText("🌸 LEFT EYE");
        btnTabLeft.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        btnTabLeft.setTypeface(Typeface.DEFAULT_BOLD);
        LinearLayout.LayoutParams tabLp1 = new LinearLayout.LayoutParams(0, dp(44), 1.0f);
        tabLp1.setMargins(0, 0, dp(6), 0);
        btnTabLeft.setLayoutParams(tabLp1);
        btnTabLeft.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                currentEye = "LEFT";
                refreshAll();
            }
        });

        btnTabRight = new Button(this);
        btnTabRight.setText("🌿 RIGHT EYE");
        btnTabRight.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        btnTabRight.setTypeface(Typeface.DEFAULT_BOLD);
        LinearLayout.LayoutParams tabLp2 = new LinearLayout.LayoutParams(0, dp(44), 1.0f);
        tabLp2.setMargins(dp(6), 0, 0, 0);
        btnTabRight.setLayoutParams(tabLp2);
        btnTabRight.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                currentEye = "RIGHT";
                refreshAll();
            }
        });

        eyeTabsLayout.addView(btnTabLeft);
        eyeTabsLayout.addView(btnTabRight);
        rootLayout.addView(eyeTabsLayout);

        // 3. Sub-Tabs: Schedule vs Medications
        LinearLayout subTabsLayout = new LinearLayout(this);
        subTabsLayout.setOrientation(LinearLayout.HORIZONTAL);
        subTabsLayout.setPadding(dp(16), dp(4), dp(16), dp(8));
        subTabsLayout.setBackgroundColor(getThemeCardColor());

        btnSubTabSchedule = new Button(this);
        btnSubTabSchedule.setText("TODAY'S SCHEDULE");
        btnSubTabSchedule.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnSubTabSchedule.setTypeface(Typeface.DEFAULT_BOLD);
        LinearLayout.LayoutParams subLp1 = new LinearLayout.LayoutParams(0, dp(38), 1.0f);
        subLp1.setMargins(0, 0, dp(4), 0);
        btnSubTabSchedule.setLayoutParams(subLp1);
        btnSubTabSchedule.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                currentSubTab = 0;
                refreshAll();
            }
        });

        btnSubTabMeds = new Button(this);
        btnSubTabMeds.setText("MEDICATIONS");
        btnSubTabMeds.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        btnSubTabMeds.setTypeface(Typeface.DEFAULT_BOLD);
        LinearLayout.LayoutParams subLp2 = new LinearLayout.LayoutParams(0, dp(38), 1.0f);
        subLp2.setMargins(dp(4), 0, 0, 0);
        btnSubTabMeds.setLayoutParams(subLp2);
        btnSubTabMeds.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                currentSubTab = 1;
                refreshAll();
            }
        });

        subTabsLayout.addView(btnSubTabSchedule);
        subTabsLayout.addView(btnSubTabMeds);
        rootLayout.addView(subTabsLayout);

        // Divider
        View divider = new View(this);
        divider.setBackgroundColor(getThemeBorderColor());
        rootLayout.addView(divider, new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(1)));

        // 4. Content Area (Scrollable)
        ScrollView scrollView = new ScrollView(this);
        scrollView.setFillViewport(true);
        LinearLayout.LayoutParams scrollLp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1.0f);

        contentContainer = new LinearLayout(this);
        contentContainer.setOrientation(LinearLayout.VERTICAL);
        contentContainer.setPadding(dp(16), dp(16), dp(16), dp(80)); // Bottom padding for FAB space

        scrollView.addView(contentContainer);
        rootLayout.addView(scrollView, scrollLp);

        // 5. Bottom Action Button (Add Medication)
        LinearLayout bottomBar = new LinearLayout(this);
        bottomBar.setOrientation(LinearLayout.VERTICAL);
        bottomBar.setPadding(dp(16), dp(8), dp(16), dp(12));
        bottomBar.setBackgroundColor(getThemeCardColor());

        Button btnAddMed = new Button(this);
        btnAddMed.setText("+ ADD NEW MEDICATION");
        btnAddMed.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        btnAddMed.setTypeface(Typeface.DEFAULT_BOLD);
        btnAddMed.setTextColor(Color.WHITE);
        btnAddMed.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(48)));
        btnAddMed.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                showAddMedicationDialog();
            }
        });
        bottomBar.addView(btnAddMed);
        rootLayout.addView(bottomBar);

        setContentView(rootLayout);
    }

    private void updateTabStyles() {
        boolean isLeft = "LEFT".equalsIgnoreCase(currentEye);
        int primaryColor = isLeft ? COLOR_LEFT_PINK : COLOR_RIGHT_GREEN;

        // Primary Tabs
        if (isLeft) {
            btnTabLeft.setTextColor(Color.WHITE);
            btnTabLeft.setBackground(createRoundedBackground(COLOR_LEFT_PINK, dp(8), 0, 0));
            btnTabRight.setTextColor(getThemeSubTextColor());
            btnTabRight.setBackground(createRoundedBackground(getThemeBgColor(), dp(8), getThemeBorderColor(), dp(1)));
        } else {
            btnTabRight.setTextColor(Color.WHITE);
            btnTabRight.setBackground(createRoundedBackground(COLOR_RIGHT_GREEN, dp(8), 0, 0));
            btnTabLeft.setTextColor(getThemeSubTextColor());
            btnTabLeft.setBackground(createRoundedBackground(getThemeBgColor(), dp(8), getThemeBorderColor(), dp(1)));
        }

        // Sub Tabs
        if (currentSubTab == 0) {
            btnSubTabSchedule.setTextColor(primaryColor);
            btnSubTabSchedule.setBackground(createRoundedBackground(isLeft ? COLOR_LEFT_PINK_LIGHT : COLOR_RIGHT_GREEN_LIGHT, dp(6), primaryColor, dp(1)));
            btnSubTabMeds.setTextColor(getThemeSubTextColor());
            btnSubTabMeds.setBackground(createRoundedBackground(getThemeBgColor(), dp(6), getThemeBorderColor(), dp(1)));
        } else {
            btnSubTabMeds.setTextColor(primaryColor);
            btnSubTabMeds.setBackground(createRoundedBackground(isLeft ? COLOR_LEFT_PINK_LIGHT : COLOR_RIGHT_GREEN_LIGHT, dp(6), primaryColor, dp(1)));
            btnSubTabSchedule.setTextColor(getThemeSubTextColor());
            btnSubTabSchedule.setBackground(createRoundedBackground(getThemeBgColor(), dp(6), getThemeBorderColor(), dp(1)));
        }

        // Update Bottom Add Button Background
        if (rootLayout != null && rootLayout.getChildCount() > 4) {
            LinearLayout bottomBar = (LinearLayout) rootLayout.getChildAt(4);
            if (bottomBar.getChildCount() > 0) {
                Button btnAddMed = (Button) bottomBar.getChildAt(0);
                btnAddMed.setBackground(createRoundedBackground(primaryColor, dp(10), 0, 0));
            }
        }
    }

    private void refreshAll() {
        updateTabStyles();
        contentContainer.removeAllViews();

        if (currentSubTab == 0) {
            renderTodaySchedule();
        } else {
            renderMedicationDashboard();
        }
    }

    // =========================================================================
    // SUB-TAB 1: TODAY'S SCHEDULE
    // =========================================================================
    private void renderTodaySchedule() {
        String today = DateUtils.getTodayDateString();
        List<DailyReminderItem> items = dbHelper.getTodaySchedule(today, currentEye);

        boolean isLeft = "LEFT".equalsIgnoreCase(currentEye);
        int primaryColor = isLeft ? COLOR_LEFT_PINK : COLOR_RIGHT_GREEN;

        // Header info card
        LinearLayout infoCard = new LinearLayout(this);
        infoCard.setOrientation(LinearLayout.VERTICAL);
        infoCard.setBackground(createRoundedBackground(isLeft ? COLOR_LEFT_PINK_LIGHT : COLOR_RIGHT_GREEN_LIGHT, dp(12), primaryColor, dp(1)));
        infoCard.setPadding(dp(16), dp(12), dp(16), dp(12));
        LinearLayout.LayoutParams infoLp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        infoLp.setMargins(0, 0, 0, dp(16));
        infoCard.setLayoutParams(infoLp);

        TextView tvInfoEye = new TextView(this);
        tvInfoEye.setText((isLeft ? "🌸 LEFT EYE" : "🌿 RIGHT EYE") + " • Recovery Plan");
        tvInfoEye.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        tvInfoEye.setTypeface(Typeface.DEFAULT_BOLD);
        tvInfoEye.setTextColor(primaryColor);
        infoCard.addView(tvInfoEye);

        int totalDoses = items.size();
        int takenCount = 0;
        for (DailyReminderItem item : items) {
            if (item.isTaken()) takenCount++;
        }

        TextView tvProgress = new TextView(this);
        tvProgress.setText("Today's Progress: " + takenCount + " of " + totalDoses + " drops completed");
        tvProgress.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
        tvProgress.setTextColor(getThemeTextColor());
        tvProgress.setPadding(0, dp(4), 0, 0);
        infoCard.addView(tvProgress);

        contentContainer.addView(infoCard);

        if (items.isEmpty()) {
            TextView emptyText = new TextView(this);
            emptyText.setText("No medication drops scheduled for " + (isLeft ? "Left" : "Right") + " Eye today.\n\nTap '+ ADD NEW MEDICATION' below to configure recovery drops.");
            emptyText.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            emptyText.setTextColor(getThemeSubTextColor());
            emptyText.setGravity(Gravity.CENTER);
            emptyText.setPadding(dp(24), dp(48), dp(24), dp(24));
            contentContainer.addView(emptyText);
            return;
        }

        Calendar nowCal = Calendar.getInstance();
        int currentMinutes = (nowCal.get(Calendar.HOUR_OF_DAY) * 60) + nowCal.get(Calendar.MINUTE);

        for (final DailyReminderItem item : items) {
            LinearLayout card = new LinearLayout(this);
            card.setOrientation(LinearLayout.VERTICAL);
            card.setBackground(createRoundedBackground(getThemeCardColor(), dp(12), getThemeBorderColor(), dp(1)));
            card.setPadding(dp(16), dp(14), dp(16), dp(14));
            LinearLayout.LayoutParams cardLp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            cardLp.setMargins(0, 0, 0, dp(12));
            card.setLayoutParams(cardLp);

            // Row 1: Time + Status Badge
            LinearLayout row1 = new LinearLayout(this);
            row1.setOrientation(LinearLayout.HORIZONTAL);
            row1.setGravity(Gravity.CENTER_VERTICAL);

            TextView tvTime = new TextView(this);
            tvTime.setText("⏰ " + item.getScheduledTime());
            tvTime.setTextSize(TypedValue.COMPLEX_UNIT_SP, 16);
            tvTime.setTypeface(Typeface.DEFAULT_BOLD);
            tvTime.setTextColor(getThemeTextColor());
            LinearLayout.LayoutParams timeLp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f);
            row1.addView(tvTime, timeLp);

            // Status Badge
            TextView tvStatus = new TextView(this);
            tvStatus.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
            tvStatus.setTypeface(Typeface.DEFAULT_BOLD);
            tvStatus.setPadding(dp(8), dp(3), dp(8), dp(3));

            if (item.isTaken()) {
                tvStatus.setText("✓ TAKEN");
                tvStatus.setTextColor(COLOR_STATUS_TAKEN);
                tvStatus.setBackground(createRoundedBackground(Color.parseColor("#E8F5E9"), dp(6), COLOR_STATUS_TAKEN, dp(1)));
            } else if (item.getScheduledMinutes() < currentMinutes) {
                tvStatus.setText("MISSED");
                tvStatus.setTextColor(COLOR_STATUS_MISSED);
                tvStatus.setBackground(createRoundedBackground(Color.parseColor("#FFF3E0"), dp(6), COLOR_STATUS_MISSED, dp(1)));
            } else {
                tvStatus.setText("UPCOMING");
                tvStatus.setTextColor(COLOR_STATUS_UPCOMING);
                tvStatus.setBackground(createRoundedBackground(Color.parseColor("#E3F2FD"), dp(6), COLOR_STATUS_UPCOMING, dp(1)));
            }
            row1.addView(tvStatus);
            card.addView(row1);

            // Row 2: Medication Name
            TextView tvMedName = new TextView(this);
            tvMedName.setText(item.getMedName());
            tvMedName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 17);
            tvMedName.setTypeface(Typeface.DEFAULT_BOLD);
            tvMedName.setTextColor(primaryColor);
            tvMedName.setPadding(0, dp(6), 0, 0);
            card.addView(tvMedName);

            // Row 3: Regimen detail (Fixed vs Phase info)
            TextView tvDetail = new TextView(this);
            if ("TAPERING".equalsIgnoreCase(item.getRegimenType())) {
                tvDetail.setText("Tapering Phase " + item.getCurrentPhaseNum() + " of " + item.getTotalPhases() + " • Dose " + (item.getDoseIndex() + 1));
            } else {
                tvDetail.setText("Standard Regimen • Dose " + (item.getDoseIndex() + 1));
            }
            tvDetail.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            tvDetail.setTextColor(getThemeSubTextColor());
            tvDetail.setPadding(0, dp(2), 0, dp(10));
            card.addView(tvDetail);

            // Row 4: Single Prominent 52dp Action Button
            final Button btnAction = new Button(this);
            btnAction.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            btnAction.setTypeface(Typeface.DEFAULT_BOLD);
            LinearLayout.LayoutParams btnLp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(52));

            if (item.isTaken()) {
                btnAction.setText("✓ DOSE COMPLETED (Tap to Undo)");
                btnAction.setTextColor(COLOR_STATUS_TAKEN);
                btnAction.setBackground(createRoundedBackground(Color.parseColor("#E8F5E9"), dp(8), COLOR_STATUS_TAKEN, dp(1)));
            } else {
                btnAction.setText("✓ MARK AS TAKEN");
                btnAction.setTextColor(Color.WHITE);
                btnAction.setBackground(createRoundedBackground(primaryColor, dp(8), 0, 0));
            }

            btnAction.setLayoutParams(btnLp);
            btnAction.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    boolean newTakenState = !item.isTaken();
                    dbHelper.setDoseTaken(DateUtils.getTodayDateString(), item.getMedId(), item.getDoseIndex(), item.getScheduledTime(), newTakenState);
                    
                    int eyePrefix = "LEFT".equalsIgnoreCase(item.getEye()) ? 100000 : 200000;
                    int notifId = eyePrefix + (item.getMedId() * 1000) + (item.getScheduledMinutes() * 10) + item.getDoseIndex();
                    AlarmSoundService.removeActiveNotification(MainActivity.this, notifId);

                    AlarmReceiver.scheduleDailyAlarms(MainActivity.this);
                    refreshAll();
                }
            });

            card.addView(btnAction);
            contentContainer.addView(card);
        }
    }

    // =========================================================================
    // SUB-TAB 2: MEDICATION DASHBOARD
    // =========================================================================
    private void renderMedicationDashboard() {
        List<Medication> meds = dbHelper.getMedicationsByEye(currentEye);
        boolean isLeft = "LEFT".equalsIgnoreCase(currentEye);
        int primaryColor = isLeft ? COLOR_LEFT_PINK : COLOR_RIGHT_GREEN;

        if (meds.isEmpty()) {
            TextView emptyText = new TextView(this);
            emptyText.setText("No active medications found for " + (isLeft ? "Left" : "Right") + " Eye.\n\nTap '+ ADD NEW MEDICATION' below to configure drops.");
            emptyText.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            emptyText.setTextColor(getThemeSubTextColor());
            emptyText.setGravity(Gravity.CENTER);
            emptyText.setPadding(dp(24), dp(48), dp(24), dp(24));
            contentContainer.addView(emptyText);
            return;
        }

        for (final Medication med : meds) {
            LinearLayout card = new LinearLayout(this);
            card.setOrientation(LinearLayout.VERTICAL);
            card.setBackground(createRoundedBackground(getThemeCardColor(), dp(12), getThemeBorderColor(), dp(1)));
            card.setPadding(dp(16), dp(14), dp(16), dp(14));
            LinearLayout.LayoutParams cardLp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            cardLp.setMargins(0, 0, 0, dp(12));
            card.setLayoutParams(cardLp);

            // Top: Name + Eye Side Badge
            LinearLayout topRow = new LinearLayout(this);
            topRow.setOrientation(LinearLayout.HORIZONTAL);
            topRow.setGravity(Gravity.CENTER_VERTICAL);

            TextView tvName = new TextView(this);
            tvName.setText(med.getName());
            tvName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 18);
            tvName.setTypeface(Typeface.DEFAULT_BOLD);
            tvName.setTextColor(primaryColor);
            LinearLayout.LayoutParams nameLp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1.0f);
            topRow.addView(tvName, nameLp);

            TextView tvEyeBadge = new TextView(this);
            tvEyeBadge.setText(isLeft ? "LEFT EYE" : "RIGHT EYE");
            tvEyeBadge.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
            tvEyeBadge.setTypeface(Typeface.DEFAULT_BOLD);
            tvEyeBadge.setTextColor(primaryColor);
            tvEyeBadge.setBackground(createRoundedBackground(isLeft ? COLOR_LEFT_PINK_LIGHT : COLOR_RIGHT_GREEN_LIGHT, dp(6), primaryColor, dp(1)));
            tvEyeBadge.setPadding(dp(8), dp(3), dp(8), dp(3));
            topRow.addView(tvEyeBadge);

            card.addView(topRow);

            // Regimen type & Start date
            TextView tvInfo = new TextView(this);
            tvInfo.setText("Start Date: " + med.getStartDate() + " • Regimen: " + med.getRegimenType());
            tvInfo.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            tvInfo.setTextColor(getThemeSubTextColor());
            tvInfo.setPadding(0, dp(4), 0, dp(8));
            card.addView(tvInfo);

            // Regimen details
            if ("STANDARD".equalsIgnoreCase(med.getRegimenType())) {
                TextView tvStd = new TextView(this);
                tvStd.setText("Duration: " + med.getStandardDurationDays() + " days (" + med.getStandardDropsPerDay() + " drops/day)\nTimes: " + formatTimesJson(med.getStandardTimesJson()));
                tvStd.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
                tvStd.setTextColor(getThemeTextColor());
                tvStd.setPadding(0, 0, 0, dp(8));
                card.addView(tvStd);
            } else {
                List<MedPhase> phases = med.getPhases();
                LinearLayout phasesLayout = new LinearLayout(this);
                phasesLayout.setOrientation(LinearLayout.VERTICAL);
                phasesLayout.setPadding(dp(8), dp(6), dp(8), dp(6));
                phasesLayout.setBackground(createRoundedBackground(getThemeBgColor(), dp(6), 0, 0));

                for (MedPhase p : phases) {
                    TextView tvPhase = new TextView(this);
                    tvPhase.setText("Phase " + p.getPhaseNumber() + ": " + p.getDurationDays() + " days @ " + p.getDropsPerDay() + "x/day\nTimes: " + formatTimesJson(p.getCustomTimesJson()));
                    tvPhase.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
                    tvPhase.setTextColor(getThemeTextColor());
                    tvPhase.setPadding(0, dp(2), 0, dp(4));
                    phasesLayout.addView(tvPhase);
                }
                card.addView(phasesLayout);
            }

            // Bottom Buttons (Delete)
            LinearLayout btnRow = new LinearLayout(this);
            btnRow.setOrientation(LinearLayout.HORIZONTAL);
            btnRow.setGravity(Gravity.END);
            btnRow.setPadding(0, dp(10), 0, 0);

            Button btnDelete = new Button(this);
            btnDelete.setText("🗑️ Delete");
            btnDelete.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            btnDelete.setTextColor(Color.parseColor("#D32F2F"));
            btnDelete.setBackground(createRoundedBackground(getThemeBgColor(), dp(6), Color.parseColor("#FFCDD2"), dp(1)));
            btnDelete.setPadding(dp(12), dp(4), dp(12), dp(4));
            btnDelete.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    confirmDeleteMedication(med);
                }
            });
            btnRow.addView(btnDelete);

            card.addView(btnRow);
            contentContainer.addView(card);
        }
    }

    private String formatTimesJson(String json) {
        if (json == null || json.isEmpty()) return "None";
        try {
            JSONArray arr = new JSONArray(json);
            StringBuilder sb = new StringBuilder();
            for (int i = 0; i < arr.length(); i++) {
                if (i > 0) sb.append(", ");
                sb.append(arr.getString(i));
            }
            return sb.toString();
        } catch (JSONException e) {
            return json;
        }
    }

    private void confirmDeleteMedication(final Medication med) {
        new AlertDialog.Builder(this)
                .setTitle("Delete Medication")
                .setMessage("Are you sure you want to remove '" + med.getName() + "' and all its recovery logs?")
                .setPositiveButton("Delete", new DialogInterface.OnClickListener() {
                    @Override
                    public void onClick(DialogInterface dialog, int which) {
                        dbHelper.deleteMedication(med.getId());
                        AlarmReceiver.scheduleDailyAlarms(MainActivity.this);
                        refreshAll();
                    }
                })
                .setNegativeButton("Cancel", null)
                .show();
    }

    // =========================================================================
    // TIMING WORKFLOW & ADD MEDICATION DIALOG
    // =========================================================================
    private void showAddMedicationDialog() {
        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle("Add Medication (" + ("LEFT".equalsIgnoreCase(currentEye) ? "Left Eye" : "Right Eye") + ")");

        ScrollView sv = new ScrollView(this);
        final LinearLayout dialogLayout = new LinearLayout(this);
        dialogLayout.setOrientation(LinearLayout.VERTICAL);
        dialogLayout.setPadding(dp(16), dp(16), dp(16), dp(16));

        // Medication Name
        TextView tvNameLabel = createLabel("Medication Name *");
        dialogLayout.addView(tvNameLabel);
        final EditText etName = new EditText(this);
        etName.setHint("e.g. Prednisolone, Vigamox");
        etName.setTextColor(getThemeTextColor());
        etName.setHintTextColor(getThemeSubTextColor());
        dialogLayout.addView(etName);

        // Start Date Picker
        TextView tvDateLabel = createLabel("Start Date");
        dialogLayout.addView(tvDateLabel);
        final Button btnStartDate = new Button(this);
        btnStartDate.setText(DateUtils.getTodayDateString());
        btnStartDate.setTextColor(getThemeTextColor());
        btnStartDate.setBackground(createRoundedBackground(getThemeBgColor(), dp(6), getThemeBorderColor(), dp(1)));
        btnStartDate.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                Calendar c = Calendar.getInstance();
                new DatePickerDialog(MainActivity.this, new DatePickerDialog.OnDateSetListener() {
                    @Override
                    public void onDateSet(DatePicker view, int year, int month, int dayOfMonth) {
                        Calendar chosen = Calendar.getInstance();
                        chosen.set(year, month, dayOfMonth);
                        btnStartDate.setText(DateUtils.formatDate(chosen.getTime()));
                    }
                }, c.get(Calendar.YEAR), c.get(Calendar.MONTH), c.get(Calendar.DAY_OF_MONTH)).show();
            }
        });
        dialogLayout.addView(btnStartDate);

        // Regimen Type Radio Group
        TextView tvRegimenLabel = createLabel("Regimen Type");
        dialogLayout.addView(tvRegimenLabel);

        final RadioGroup rgRegimen = new RadioGroup(this);
        rgRegimen.setOrientation(RadioGroup.HORIZONTAL);

        final RadioButton rbStandard = new RadioButton(this);
        rbStandard.setId(View.generateViewId());
        rbStandard.setText("Standard Fixed");
        rbStandard.setTextColor(getThemeTextColor());
        rbStandard.setChecked(true);

        final RadioButton rbTapering = new RadioButton(this);
        rbTapering.setId(View.generateViewId());
        rbTapering.setText("Gradual Tapering");
        rbTapering.setTextColor(getThemeTextColor());

        rgRegimen.addView(rbStandard);
        rgRegimen.addView(rbTapering);
        dialogLayout.addView(rgRegimen);

        // Dynamic Containers
        final LinearLayout standardContainer = new LinearLayout(this);
        standardContainer.setOrientation(LinearLayout.VERTICAL);

        final LinearLayout taperingContainer = new LinearLayout(this);
        taperingContainer.setOrientation(LinearLayout.VERTICAL);
        taperingContainer.setVisibility(View.GONE);

        dialogLayout.addView(standardContainer);
        dialogLayout.addView(taperingContainer);

        // --- Standard Fixed Setup ---
        TextView tvDurationLabel = createLabel("Duration (Days)");
        standardContainer.addView(tvDurationLabel);
        final EditText etDuration = new EditText(this);
        etDuration.setText("30");
        etDuration.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
        etDuration.setTextColor(getThemeTextColor());
        standardContainer.addView(etDuration);

        final TimingWorkflowHelper standardTiming = new TimingWorkflowHelper(this, 4, 8 * 60, 4);
        standardContainer.addView(standardTiming.getView());

        // --- Tapering Setup ---
        final List<TaperingPhaseHelper> phaseHelpers = new ArrayList<>();
        final LinearLayout phasesListLayout = new LinearLayout(this);
        phasesListLayout.setOrientation(LinearLayout.VERTICAL);
        taperingContainer.addView(phasesListLayout);

        // Default 3 phases: 4x (14d), 2x (14d), 1x (7d)
        addTaperingPhase(phasesListLayout, phaseHelpers, 1, 14, 4, 8 * 60, 4);
        addTaperingPhase(phasesListLayout, phaseHelpers, 2, 14, 2, 8 * 60, 8);
        addTaperingPhase(phasesListLayout, phaseHelpers, 3, 7, 1, 8 * 60, 0);

        Button btnAddPhase = new Button(this);
        btnAddPhase.setText("+ Add Tapering Phase");
        btnAddPhase.setTextColor(getThemeTextColor());
        btnAddPhase.setBackground(createRoundedBackground(getThemeBgColor(), dp(6), getThemeBorderColor(), dp(1)));
        btnAddPhase.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                int nextPhaseNum = phaseHelpers.size() + 1;
                addTaperingPhase(phasesListLayout, phaseHelpers, nextPhaseNum, 7, 1, 8 * 60, 0);
            }
        });
        taperingContainer.addView(btnAddPhase);

        // Radio toggle listener
        rgRegimen.setOnCheckedChangeListener(new RadioGroup.OnCheckedChangeListener() {
            @Override
            public void onCheckedChanged(RadioGroup group, int checkedId) {
                if (checkedId == rbStandard.getId()) {
                    standardContainer.setVisibility(View.VISIBLE);
                    taperingContainer.setVisibility(View.GONE);
                } else {
                    standardContainer.setVisibility(View.GONE);
                    taperingContainer.setVisibility(View.VISIBLE);
                }
            }
        });

        sv.addView(dialogLayout);
        builder.setView(sv);

        builder.setPositiveButton("Save Medication", new DialogInterface.OnClickListener() {
            @Override
            public void onClick(DialogInterface dialog, int which) {
                String name = etName.getText().toString().trim();
                if (name.isEmpty()) {
                    Toast.makeText(MainActivity.this, "Please enter a medication name", Toast.LENGTH_SHORT).show();
                    return;
                }

                String startDate = btnStartDate.getText().toString();
                boolean isStandard = rbStandard.isChecked();

                if (isStandard) {
                    int duration = 30;
                    try {
                        duration = Integer.parseInt(etDuration.getText().toString().trim());
                    } catch (Exception ignored) {}

                    int dropsPerDay = standardTiming.getSelectedFrequency();
                    String timesJson = standardTiming.getTimesAsJson();

                    dbHelper.insertMedication(name, currentEye, "STANDARD", startDate, duration, dropsPerDay, timesJson, null);
                } else {
                    List<MedPhase> phases = new ArrayList<>();
                    for (TaperingPhaseHelper helper : phaseHelpers) {
                        phases.add(helper.toMedPhase());
                    }
                    dbHelper.insertMedication(name, currentEye, "TAPERING", startDate, 0, 0, "", phases);
                }

                AlarmReceiver.scheduleDailyAlarms(MainActivity.this);
                refreshAll();
            }
        });

        builder.setNegativeButton("Cancel", null);
        builder.show();
    }

    private void addTaperingPhase(final LinearLayout parent, final List<TaperingPhaseHelper> list,
                                   int phaseNum, int defaultDays, int defaultFreq, int firstDoseMins, int intervalHours) {
        final TaperingPhaseHelper helper = new TaperingPhaseHelper(this, phaseNum, defaultDays, defaultFreq, firstDoseMins, intervalHours);
        list.add(helper);
        parent.addView(helper.getView());
    }

    private TextView createLabel(String text) {
        TextView tv = new TextView(this);
        tv.setText(text);
        tv.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tv.setTypeface(Typeface.DEFAULT_BOLD);
        tv.setTextColor(getThemeTextColor());
        tv.setPadding(0, dp(10), 0, dp(4));
        return tv;
    }

    private void showStaggerSettingsDialog() {
        final int currentDelay = dbHelper.getStaggerDelayMinutes();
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
                .setTitle("Anti-Washout Stagger Delay")
                .setSingleChoiceItems(options, selectedIndex, new DialogInterface.OnClickListener() {
                    @Override
                    public void onClick(DialogInterface dialog, int which) {
                        int chosenVal = values[which];
                        dbHelper.setStaggerDelayMinutes(chosenVal);
                        Toast.makeText(MainActivity.this, "Stagger delay set to " + chosenVal + " mins", Toast.LENGTH_SHORT).show();
                        AlarmReceiver.scheduleDailyAlarms(MainActivity.this);
                        refreshAll();
                        dialog.dismiss();
                    }
                })
                .setNegativeButton("Cancel", null)
                .show();
    }

    private GradientDrawable createRoundedBackground(int fillColor, int cornerRadius, int strokeColor, int strokeWidth) {
        GradientDrawable gd = new GradientDrawable();
        gd.setColor(fillColor);
        gd.setCornerRadius(cornerRadius);
        if (strokeWidth > 0) {
            gd.setStroke(strokeWidth, strokeColor);
        }
        return gd;
    }

    // =========================================================================
    // TIMING WORKFLOW HELPER CLASS
    // =========================================================================
    public class TimingWorkflowHelper {
        private final Context context;
        private int frequency;
        private int firstDoseMinutes;
        private int intervalHours;
        private final List<Integer> doseMinutesList = new ArrayList<>();

        private LinearLayout container;
        private LinearLayout chipsLayout;
        private LinearLayout badgesLayout;
        private Button btnFirstDose;

        public TimingWorkflowHelper(Context context, int defaultFreq, int defaultFirstDoseMins, int defaultIntervalHours) {
            this.context = context;
            this.frequency = defaultFreq;
            this.firstDoseMinutes = defaultFirstDoseMins;
            this.intervalHours = defaultIntervalHours;

            recomputeTimes();
            buildView();
        }

        public View getView() {
            return container;
        }

        public int getSelectedFrequency() {
            return frequency;
        }

        public String getTimesAsJson() {
            JSONArray arr = new JSONArray();
            for (int mins : doseMinutesList) {
                arr.put(DateUtils.minutesToTimeString(mins));
            }
            return arr.toString();
        }

        private void recomputeTimes() {
            doseMinutesList.clear();
            for (int i = 0; i < frequency; i++) {
                int mins = (firstDoseMinutes + (i * intervalHours * 60)) % 1440;
                doseMinutesList.add(mins);
            }
        }

        private void buildView() {
            container = new LinearLayout(context);
            container.setOrientation(LinearLayout.VERTICAL);
            container.setPadding(0, dp(6), 0, dp(6));

            // 1. Frequency Chips (1x to 6x)
            TextView tvFreq = createLabel("Daily Frequency");
            container.addView(tvFreq);

            chipsLayout = new LinearLayout(context);
            chipsLayout.setOrientation(LinearLayout.HORIZONTAL);
            renderFrequencyChips();
            container.addView(chipsLayout);

            // 2. First Dose Picker + Interval Presets
            TextView tvTiming = createLabel("Timing Setup");
            container.addView(tvTiming);

            LinearLayout timingRow = new LinearLayout(context);
            timingRow.setOrientation(LinearLayout.HORIZONTAL);
            timingRow.setGravity(Gravity.CENTER_VERTICAL);

            btnFirstDose = new Button(context);
            btnFirstDose.setText("First: " + DateUtils.minutesToTimeString(firstDoseMinutes));
            btnFirstDose.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            btnFirstDose.setTextColor(getThemeTextColor());
            btnFirstDose.setBackground(createRoundedBackground(getThemeBgColor(), dp(6), getThemeBorderColor(), dp(1)));
            btnFirstDose.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    new TimePickerDialog(context, new TimePickerDialog.OnTimeSetListener() {
                        @Override
                        public void onTimeSet(TimePicker view, int hourOfDay, int minute) {
                            firstDoseMinutes = (hourOfDay * 60) + minute;
                            btnFirstDose.setText("First: " + DateUtils.minutesToTimeString(firstDoseMinutes));
                            recomputeTimes();
                            renderInteractiveBadges();
                        }
                    }, firstDoseMinutes / 60, firstDoseMinutes % 60, false).show();
                }
            });
            timingRow.addView(btnFirstDose);

            container.addView(timingRow);

            // Interval Buttons (1h, 2h, 3h, 4h, 6h, 8h)
            TextView tvInterval = createLabel("Preset Interval (Auto-Distribute)");
            container.addView(tvInterval);

            HorizontalScrollView hsv = new HorizontalScrollView(context);
            LinearLayout intervalLayout = new LinearLayout(context);
            intervalLayout.setOrientation(LinearLayout.HORIZONTAL);

            int[] intervals = {1, 2, 3, 4, 6, 8};
            for (final int inv : intervals) {
                Button btnInv = new Button(context);
                btnInv.setText(inv + "h");
                btnInv.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
                btnInv.setTextColor(getThemeTextColor());
                btnInv.setBackground(createRoundedBackground(getThemeBgColor(), dp(6), getThemeBorderColor(), dp(1)));
                LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(dp(44), dp(36));
                lp.setMargins(0, 0, dp(6), 0);
                btnInv.setLayoutParams(lp);
                btnInv.setOnClickListener(new View.OnClickListener() {
                    @Override
                    public void onClick(View v) {
                        intervalHours = inv;
                        recomputeTimes();
                        renderInteractiveBadges();
                    }
                });
                intervalLayout.addView(btnInv);
            }
            hsv.addView(intervalLayout);
            container.addView(hsv);

            // 3. Interactive Dose Badges (Click to fine-tune individual dose)
            TextView tvBadges = createLabel("Interactive Dose Times (Tap to adjust)");
            container.addView(tvBadges);

            badgesLayout = new LinearLayout(context);
            badgesLayout.setOrientation(LinearLayout.VERTICAL);
            renderInteractiveBadges();
            container.addView(badgesLayout);
        }

        private void renderFrequencyChips() {
            chipsLayout.removeAllViews();
            for (int i = 1; i <= 6; i++) {
                final int f = i;
                Button btnChip = new Button(context);
                btnChip.setText(f + "x");
                btnChip.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
                LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, dp(36), 1.0f);
                lp.setMargins(dp(2), 0, dp(2), 0);
                btnChip.setLayoutParams(lp);

                if (frequency == f) {
                    btnChip.setTextColor(Color.WHITE);
                    btnChip.setBackground(createRoundedBackground("LEFT".equalsIgnoreCase(currentEye) ? COLOR_LEFT_PINK : COLOR_RIGHT_GREEN, dp(6), 0, 0));
                } else {
                    btnChip.setTextColor(getThemeTextColor());
                    btnChip.setBackground(createRoundedBackground(getThemeBgColor(), dp(6), getThemeBorderColor(), dp(1)));
                }

                btnChip.setOnClickListener(new View.OnClickListener() {
                    @Override
                    public void onClick(View v) {
                        frequency = f;
                        renderFrequencyChips();
                        recomputeTimes();
                        renderInteractiveBadges();
                    }
                });
                chipsLayout.addView(btnChip);
            }
        }

        private void renderInteractiveBadges() {
            badgesLayout.removeAllViews();
            for (int i = 0; i < doseMinutesList.size(); i++) {
                final int index = i;
                int mins = doseMinutesList.get(i);

                Button btnBadge = new Button(context);
                btnBadge.setText("Dose " + (index + 1) + ": " + DateUtils.minutesToTimeString(mins) + " ✏️");
                btnBadge.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
                btnBadge.setTextColor(getThemeTextColor());
                btnBadge.setBackground(createRoundedBackground(getThemeBgColor(), dp(6), getThemeBorderColor(), dp(1)));
                LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(38));
                lp.setMargins(0, dp(2), 0, dp(2));
                btnBadge.setLayoutParams(lp);

                btnBadge.setOnClickListener(new View.OnClickListener() {
                    @Override
                    public void onClick(View v) {
                        int currentMins = doseMinutesList.get(index);
                        new TimePickerDialog(context, new TimePickerDialog.OnTimeSetListener() {
                            @Override
                            public void onTimeSet(TimePicker view, int hourOfDay, int minute) {
                                doseMinutesList.set(index, (hourOfDay * 60) + minute);
                                renderInteractiveBadges();
                            }
                        }, currentMins / 60, currentMins % 60, false).show();
                    }
                });

                badgesLayout.addView(btnBadge);
            }
        }
    }

    // =========================================================================
    // TAPERING PHASE HELPER CLASS
    // =========================================================================
    public class TaperingPhaseHelper {
        private final Context context;
        private final int phaseNumber;
        private final LinearLayout phaseCard;
        private final EditText etDays;
        private final TimingWorkflowHelper timingHelper;

        public TaperingPhaseHelper(Context context, int phaseNum, int defaultDays, int defaultFreq, int firstDoseMins, int intervalHours) {
            this.context = context;
            this.phaseNumber = phaseNum;

            phaseCard = new LinearLayout(context);
            phaseCard.setOrientation(LinearLayout.VERTICAL);
            phaseCard.setBackground(createRoundedBackground(getThemeCardColor(), dp(8), getThemeBorderColor(), dp(1)));
            phaseCard.setPadding(dp(12), dp(10), dp(12), dp(10));
            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.setMargins(0, 0, 0, dp(12));
            phaseCard.setLayoutParams(lp);

            TextView tvTitle = new TextView(context);
            tvTitle.setText("PHASE " + phaseNum);
            tvTitle.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            tvTitle.setTypeface(Typeface.DEFAULT_BOLD);
            tvTitle.setTextColor("LEFT".equalsIgnoreCase(currentEye) ? COLOR_LEFT_PINK : COLOR_RIGHT_GREEN);
            phaseCard.addView(tvTitle);

            TextView tvDaysLabel = createLabel("Duration (Days)");
            phaseCard.addView(tvDaysLabel);

            etDays = new EditText(context);
            etDays.setText(String.valueOf(defaultDays));
            etDays.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
            etDays.setTextColor(getThemeTextColor());
            phaseCard.addView(etDays);

            timingHelper = new TimingWorkflowHelper(context, defaultFreq, firstDoseMins, intervalHours);
            phaseCard.addView(timingHelper.getView());
        }

        public View getView() {
            return phaseCard;
        }

        public MedPhase toMedPhase() {
            int days = 7;
            try {
                days = Integer.parseInt(etDays.getText().toString().trim());
            } catch (Exception ignored) {}

            return new MedPhase(phaseNumber, days, timingHelper.getSelectedFrequency(), timingHelper.getTimesAsJson());
        }
    }
}
EOF
echo "Step 2: Adaptive Programmatic UI and Schedule Engine written successfully."
EOF
chmod +x .github/workflows/setup_ui_main.sh