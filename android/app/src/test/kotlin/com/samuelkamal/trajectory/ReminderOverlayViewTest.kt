package com.samuelkamal.trajectory

import android.app.Application
import android.graphics.Bitmap
import android.graphics.Canvas
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import org.junit.Test
import org.junit.Assert.*
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.io.File

@RunWith(RobolectricTestRunner::class)
@Config(sdk=[28],qualifiers="en-rUS-mdpi")
@GraphicsMode(GraphicsMode.Mode.NATIVE)
class ReminderOverlayViewTest {
 @Test fun pendingSessionAndUnlockRules() {
    assertTrue(ReminderOverlayPolicy.sessionValid(true,true,true,"2026-11-24","2026-11-24",true))
    assertFalse(ReminderOverlayPolicy.sessionValid(true,true,true,"2026-11-23","2026-11-24",true))
    assertFalse(ReminderOverlayPolicy.sessionValid(false,true,true,"2026-11-24","2026-11-24",true))
    assertFalse(ReminderOverlayPolicy.sessionValid(true,false,true,"2026-11-24","2026-11-24",true))
    assertFalse(ReminderOverlayPolicy.sessionValid(true,true,false,"2026-11-24","2026-11-24",true))
    assertFalse(ReminderOverlayPolicy.sessionValid(true,true,true,"2026-11-24","2026-11-24",false))
    assertFalse(ReminderOverlayPolicy.shouldShow(true,true))
    assertFalse(ReminderOverlayPolicy.shouldShow(false,false))
    assertTrue(ReminderOverlayPolicy.shouldShow(false,true))
 }
 @Test fun actualNativePopupPixelsAndButtons() {
  val c=RuntimeEnvironment.getApplication()
  for(ar in listOf(false,true)) for(dark in listOf(false,true)) {
   var opened=false;var closed=false
   val view=ReminderOverlayView.create(c,ar,dark,7,{opened=true},{closed=true}) as LinearLayout
   view.measure(View.MeasureSpec.makeMeasureSpec(358,View.MeasureSpec.EXACTLY),View.MeasureSpec.makeMeasureSpec(1200,View.MeasureSpec.AT_MOST))
   view.layout(0,0,view.measuredWidth,view.measuredHeight)
   assertTrue(view.measuredHeight>150)
   val bitmap=Bitmap.createBitmap(view.width,view.height,Bitmap.Config.ARGB_8888)
   view.draw(Canvas(bitmap))
   val folder=File("/downloads/ui113-review");folder.mkdirs()
   File(folder,"overlay_${if(ar) "ar" else "en"}_${if(dark) "dark" else "light"}.png").outputStream().use{bitmap.compress(Bitmap.CompressFormat.PNG,100,it)}
   val buttons=view.getChildAt(view.childCount-1) as LinearLayout
   (buttons.getChildAt(0) as Button).performClick();(buttons.getChildAt(2) as Button).performClick()
   assertTrue(opened);assertTrue(closed)
  }
 }
}

