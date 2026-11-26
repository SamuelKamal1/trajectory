/// Formats a planned or completed quantity for display.
///
/// Product decision (Samuel, Nov 2026): the UI never shows decimal numbers.
/// Values are rounded to the nearest whole number for display only; the
/// planner and database keep their full two-decimal precision so no progress
/// is lost internally.
String formatQuantity(double value) {
  return value.round().toString();
}
