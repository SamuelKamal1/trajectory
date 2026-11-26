package com.samuelkamal.trajectory
import org.junit.Assert.*
import org.junit.Test
import java.time.ZonedDateTime
class ReminderPolicyTest {
    private fun at(s: String) = ZonedDateTime.parse(s)
    @Test fun nextSlotAndSleepWindow() {
        val n=at("2026-11-23T08:30:00+02:00[Africa/Cairo]")
        assertEquals(9, ReminderPolicy.next(n,540,1260,120).hour)
        assertEquals(11, ReminderPolicy.next(n.withHour(9).withMinute(0),540,1260,120).hour)
        val tomorrow=ReminderPolicy.next(n.withHour(21),540,1260,120)
        assertEquals(24,tomorrow.dayOfMonth);assertEquals(9,tomorrow.hour)
        assertFalse(ReminderPolicy.inWindow(n.withHour(22),540,1260))
        assertTrue(ReminderPolicy.inWindow(n.withHour(21).withMinute(0),540,1260))
    }
    @Test fun timezoneAndCustomInterval() {
        val n=at("2026-11-23T13:05:00+03:00[Asia/Riyadh]")
        val next=ReminderPolicy.next(n,480,1020,60)
        assertEquals(14,next.hour);assertEquals(n.zone,next.zone)
    }
    @Test(expected=IllegalArgumentException::class) fun rejectsReversedWindow() {ReminderPolicy.next(at("2026-11-23T10:00:00Z"),1200,540,120)}
    @Test fun filterIsTodayActiveOutstandingOnly() {
        assertTrue(ReminderPolicy.OUTSTANDING_SQL.contains("a.action_date=?"))
        assertTrue(ReminderPolicy.OUTSTANDING_SQL.contains("a.status IN ('planned','missed')"))
        assertTrue(ReminderPolicy.OUTSTANDING_SQL.contains("g.status='active'"))
        assertTrue(ReminderPolicy.OUTSTANDING_SQL.contains("g.needs_review=0"))
    }
    @Test fun fallbackMovesLastSlotEarlierButExactRetainsEnd() {
        val n=at("2026-11-23T19:01:00+02:00[Africa/Cairo]")
        assertEquals(21,ReminderPolicy.next(n,540,1260,120).hour)
        val fallback=ReminderPolicy.next(n,540,1260,120,true)
        assertEquals(20,fallback.hour);assertEquals(30,fallback.minute)
        val after=ReminderPolicy.next(n.withHour(20).withMinute(31),540,1260,120,true)
        assertEquals(24,after.dayOfMonth)
    }
    @Test fun narrowWindowSingleSlotRemainsValidAndBoundaryHolds() {
        val n=at("2026-11-23T08:00:00+02:00[Africa/Cairo]")
        assertEquals(9,ReminderPolicy.next(n,540,540,120,true).hour)
        assertFalse(ReminderPolicy.inWindow(n.withHour(21).withMinute(1),540,1260))
    }

}

