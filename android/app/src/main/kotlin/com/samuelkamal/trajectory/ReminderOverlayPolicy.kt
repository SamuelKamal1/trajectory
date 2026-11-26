package com.samuelkamal.trajectory

object ReminderOverlayPolicy {
    fun sessionValid(enabled:Boolean,overlay:Boolean,allowed:Boolean,pendingDay:String?,today:String,inWindow:Boolean):Boolean = enabled && overlay && allowed && pendingDay==today && inWindow
    fun shouldShow(locked:Boolean,interactive:Boolean):Boolean = !locked && interactive
}

