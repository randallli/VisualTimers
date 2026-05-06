import 'package:flutter_test/flutter_test.dart';
import 'package:visual_timer/data/repositories/bundled_timer_catalog_repository.dart';

void main() {
  test('returns a non-null list (may be empty in early scaffolding)', () {
    const repo = BundledTimerCatalogRepository();
    expect(repo.all(), isNotNull);
  });

  test('all ids are unique', () {
    final ids = const BundledTimerCatalogRepository()
        .all()
        .map((s) => s.id)
        .toList();
    expect(ids.toSet().length, ids.length);
  });

  test('all rivAssetPaths start with assets/rive/', () {
    for (final spec in const BundledTimerCatalogRepository().all()) {
      expect(spec.rivAssetPath, startsWith('assets/rive/'));
    }
  });
}
