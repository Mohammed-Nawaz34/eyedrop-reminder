package com.example.eyedropreminder;

import android.content.ContentValues;
import android.content.Context;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;
import android.database.sqlite.SQLiteOpenHelper;
import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class DatabaseHelper extends SQLiteOpenHelper {

    private static final String DATABASE_NAME = "eyedrops.db";
    private static final int DATABASE_VERSION = 1;

    private static final String TABLE_REMINDERS = "reminders";
    private static final String COLUMN_ID = "id";
    private static final String COLUMN_NAME = "medicine_name";
    private static final String COLUMN_EYE = "target_eye";
    private static final String COLUMN_COLOR = "cap_color";
    private static final String COLUMN_HOUR = "hour";
    private static final String COLUMN_MINUTE = "minute";
    private static final String COLUMN_LAST_TAKEN = "last_taken_date";

    public DatabaseHelper(Context context) {
        super(context, DATABASE_NAME, null, DATABASE_VERSION);
    }

    @Override
    public void onCreate(SQLiteDatabase db) {
        String createTable = "CREATE TABLE " + TABLE_REMINDERS + " (" +
                COLUMN_ID + " INTEGER PRIMARY KEY AUTOINCREMENT, " +
                COLUMN_NAME + " TEXT, " +
                COLUMN_EYE + " TEXT, " +
                COLUMN_COLOR + " TEXT, " +
                COLUMN_HOUR + " INTEGER, " +
                COLUMN_MINUTE + " INTEGER, " +
                COLUMN_LAST_TAKEN + " TEXT)";
        db.execSQL(createTable);
    }

    @Override
    public void onUpgrade(SQLiteDatabase db, int oldVersion, int newVersion) {
        db.execSQL("DROP TABLE IF EXISTS " + TABLE_REMINDERS);
        onCreate(db);
    }

    public long addReminder(String name, String eye, String color, int hour, int minute) {
        SQLiteDatabase db = this.getWritableDatabase();
        ContentValues cv = new ContentValues();
        cv.put(COLUMN_NAME, name);
        cv.put(COLUMN_EYE, eye);
        cv.put(COLUMN_COLOR, color);
        cv.put(COLUMN_HOUR, hour);
        cv.put(COLUMN_MINUTE, minute);
        cv.put(COLUMN_LAST_TAKEN, "");
        long id = db.insert(TABLE_REMINDERS, null, cv);
        db.close();
        return id;
    }

    public List<EyeDropReminder> getAllReminders() {
        List<EyeDropReminder> list = new ArrayList<>();
        SQLiteDatabase db = this.getReadableDatabase();
        Cursor cursor = db.rawQuery("SELECT * FROM " + TABLE_REMINDERS + " ORDER BY " + COLUMN_HOUR + ", " + COLUMN_MINUTE, null);

        if (cursor.moveToFirst()) {
            do {
                EyeDropReminder reminder = new EyeDropReminder(
                        cursor.getInt(cursor.getColumnIndexOrThrow(COLUMN_ID)),
                        cursor.getString(cursor.getColumnIndexOrThrow(COLUMN_NAME)),
                        cursor.getString(cursor.getColumnIndexOrThrow(COLUMN_EYE)),
                        cursor.getString(cursor.getColumnIndexOrThrow(COLUMN_COLOR)),
                        cursor.getInt(cursor.getColumnIndexOrThrow(COLUMN_HOUR)),
                        cursor.getInt(cursor.getColumnIndexOrThrow(COLUMN_MINUTE)),
                        cursor.getString(cursor.getColumnIndexOrThrow(COLUMN_LAST_TAKEN))
                );
                list.add(reminder);
            } while (cursor.moveToNext());
        }
        cursor.close();
        db.close();
        return list;
    }

    public void markAsTaken(int id) {
        SQLiteDatabase db = this.getWritableDatabase();
        String today = new SimpleDateFormat("yyyy-MM-dd", Locale.getDefault()).format(new Date());
        ContentValues cv = new ContentValues();
        cv.put(COLUMN_LAST_TAKEN, today);
        db.update(TABLE_REMINDERS, cv, COLUMN_ID + "=?", new String[]{String.valueOf(id)});
        db.close();
    }

    public void deleteReminder(int id) {
        SQLiteDatabase db = this.getWritableDatabase();
        db.delete(TABLE_REMINDERS, COLUMN_ID + "=?", new String[]{String.valueOf(id)});
        db.close();
    }
}