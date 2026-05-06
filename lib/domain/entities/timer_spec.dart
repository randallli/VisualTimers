class TimerSpec {
  const TimerSpec({
    required this.id,
    required this.name,
    required this.rivAssetPath,
    this.artboard,
  });

  final String id;
  final String name;
  final String rivAssetPath;
  final String? artboard;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimerSpec &&
          other.id == id &&
          other.name == name &&
          other.rivAssetPath == rivAssetPath &&
          other.artboard == artboard;

  @override
  int get hashCode => Object.hash(id, name, rivAssetPath, artboard);
}
