package com.example.eyedropreminder;

import android.content.Context;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.ImageView;
import android.widget.TextView;
import androidx.annotation.NonNull;
import androidx.core.content.ContextCompat;
import androidx.recyclerview.widget.RecyclerView;
import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public class ReminderAdapter extends RecyclerView.Adapter<ReminderAdapter.ViewHolder> {

    private final Context context;
    private final List<EyeDropReminder> list;
    private final OnReminderClickListener listener;

    public interface OnReminderClickListener {
        void onDeleteClick(EyeDropReminder reminder);
        void onTakenClick(EyeDropReminder reminder);
    }

    public ReminderAdapter(Context context, List<EyeDropReminder> list, OnReminderClickListener listener) {
        this.context = context;
        this.list = list;
        this.listener = listener;
    }

    @NonNull
    @Override
    public ViewHolder onCreateViewHolder(@NonNull ViewGroup parent, int viewType) {
        View view = LayoutInflater.from(context).inflate(R.layout.item_reminder, parent, false);
        return new ViewHolder(view);
    }

    @Override
    public void onBindViewHolder(@NonNull ViewHolder holder, int position) {
        EyeDropReminder reminder = list.get(position);

        holder.tvMedicineName.setText(reminder.getMedicineName());
        holder.tvEyeTag.setText(reminder.getTargetEye());
        holder.tvCapColor.setText("Cap: " + reminder.getCapColor());
        holder.tvTime.setText(reminder.getFormattedTime());

        if ("LEFT EYE".equals(reminder.getTargetEye())) {
            holder.tvEyeTag.getBackground().setTint(ContextCompat.getColor(context, R.color.left_eye_blue));
        } else {
            holder.tvEyeTag.getBackground().setTint(ContextCompat.getColor(context, R.color.right_eye_green));
        }

        String today = new SimpleDateFormat("yyyy-MM-dd", Locale.getDefault()).format(new Date());
        boolean isTakenToday = today.equals(reminder.getLastTakenDate());

        if (isTakenToday) {
            holder.btnMarkTaken.setText("✅ Taken Today");
            holder.btnMarkTaken.setEnabled(false);
            holder.btnMarkTaken.setTextColor(ContextCompat.getColor(context, R.color.success));
        } else {
            holder.btnMarkTaken.setText("Mark as Taken");
            holder.btnMarkTaken.setEnabled(true);
            holder.btnMarkTaken.setTextColor(ContextCompat.getColor(context, R.color.primary));
        }

        holder.btnDelete.setOnClickListener(v -> listener.onDeleteClick(reminder));
        holder.btnMarkTaken.setOnClickListener(v -> listener.onTakenClick(reminder));
    }

    @Override
    public int getItemCount() {
        return list.size();
    }

    public static class ViewHolder extends RecyclerView.ViewHolder {
        TextView tvEyeTag, tvCapColor, tvMedicineName, tvTime;
        ImageView btnDelete;
        Button btnMarkTaken;

        public ViewHolder(@NonNull View itemView) {
            super(itemView);
            tvEyeTag = itemView.findViewById(R.id.tvEyeTag);
            tvCapColor = itemView.findViewById(R.id.tvCapColor);
            tvMedicineName = itemView.findViewById(R.id.tvMedicineName);
            tvTime = itemView.findViewById(R.id.tvTime);
            btnDelete = itemView.findViewById(R.id.btnDelete);
            btnMarkTaken = itemView.findViewById(R.id.btnMarkTaken);
        }
    }
}