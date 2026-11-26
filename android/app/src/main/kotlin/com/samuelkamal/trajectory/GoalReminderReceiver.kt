package com.samuelkamal.trajectory

import android.Manifest
import android.app.*
import android.content.*
import android.content.pm.PackageManager
import android.database.sqlite.SQLiteDatabase
import android.os.Build
import java.time.*

/** Reads local state when the alarm fires. No stale goal text queued in advance. */
class GoalReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if(intent.action == Intent.ACTION_TIME_CHANGED || intent.action == Intent.ACTION_TIMEZONE_CHANGED) prefs(context).edit().remove("last_slot").apply()
        if (intent.action == "com.samuelkamal.trajectory.GOAL_REMINDER") {
            val p = prefs(context)
            val slot = intent.getLongExtra("slot", 0)
            if (slot > p.getLong("last_slot", -1)) {
                p.edit().putLong("last_slot", slot).apply()
                showOutstanding(context)
            }
        }
        schedule(context)
    }
    companion object {
        private const val ACTION = "com.samuelkamal.trajectory.GOAL_REMINDER"
        private fun prefs(c: Context) = c.getSharedPreferences("goal_reminders", Context.MODE_PRIVATE)
        private fun operation(c: Context, backup: Boolean = false, slot: Long = 0): PendingIntent = PendingIntent.getBroadcast(c, if(backup) 2108 else 2107,
            Intent(c, GoalReminderReceiver::class.java).setAction(ACTION).putExtra("slot",slot), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        fun exactAllowed(c: Context): Boolean = Build.VERSION.SDK_INT < 31 || (c.getSystemService(Context.ALARM_SERVICE) as AlarmManager).canScheduleExactAlarms()
        fun configure(c: Context, enabled: Boolean, start: Int, end: Int, interval: Int, arabic: Boolean) {
            require(start in 0..1439 && end in 0..1439 && start <= end && interval in 15..1440)
            prefs(c).edit().putBoolean("enabled", enabled).putInt("start", start).putInt("end", end)
                .putInt("interval", interval).putBoolean("arabic", arabic).apply()
            if(!enabled) {
                prefs(c).edit().remove("pending_overlay_day").apply()
                c.stopService(Intent(c,ReminderOverlayService::class.java))
            }
            val manager=c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            for(notification in manager.activeNotifications) {
                if(notification.id != 2110) manager.cancel(notification.tag,notification.id)
            }
            schedule(c)
        }
        fun schedule(c: Context) {
            val a = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            a.cancel(operation(c))
            a.cancel(operation(c,true))
            val p = prefs(c)
            if (!p.getBoolean("enabled", false)) return
            val now = ZonedDateTime.now()
            val start = p.getInt("start", 540); val end = p.getInt("end", 1260); val interval = p.getInt("interval", 120)
            val exact = exactAllowed(c)
            val next = ReminderPolicy.next(now, start, end, interval, !exact)
            val slot = next.toInstant().toEpochMilli()
            // Independent inexact safety alarm survives revocation of exact access.
            // The receiver deduplicates by slot and reschedules both operations.
            a.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, slot, operation(c,true,slot))
            if(exact) {
                try { a.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, slot, operation(c,false,slot)) }
                catch (_: SecurityException) { /* safety alarm remains */ }
            }
        }
        private fun showOutstanding(c: Context) {
            val p = prefs(c)
            if (!p.getBoolean("enabled", false)) return
            val now = ZonedDateTime.now()
            if (!ReminderPolicy.inWindow(now, p.getInt("start", 540), p.getInt("end", 1260))) return
            if (Build.VERSION.SDK_INT >= 33 && c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return
            val file = c.getDatabasePath("trajectory.db")
            if (!file.exists()) return
            val manager = c.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (Build.VERSION.SDK_INT >= 26) manager.createNotificationChannel(NotificationChannel("goal_actions_v2", "Goal actions", NotificationManager.IMPORTANCE_DEFAULT))
            val day = LocalDate.now().toString() + "T00:00:00.000Z"
            val ar = p.getBoolean("arabic", false)
            var totalOutstanding = 0
            try {
                SQLiteDatabase.openDatabase(file.path, null, SQLiteDatabase.OPEN_READONLY).use { db ->
                    db.rawQuery(ReminderPolicy.OUTSTANDING_SQL, arrayOf(day)).use { rows ->
                        while (rows.moveToNext()) {
                            val title = rows.getString(1); val count = rows.getInt(2); totalOutstanding += count; val amount = rows.getDouble(3); val unit = rows.getString(4)
                            val number = if (amount % 1.0 == 0.0) amount.toLong().toString() else String.format(java.util.Locale.US,"%.2f",amount)
                            val unitKey=unit.trim().lowercase()
                            val names=when(unitKey){
                                "page","pages","ØµÙØ­Ø©","ØµÙØ­Ø§Øª" -> listOf("page","pages","ØµÙØ­Ø©","ØµÙØ­Ø§Øª")
                                "question","questions","Ø³Ø¤Ø§Ù„","Ø£Ø³Ø¦Ù„Ø©" -> listOf("question","questions","Ø³Ø¤Ø§Ù„","Ø£Ø³Ø¦Ù„Ø©")
                                "session","sessions" -> listOf("session","sessions","Ø¬Ù„Ø³Ø©","Ø¬Ù„Ø³Ø§Øª")
                                "lesson","lessons","Ø¯Ø±Ø³","Ø¯Ø±ÙˆØ³" -> listOf("lesson","lessons","Ø¯Ø±Ø³","Ø¯Ø±ÙˆØ³")
                                "exercise","exercises","ØªÙ…Ø±ÙŠÙ†","ØªÙ…Ø§Ø±ÙŠÙ†" -> listOf("exercise","exercises","ØªÙ…Ø±ÙŠÙ†","ØªÙ…Ø§Ø±ÙŠÙ†")
                                "chapter","chapters","ÙØµÙ„","ÙØµÙˆÙ„" -> listOf("chapter","chapters","ÙØµÙ„","ÙØµÙˆÙ„")
                                "word","words","ÙƒÙ„Ù…Ø©","ÙƒÙ„Ù…Ø§Øª" -> listOf("word","words","ÙƒÙ„Ù…Ø©","ÙƒÙ„Ù…Ø§Øª")
                                else -> null
                            }
                            val displayUnit=names?.get(if(ar) {if(amount>=3 && amount<=10 && amount%1.0==0.0) 3 else 2} else {if(amount==1.0) 0 else 1}) ?: unit
                            val text = if (ar) "Ø¥Ø¬Ø±Ø§Ø¡Ø§Øª Ø§Ù„ÙŠÙˆÙ… Ø§Ù„Ù…ØªØ¨Ù‚ÙŠØ©: $countØŒ Ø§Ù„ÙƒÙ…ÙŠØ©: $number $displayUnit" else "$count ${if(count==1) "action" else "actions"} left today: $number $displayUnit"
                            val open = PendingIntent.getActivity(c, 0, c.packageManager.getLaunchIntentForPackage(c.packageName), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
                            val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(c,"goal_actions_v2") else Notification.Builder(c)
                            manager.notify(rows.getString(0), 2107, builder.setSmallIcon(R.drawable.ic_stat_notify).setLargeIcon(android.graphics.BitmapFactory.decodeResource(c.resources, R.drawable.notification_large)).setContentTitle(title)
                                .setContentText(text).setStyle(Notification.BigTextStyle().bigText(text)).setContentIntent(open).setAutoCancel(true).build())
                        }
                    }
                }
                if(totalOutstanding>0 && p.getBoolean("overlay_enabled",false) && android.provider.Settings.canDrawOverlays(c)) {
                    p.edit().putString("pending_overlay_day",LocalDate.now().toString()).apply()
                    try {
                        val service=Intent(c,ReminderOverlayService::class.java)
                        if(Build.VERSION.SDK_INT>=26)c.startForegroundService(service) else c.startService(service)
                    }catch(_:Exception){ /* Ordinary notifications remain the fallback. */ }
                }
            } catch (_: Exception) { /* database may be busy during an atomic import; retry at next slot */ }
        }
    }
}

