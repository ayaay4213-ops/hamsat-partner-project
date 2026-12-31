/// Pure layout rules shared by the voice-room UI and unit tests.
int normalizedRoomSeatCount(int configuredLimit) {
  return configuredLimit.clamp(1, 30).toInt();
}

/// Keep the 20-seat room compact on phones: five or six columns only.
int normalizedRoomSeatColumns(int configuredColumns) {
  return configuredColumns.clamp(5, 6).toInt();
}
