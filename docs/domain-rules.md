# Trajectory Domain Rules

This document records the Phase 1 decisions for the goal-planning feature.
The rules are intentionally independent of Flutter widgets, SQLite, and Cubits.

## Status

Phase 1 is confirmed. The decisions below are the baseline for Phase 2 (the
planning engine).

## 1. Goal structure

### Recommended decision

Quantitative progress and recurrence are independent concepts:

- A goal may have a target amount and unit.
- A goal may have a recurring schedule.
- A goal may use both at the same time.

The current `GoalType.quantitative` and `GoalType.recurring` values are
presentation-era categories. The planning domain should not require them to be
mutually exclusive.

The form should eventually separate:

- Goal target/progress; and
- Schedule/recurrence.

The existing selector may remain temporarily for compatibility, but it must not
prevent a goal from having both a target and a recurrence schedule.

## 2. Schedule constraint

A plan needs enough information to determine its dates and pace. A goal must
provide one of these planning modes:

1. **Fixed deadline:** start date and end date are provided; daily amounts are
   calculated.
2. **Fixed duration:** start date and duration are provided; end date and daily
   amounts are calculated.
3. **Fixed capacity:** start date and daily/weekly capacity are provided; end
   date and daily actions are calculated.

The first implementation should support fixed deadline only. The other modes
can be added after the first vertical slice.

If a goal has a target, the remaining work is:

```text
remainingAmount = max(targetAmount - currentAmount, 0)
```

## 3. Date rules

- Dates are calendar dates, not times of day.
- Date values are normalized to UTC midnight at the domain boundary.
- The start date and end date are inclusive.
- A one-day plan has `startDate == endDate` and one available day.
- End date cannot precede start date.
- A deadline is the end date for a quantitative plan.
- An end date is the end date for a recurring plan.
- A missing end date is invalid for the first fixed-deadline planning slice.

The planner must use date-only arithmetic rather than elapsed hours so daylight
saving changes cannot create or remove a planned calendar day.

## 4. Recurrence rules

The first planning slice supports daily recurrence:

- One action is generated for every eligible calendar day.
- Frequency `1` means one occurrence per day.
- Frequency values greater than `1` are reserved for the later weekly/monthly
  recurrence implementation.

Later recurrence support will define:

- Weekly frequency as occurrences per week.
- Monthly frequency as occurrences per month.
- Preferred weekdays.
- Rest days.

The first vertical slice exposes daily recurrence only. Weekly and monthly
choices should be added only when their planner rules are implemented.

## 5. Daily amount and rounding

For a fixed-deadline quantitative goal:

```text
availableDays = inclusiveEligibleDays(startDate, endDate)
dailyAmount = remainingAmount / availableDays
```

The planner must preserve the exact total target. It must not round every day
independently and lose or exceed the remaining amount.

Recommended deterministic strategy:

1. Calculate the exact amount for each eligible day.
2. Use a stable decimal precision for display and storage.
3. Distribute any rounding remainder from the first eligible day forward.
4. Ensure the sum of all planned amounts equals `remainingAmount`.

The planner must reject an empty eligible-day set instead of silently creating
an empty or success-shaped plan.

Quantities are stored as `double` values and displayed with up to two decimal
places. The planner must preserve the total within the chosen storage
precision.

## 6. Current progress

- Current amount defaults to zero.
- Current amount must be non-negative.
- Current amount greater than the target is invalid in the first slice.
- Current amount equal to the target creates a completed goal with no remaining
  actions.
- Existing progress is not regenerated as new daily actions; it is the amount
  already completed before planning starts.

## 7. Action completion

Daily actions are the source of truth for planned-goal progress after the plan
is created.

Each action represents one date and has:

```text
plannedValue
completedValue
status
```

Recommended status rules:

- `planned`: no completed value recorded.
- `completed`: the planned value has been completed.
- `skipped`: the user explicitly skips the action.
- `missed`: the action is past due without completion.

An action can be undone while its date is still editable by the user. Historical
actions should remain available for reporting.

For the first slice:

- Completing an action sets `completedValue = plannedValue`.
- Undoing an action sets `completedValue = 0` and status back to `planned`.
- Skipping an action does not add progress.
- A parent quantitative goal becomes completed when current progress reaches the
  target.
- Completing one recurring occurrence never permanently completes the parent
  recurring goal.

## 8. Missed actions and catch-up

The first slice records missed actions but does not automatically rewrite
historical actions.

For future catch-up behavior:

- Completed work is preserved.
- Remaining work is recalculated over remaining eligible days.
- Future planned amounts may change.
- The app must show when the required pace increases.
- A plan with no remaining eligible days must report that the deadline cannot be
  met rather than silently marking the goal complete.

## 9. Forecast and status

The planning domain should expose enough information to calculate:

- Remaining amount.
- Completed amount.
- Planned amount for a date.
- Current required daily pace.
- Forecasted completion date.
- Number of missed actions.

Schedule status should be derived from time and progress, not manually entered:

- **Completed:** target reached.
- **On track:** completed amount is at least the expected amount by today.
- **At risk:** not on track and the deadline is within seven calendar days.
- **Off track:** not on track and the deadline is more than seven days away.

These are planning statuses and should remain separate from lifecycle statuses
such as active, paused, and archived.

## 10. MVVM boundaries

The project will retain its current MVVM-style structure:

```text
View
  -> GoalCubit / DailyActionCubit (presentation ViewModel)
    -> GoalPlanningService (domain)
    -> Repository (data access)
      -> SQLite
```

Rules:

- Views/widgets render state and send user intents only.
- Cubits remain the presentation ViewModels and coordinate use cases.
- Planning calculations belong in a pure domain service.
- Models contain validation and value behavior, but no database or widget code.
- Repositories own persistence and mapping.
- The planning service must not import Flutter, Bloc, or SQLite.
- Do not put schedule calculations in widgets or Cubit `build` paths.

## 11. First vertical slice

After these decisions are confirmed, Phase 2 should implement only:

```text
quantitative target + unit
  -> start date + fixed deadline
  -> daily eligible dates
  -> one planned action per date
  -> action completion
  -> derived quantitative progress
```

Weekly/monthly recurrence, rest days, capacity-based end dates, and adaptive
catch-up should follow as separate increments.
