import '../core/wall_clock.dart';

class SystemWallClock implements WallClock {
  const SystemWallClock();
  @override
  DateTime now() => DateTime.now();
}
