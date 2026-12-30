package com.example.gym_hub

import android.app.*
import android.content.*
import android.os.Build
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.*

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        refresh(context, deliver = intent.action == "pulse.remind")
    }

    companion object {
        private const val channel = "workouts"
        private const val flags = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT

        fun allowed(c: Context): Boolean {
            val manager = c.getSystemService(NotificationManager::class.java)
            if (Build.VERSION.SDK_INT >= 24 && !manager.areNotificationsEnabled()) return false
            return Build.VERSION.SDK_INT < 26 ||
                manager.getNotificationChannel(channel)?.importance != NotificationManager.IMPORTANCE_NONE
        }

        fun refresh(c: Context, plan: String? = null, deliver: Boolean = false) {
            val prefs = c.getSharedPreferences("pulse_reminders", Context.MODE_PRIVATE)
            if (plan != null) prefs.edit().putString("plan", plan).apply()
            val data = JSONObject(plan ?: prefs.getString("plan", "{}")!!)
            val alarm = c.getSystemService(AlarmManager::class.java)
            val pending = PendingIntent.getBroadcast(c, 0,
                Intent(c, ReminderReceiver::class.java).setAction("pulse.remind"), flags)
            alarm.cancel(pending)
            val manager = c.getSystemService(NotificationManager::class.java)
            val now = Calendar.getInstance()
            val format = SimpleDateFormat("yyyy-MM-dd", Locale.US)
            val today = format.format(now.time)
            val item = data.optJSONObject(today)
            if (item == null) manager.cancel(42)
            if (data.length() == 0 || !allowed(c)) return
            if (deliver && item != null && now.get(Calendar.HOUR_OF_DAY) in 18..20 &&
                prefs.getString("sent", "") != today) {
                val open = PendingIntent.getActivity(c, 0,
                    Intent(c, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_CLEAR_TOP), flags)
                val builder = if (Build.VERSION.SDK_INT >= 26) {
                    manager.createNotificationChannel(NotificationChannel(channel,
                        data.getString("label"), NotificationManager.IMPORTANCE_DEFAULT))
                    Notification.Builder(c, channel)
                } else {
                    @Suppress("DEPRECATION")
                    Notification.Builder(c)
                }
                val body = item.getString("body")
                manager.notify(42, builder.setSmallIcon(R.drawable.ic_pulse)
                    .setContentTitle(item.getString("title")).setContentText(body)
                    .setStyle(Notification.BigTextStyle().bigText(body))
                    .setContentIntent(open).setAutoCancel(true).build())
                prefs.edit().putString("sent", today).apply()
            }
            val next = now.clone() as Calendar
            next.set(Calendar.HOUR_OF_DAY, 18)
            next.set(Calendar.MINUTE, 0)
            next.set(Calendar.SECOND, 0)
            next.set(Calendar.MILLISECOND, 0)
            repeat(22) {
                val date = format.format(next.time)
                if (next.after(now) && data.has(date) && prefs.getString("sent", "") != date) {
                    alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.timeInMillis, pending)
                    return
                }
                next.add(Calendar.DAY_OF_MONTH, 1)
            }
        }
    }
}
