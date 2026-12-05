package com.samuelkamal.trajectory

import android.Manifest
import android.content.pm.PackageManager
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var exactRequest: MethodChannel.Result? = null
    private var overlayRequest: MethodChannel.Result? = null
    override fun onResume() {
        super.onResume()
        val p=getSharedPreferences("goal_reminders",MODE_PRIVATE)
        if(p.getBoolean("enabled",false) && p.getBoolean("overlay_enabled",false) && p.getString("pending_overlay_day",null)!=null && Settings.canDrawOverlays(this)) {
            try {
                val service=Intent(this,ReminderOverlayService::class.java)
                if(Build.VERSION.SDK_INT>=26)startForegroundService(service) else startService(service)
            }catch(_:Exception){}
        }
    }
    @Deprecated("Android activity result bridge")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if(requestCode == 911) {
            exactRequest?.success(GoalReminderReceiver.exactAllowed(this))
            exactRequest = null
        }
        if(requestCode == 912) {
            val allowed = Settings.canDrawOverlays(this)
            if(allowed) getSharedPreferences("goal_reminders",MODE_PRIVATE).edit().putBoolean("overlay_enabled",true).apply()
            overlayRequest?.success(allowed)
            overlayRequest = null
        }
    }
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "trajectory/goal_reminders").setMethodCallHandler { call, result ->
            if(call.method=="overlayStatus") {result.success(mapOf("allowed" to Settings.canDrawOverlays(this),"enabled" to getSharedPreferences("goal_reminders",MODE_PRIVATE).getBoolean("overlay_enabled",false)));return@setMethodCallHandler}
            if(call.method=="setOverlay") {
                val enabled=call.argument<Boolean>("enabled")?:false
                // Store the opt-in only while Android allows the overlay, so
                // every screen reads a state that can actually run.
                val allowed=Settings.canDrawOverlays(this)
                val stored=enabled && allowed
                getSharedPreferences("goal_reminders",MODE_PRIVATE).edit().putBoolean("overlay_enabled",stored).apply()
                if(!stored) {
                    getSharedPreferences("goal_reminders",MODE_PRIVATE).edit().remove("pending_overlay_day").apply()
                    stopService(Intent(this,ReminderOverlayService::class.java))
                }
                result.success(mapOf("allowed" to allowed,"enabled" to stored));return@setMethodCallHandler
            }
            if(call.method=="permissionNeeds") {
                result.success(mapOf(
                    "notifications" to (Build.VERSION.SDK_INT>=33 && checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)!=PackageManager.PERMISSION_GRANTED),
                    "exact" to !GoalReminderReceiver.exactAllowed(this),
                    "overlay" to !Settings.canDrawOverlays(this)))
                return@setMethodCallHandler
            }
            if(call.method=="requestExact") {
                if(GoalReminderReceiver.exactAllowed(this)){result.success(true);return@setMethodCallHandler}
                if(exactRequest!=null){result.error("busy","Permission screen already open",null);return@setMethodCallHandler}
                try {
                    exactRequest=result
                    @Suppress("DEPRECATION")
                    startActivityForResult(Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,Uri.parse("package:$packageName")),911)
                } catch(e:Exception) {exactRequest=null;result.error("settings_unavailable",e.message,null)}
                return@setMethodCallHandler
            }
            if(call.method=="requestOverlay") {
                if(Settings.canDrawOverlays(this)){result.success(true);return@setMethodCallHandler}
                if(overlayRequest!=null){result.error("busy","Permission screen already open",null);return@setMethodCallHandler}
                try {
                    overlayRequest=result
                    @Suppress("DEPRECATION")
                    startActivityForResult(Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,Uri.parse("package:$packageName")),912)
                } catch(e:Exception) {overlayRequest=null;result.error("settings_unavailable",e.message,null)}
                return@setMethodCallHandler
            }
            if(call.method=="exactStatus"){result.success(GoalReminderReceiver.exactAllowed(this));return@setMethodCallHandler}
            if(call.method=="openSettings"){
                try {
                    val kind=call.argument<String>("kind")
                    val intent=when{
                        kind=="overlay" -> Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION,Uri.parse("package:$packageName"))
                        kind=="exact" && Build.VERSION.SDK_INT>=31 -> Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM,Uri.parse("package:$packageName"))
                        kind=="notifications" && Build.VERSION.SDK_INT>=26 -> Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE,packageName)
                        else -> Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,Uri.parse("package:$packageName"))
                    }
                    startActivity(intent);result.success(true)
                }catch(e:Exception){result.error("settings_unavailable",e.message,null)}
                return@setMethodCallHandler
            }
            if (call.method != "configure") { result.notImplemented(); return@setMethodCallHandler }
            try {
                GoalReminderReceiver.configure(this, call.argument<Boolean>("enabled") ?: false,
                    call.argument<Int>("start") ?: 540, call.argument<Int>("end") ?: 1260,
                    call.argument<Int>("interval") ?: 120, call.argument<Boolean>("arabic") ?: false)
                result.success(true)
            } catch (e: Exception) { result.error("reminder_configuration", e.message, null) }
        }
    }
}

