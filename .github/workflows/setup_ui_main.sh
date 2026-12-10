#!/usr/bin/env bash
set -e

echo "========================================================"
echo " Setting up Eye Drop Reminder - Part 3: Unified 1-Page UI"
echo "========================================================"

mkdir -p app/src/main/java/com/example/eyedropreminder
mkdir -p app/src/main/res/layout

# -----------------------------------------------------------------------------
# 1. Base Activity Layout (activity_main.xml) - Single Scrollable Page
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

    <!-- Master Eye Filter Pill Bar (ALL | LEFT | RIGHT) -->
    <LinearLayout
        android:id="@+id/layoutFilterBar"
        android:layout_width="match_parent"
        android:layout_height="50dp"
        android:orientation="horizontal"
        android:paddingStart="10dp"
        android:paddingEnd="10dp"
        android:paddingTop="6dp"
        android:paddingBottom="6dp">

        <Button
            android:id="@+id/btnFilterAll"
            android:layout_width="0dp"
            android:layout_height="match_parent"
            android:layout_weight="1"
            android:text="ALL DOSES"
            android:textSize="13sp"
            android:textStyle="bold"
            android:layout_marginEnd="4dp" />

        <Button
            android:id="@+id/btnFilterLeft"
            android:layout_width="0dp"
            android:layout_height="match_parent"
            android:layout_weight="1.2"
            android:text="👁 LEFT EYE"
            android:textSize="13sp"
            android:textStyle="bold"
            android:layout_marginEnd="4dp" />

        <Button
            android:id="@+id/btnFilterRight"
            android:layout_width="0dp"
            android:layout_height="match_parent"
            android:layout_weight="1.2"
            android:text="👁 RIGHT EYE"
            android:textSize="13sp"
            android:textStyle="bold" />
    </LinearLayout>

    <!-- Unified Single Scroll Container -->
    <ScrollView
        android:id="@+id/mainScrollView"
        android:layout_width="match_parent"
        android:layout_height="0dp"
        android:layout_weight="1"
        android:fillViewport="true">

        <LinearLayout
            android:id="@+id/unifiedContentLayout"
            android:layout_width="match_parent"
            android:layout_height="wrap_content"
            android:orientation="vertical"
            android:padding="14dp" />
    </ScrollView>

    <!-- Persistent Bottom Bar -->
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
# 2. MainActivity.java - High Contrast Color Grading & 1-Page Architecture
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
import android.content.res.ColorStateList;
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
import java.util.Comparator;
import java.util.List;

public class MainActivity extends Activity {

    // Distinct Brand Colors
    public static final String COLOR_LEFT_EYE = "#D81B60";   // Vibrant Pink
    public static final String COLOR_RIGHT_EYE = "#2E7D32";  // Forest Green
    public static final String COLOR_ALL_EYES = "#1565C0";   // Royal Blue

    // Status Colors
    public static final String COLOR_STATUS_TAKEN = "#2E7D32";
    public static final String COLOR_STATUS_MISSED = "#D84315";
    public static final String COLOR_STATUS_UPCOMING = "#0277BD";

    private DatabaseHelper dbHelper;
    private String currentEyeFilter = "ALL"; // "ALL", "LEFT", or "RIGHT"

    private LinearLayout rootContainer;
    private LinearLayout layoutTopBar;
    private TextView tvAppTitle;
    private Button btnStaggerSettings;
    private LinearLayout layoutFilterBar;
    private Button btnFilterAll;
    private Button btnFilterLeft;
    private Button btnFilterRight;
    private LinearLayout unifiedContentLayout;
    private LinearLayout layoutBottomBar;
    private Button btnAddMedication;

    // --- Dynamic Contrast & Palette Helpers ---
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
        return isDark() ? Color.parseColor("#383838") : Color.parseColor("#CBD5E1");
    }

    private int getTextPrimaryColor() {
        return isDark() ? Color.parseColor("#FFFFFF") : Color.parseColor("#0F172A");
    }

    private int getTextSecondaryColor() {
        return isDark() ? Color.parseColor("#CBD5E1") : Color.parseColor("#475569");
    }

    // High Contrast Unselected Buttons/Chips
    private int getUnselectedBgColor() {
        return isDark() ? Color.parseColor("#2A313D") : Color.parseColor("#E2E8F0");
    }

    private int getUnselectedTextColor() {
        return isDark() ? Color.parseColor("#F1F5F9") : Color.parseColor("#1E293B");
    }

    private int getUnselectedStrokeColor() {
        return isDark() ? Color.parseColor("#475569") : Color.parseColor("#94A3B8");
    }

    private int getActivePrimaryColor() {
        if ("LEFT".equals(currentEyeFilter)) return Color.parseColor(COLOR_LEFT_EYE);
        if ("RIGHT".equals(currentEyeFilter)) return Color.parseColor(COLOR_RIGHT_EYE);
        return Color.parseColor(COLOR_ALL_EYES);
    }

    private int getDialogTheme() {
        return isDark() ? AlertDialog.THEME_DEVICE_DEFAULT_DARK : AlertDialog.THEME_DEVICE_DEFAULT_LIGHT;
    }

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        dbHelper = DatabaseHelper.getInstance(this);

        initViews();
        checkPermissions();
        handleIntentData(getIntent());
        updateFilterTabsTheme();
        renderAllInOnePage();
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        handleIntentData(intent);
        updateFilterTabsTheme();
        renderAllInOnePage();
    }

    @Override
    protected void onResume() {
        super.onResume();
        AlarmSoundService.stopRinging(this);
        updateStaggerButtonLabel();
        updateFilterTabsTheme();
        renderAllInOnePage();
    }

    private void handleIntentData(Intent intent) {
        AlarmSoundService.stopRinging(this);
        if (intent != null && intent.hasExtra(AlarmReceiver.EXTRA_EYE)) {
            String eye = intent.getStringExtra(AlarmReceiver.EXTRA_EYE);
            if ("RIGHT".equalsIgnoreCase(eye)) {
                currentEyeFilter = "RIGHT";
            } else if ("LEFT".equalsIgnoreCase(eye)) {
                currentEyeFilter = "LEFT";
            }
        }
    }

    private void initViews() {
        rootContainer = findViewById(R.id.rootContainer);
        layoutTopBar = findViewById(R.id.layoutTopBar);
        tvAppTitle = findViewById(R.id.tvAppTitle);
        btnStaggerSettings = findViewById(R.id.btnStaggerSettings);
        layoutFilterBar = findViewById(R.id.layoutFilterBar);
        btnFilterAll = findViewById(R.id.btnFilterAll);
        btnFilterLeft = findViewById(R.id.btnFilterLeft);
        btnFilterRight = findViewById(R.id.btnFilterRight);
        unifiedContentLayout = findViewById(R.id.unifiedContentLayout);
        layoutBottomBar = findViewById(R.id.layoutBottomBar);
        btnAddMedication = findViewById(R.id.btnAddMedication);

        btnFilterAll.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                currentEyeFilter = "ALL";
                updateFilterTabsTheme();
                renderAllInOnePage();
            }
        });

        btnFilterLeft.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                currentEyeFilter = "LEFT";
                updateFilterTabsTheme();
                renderAllInOnePage();
            }
        });

        btnFilterRight.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                currentEyeFilter = "RIGHT";
                updateFilterTabsTheme();
                renderAllInOnePage();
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

    // High Contrast Eye Filter Tabs Styling
    private void updateFilterTabsTheme() {
        int primary = getActivePrimaryColor();
        int surface = getSurfaceBgColor();

        rootContainer.setBackgroundColor(surface);
        layoutTopBar.setBackgroundColor(primary);
        layoutFilterBar.setBackgroundColor(surface);
        layoutBottomBar.setBackgroundColor(surface);

        GradientDrawable staggerPill = new GradientDrawable();
        staggerPill.setColor(Color.parseColor("#33FFFFFF"));
        staggerPill.setCornerRadius(16);
        btnStaggerSettings.setBackground(staggerPill);

        GradientDrawable addBtnBg = new GradientDrawable();
        addBtnBg.setColor(primary);
        addBtnBg.setCornerRadius(12);
        btnAddMedication.setBackground(addBtnBg);

        String addLabel = "ALL".equals(currentEyeFilter) ? "+ ADD MEDICATION" : "+ ADD " + currentEyeFilter + " EYE MEDICATION";
        btnAddMedication.setText(addLabel);

        styleFilterButton(btnFilterAll, "ALL".equals(currentEyeFilter), Color.parseColor(COLOR_ALL_EYES));
        styleFilterButton(btnFilterLeft, "LEFT".equals(currentEyeFilter), Color.parseColor(COLOR_LEFT_EYE));
        styleFilterButton(btnFilterRight, "RIGHT".equals(currentEyeFilter), Color.parseColor(COLOR_RIGHT_EYE));
    }

    private void styleFilterButton(Button btn, boolean isSelected, int activeColor) {
        GradientDrawable gd = new GradientDrawable();
        gd.setCornerRadius(10);
        if (isSelected) {
            gd.setColor(activeColor);
            gd.setStroke((int) dpToPx(2.5f), Color.WHITE);
            btn.setTextColor(Color.WHITE);
            btn.setTypeface(null, Typeface.BOLD);
        } else {
            gd.setColor(getUnselectedBgColor());
            gd.setStroke((int) dpToPx(1.5f), getUnselectedStrokeColor());
            btn.setTextColor(getUnselectedTextColor());
            btn.setTypeface(null, Typeface.NORMAL);
        }
        btn.setBackground(gd);
    }

    // =========================================================================
    // UNIFIED SINGLE-PAGE RENDERER
    // =========================================================================
    private void renderAllInOnePage() {
        unifiedContentLayout.removeAllViews();
        String todayDateStr = DateUtils.getTodayDateString();
        int currentMinuteToday = DateUtils.getCurrentMinuteOfDay();

        // 1. Fetch Today's Doses for Selected Filter
        List<DailyReminderItem> schedule = new ArrayList<>();
        if ("ALL".equals(currentEyeFilter) || "LEFT".equals(currentEyeFilter)) {
            schedule.addAll(dbHelper.getDailyScheduleForEye("LEFT", todayDateStr));
        }
        if ("ALL".equals(currentEyeFilter) || "RIGHT".equals(currentEyeFilter)) {
            schedule.addAll(dbHelper.getDailyScheduleForEye("RIGHT", todayDateStr));
        }

        Collections.sort(schedule, new Comparator<DailyReminderItem>() {
            @Override
            public int compare(DailyReminderItem o1, DailyReminderItem o2) {
                return Integer.compare(o1.getStaggeredMinute(), o2.getStaggeredMinute());
            }
        });

        // ---------------------------------------------------------------------
        // SECTION 1: HERO "NEXT DOSE DUE" BANNER
        // ---------------------------------------------------------------------
        DailyReminderItem nextDose = null;
        for (DailyReminderItem item : schedule) {
            if (!item.isTaken()) {
                nextDose = item;
                break;
            }
        }

        renderNextDoseHeroBanner(nextDose, todayDateStr);

        // ---------------------------------------------------------------------
        // SECTION 2: TODAY'S TIMELINE
        // ---------------------------------------------------------------------
        TextView tvTimelineHeader = createSectionHeader("📅 TODAY'S SCHEDULE TIMELINE");
        unifiedContentLayout.addView(tvTimelineHeader);

        if (schedule.isEmpty()) {
            LinearLayout emptyCard = createCardContainer();
            TextView tvEmpty = new TextView(this);
            tvEmpty.setText("No doses scheduled for today.\nTap '+ ADD MEDICATION' below to configure your drops.");
            tvEmpty.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            tvEmpty.setTextColor(getTextSecondaryColor());
            tvEmpty.setGravity(Gravity.CENTER);
            tvEmpty.setPadding(16, 24, 16, 24);
            emptyCard.addView(tvEmpty);
            unifiedContentLayout.addView(emptyCard);
        } else {
            int takenCount = 0;
            for (DailyReminderItem item : schedule) {
                if (item.isTaken()) takenCount++;
            }

            TextView tvProgress = new TextView(this);
            tvProgress.setText("Progress: " + takenCount + " of " + schedule.size() + " doses completed today");
            tvProgress.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
            tvProgress.setTypeface(null, Typeface.BOLD);
            tvProgress.setTextColor(getTextPrimaryColor());
            tvProgress.setPadding(4, 4, 4, 10);
            unifiedContentLayout.addView(tvProgress);

            for (final DailyReminderItem item : schedule) {
                unifiedContentLayout.addView(createDoseItemCard(item, currentMinuteToday));
            }
        }

        // ---------------------------------------------------------------------
        // SECTION 3: ACTIVE MEDICATIONS DASHBOARD (ON THE SAME PAGE)
        // ---------------------------------------------------------------------
        TextView tvMedsHeader = createSectionHeader("💊 ACTIVE MEDICATIONS");
        tvMedsHeader.setPadding(4, (int) dpToPx(18), 4, (int) dpToPx(8));
        unifiedContentLayout.addView(tvMedsHeader);

        List<Medication> meds = new ArrayList<>();
        if ("ALL".equals(currentEyeFilter) || "LEFT".equals(currentEyeFilter)) {
            meds.addAll(dbHelper.getMedicationsForEye("LEFT"));
        }
        if ("ALL".equals(currentEyeFilter) || "RIGHT".equals(currentEyeFilter)) {
            meds.addAll(dbHelper.getMedicationsForEye("RIGHT"));
        }

        if (meds.isEmpty()) {
            LinearLayout emptyMedCard = createCardContainer();
            TextView tvEmpty = new TextView(this);
            tvEmpty.setText("No medications registered yet.\nTap '+ ADD MEDICATION' below to add your post-op drops.");
            tvEmpty.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
            tvEmpty.setTextColor(getTextSecondaryColor());
            tvEmpty.setGravity(Gravity.CENTER);
            tvEmpty.setPadding(16, 24, 16, 24);
            emptyMedCard.addView(tvEmpty);
            unifiedContentLayout.addView(emptyMedCard);
        } else {
            for (final Medication med : meds) {
                unifiedContentLayout.addView(createMedicationDashboardCard(med, todayDateStr));
            }
        }
    }

    private TextView createSectionHeader(String title) {
        TextView tv = new TextView(this);
        tv.setText(title);
        tv.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        tv.setTypeface(null, Typeface.BOLD);
        tv.setTextColor(getTextPrimaryColor());
        tv.setPadding(4, (int) dpToPx(8), 4, (int) dpToPx(6));
        return tv;
    }

    // -------------------------------------------------------------------------
    // HERO BANNER BUILDER
    // -------------------------------------------------------------------------
    private void renderNextDoseHeroBanner(final DailyReminderItem nextDose, String todayDateStr) {
        LinearLayout heroCard = createCardContainer();
        int heroEyeColor = (nextDose != null && "RIGHT".equals(nextDose.getEye())) ? Color.parseColor(COLOR_RIGHT_EYE) : Color.parseColor(COLOR_LEFT_EYE);

        GradientDrawable heroBg = new GradientDrawable();
        heroBg.setColor(getCardBgColor());
        heroBg.setCornerRadius(dpToPx(16));
        heroBg.setStroke((int) dpToPx(2.5f), nextDose != null ? heroEyeColor : getCardStrokeColor());
        heroCard.setBackground(heroBg);

        if (nextDose == null) {
            TextView tvAllDone = new TextView(this);
            tvAllDone.setText("🎉 ALL DOSES COMPLETED FOR TODAY!");
            tvAllDone.setTextSize(TypedValue.COMPLEX_UNIT_SP, 16);
            tvAllDone.setTypeface(null, Typeface.BOLD);
            tvAllDone.setTextColor(Color.parseColor(COLOR_STATUS_TAKEN));
            tvAllDone.setGravity(Gravity.CENTER);
            tvAllDone.setPadding(0, 10, 0, 4);
            heroCard.addView(tvAllDone);

            TextView tvSub = new TextView(this);
            tvSub.setText("Great job with your cataract recovery schedule today.");
            tvSub.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
            tvSub.setTextColor(getTextSecondaryColor());
            tvSub.setGravity(Gravity.CENTER);
            heroCard.addView(tvSub);
        } else {
            TextView tvTag = new TextView(this);
            tvTag.setText("⚡ NEXT DOSE DUE");
            tvTag.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            tvTag.setTypeface(null, Typeface.BOLD);
            tvTag.setTextColor(heroEyeColor);
            heroCard.addView(tvTag);

            TextView tvHeroTime = new TextView(this);
            tvHeroTime.setText(nextDose.getFormattedStaggeredTime());
            tvHeroTime.setTextSize(TypedValue.COMPLEX_UNIT_SP, 26);
            tvHeroTime.setTypeface(null, Typeface.BOLD);
            tvHeroTime.setTextColor(getTextPrimaryColor());
            heroCard.addView(tvHeroTime);

            TextView tvHeroMed = new TextView(this);
            tvHeroMed.setText("👁 " + nextDose.getEye() + " EYE: " + nextDose.getMedName());
            tvHeroMed.setTextSize(TypedValue.COMPLEX_UNIT_SP, 17);
            tvHeroMed.setTypeface(null, Typeface.BOLD);
            tvHeroMed.setTextColor(heroEyeColor);
            tvHeroMed.setPadding(0, 4, 0, 12);
            heroCard.addView(tvHeroMed);

            Button btnHeroAction = new Button(this);
            btnHeroAction.setLayoutParams(new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, (int) dpToPx(54)));
            btnHeroAction.setText("✓ MARK AS TAKEN");
            btnHeroAction.setTextSize(TypedValue.COMPLEX_UNIT_SP, 15);
            btnHeroAction.setTypeface(null, Typeface.BOLD);
            btnHeroAction.setTextColor(Color.WHITE);

            GradientDrawable btnBg = new GradientDrawable();
            btnBg.setColor(heroEyeColor);
            btnBg.setCornerRadius(dpToPx(12));
            btnHeroAction.setBackground(btnBg);

            btnHeroAction.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    String nowTimeStr = DateUtils.getFormattedTime(DateUtils.getCurrentMinuteOfDay());
                    dbHelper.markDoseTaken(nextDose.getMedId(), nextDose.getEye(), nextDose.getDateStr(), nextDose.getScheduledMinute(), nextDose.getDoseIndex(), nowTimeStr);
                    AlarmSoundService.stopRinging(MainActivity.this);
                    AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                    renderAllInOnePage();
                }
            });
            heroCard.addView(btnHeroAction);
        }

        unifiedContentLayout.addView(heroCard);
    }

    // -------------------------------------------------------------------------
    // DOSE ITEM CARD BUILDER
    // -------------------------------------------------------------------------
    private LinearLayout createDoseItemCard(final DailyReminderItem item, int currentMinuteToday) {
        LinearLayout card = createCardContainer();
        int eyeColor = "RIGHT".equals(item.getEye()) ? Color.parseColor(COLOR_RIGHT_EYE) : Color.parseColor(COLOR_LEFT_EYE);

        // Header: Time + Eye Badge + Status
        LinearLayout topRow = new LinearLayout(this);
        topRow.setOrientation(LinearLayout.HORIZONTAL);
        topRow.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvTime = new TextView(this);
        String timeText = item.getFormattedStaggeredTime();
        if (item.getScheduledMinute() != item.getStaggeredMinute()) {
            timeText += " (+" + (item.getStaggeredMinute() - item.getScheduledMinute()) + "m)";
        }
        tvTime.setText(timeText);
        tvTime.setTextSize(TypedValue.COMPLEX_UNIT_SP, 17);
        tvTime.setTypeface(null, Typeface.BOLD);
        tvTime.setTextColor(getTextPrimaryColor());
        topRow.addView(tvTime, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));

        // Eye indicator pill
        TextView eyePill = new TextView(this);
        eyePill.setText(" " + item.getEye() + " ");
        eyePill.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
        eyePill.setTypeface(null, Typeface.BOLD);
        eyePill.setTextColor(Color.WHITE);
        eyePill.setPadding((int) dpToPx(8), (int) dpToPx(3), (int) dpToPx(8), (int) dpToPx(3));

        GradientDrawable eyePillBg = new GradientDrawable();
        eyePillBg.setCornerRadius(dpToPx(8));
        eyePillBg.setColor(eyeColor);
        eyePill.setBackground(eyePillBg);
        topRow.addView(eyePill);

        // Status Badge
        String status = item.getStatus(currentMinuteToday);
        TextView badge = new TextView(this);
        badge.setText(" " + status + " ");
        badge.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
        badge.setTypeface(null, Typeface.BOLD);
        badge.setTextColor(Color.WHITE);
        badge.setPadding((int) dpToPx(10), (int) dpToPx(3), (int) dpToPx(10), (int) dpToPx(3));

        LinearLayout.LayoutParams lpBadge = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lpBadge.setMarginStart((int) dpToPx(6));
        badge.setLayoutParams(lpBadge);

        GradientDrawable badgeBg = new GradientDrawable();
        badgeBg.setCornerRadius(dpToPx(8));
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

        // Med Name
        TextView tvMedName = new TextView(this);
        tvMedName.setText(item.getMedName());
        tvMedName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 16);
        tvMedName.setTypeface(null, Typeface.BOLD);
        tvMedName.setTextColor(eyeColor);
        tvMedName.setPadding(0, (int) dpToPx(6), 0, (int) dpToPx(2));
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
            tvTakenAt.setPadding(0, (int) dpToPx(4), 0, (int) dpToPx(4));
            card.addView(tvTakenAt);
        }

        // Action Button (52dp height)
        Button btnAction = new Button(this);
        LinearLayout.LayoutParams lpBtn = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, (int) dpToPx(52));
        lpBtn.setMargins(0, (int) dpToPx(12), 0, 0);
        btnAction.setLayoutParams(lpBtn);
        btnAction.setTextSize(TypedValue.COMPLEX_UNIT_SP, 14);
        btnAction.setTypeface(null, Typeface.BOLD);

        GradientDrawable btnBg = new GradientDrawable();
        btnBg.setCornerRadius(dpToPx(12));

        if (item.isTaken()) {
            btnAction.setText("✓ COMPLETED (TAP TO UNDO)");
            btnAction.setTextColor(isDark() ? Color.parseColor("#81C784") : Color.parseColor("#2E7D32"));
            btnBg.setColor(isDark() ? Color.parseColor("#1B2E1E") : Color.parseColor("#E8F5E9"));
            btnBg.setStroke((int) dpToPx(1.5f), Color.parseColor("#2E7D32"));
            btnAction.setBackground(btnBg);
            btnAction.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    dbHelper.unmarkDoseTaken(item.getMedId(), item.getEye(), item.getDateStr(), item.getScheduledMinute(), item.getDoseIndex());
                    AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                    renderAllInOnePage();
                }
            });
        } else {
            btnAction.setText("✓ MARK AS TAKEN");
            btnAction.setTextColor(Color.WHITE);
            btnBg.setColor(eyeColor);
            btnAction.setBackground(btnBg);
            btnAction.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    String nowTimeStr = DateUtils.getFormattedTime(DateUtils.getCurrentMinuteOfDay());
                    dbHelper.markDoseTaken(item.getMedId(), item.getEye(), item.getDateStr(), item.getScheduledMinute(), item.getDoseIndex(), nowTimeStr);
                    AlarmSoundService.stopRinging(MainActivity.this);
                    AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                    renderAllInOnePage();
                }
            });
        }
        card.addView(btnAction);

        return card;
    }

    // -------------------------------------------------------------------------
    // MEDICATION DASHBOARD CARD BUILDER
    // -------------------------------------------------------------------------
    private LinearLayout createMedicationDashboardCard(final Medication med, String todayDateStr) {
        LinearLayout card = createCardContainer();
        int eyeColor = "RIGHT".equals(med.getEye()) ? Color.parseColor(COLOR_RIGHT_EYE) : Color.parseColor(COLOR_LEFT_EYE);

        LinearLayout titleRow = new LinearLayout(this);
        titleRow.setOrientation(LinearLayout.HORIZONTAL);
        titleRow.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvName = new TextView(this);
        tvName.setText("👁 " + med.getEye() + " EYE: " + med.getName());
        tvName.setTextSize(TypedValue.COMPLEX_UNIT_SP, 17);
        tvName.setTypeface(null, Typeface.BOLD);
        tvName.setTextColor(eyeColor);
        titleRow.addView(tvName, new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1));

        TextView badgeType = new TextView(this);
        badgeType.setText(med.isTapering() ? " GRADUAL TAPER " : " FIXED ");
        badgeType.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
        badgeType.setTypeface(null, Typeface.BOLD);
        badgeType.setTextColor(Color.WHITE);
        badgeType.setPadding((int) dpToPx(8), (int) dpToPx(3), (int) dpToPx(8), (int) dpToPx(3));

        GradientDrawable typeBg = new GradientDrawable();
        typeBg.setCornerRadius(dpToPx(8));
        typeBg.setColor(eyeColor);
        badgeType.setBackground(typeBg);
        titleRow.addView(badgeType);
        card.addView(titleRow);

        TextView tvDetails = new TextView(this);
        tvDetails.setPadding(0, (int) dpToPx(8), 0, (int) dpToPx(8));
        tvDetails.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        tvDetails.setTextColor(getTextSecondaryColor());

        if (med.isTapering()) {
            MedPhase activePhase = med.getActivePhaseForDate(todayDateStr);
            StringBuilder sb = new StringBuilder();
            if (activePhase != null) {
                sb.append("Current: ").append(activePhase.getPhaseName())
                        .append(" (").append(activePhase.getDropsPerDay()).append("x daily)\n");
                sb.append("Times: ").append(activePhase.getFormattedTimesSummary()).append("\n");
            } else {
                sb.append("Taper Schedule: Not currently active today\n");
            }
            sb.append("Total Phases: ").append(med.getPhases().size());
            tvDetails.setText(sb.toString());
        } else {
            MedPhase fixedPhase = med.getFixedPhase();
            if (fixedPhase != null) {
                tvDetails.setText("Fixed Frequency: " + fixedPhase.getDropsPerDay() + "x daily\n" +
                        "Times: " + fixedPhase.getFormattedTimesSummary());
            } else {
                tvDetails.setText("Fixed Schedule configured");
            }
        }
        card.addView(tvDetails);

        LinearLayout actionsRow = new LinearLayout(this);
        actionsRow.setOrientation(LinearLayout.HORIZONTAL);

        Button btnEdit = new Button(this);
        btnEdit.setText("✏ EDIT");
        btnEdit.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
        btnEdit.setTextColor(getTextPrimaryColor());

        GradientDrawable editBg = new GradientDrawable();
        editBg.setColor(getUnselectedBgColor());
        editBg.setStroke((int) dpToPx(1), getUnselectedStrokeColor());
        editBg.setCornerRadius(dpToPx(8));
        btnEdit.setBackground(editBg);

        LinearLayout.LayoutParams lpEdit = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
        lpEdit.setMarginEnd((int) dpToPx(6));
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
        delBg.setStroke((int) dpToPx(1), Color.parseColor("#FF5252"));
        delBg.setCornerRadius(dpToPx(8));
        btnDelete.setBackground(delBg);

        LinearLayout.LayoutParams lpDel = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
        lpDel.setMarginStart((int) dpToPx(6));
        actionsRow.addView(btnDelete, lpDel);

        btnDelete.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                confirmDeleteMedication(med);
            }
        });

        card.addView(actionsRow);
        return card;
    }

    private void confirmDeleteMedication(final Medication med) {
        new AlertDialog.Builder(this, getDialogTheme())
                .setTitle("Delete Medication")
                .setMessage("Are you sure you want to delete '" + med.getName() + "'? All scheduled doses and recovery logs for this medication will be permanently removed.")
                .setPositiveButton("Delete", new DialogInterface.OnClickListener() {
                    @Override
                    public void onClick(DialogInterface dialog, int which) {
                        dbHelper.deleteMedication(med.getId());
                        AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                        renderAllInOnePage();
                        Toast.makeText(MainActivity.this, "Medication deleted", Toast.LENGTH_SHORT).show();
                    }
                })
                .setNegativeButton("Cancel", null)
                .show();
    }

    // =========================================================================
    // ADD / EDIT MEDICATION DIALOG (High-Contrast Input Fields)
    // =========================================================================
    private void showAddOrEditMedicationDialog(final Medication existingMed) {
        final boolean isEdit = (existingMed != null);
        final AlertDialog.Builder builder = new AlertDialog.Builder(this, getDialogTheme());
        builder.setTitle(isEdit ? "Edit Eye Drop" : "Add New Eye Drop");

        ScrollView scroll = new ScrollView(this);
        final LinearLayout container = new LinearLayout(this);
        container.setOrientation(LinearLayout.VERTICAL);
        container.setPadding((int) dpToPx(24), (int) dpToPx(16), (int) dpToPx(24), (int) dpToPx(16));
        scroll.addView(container);

        // Name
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

        // Target Eye Choice
        TextView lblEye = new TextView(this);
        lblEye.setText("Target Eye:");
        lblEye.setTypeface(null, Typeface.BOLD);
        lblEye.setTextColor(getTextPrimaryColor());
        lblEye.setPadding(0, (int) dpToPx(12), 0, (int) dpToPx(4));
        container.addView(lblEye);

        final RadioGroup rgEye = new RadioGroup(this);
        rgEye.setOrientation(RadioGroup.HORIZONTAL);

        final RadioButton rbLeftEye = new RadioButton(this);
        rbLeftEye.setText("👁 LEFT EYE");
        rbLeftEye.setTextColor(getTextPrimaryColor());
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            rbLeftEye.setButtonTintList(ColorStateList.valueOf(Color.parseColor(COLOR_LEFT_EYE)));
        }

        final RadioButton rbRightEye = new RadioButton(this);
        rbRightEye.setText("👁 RIGHT EYE");
        rbRightEye.setTextColor(getTextPrimaryColor());
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            rbRightEye.setButtonTintList(ColorStateList.valueOf(Color.parseColor(COLOR_RIGHT_EYE)));
        }

        rgEye.addView(rbLeftEye);
        rgEye.addView(rbRightEye);
        container.addView(rgEye);

        String defaultEye = isEdit ? existingMed.getEye() : ("RIGHT".equals(currentEyeFilter) ? "RIGHT" : "LEFT");
        if ("RIGHT".equalsIgnoreCase(defaultEye)) {
            rbRightEye.setChecked(true);
        } else {
            rbLeftEye.setChecked(true);
        }

        // Schedule Type
        TextView lblType = new TextView(this);
        lblType.setText("Schedule Regime:");
        lblType.setTypeface(null, Typeface.BOLD);
        lblType.setTextColor(getTextPrimaryColor());
        lblType.setPadding(0, (int) dpToPx(12), 0, (int) dpToPx(4));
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

        final LinearLayout layoutFixed = new LinearLayout(this);
        layoutFixed.setOrientation(LinearLayout.VERTICAL);
        layoutFixed.setPadding(0, (int) dpToPx(10), 0, 0);

        final LinearLayout layoutTaper = new LinearLayout(this);
        layoutTaper.setOrientation(LinearLayout.VERTICAL);
        layoutTaper.setPadding(0, (int) dpToPx(10), 0, 0);

        container.addView(layoutFixed);
        container.addView(layoutTaper);

        // Fixed Schedule Setup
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

        // Taper Schedule Setup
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

                String chosenEye = rbRightEye.isChecked() ? "RIGHT" : "LEFT";
                boolean isTapering = rbTaper.isChecked();
                long medId = isEdit ? existingMed.getId() : -1;
                Medication medToSave = new Medication(medId, name, chosenEye, isTapering);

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
                renderAllInOnePage();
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
        chipContainer.setPadding(0, (int) dpToPx(6), 0, (int) dpToPx(10));
        hsv.addView(chipContainer);

        final List<Button> chipButtons = new ArrayList<>();
        for (int i = 1; i <= 6; i++) {
            final int freq = i;
            final Button chip = new Button(this);
            chip.setText(freq + "x");
            chip.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            chip.setPadding((int) dpToPx(14), (int) dpToPx(4), (int) dpToPx(14), (int) dpToPx(4));
            chipButtons.add(chip);

            applySelectableChipStyle(chip, freq == fixedFrequency[0]);

            chip.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    fixedFrequency[0] = freq;
                    for (int j = 0; j < chipButtons.size(); j++) {
                        applySelectableChipStyle(chipButtons.get(j), (j + 1) == freq);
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
        lblInterval.setPadding(0, (int) dpToPx(6), 0, (int) dpToPx(4));
        layoutFixed.addView(lblInterval);

        LinearLayout intervalContainer = new LinearLayout(this);
        intervalContainer.setOrientation(LinearLayout.HORIZONTAL);

        int[] intervalHours = {1, 2, 3, 4, 6, 8};
        for (final int hrs : intervalHours) {
            Button btnInt = new Button(this);
            btnInt.setText(hrs + "h");
            btnInt.setTextSize(TypedValue.COMPLEX_UNIT_SP, 11);
            btnInt.setTextColor(getTextPrimaryColor());
            btnInt.setTypeface(null, Typeface.BOLD);

            GradientDrawable intBg = new GradientDrawable();
            intBg.setColor(getUnselectedBgColor());
            intBg.setStroke((int) dpToPx(1.5f), getUnselectedStrokeColor());
            intBg.setCornerRadius(dpToPx(6));
            btnInt.setBackground(intBg);

            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
            lp.setMargins((int) dpToPx(2), 0, (int) dpToPx(2), 0);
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

        TextView lblBadges = new TextView(this);
        lblBadges.setText("Scheduled Times (Tap badge to fine-tune):");
        lblBadges.setTypeface(null, Typeface.BOLD);
        lblBadges.setTextColor(getTextPrimaryColor());
        lblBadges.setPadding(0, (int) dpToPx(12), 0, (int) dpToPx(6));
        layoutFixed.addView(lblBadges);

        layoutFixed.addView(layoutDoseBadges);
        renderDoseTimeBadges(layoutDoseBadges, fixedDoseMinutes);
    }

    private void applySelectableChipStyle(Button chip, boolean isSelected) {
        GradientDrawable gd = new GradientDrawable();
        gd.setCornerRadius(dpToPx(8));
        if (isSelected) {
            gd.setColor(getActivePrimaryColor());
            gd.setStroke((int) dpToPx(2.5f), Color.WHITE);
            chip.setTextColor(Color.WHITE);
            chip.setTypeface(null, Typeface.BOLD);
        } else {
            gd.setColor(getUnselectedBgColor());
            gd.setStroke((int) dpToPx(1.5f), getUnselectedStrokeColor());
            chip.setTextColor(getUnselectedTextColor());
            chip.setTypeface(null, Typeface.NORMAL);
        }
        chip.setBackground(gd);
    }

    private void renderDoseTimeBadges(final LinearLayout container, final List<Integer> doseMinutes) {
        container.removeAllViews();
        for (int i = 0; i < doseMinutes.size(); i++) {
            final int index = i;
            final int minute = doseMinutes.get(i);

            Button badge = new Button(this);
            badge.setText("🕒 Dose " + (index + 1) + ": " + DateUtils.getFormattedTime(minute) + " (Tap to edit)");
            badge.setTextSize(TypedValue.COMPLEX_UNIT_SP, 13);
            badge.setTextColor(Color.WHITE);
            badge.setTypeface(null, Typeface.BOLD);

            GradientDrawable bg = new GradientDrawable();
            bg.setColor(getActivePrimaryColor());
            bg.setStroke((int) dpToPx(1.5f), Color.parseColor("#40FFFFFF"));
            bg.setCornerRadius(dpToPx(10));
            badge.setBackground(bg);

            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
            lp.setMargins(0, (int) dpToPx(4), 0, (int) dpToPx(4));
            badge.setLayoutParams(lp);

            badge.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    int hour = minute / 60;
                    int min = minute % 60;
                    new TimePickerDialog(MainActivity.this, getDialogTheme(), new TimePickerDialog.OnTimeSetListener() {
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
        dateRow.setPadding(0, 0, 0, (int) dpToPx(10));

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
        pickBg.setColor(getUnselectedBgColor());
        pickBg.setStroke((int) dpToPx(1.5f), getUnselectedStrokeColor());
        pickBg.setCornerRadius(dpToPx(6));
        btnPickDate.setBackground(pickBg);

        btnPickDate.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                Calendar cal = Calendar.getInstance();
                new DatePickerDialog(MainActivity.this, getDialogTheme(), new DatePickerDialog.OnDateSetListener() {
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
        btnAddPhase.setTextColor(getActivePrimaryColor());
        btnAddPhase.setTypeface(null, Typeface.BOLD);

        GradientDrawable addPhBg = new GradientDrawable();
        addPhBg.setColor(getUnselectedBgColor());
        addPhBg.setStroke((int) dpToPx(1.5f), getActivePrimaryColor());
        addPhBg.setCornerRadius(dpToPx(8));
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
            tvTitle.setTextColor(getActivePrimaryColor());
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
            controls.setPadding(0, (int) dpToPx(6), 0, (int) dpToPx(6));

            Button btnFreq = new Button(this);
            btnFreq.setText("Drops: " + phase.getDropsPerDay() + "x");
            btnFreq.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12);
            btnFreq.setTextColor(getTextPrimaryColor());
            btnFreq.setTypeface(null, Typeface.BOLD);

            GradientDrawable freqBg = new GradientDrawable();
            freqBg.setColor(getUnselectedBgColor());
            freqBg.setStroke((int) dpToPx(1.5f), getUnselectedStrokeColor());
            freqBg.setCornerRadius(dpToPx(6));
            btnFreq.setBackground(freqBg);

            LinearLayout.LayoutParams lpF = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
            lpF.setMarginEnd((int) dpToPx(4));
            controls.addView(btnFreq, lpF);
            btnFreq.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    final String[] freqChoices = {"1x daily", "2x daily", "3x daily", "4x daily", "5x daily", "6x daily"};
                    new AlertDialog.Builder(MainActivity.this, getDialogTheme())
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
            btnDays.setTypeface(null, Typeface.BOLD);

            GradientDrawable daysBg = new GradientDrawable();
            daysBg.setColor(getUnselectedBgColor());
            daysBg.setStroke((int) dpToPx(1.5f), getUnselectedStrokeColor());
            daysBg.setCornerRadius(dpToPx(6));
            btnDays.setBackground(daysBg);

            LinearLayout.LayoutParams lpD = new LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1);
            lpD.setMarginStart((int) dpToPx(4));
            controls.addView(btnDays, lpD);
            btnDays.setOnClickListener(new View.OnClickListener() {
                @Override
                public void onClick(View v) {
                    final String[] dayChoices = {"3 days", "5 days", "7 days (1 wk)", "10 days", "14 days (2 wks)", "21 days (3 wks)", "28 days (4 wks)"};
                    final int[] dayVals = {3, 5, 7, 10, 14, 21, 28};
                    new AlertDialog.Builder(MainActivity.this, getDialogTheme())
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
        final String[] options = {"5 minutes delay", "10 minutes delay", "15 minutes delay"};
        final int[] values = {5, 10, 15};
        int selectedIndex = 0;
        for (int i = 0; i < values.length; i++) {
            if (values[i] == currentDelay) {
                selectedIndex = i;
                break;
            }
        }

        new AlertDialog.Builder(this, getDialogTheme())
                .setTitle("Anti-Washout Delay")
                .setSingleChoiceItems(options, selectedIndex, new DialogInterface.OnClickListener() {
                    @Override
                    public void onClick(DialogInterface dialog, int which) {
                        int chosenDelay = values[which];
                        dbHelper.setStaggerDelayMinutes(chosenDelay);
                        updateStaggerButtonLabel();
                        AlarmReceiver.rescheduleAllAlarms(MainActivity.this);
                        renderAllInOnePage();
                        dialog.dismiss();
                        Toast.makeText(MainActivity.this, "Stagger delay set to " + chosenDelay + " minutes", Toast.LENGTH_SHORT).show();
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
        card.setPadding((int) dpToPx(18), (int) dpToPx(16), (int) dpToPx(18), (int) dpToPx(16));

        GradientDrawable bg = new GradientDrawable();
        bg.setColor(getCardBgColor());
        bg.setCornerRadius(dpToPx(16));
        bg.setStroke((int) dpToPx(1.5f), getCardStrokeColor());
        card.setBackground(bg);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.setMargins(0, 0, 0, (int) dpToPx(12));
        card.setLayoutParams(lp);
        card.setElevation(isDark() ? 0 : dpToPx(2));
        return card;
    }

    private float dpToPx(float dp) {
        return TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, dp, getResources().getDisplayMetrics());
    }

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
echo " Part 3 Unified 1-Page & Contrast Overhaul Complete!"
echo "========================================================"