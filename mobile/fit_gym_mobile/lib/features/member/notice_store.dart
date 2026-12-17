import '../../core/network/api_client.dart';

/// Which notices the member has read. Stored on the server (THONG_BAO_DA_DOC), so the
/// state follows the member to any phone; the API removes rows for notices it no longer shows.
abstract interface class NoticeReadStore {
  Future<Set<String>> readIds();

  /// Adds [read]; ids not in [keep] (notices the API no longer returns) are dropped.
  Future<void> markRead(Iterable<String> read, {required Set<String> keep});
}

Set<String> mergeReadIds(
  Set<String> existing,
  Iterable<String> read,
  Set<String> keep,
) => {...existing.where(keep.contains), ...read};

class ApiNoticeStore implements NoticeReadStore {
  const ApiNoticeStore(this.api);
  final ApiClient api;

  // A failed call only means every notice shows as new; the list itself still loads.
  @override
  Future<Set<String>> readIds() async {
    try {
      return await api.loadReadNoticeIds();
    } catch (_) {
      return {};
    }
  }

  // [keep] is applied on the server, which prunes read rows for notices it no longer returns.
  @override
  Future<void> markRead(
    Iterable<String> read, {
    required Set<String> keep,
  }) async {
    try {
      await api.markNoticesRead(read);
    } catch (_) {}
  }
}
