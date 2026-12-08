#!/bin/bash
set -e

echo "=== Generating Self-Contained MainActivity UI (Zero XML ID dependencies) ==="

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
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Build;
import android.os.Bundle;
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

    private BroadcastReceiver refreshReceiver = new BroadcastReceiver() {
        @Override
        public void onReceive(Context context, Intent intent) {
            refreshView();
        }
    };

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);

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
        root.setBackgroundColor(Color.parseColor("#F5F5F5"));

        // 1. Top Eye Tabs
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

        // 2. Sub Tabs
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

        // 3. Date Navigation Row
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
        btnPrevDate.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#E0E0E0")));
        btnPrevDate.setTextColor(Color.parseColor("#212121"));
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
        tvDateDisplay.setTextColor(Color.parseColor("#212121"));
        tvDateDisplay.setBackgroundColor(Color.parseColor("#ECEFF1"));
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
        btnNextDate.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#E0E0E0")));
        btnNextDate.setTextColor(Color.parseColor("#212121"));
        LinearLayout.LayoutParams lpNext = new LinearLayout.LayoutParams(120, 100);
        btnNextDate.setLayoutParams(lpNext);
        btnNextDate.setOnClickListener(v -> {
            selectedDateStr = DateUtils.addDaysToDate(selectedDateStr, 1);
            refreshView();
        });
        dateNavLayout.addView(btnNextDate);

        root.addView(dateNavLayout);

        // 4. Scrollable Container for Cards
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

        // 5. Bottom Add Button (130px senior height)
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
        int primaryEyeColor = "LEFT".equals(currentEye) ? Color.parseColor("#1565C0") : Color.parseColor("#2E7D32");

        if ("LEFT".equals(currentEye)) {
            btnLeftEye.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#1565C0")));
            btnLeftEye.setTextColor(Color.WHITE);
            btnRightEye.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#E0E0E0")));
            btnRightEye.setTextColor(Color.parseColor("#616161"));
        } else {
            btnRightEye.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#2E7D32")));
            btnRightEye.setTextColor(Color.WHITE);
            btnLeftEye.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#E0E0E0")));
            btnLeftEye.setTextColor(Color.parseColor("#616161"));
        }

        if (currentSubView == 0) {
            btnSubToday.setBackgroundTintList(ColorStateList.valueOf(primaryEyeColor));
            btnSubToday.setTextColor(Color.WHITE);
            btnSubDashboard.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#EEEEEE")));
            btnSubDashboard.setTextColor(Color.parseColor("#424242"));
            dateNavLayout.setVisibility(View.VISIBLE);
        } else {
            btnSubDashboard.setBackgroundTintList(ColorStateList.valueOf(primaryEyeColor));
            btnSubDashboard.setTextColor(Color.WHITE);
            btnSubToday.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#EEEEEE")));
            btnSubToday.setTextColor(Color.parseColor("#424242"));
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
            tvEmpty.setText("No eye drops scheduled for this date.\n\nTap '+ ADD EYE DROP' below to add your prescription.");
            tvEmpty.setTextSize(16f);
            tvEmpty.setGravity(Gravity.CENTER);
            tvEmpty.setTextColor(Color.parseColor("#757575"));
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
        bg.setColor(Color.WHITE);
        bg.setCornerRadius(16f);
        bg.setStroke(2, Color.parseColor("#E0E0E0"));
        card.setBackground(bg);

        // Header: Time & Status Badge
        LinearLayout header = new LinearLayout(this);
        header.setOrientation(LinearLayout.HORIZONTAL);
        header.setGravity(Gravity.CENTER_VERTICAL);

        TextView tvTime = new TextView(this);
        tvTime.setText(DateUtils.formatTo12Hour(item.scheduledTime24));
        tvTime.setTextSize(18f);
        tvTime.setTypeface(Typeface.DEFAULT_BOLD);
        tvTime.setTextColor(Color.parseColor("#212121"));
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
            tvBadge.setTextColor(Color.parseColor("#2E7D32"));
            badgeBg.setColor(Color.parseColor("#E8F5E9"));
        } else if ("SKIPPED".equals(item.status)) {
            tvBadge.setText("✕ SKIPPED");
            tvBadge.setTextColor(Color.parseColor("#C62828"));
            badgeBg.setColor(Color.parseColor("#FFEBEE"));
        } else {
            tvBadge.setText("UPCOMING");
            tvBadge.setTextColor(Color.parseColor("#1565C0"));
            badgeBg.setColor(Color.parseColor("#E3F2FD"));
        }
        tvBadge.setBackground(badgeBg);
        header.addView(tvBadge);
        card.addView(header);

        // Med Name
        TextView tvMed = new TextView(this);
        tvMed.setText(item.medicationName);
        tvMed.setTextSize(18f);
        tvMed.setTypeface(Typeface.DEFAULT_BOLD);
        tvMed.setTextColor("LEFT".equals(currentEye) ? Color.parseColor("#1565C0") : Color.parseColor("#2E7D32"));
        tvMed.setPadding(0, 8, 0, 4);
        card.addView(tvMed);

        // Phase Name
        TextView tvPhase = new TextView(this);
        tvPhase.setText(item.phaseName);
        tvPhase.setTextSize(13f);
        tvPhase.setTextColor(Color.parseColor("#616161"));
        tvPhase.setPadding(0, 0, 0, 16);
        card.addView(tvPhase);

        // Action Buttons: Senior-Friendly (130px height)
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
            tvEmpty.setText("No active medications in dashboard for " + currentEye + " Eye.\n\nTap '+ ADD EYE DROP' below to configure bottles.");
            tvEmpty.setTextSize(16f);
            tvEmpty.setGravity(Gravity.CENTER);
            tvEmpty.setTextColor(Color.parseColor("#757575"));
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
        bg.setColor(Color.WHITE);
        bg.setCornerRadius(16f);
        bg.setStroke(2, Color.parseColor("#E0E0E0"));
        card.setBackground(bg);

        // Bottle Name
        TextView tvName = new TextView(this);
        tvName.setText(med.name);
        tvName.setTextSize(20f);
        tvName.setTypeface(Typeface.DEFAULT_BOLD);
        tvName.setTextColor("LEFT".equals(currentEye) ? Color.parseColor("#1565C0") : Color.parseColor("#2E7D32"));
        card.addView(tvName);

        // Type
        TextView tvType = new TextView(this);
        tvType.setText("Type: " + ("TAPERING".equals(med.medType) ? "Tapering Drops (6-Week Gradual)" : "Standard Drops"));
        tvType.setTextSize(14f);
        tvType.setTextColor(Color.parseColor("#424242"));
        tvType.setPadding(0, 4, 0, 2);
        card.addView(tvType);

        // Schedule Dates
        TextView tvDates = new TextView(this);
        tvDates.setText("Schedule: " + med.overallStartDate + " to " + med.overallEndDate + " (" + med.durationDays + " days)");
        tvDates.setTextSize(13f);
        tvDates.setTextColor(Color.parseColor("#616161"));
        tvDates.setPadding(0, 0, 0, 8);
        card.addView(tvDates);

        // Daily Timings
        if (!med.phases.isEmpty()) {
            MedPhase ph = med.phases.get(0);
            StringBuilder timesStr = new StringBuilder("Daily Timings: ");
            List<String> tList = ph.getTimesList();
            for (int i = 0; i < tList.size(); i++) {
                timesStr.append(DateUtils.formatTo12Hour(tList.get(i)));
                if (i < tList.size() - 1) timesStr.append(", ");
            }

            TextView tvTimes = new TextView(this);
            tvTimes.setText(timesStr.toString());
            tvTimes.setTextSize(13f);
            tvTimes.setTextColor(Color.parseColor("#1565C0"));
            tvTimes.setPadding(0, 0, 0, 16);
            card.addView(tvTimes);
        }

        // Action Buttons Row: [ ✎ EDIT TIMINGS ] and [ ✕ REMOVE ]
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

        // Name
        TextView lblName = new TextView(this);
        lblName.setText("Medication Name (e.g. AQUUM PF, MAXIM):");
        lblName.setTypeface(Typeface.DEFAULT_BOLD);
        layout.addView(lblName);

        EditText etName = new EditText(this);
        etName.setHint("Enter Eye Drop Name");
        layout.addView(etName);

        // Type
        TextView lblType = new TextView(this);
        lblType.setText("\nPrescription Type:");
        lblType.setTypeface(Typeface.DEFAULT_BOLD);
        layout.addView(lblType);

        RadioGroup rgType = new RadioGroup(this);
        RadioButton rbStandard = new RadioButton(this);
        rbStandard.setText("Standard Drops (Fixed Daily Frequency)");
        rbStandard.setChecked(true);
        rgType.addView(rbStandard);

        RadioButton rbTapering = new RadioButton(this);
        rbTapering.setText("Gradual Tapering (PREDFORTE / PREDINA)");
        rgType.addView(rbTapering);
        layout.addView(rgType);

        // Frequency Selector Layout
        LinearLayout freqSection = new LinearLayout(this);
        freqSection.setOrientation(LinearLayout.VERTICAL);

        TextView lblFreq = new TextView(this);
        lblFreq.setText("\nDaily Frequency:");
        lblFreq.setTypeface(Typeface.DEFAULT_BOLD);
        freqSection.addView(lblFreq);

        HorizontalScrollView freqScroll = new HorizontalScrollView(this);
        LinearLayout freqChips = new LinearLayout(this);
        freqChips.setOrientation(LinearLayout.HORIZONTAL);

        int[] frequencies = {6, 2, 1, 3, 4, 5, 8};
        final int[] selectedFreq = {6};
        List<Button> freqBtnList = new ArrayList<>();

        final List<String> currentTimesList = new ArrayList<>();
        final String[] firstDose24 = {"09:00"};

        // Container to hold time chips
        LinearLayout timeChipsContainer = new LinearLayout(this);
        timeChipsContainer.setOrientation(LinearLayout.VERTICAL);

        Runnable refreshTimeChips = () -> {
            timeChipsContainer.removeAllViews();
            TextView lblChips = new TextView(this);
            lblChips.setText("\nScheduled Dose Timings (Tap chip to edit / remove):");
            lblChips.setTypeface(Typeface.DEFAULT_BOLD);
            timeChipsContainer.addView(lblChips);

            LinearLayout chipRow = new LinearLayout(this);
            chipRow.setOrientation(LinearLayout.HORIZONTAL);
            chipRow.setPadding(0, 8, 0, 8);

            for (int i = 0; i < currentTimesList.size(); i++) {
                final int idx = i;
                String t = currentTimesList.get(i);
                Button chip = new Button(this);
                chip.setText(DateUtils.formatTo12Hour(t) + " ✕");
                chip.setTextSize(12f);
                chip.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#E3F2FD")));
                chip.setTextColor(Color.parseColor("#1565C0"));
                LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.WRAP_CONTENT, 100);
                clp.setMargins(4, 4, 4, 4);
                chip.setLayoutParams(clp);

                chip.setOnClickListener(v -> {
                    currentTimesList.remove(idx);
                    timeChipsContainer.removeAllViews();
                });
                chipRow.addView(chip);
            }
            timeChipsContainer.addView(chipRow);

            Button btnAddTime = new Button(this);
            btnAddTime.setText("+ Add Another Dose Time");
            btnAddTime.setTextSize(12f);
            btnAddTime.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#E0E0E0")));
            btnAddTime.setTextColor(Color.parseColor("#212121"));
            btnAddTime.setOnClickListener(v -> {
                TimePickerDialog tpd = new TimePickerDialog(this, (view, hourOfDay, minute) -> {
                    String timeStr = String.format(Locale.US, "%02d:%02d", hourOfDay, minute);
                    if (!currentTimesList.contains(timeStr)) {
                        currentTimesList.add(timeStr);
                        Collections.sort(currentTimesList);
                        timeChipsContainer.removeAllViews();
                    }
                }, 12, 0, false);
                tpd.show();
            });
            timeChipsContainer.addView(btnAddTime);
        };

        Runnable generateDefaultTimes = () -> {
            currentTimesList.clear();
            int count = selectedFreq[0];
            String[] parts = firstDose24[0].split(":");
            int startH = Integer.parseInt(parts[0]);
            int startM = Integer.parseInt(parts[1]);

            int intervalHours = (count <= 1) ? 0 : Math.max(1, 12 / (count - 1));
            for (int i = 0; i < count; i++) {
                int h = (startH + (i * intervalHours)) % 24;
                currentTimesList.add(String.format(Locale.US, "%02d:%02d", h, startM));
            }
            refreshTimeChips.run();
        };

        for (int f : frequencies) {
            Button fb = new Button(this);
            fb.setText(f + "x / day");
            fb.setTextSize(12f);
            fb.setPadding(16, 4, 16, 4);

            if (f == 6) {
                fb.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#1565C0")));
                fb.setTextColor(Color.WHITE);
            } else {
                fb.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#E0E0E0")));
                fb.setTextColor(Color.parseColor("#424242"));
            }

            fb.setOnClickListener(v -> {
                selectedFreq[0] = f;
                for (Button b : freqBtnList) {
                    b.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#E0E0E0")));
                    b.setTextColor(Color.parseColor("#424242"));
                }
                fb.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#1565C0")));
                fb.setTextColor(Color.WHITE);
                generateDefaultTimes.run();
            });

            freqBtnList.add(fb);
            freqChips.addView(fb);
        }
        freqScroll.addView(freqChips);
        freqSection.addView(freqScroll);

        // First Dose Time Picker
        TextView lblFirstTime = new TextView(this);
        lblFirstTime.setText("\nFirst Dose Time of Day:");
        lblFirstTime.setTypeface(Typeface.DEFAULT_BOLD);
        freqSection.addView(lblFirstTime);

        Button btnPickTime = new Button(this);
        btnPickTime.setText("09:00 AM (Tap to Change)");
        btnPickTime.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#E3F2FD")));
        btnPickTime.setTextColor(Color.parseColor("#1565C0"));
        btnPickTime.setOnClickListener(v -> {
            TimePickerDialog tpd = new TimePickerDialog(this, (view, hourOfDay, minute) -> {
                firstDose24[0] = String.format(Locale.US, "%02d:%02d", hourOfDay, minute);
                btnPickTime.setText(DateUtils.formatTo12Hour(firstDose24[0]) + " (Tap to Change)");
                generateDefaultTimes.run();
            }, 9, 0, false);
            tpd.show();
        });
        freqSection.addView(btnPickTime);
        freqSection.addView(timeChipsContainer);

        layout.addView(freqSection);

        // Start Date
        TextView lblStart = new TextView(this);
        lblStart.setText("\nStart Date (DD-MM-YYYY):");
        lblStart.setTypeface(Typeface.DEFAULT_BOLD);
        layout.addView(lblStart);

        Button btnStartDate = new Button(this);
        final String[] startDateVal = {DateUtils.getTodayDateString()};
        btnStartDate.setText(startDateVal[0]);
        btnStartDate.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#E0E0E0")));
        btnStartDate.setOnClickListener(v -> {
            Calendar c = Calendar.getInstance();
            DatePickerDialog dpd = new DatePickerDialog(this, (view, year, month, dayOfMonth) -> {
                Calendar chosen = Calendar.getInstance();
                chosen.set(year, month, dayOfMonth);
                SimpleDateFormat sdf = new SimpleDateFormat(DateUtils.DATE_FORMAT, Locale.US);
                startDateVal[0] = sdf.format(chosen.getTime());
                btnStartDate.setText(startDateVal[0]);
            }, c.get(Calendar.YEAR), c.get(Calendar.MONTH), c.get(Calendar.DAY_OF_MONTH));
            dpd.show();
        });
        layout.addView(btnStartDate);

        // Duration Days
        TextView lblDuration = new TextView(this);
        lblDuration.setText("\nDuration (Total Days):");
        lblDuration.setTypeface(Typeface.DEFAULT_BOLD);
        layout.addView(lblDuration);

        EditText etDuration = new EditText(this);
        etDuration.setText("60");
        etDuration.setInputType(android.text.InputType.TYPE_CLASS_NUMBER);
        layout.addView(etDuration);

        rgType.setOnCheckedChangeListener((group, checkedId) -> {
            if (checkedId == rbTapering.getId()) {
                freqSection.setVisibility(View.GONE);
                etDuration.setText("42");
                etDuration.setEnabled(false);
            } else {
                freqSection.setVisibility(View.VISIBLE);
                etDuration.setText("60");
                etDuration.setEnabled(true);
            }
        });

        generateDefaultTimes.run();
        scroll.addView(layout);
        builder.setView(scroll);

        builder.setPositiveButton("SAVE EYE DROP", (dialog, which) -> {
            String name = etName.getText().toString().trim();
            if (name.isEmpty()) {
                Toast.makeText(this, "Please enter medication name.", Toast.LENGTH_SHORT).show();
                return;
            }

            boolean isTapering = rbTapering.isChecked();
            int duration = 60;
            try {
                duration = Integer.parseInt(etDuration.getText().toString().trim());
            } catch (Exception e) {}

            String endDate = DateUtils.addDaysToDate(startDateVal[0], duration - 1);
            Medication med = new Medication(name, currentEye, isTapering ? "TAPERING" : "STANDARD", startDateVal[0], endDate, duration);

            if (isTapering) {
                // Generate 6 standard 7-day phases (6x -> 5x -> 4x -> 3x -> 2x -> 1x)
                String phaseStart = startDateVal[0];
                int[] taperFreqs = {6, 5, 4, 3, 2, 1};
                for (int i = 0; i < 6; i++) {
                    String phaseEnd = DateUtils.addDaysToDate(phaseStart, 6);
                    List<String> pTimes = new ArrayList<>();
                    int f = taperFreqs[i];
                    int interval = (f <= 1) ? 0 : Math.max(1, 12 / (f - 1));
                    for (int j = 0; j < f; j++) {
                        pTimes.add(String.format(Locale.US, "%02d:15", (9 + j * interval) % 24));
                    }
                    MedPhase ph = new MedPhase(i + 1, "Phase " + (i + 1) + " (" + f + "x/day)", phaseStart, phaseEnd, f, pTimes);
                    med.phases.add(ph);
                    phaseStart = DateUtils.addDaysToDate(phaseEnd, 1);
                }
            } else {
                MedPhase ph = new MedPhase(1, "Standard Schedule (" + currentTimesList.size() + "x/day)", startDateVal[0], endDate, currentTimesList.size(), currentTimesList);
                med.phases.add(ph);
            }

            dbHelper.insertMedicationWithPhases(med);
            AlarmScheduler.rescheduleAllAlarms(this);
            refreshView();
            Toast.makeText(this, "Eye drop added successfully with 5-min Auto-Spacing!", Toast.LENGTH_LONG).show();
        });

        builder.setNegativeButton("Cancel", null);
        builder.show();
    }

    private void showEditTimingsDialog(Medication med) {
        if (med.phases.isEmpty()) return;

        AlertDialog.Builder builder = new AlertDialog.Builder(this);
        builder.setTitle("Edit Timings for " + med.name);

        ScrollView scroll = new ScrollView(this);
        LinearLayout layout = new LinearLayout(this);
        layout.setOrientation(LinearLayout.VERTICAL);
        layout.setPadding(32, 24, 32, 24);

        MedPhase firstPhase = med.phases.get(0);
        final List<String> editTimes = new ArrayList<>(firstPhase.getTimesList());

        TextView lblInfo = new TextView(this);
        lblInfo.setText("Configure dose times for this bottle.\nIf other bottles share this time, alarms will automatically stagger by 5 minutes.\n");
        lblInfo.setTextColor(Color.parseColor("#616161"));
        layout.addView(lblInfo);

        LinearLayout chipsContainer = new LinearLayout(this);
        chipsContainer.setOrientation(LinearLayout.VERTICAL);

        Runnable refreshChips = () -> {
            chipsContainer.removeAllViews();
            TextView lblChips = new TextView(this);
            lblChips.setText("Current Doses (Tap chip to remove):");
            lblChips.setTypeface(Typeface.DEFAULT_BOLD);
            chipsContainer.addView(lblChips);

            LinearLayout row = new LinearLayout(this);
            row.setOrientation(LinearLayout.HORIZONTAL);
            row.setPadding(0, 8, 0, 8);

            for (int i = 0; i < editTimes.size(); i++) {
                final int idx = i;
                String t = editTimes.get(i);
                Button chip = new Button(this);
                chip.setText(DateUtils.formatTo12Hour(t) + " ✕");
                chip.setTextSize(12f);
                chip.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#E3F2FD")));
                chip.setTextColor(Color.parseColor("#1565C0"));
                LinearLayout.LayoutParams clp = new LinearLayout.LayoutParams(
                        LinearLayout.LayoutParams.WRAP_CONTENT, 100);
                clp.setMargins(4, 4, 4, 4);
                chip.setLayoutParams(clp);

                chip.setOnClickListener(v -> {
                    editTimes.remove(idx);
                    chipsContainer.removeAllViews();
                });
                row.addView(chip);
            }
            chipsContainer.addView(row);
        };

        refreshChips.run();
        layout.addView(chipsContainer);

        Button btnAddDose = new Button(this);
        btnAddDose.setText("+ Add Dose Time");
        btnAddDose.setBackgroundTintList(ColorStateList.valueOf(Color.parseColor("#E0E0E0")));
        btnAddDose.setOnClickListener(v -> {
            TimePickerDialog tpd = new TimePickerDialog(this, (view, hourOfDay, minute) -> {
                String timeStr = String.format(Locale.US, "%02d:%02d", hourOfDay, minute);
                if (!editTimes.contains(timeStr)) {
                    editTimes.add(timeStr);
                    Collections.sort(editTimes);
                    refreshChips.run();
                }
            }, 9, 0, false);
            tpd.show();
        });
        layout.addView(btnAddDose);

        scroll.addView(layout);
        builder.setView(scroll);

        builder.setPositiveButton("UPDATE TIMINGS", (dialog, which) -> {
            if (editTimes.isEmpty()) {
                Toast.makeText(this, "Must keep at least 1 dose time.", Toast.LENGTH_SHORT).show();
                return;
            }

            firstPhase.setTimesList(editTimes);
            firstPhase.frequencyPerDay = editTimes.size();
            firstPhase.phaseName = "Schedule (" + editTimes.size() + "x/day)";

            dbHelper.updateMedicationPhases(med.id, med.phases);
            AlarmScheduler.rescheduleAllAlarms(this);
            refreshView();
            Toast.makeText(this, "Timings updated successfully!", Toast.LENGTH_SHORT).show();
        });

        builder.setNegativeButton("Cancel", null);
        builder.show();
    }
}
EOF

echo "✓ MainActivity UI generated without XML ID dependencies."