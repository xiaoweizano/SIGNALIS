/// Deterministic FNV-1a 32-bit hash. Dart's String.hashCode is randomised per
/// process, which makes IDs (and therefore golden screenshots) unstable.
int stableHash(String value) {
  int hash = 0x811c9dc5;
  for (final int unit in value.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0x7fffffff;
  }
  return hash;
}
