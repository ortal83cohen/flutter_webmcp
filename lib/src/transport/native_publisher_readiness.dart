/// Optional capability for native boundaries that can signal tool readiness.
abstract interface class NativePublisherReadiness {
  /// Announces publication work that has already been queued.
  void waitForToolsUntil(Future<void> publication);
}
