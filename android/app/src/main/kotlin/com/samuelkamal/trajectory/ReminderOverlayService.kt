package com.samuelkamal.trajectory

import android.app.*
import android.content.*
import android.content.res.Configuration
import android.database.sqlite.SQLiteDatabase
import android.graphics.PixelFormat
import android.os.*
import android.provider.Settings
import android.view.*
import java.time.LocalDate
import java.time.ZonedDateTime

/** User-enabled, visible pending-reminder session. No timer cap or lock-screen UI. */
class ReminderOverlayService : Service() {
    private var popup: View? = null
    private var displayedCount = -1
    private var receiverRegistered = false
    private val handler = Handler(Looper.getMainLooper())
    private val prefs get() = getSharedPreferences("goal_reminders", MODE_PRIVATE)
    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) { refresh() }
    }
    private val check = object : Runnable {
        override fun run() { refresh() }
    }
    override fun onBind(intent: Intent?) = null
    private fun finishSession(clearPending: Boolean = true) {
        if (clearPending) prefs.edit().remove("pending_overlay_day").apply()
        handler.removeCallbacksAndMessages(null)
        removePopup()
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
    }
    private fun outstanding(): Int = SQLiteDatabase.openDatabase(getDatabasePath("trajectory.db").path, null, SQLiteDatabase.OPEN_READONLY).use { db ->
        db.rawQuery(ReminderPolicy.OUTSTANDING_SQL, arrayOf(LocalDate.now().toString()+"T00:00:00.000Z")).use { rows ->
            var total=0;while(rows.moveToNext()) total+=rows.getInt(2);total
        }
    }
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val ar=prefs.getBoolean("arabic",false)
        val manager=getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        if(Build.VERSION.SDK_INT>=26) manager.createNotificationChannel(NotificationChannel("overlay_service_v2","Pending reminder popup",NotificationManager.IMPORTANCE_LOW))
        val stop=PendingIntent.getService(this,2111,Intent(this,ReminderOverlayService::class.java).setAction("close"),PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val open=PendingIntent.getActivity(this,2112,packageManager.getLaunchIntentForPackage(packageName),PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        val builder=if(Build.VERSION.SDK_INT>=26) Notification.Builder(this,"overlay_service_v2") else Notification.Builder(this)
        val notification=builder.setSmallIcon(R.drawable.ic_stat_notify).setLargeIcon(android.graphics.BitmapFactory.decodeResource(resources, R.drawable.notification_large)).setContentTitle("Trajectory")
            .setContentText(if(ar) "ØªØ°ÙƒÙŠØ± Ù…Ù†ØªØ¸Ø±: ÙŠØ¸Ù‡Ø± Ø¹Ù†Ø¯ ÙØªØ­ Ø§Ù„Ù‚ÙÙ„. Ø¥ÙŠÙ‚Ø§Ù Ù„Ø¥ØºÙ„Ø§Ù‚Ù‡." else "Pending reminder: shown when unlocked. Stop to dismiss.")
            .setContentIntent(open).setOngoing(true)
            .addAction(Notification.Action.Builder(null,if(ar) "Ø¥ÙŠÙ‚Ø§Ù" else "Stop",stop).build()).build()
        if(Build.VERSION.SDK_INT>=34) startForeground(2110,notification,android.content.pm.ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE) else startForeground(2110,notification)
        if(intent?.action=="close") {finishSession();return START_NOT_STICKY}
        if(!receiverRegistered) {
            val filter=IntentFilter().apply {addAction(Intent.ACTION_SCREEN_ON);addAction(Intent.ACTION_SCREEN_OFF);addAction(Intent.ACTION_USER_PRESENT)}
            if(Build.VERSION.SDK_INT>=33) registerReceiver(screenReceiver,filter,Context.RECEIVER_NOT_EXPORTED) else registerReceiver(screenReceiver,filter)
            receiverRegistered=true
        }
        refresh()
        return START_NOT_STICKY
    }
    private fun refresh() {
        handler.removeCallbacks(check)
        val now=ZonedDateTime.now()
        if(!ReminderOverlayPolicy.sessionValid(prefs.getBoolean("enabled",false),prefs.getBoolean("overlay_enabled",false),Settings.canDrawOverlays(this),prefs.getString("pending_overlay_day",null),LocalDate.now().toString(),ReminderPolicy.inWindow(now,prefs.getInt("start",540),prefs.getInt("end",1260)))) {finishSession();return}
        val count=try {outstanding()}catch(_:Exception){removePopup();handler.postDelayed(check,15000);return}
        if(count<=0){finishSession();return}
        val locked=(getSystemService(KEYGUARD_SERVICE) as KeyguardManager).isKeyguardLocked
        val interactive=(getSystemService(POWER_SERVICE) as PowerManager).isInteractive
        if(!ReminderOverlayPolicy.shouldShow(locked,interactive)) removePopup()
        else if(popup==null || displayedCount!=count) {
            removePopup()
            displayedCount=count
            try {
                val theme=getSharedPreferences("FlutterSharedPreferences",MODE_PRIVATE).getString("flutter.themeMode","system")
                val dark=when(theme){"dark"->true;"light"->false;else->resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES}
                popup=ReminderOverlayView.create(this,prefs.getBoolean("arabic",false),dark,count,{
                    try {packageManager.getLaunchIntentForPackage(packageName)?.let {startActivity(it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))}}catch(_:Exception){}
                    finishSession()
                },{finishSession()})
                val type=if(Build.VERSION.SDK_INT>=26) WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY else @Suppress("DEPRECATION") WindowManager.LayoutParams.TYPE_PHONE
                val d=resources.displayMetrics.density
                val width=minOf((360*d).toInt(),resources.displayMetrics.widthPixels-(32*d).toInt())
                val params=WindowManager.LayoutParams(width,WindowManager.LayoutParams.WRAP_CONTENT,type,WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,PixelFormat.TRANSLUCENT).apply {gravity=Gravity.TOP or Gravity.CENTER_HORIZONTAL;y=(48*d).toInt()}
                (getSystemService(WINDOW_SERVICE) as WindowManager).addView(popup,params)
            } catch(_:Exception){finishSession(false);return}
        }
        // No wakelock. Screen/unlock broadcasts refresh immediately while service survives.
        handler.postDelayed(check,if(interactive) 5000 else 60000)
    }
    override fun onTimeout(startId:Int){finishSession(false)}
    override fun onTimeout(startId:Int,fgsType:Int){finishSession(false)}
    private fun removePopup(){popup?.let {try{(getSystemService(WINDOW_SERVICE) as WindowManager).removeView(it)}catch(_:Exception){}};popup=null}
    override fun onDestroy(){handler.removeCallbacksAndMessages(null);removePopup();if(receiverRegistered){try{unregisterReceiver(screenReceiver)}catch(_:Exception){}};stopForeground(STOP_FOREGROUND_REMOVE);super.onDestroy()}
}

