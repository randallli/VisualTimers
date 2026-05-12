sealed class RiveFailureReport {
  const RiveFailureReport(this.assetPath);

  final String assetPath;
}

class RiveLoadFailed extends RiveFailureReport {
  const RiveLoadFailed(super.assetPath, {this.errorMessage});

  final String? errorMessage;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is RiveLoadFailed &&
        other.assetPath == assetPath &&
        other.errorMessage == errorMessage;
  }

  @override
  int get hashCode => Object.hash(assetPath, errorMessage);
}

class RiveContractViolation extends RiveFailureReport {
  const RiveContractViolation(super.assetPath, this._missingMembersSource);

  final List<String> _missingMembersSource;

  List<String> get missingMembers => List.unmodifiable(_missingMembersSource);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is RiveContractViolation &&
        other.assetPath == assetPath &&
        _listsEqual(other._missingMembersSource, _missingMembersSource);
  }

  @override
  int get hashCode {
    int hash = 17;
    hash = 37 * hash + assetPath.hashCode;
    for (final member in _missingMembersSource) {
      hash = 37 * hash + member.hashCode;
    }
    return hash;
  }
}

bool _listsEqual(List<String> a, List<String> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
