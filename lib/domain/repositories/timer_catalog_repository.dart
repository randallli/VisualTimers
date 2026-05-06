import '../entities/timer_spec.dart';

abstract interface class TimerCatalogRepository {
  List<TimerSpec> all();
}
