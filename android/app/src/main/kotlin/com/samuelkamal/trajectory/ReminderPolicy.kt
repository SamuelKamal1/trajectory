package com.samuelkamal.trajectory

import java.time.ZonedDateTime

object ReminderPolicy {
    fun next(now: ZonedDateTime, start: Int, end: Int, interval: Int, earlyFinal: Boolean = false): ZonedDateTime {
        require(start in 0..1439 && end in start..1439 && interval in 15..1440)
        for (offset in 0..1) {
            val day = now.toLocalDate().plusDays(offset.toLong())
            val slots = mutableSetOf<Int>()
            var minute = start
            while (minute <= end) { slots.add(minute); minute += interval }
            if(earlyFinal && slots.size>1) {
                val last=slots.maxOrNull()!!
                if(last>end-30){slots.remove(last);slots.add(maxOf(start,end-30))}
            }
            for (minute in slots.sorted()) {
                val candidate = day.atTime(minute / 60, minute % 60).atZone(now.zone)
                if (candidate.isAfter(now)) return candidate
            }
        }
        error("No reminder slot")
    }
    fun inWindow(now: ZonedDateTime, start: Int, end: Int): Boolean = (now.hour * 60 + now.minute) in start..end
    const val OUTSTANDING_SQL = "SELECT g.id,g.title,COUNT(*),SUM(a.planned_value-a.completed_value),a.unit FROM daily_actions a JOIN goals g ON g.id=a.goal_id WHERE a.action_date=? AND a.status IN ('planned','missed') AND g.status='active' AND g.needs_review=0 GROUP BY g.id,g.title,a.unit"
}

