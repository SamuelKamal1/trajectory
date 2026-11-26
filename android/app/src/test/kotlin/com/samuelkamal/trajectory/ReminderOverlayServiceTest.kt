package com.samuelkamal.trajectory

import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.database.sqlite.SQLiteDatabase
import android.os.Looper
import android.os.PowerManager
import org.junit.Test
import org.junit.Assert.*
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.Shadows.shadowOf
import org.robolectric.annotation.Config
import org.robolectric.annotation.LooperMode
import org.robolectric.shadows.ShadowSettings
import java.time.Duration
import java.time.LocalDate

@RunWith(RobolectricTestRunner::class)
@Config(sdk=[28])
@LooperMode(LooperMode.Mode.PAUSED)
class ReminderOverlayServiceTest {
 @Test fun waitsForUnlockSurvivesPastThreeMinutesAndStopCleansUp() {
  val c=RuntimeEnvironment.getApplication()
  val file=c.getDatabasePath("trajectory.db");file.parentFile!!.mkdirs();file.delete()
  SQLiteDatabase.openOrCreateDatabase(file,null).use {db->
   db.execSQL("CREATE TABLE goals(id TEXT,title TEXT,status TEXT,needs_review INTEGER)")
   db.execSQL("CREATE TABLE daily_actions(goal_id TEXT,action_date TEXT,status TEXT,planned_value REAL,completed_value REAL,unit TEXT)")
   db.execSQL("INSERT INTO goals VALUES('g','Read','active',0)")
   db.execSQL("INSERT INTO daily_actions VALUES('g',?,'planned',1,0,'pages')",arrayOf(LocalDate.now().toString()+"T00:00:00.000Z"))
  }
  val p=c.getSharedPreferences("goal_reminders",Context.MODE_PRIVATE)
  p.edit().clear().putBoolean("enabled",true).putBoolean("overlay_enabled",true).putString("pending_overlay_day",LocalDate.now().toString()).putInt("start",0).putInt("end",1439).commit()
  ShadowSettings.setCanDrawOverlays(true)
  val key=shadowOf(c.getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager)
  key.setKeyguardLocked(true)
  shadowOf(c.getSystemService(Context.POWER_SERVICE) as PowerManager).setIsInteractive(false)
  val controller=Robolectric.buildService(ReminderOverlayService::class.java).create()
  val service=controller.get();service.onStartCommand(Intent(),0,1)
  fun popup():Any? {val f=ReminderOverlayService::class.java.getDeclaredField("popup");f.isAccessible=true;return f.get(service)}
  assertNull(popup());assertFalse(shadowOf(service).isStoppedBySelf)
  shadowOf(Looper.getMainLooper()).idleFor(Duration.ofMinutes(4))
  assertFalse(shadowOf(service).isStoppedBySelf);assertNotNull(shadowOf(service).lastForegroundNotification)
  key.setKeyguardLocked(false)
  shadowOf(c.getSystemService(Context.POWER_SERVICE) as PowerManager).setIsInteractive(true)
  c.sendBroadcast(Intent(Intent.ACTION_USER_PRESENT));shadowOf(Looper.getMainLooper()).idle()
  assertNotNull(popup())
  key.setKeyguardLocked(true);c.sendBroadcast(Intent(Intent.ACTION_SCREEN_OFF));shadowOf(Looper.getMainLooper()).idle()
  assertNull(popup());assertFalse(shadowOf(service).isStoppedBySelf)
  key.setKeyguardLocked(false);c.sendBroadcast(Intent(Intent.ACTION_USER_PRESENT));shadowOf(Looper.getMainLooper()).idle()
  assertNotNull(popup())
  service.onStartCommand(Intent().setAction("close"),0,2)
  assertTrue(shadowOf(service).isStoppedBySelf);assertNull(popup());assertNull(p.getString("pending_overlay_day",null))
  controller.destroy();file.delete()
 }
}

