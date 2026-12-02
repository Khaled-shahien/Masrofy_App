import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

/// `struct timespec`; `Long` follows the platform ABI (32-bit on armv7).
final class _Timespec extends Struct {
  @Long()
  external int tvSec;

  @Long()
  external int tvNsec;
}

typedef _ClockGettimeNative = Int32 Function(Int32, Pointer<_Timespec>);
typedef _ClockGettime = int Function(int, Pointer<_Timespec>);
typedef _TickCountNative = Uint64 Function();
typedef _TickCount = int Function();

/// Both keep counting while the device sleeps and ignore wall-clock
/// changes: Linux/Android `CLOCK_BOOTTIME`, Darwin `CLOCK_MONOTONIC`.
const _clockBoottime = 7;
const _clockMonotonicDarwin = 6;

final Duration? Function() _reader = _createReader();

/// Time since the device booted, or `null` if it cannot be read.
Duration? elapsedSinceBoot() {
  try {
    return _reader();
  } on Object {
    return null;
  }
}

Duration? Function() _createReader() {
  try {
    if (Platform.isWindows) {
      final tickCount = DynamicLibrary.open(
        'kernel32.dll',
      ).lookupFunction<_TickCountNative, _TickCount>('GetTickCount64');
      return () => Duration(milliseconds: tickCount());
    }
    final clockId = Platform.isIOS || Platform.isMacOS
        ? _clockMonotonicDarwin
        : _clockBoottime;
    final clockGettime = DynamicLibrary.process()
        .lookupFunction<_ClockGettimeNative, _ClockGettime>('clock_gettime');
    return () {
      final spec = calloc<_Timespec>();
      try {
        if (clockGettime(clockId, spec) != 0) {
          return null;
        }
        return Duration(
          microseconds:
              spec.ref.tvSec * Duration.microsecondsPerSecond +
              spec.ref.tvNsec ~/ 1000,
        );
      } finally {
        calloc.free(spec);
      }
    };
  } on Object {
    return () => null;
  }
}
