/// Time since the device booted, read from a clock the user cannot set.
///
/// The app-lock lockout counts down on this clock rather than the wall
/// clock, so moving the phone's date or time forward does not end a
/// lockout early (DECISIONS D-012). `null` where no such clock is
/// available (web), in which case callers fall back to the wall clock.
library;

export 'boot_clock_stub.dart' if (dart.library.ffi) 'boot_clock_ffi.dart';
