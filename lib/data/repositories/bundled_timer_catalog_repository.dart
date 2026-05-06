import '../../domain/entities/timer_spec.dart';
import '../../domain/repositories/timer_catalog_repository.dart';

class BundledTimerCatalogRepository implements TimerCatalogRepository {
  const BundledTimerCatalogRepository();

  @override
  List<TimerSpec> all() => const <TimerSpec>[
    // Populated in Task 18 once .riv assets are bundled.
  ];
}
