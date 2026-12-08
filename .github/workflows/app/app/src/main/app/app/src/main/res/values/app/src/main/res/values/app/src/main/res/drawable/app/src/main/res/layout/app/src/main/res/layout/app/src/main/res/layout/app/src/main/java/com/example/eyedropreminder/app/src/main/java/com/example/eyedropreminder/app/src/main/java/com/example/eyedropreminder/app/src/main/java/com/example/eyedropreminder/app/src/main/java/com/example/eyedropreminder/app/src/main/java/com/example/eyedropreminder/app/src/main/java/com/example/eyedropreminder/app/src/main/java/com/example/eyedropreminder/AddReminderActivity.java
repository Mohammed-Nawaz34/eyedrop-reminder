package com.example.eyedropreminder;

import android.app.TimePickerDialog;
import android.os.Bundle;
import android.widget.Button;
import android.widget.RadioButton;
import android.widget.RadioGroup;
import android.widget.Toast;
import androidx.appcompat.app.AppCompatActivity;
import com.google.android.material.textfield.TextInputEditText;

public class AddReminderActivity extends AppCompatActivity {

    private TextInputEditText etMedicineName, etCapColor;
    private RadioGroup rgEye;
    private RadioButton rbLeftEye;
    private Button btnPickTime, btnSave;
    private int selectedHour = 8;
    private int selectedMinute = 0;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_add_reminder);

        etMedicineName = findViewById(R.id.etMedicineName);
        etCapColor = findViewById(R.id.etCapColor);
        rgEye = findViewById(R.id.rgEye);
        rbLeftEye = findViewById(R.id.rbLeftEye);
        btnPickTime = findViewById(R.id.btnPickTime);
        btnSave = findViewById(R.id.btnSave);

        btnPickTime.setOnClickListener(v -> {
            TimePickerDialog dialog = new TimePickerDialog(
                    this,
                    (view, hourOfDay, minute) -> {
                        selectedHour = hourOfDay;
                        selectedMinute = minute;
                        int displayHour = selectedHour > 12 ? selectedHour - 12 : (selectedHour == 0 ? 12 : selectedHour);
                        String amPm = selectedHour >= 12 ? "PM" : "AM";
                        btnPickTime.setText(String.format("⏰ Schedule Time: %02d:%02d %s", displayHour, selectedMinute, amPm));
                    },
                    selectedHour,
                    selectedMinute,
                    false
            );
            dialog.show();
        });

        btnSave.setOnClickListener(v -> {
            String name = etMedicineName.getText() != null ? etMedicineName.getText().toString().trim() : "";
            String color = etCapColor.getText() != null ? etCapColor.getText().toString().trim() : "";
            String eye = rbLeftEye.isChecked() ? "LEFT EYE" : "RIGHT EYE";

            if (name.isEmpty()) {
                etMedicineName.setError("Enter medicine name");
                return;
            }
            if (color.isEmpty()) {
                color = "Standard";
            }

            DatabaseHelper db = new DatabaseHelper(this);
            long id = db.addReminder(name, eye, color, selectedHour, selectedMinute);

            EyeDropReminder reminder = new EyeDropReminder((int) id, name, eye, color, selectedHour, selectedMinute, "");
            AlarmScheduler.schedule(this, reminder);

            Toast.makeText(this, "Eye drop alarm scheduled!", Toast.LENGTH_SHORT).show();
            finish();
        });
    }
}