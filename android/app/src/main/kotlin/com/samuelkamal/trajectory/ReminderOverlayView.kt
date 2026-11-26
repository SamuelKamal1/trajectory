package com.samuelkamal.trajectory

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.view.Gravity
import android.view.View
import android.widget.*

/** Native view shares the app logo, sans-serif font, surfaces and planning palette. */
object ReminderOverlayView {
    fun create(c: Context, ar: Boolean, dark: Boolean, count: Int, open: () -> Unit, dismiss: () -> Unit): View {
        val ink = Color.parseColor(if(dark) "#E1E5E3" else "#424242")
        val muted = Color.parseColor(if(dark) "#BEC9C5" else "#616161")
        val accent = Color.parseColor(if(dark) "#66E0D4" else "#006B64")
        fun dp(v: Int) = (v*c.resources.displayMetrics.density).toInt()
        fun shape(color: Int) = GradientDrawable().apply {setColor(color);cornerRadius=dp(10).toFloat()}
        val box = LinearLayout(c).apply {
            orientation=LinearLayout.VERTICAL;setPadding(dp(20),dp(20),dp(20),dp(16))
            layoutDirection=if(ar) View.LAYOUT_DIRECTION_RTL else View.LAYOUT_DIRECTION_LTR
            background=shape(Color.parseColor(if(dark) "#101715" else "#FFFFFF")).apply {setStroke(dp(1),Color.parseColor(if(dark) "#34413C" else "#E0E6E3"))}
            elevation=dp(8).toFloat()
        }
        fun text(value: String, size: Float, bold: Boolean=false) = TextView(c).apply {
            text=value;textSize=size;setTextColor(ink);typeface=Typeface.create("sans-serif",if(bold)Typeface.BOLD else Typeface.NORMAL)
            setPadding(0,0,0,dp(10));textDirection=if(ar)View.TEXT_DIRECTION_RTL else View.TEXT_DIRECTION_LTR
        }
        val brand=LinearLayout(c).apply{orientation=LinearLayout.HORIZONTAL;gravity=Gravity.CENTER_VERTICAL;setPadding(0,0,0,dp(16))}
        brand.addView(ImageView(c).apply{setImageResource(R.drawable.splash_logo);contentDescription="Trajectory"},LinearLayout.LayoutParams(dp(32),dp(32)))
        brand.addView(text("Trajectory",16f,true).apply{setTextColor(accent);setPadding(dp(10),0,dp(10),0)})
        box.addView(brand)
        box.addView(text(if(ar) "Ø®Ø·ÙˆØ© ØµØºÙŠØ±Ø© ØªÙØ±Ù‚" else "One small step counts",22f,true))
        box.addView(text(if(ar) "Ø¹Ù†Ø¯Ùƒ $count Ø¥Ø¬Ø±Ø§Ø¡Ø§Øª Ù…ØªØ¨Ù‚ÙŠØ© Ø§Ù„Ù†Ù‡Ø§Ø±Ø¯Ù‡." else "You have $count actions left today.",16f).apply{setTextColor(muted)})
        box.addView(text(if(ar) "Ø§ÙØªØ­ Ø®Ø·ØªÙƒ ÙˆÙƒÙ…Ù„ Ø§Ù„Ù„ÙŠ Ø¹Ù„ÙŠÙƒØŒ Ø¹Ù„Ù‰ Ù…Ù‡Ù„Ùƒ." else "Open your plan and keep going at your pace.",14f).apply{setTextColor(muted)})
        box.addView(text(if(ar) "Ø¥ØºÙ„Ø§Ù‚ Ø§Ù„Ù†Ø§ÙØ°Ø© Ù…Ø´ Ø¨ÙŠÙˆÙ‚Ù Ø§Ù„ØªØ°ÙƒÙŠØ±Ø§Øª Ø§Ù„Ø¬Ø§ÙŠØ© ÙÙŠ Ù…ÙˆØ§Ø¹ÙŠØ¯Ù‡Ø§." else "Closing this popup keeps later scheduled reminders on.",12f).apply{setTextColor(muted)})
        val buttons=LinearLayout(c).apply{orientation=LinearLayout.HORIZONTAL;setPadding(0,dp(8),0,0)}
        fun button(label:String, primary:Boolean, action:()->Unit)=Button(c).apply {
            text=label;isAllCaps=false;textSize=14f;typeface=Typeface.create("sans-serif",Typeface.BOLD)
            minWidth=0;minimumWidth=0;minHeight=dp(48);minimumHeight=dp(48);stateListAnimator=null
            background=shape(if(primary)accent else Color.TRANSPARENT)
            setTextColor(if(primary)Color.parseColor(if(dark) "#003833" else "#FFFFFF") else accent)
            setOnClickListener{action()}
        }
        buttons.addView(button(if(ar) "Ø§ÙØªØ­ Ø§Ù„ØªØ·Ø¨ÙŠÙ‚" else "Open app",true,open),LinearLayout.LayoutParams(0,dp(48),1f))
        buttons.addView(Space(c),LinearLayout.LayoutParams(dp(10),1))
        buttons.addView(button(if(ar) "Ø¥ØºÙ„Ø§Ù‚" else "Close",false,dismiss),LinearLayout.LayoutParams(0,dp(48),1f))
        box.addView(buttons)
        return box
    }
}

