# Trajectory Goal Planning Specification

## 1. Product objective

Trajectory should let a user enter a quantitative, recurring goal and receive a realistic day-by-day plan:

1. The user enters the target, unit, recurrence, and time constraints.
2. The app calculates the available schedule and required pace.
3. The app generates daily actions.
4. The user completes daily actions.
5. Goal progress is calculated from completed actions.
6. The app adapts future actions when the user is ahead, behind, or changes the goal.

Example:

> Read 100 pages by June 10, starting June 1.

The app generates approximately 10 pages per day and tracks completion for every date.

## 2. Current implementation

The current app already provides:

- Goal creation, editing, and deletion.
- Quantitative and recurring goal types.
- SQLite persistence for the `goals` table.
- Start date, deadline, and end date fields.
- Manual progress updates.
- Goal status and filtering.
- Basic dashboard and goal details screens.
- Passing `flutter analyze` and `flutter test`.

The main missing capability is the planning engine and daily-action workflow.

The Daily Actions screen currently displays hard-coded placeholder tasks. `GoalItem` exists but is not connected to goal planning, persistence, or the Daily Actions screen.

## 3. Product decisions required

Before implementation, decide whether quantitative and recurring properties are:

- Separate goal types, as they are currently modeled; or
- Independent properties, allowing a goal to be both quantitative and recurring.

The recommended model is to make them independent. A goal such as “Read 100 pages by June 10” is quantitative, and “read every day” describes its schedule rather than its type.

The app must also require enough information to calculate a schedule. At least one of these must be supplied:

- A deadline or end date; or
- A duration; or
- A daily/weekly capacity from which the end date can be calculated.

The UI must clearly explain which value is calculated and which value is user-provided.

## 4. Goal input specification

### Required fields

- Title.
- Target amount.
- Unit.
- Start date, defaulting to today.
- A schedule constraint:
  - deadline/end date, or
  - duration, or
  - available daily/weekly capacity.

### Optional fields

- Current amount.
- Recurrence frequency.
- Recurrence period: daily, weekly, or monthly.
- Preferred weekdays.
- Rest days.
- Daily duration in minutes.
- Category.
- Notes.

### Validation

- Target must be greater than zero.
- Current amount must be zero or greater and cannot exceed the target without an explicit confirmation.
- Start date cannot be after the end date/deadline.
- Frequency must be a positive whole number.
- Duration must be positive when supplied.
- A plan cannot be created without enough information to calculate dates and actions.
- Date calculations must use inclusive calendar days and a consistent time-zone policy.

## 5. Planning rules

Create a pure, independently tested planning service, for example:

```text
GoalPlanningService
```

For a goal with a target and deadline:

```text
remainingAmount = targetAmount - currentAmount
availableDays = inclusiveDays(startDate, endDate)
dailyAmount = remainingAmount / availableWorkingDays
```

The service must define and test:

- Inclusive or exclusive deadline behavior.
- Rounding fractional daily values.
- Distribution of rounding remainder across days.
- Current progress at goal creation.
- Missed days and catch-up pacing.
- Goals whose deadline has passed.
- Start date equal to end date.
- Daily, weekly, and monthly recurrence.
- Rest days and preferred weekdays.
- Empty schedules.
- Time-zone and date normalization.
- Forecasted completion date.

The planner should be deterministic and should not access Flutter widgets, SQLite, or Bloc state.

## 6. Daily action model

Add a dedicated model named `DailyAction` rather than using the unused generic `GoalItem`.

Recommended fields:

```text
id
goalId
actionDate
plannedValue
completedValue
unit
status
completedAt
createdAt
updatedAt
```

Recommended statuses:

```text
planned
completed
skipped
missed
```

An action represents one scheduled occurrence on one date. For example:

```text
Goal: Read 100 pages in 10 days
Day 1: Read 10 pages
Day 2: Read 10 pages
...
Day 10: Read 10 pages
```

For recurring goals, completion should be tracked per occurrence/day. The parent goal should not be permanently marked completed merely because one recurring action was completed.

## 7. Persistence changes

Extend the SQLite schema with an `daily_actions` table containing:

- Primary key.
- Foreign key to `goals`.
- Action date.
- Planned value.
- Completed value.
- Unit.
- Status.
- Completion timestamp.
- Created and updated timestamps.

Add a unique constraint on:

```text
(goal_id, action_date)
```

This makes action generation idempotent.

The current database version is `1`. Future schema changes must use database versioning and migrations rather than changing only the `onCreate` callback.

Add:

- `DailyActionRepository`.
- Queries for today and date ranges.
- Insert/update/delete operations.
- Idempotent action generation.
- Transactional updates when completing an action and updating goal progress.

## 8. State management changes

Add:

```text
DailyActionCubit
DailyActionState
```

Required operations:

- Load today’s actions.
- Load actions for a date range.
- Generate missing actions.
- Complete an action.
- Undo completion.
- Skip an action.
- Recalculate future actions after a goal change.
- Recalculate parent goal progress from completed actions.

`GoalCubit.updateProgress()` should be reconsidered. It should either:

- Update actions and derive progress from them; or
- Remain a manual override for goals that do not use generated actions.

The preferred behavior is to make generated actions the source of truth for planned goals.

## 9. Daily Actions screen

Replace the placeholder implementation in the Daily Actions feature with real data.

The screen should show:

- Today’s date.
- Today’s planned actions.
- Goal title for each action.
- Planned amount and completed amount.
- Unit.
- Completion checkbox or action button.
- Undo completion.
- Skip action.
- Overdue actions.
- Summary such as `3 of 5 actions complete`.
- Empty state when there are no actions.
- Error and loading states.

The current checkbox has no behavior and must dispatch the appropriate Cubit operation.

## 10. Goal details and dashboard

Goal details should show:

- Target amount.
- Completed amount.
- Remaining amount.
- Today’s planned amount.
- Required current daily pace.
- Forecasted completion date.
- Completed action days.
- Missed action days.
- Future daily action list or calendar.
- Schedule and recurrence information.

The dashboard should use action-derived progress for planned goals and should distinguish:

- On track.
- At risk.
- Behind schedule.
- Completed.

Recurring goal progress must no longer remain zero merely because the parent goal has no `targetValue`.

## 11. Action generation lifecycle

Actions should be generated:

- Immediately after goal creation.
- When the application starts.
- When the user opens Daily Actions.
- When a goal’s target or dates change.
- When recurrence settings change.
- After an action is completed, skipped, or marked missed.

Generation must be safe to run repeatedly without creating duplicates.

When a goal is edited, preserve historical completed actions where possible and recalculate only affected future actions.

## 12. Recommended implementation plan

### Phase 1: Confirm domain rules

- Decide whether quantitative and recurring are independent properties.
- Decide whether the user supplies a deadline, duration, or capacity.
- Define rounding, rest-day, missed-day, and catch-up rules.
- Define recurring-goal completion semantics.
- Define the date and time-zone policy.

The confirmed decisions and MVVM boundaries are recorded in
[`docs/domain-rules.md`](./domain-rules.md).

**Exit criteria:** complete. The confirmed rules are recorded in
[`docs/domain-rules.md`](./domain-rules.md). Phase 2 can implement the pure
planning engine for fixed-deadline daily plans.

### Phase 2: Implement the domain planner

- Create the planning input/output types.
- Implement `GoalPlanningService`.
- Implement schedule generation without persistence dependencies.
- Add unit tests for all edge cases.

**Exit criteria:** the planner produces deterministic daily actions for every supported input.

### Phase 3: Add daily-action persistence

- Create the `DailyAction` model.
- Add the SQLite table.
- Add migration support and increment the database version.
- Add repository methods and transactions.
- Add the unique goal/date constraint.

**Exit criteria:** actions can be saved, queried, updated, and generated repeatedly without duplication.

### Phase 4: Connect state management

- Add `DailyActionCubit` and state classes.
- Generate actions on goal creation and app startup.
- Implement completion, undo, skip, and missed-action handling.
- Derive planned-goal progress from completed actions.

**Exit criteria:** repository state and visible Cubit state remain consistent after every action operation.

### Phase 5: Replace placeholder UI

- Replace hard-coded TasksList data.
- Build real action tiles.
- Add loading, error, empty, overdue, and completion states.
- Add date navigation if date-range viewing is required.

**Exit criteria:** the user can complete today’s generated actions and see the result immediately.

### Phase 6: Update goal details and dashboard

- Show pace, remaining work, forecast, and action statistics.
- Update filters to use action-derived schedule health.
- Display generated actions or a calendar on goal details.

**Exit criteria:** dashboard and goal details agree with Daily Actions and persisted data.

### Phase 7: Handle edits and recovery

- Recalculate future actions after goal edits.
- Preserve historical actions.
- Handle missed days and catch-up plans.
- Handle past deadlines and invalid schedules visibly.

**Exit criteria:** changing a goal does not corrupt historical progress or duplicate future actions.

### Phase 8: Quality validation

- Run `flutter analyze`.
- Run all unit and widget tests.
- Add repository tests using an isolated test database.
- Test migration from database version `1`.
- Test app restart and repeated action generation.
- Test accessibility and small-screen layouts.

## 13. Testing requirements

Add unit tests for:

- Ten units over ten days.
- Existing current progress.
- Fractional daily values.
- Rounding remainder distribution.
- Inclusive deadline behavior.
- Start date equal to deadline.
- Past deadline.
- Missed days and catch-up pace.
- Daily recurrence.
- Weekly recurrence.
- Monthly recurrence.
- Preferred weekdays and rest days.
- Repeated generation without duplicates.
- Goal edits.
- Action completion and undo.
- Action skipping.
- Recurring daily completion.
- Progress derivation.

Add widget tests for:

- Rendering generated actions.
- Completing and undoing an action.
- Empty state.
- Loading state.
- Error state.
- Overdue action display.
- Goal details showing calculated schedule values.

## 14. Acceptance criteria

The core feature is complete when:

1. A user can create a quantitative goal with a target, unit, dates, and recurrence.
2. The app calculates a valid schedule before saving the plan.
3. Daily actions are persisted and visible on the Daily Actions screen.
4. Each action can be completed, undone, or skipped.
5. Reopening the app preserves action and goal progress.
6. Goal progress is calculated from completed planned work.
7. The app shows remaining work and current required pace.
8. The app identifies whether the user is on track or behind.
9. Editing a goal updates future actions without destroying history.
10. Repeated app launches do not duplicate actions.
11. Invalid dates, targets, and schedules produce clear validation errors.
12. Automated tests cover the planner, persistence, state management, and key UI flows.

## 15. Suggested first vertical slice

Implement the smallest complete version first:

```text
Quantitative goal
  -> target + unit + start date + deadline
  -> daily schedule
  -> one DailyAction per day
  -> complete action
  -> derived goal progress
  -> visible Daily Actions screen
```

After this works end-to-end, add weekly/monthly recurrence, rest days, missed-day recovery, and advanced forecasting.
