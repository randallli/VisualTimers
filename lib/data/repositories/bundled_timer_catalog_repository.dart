import '../../domain/entities/timer_spec.dart';
import '../../domain/repositories/timer_catalog_repository.dart';

class BundledTimerCatalogRepository implements TimerCatalogRepository {
  const BundledTimerCatalogRepository();

  @override
  List<TimerSpec> all() => const <TimerSpec>[
    TimerSpec(id: 'sand', name: 'Sand', rivAssetPath: 'assets/rive/sand.riv'),
    TimerSpec(
      id: 'candle',
      name: 'Candle',
      rivAssetPath: 'assets/rive/candle.riv',
    ),
    TimerSpec(
      id: 'orbit',
      name: 'Orbit',
      rivAssetPath: 'assets/rive/orbit.riv',
    ),
  ];
}
