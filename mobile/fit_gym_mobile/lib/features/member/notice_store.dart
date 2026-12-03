import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Which notices the member has read. The API derives notices from payments,
/// packages and plans and keeps no read state, so this lives on the device.
// shortcut: read state is per device, not synced; add a server table if members use several phones.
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

class DeviceNoticeStore implements NoticeReadStore {
  const DeviceNoticeStore();

  static const _storage = FlutterSecureStorage();
  static const _key = 'fitgym.notices.read';

  // Storage failures only mean every notice shows as new.
  @override
  Future<Set<String>> readIds() async {
    try {
      final raw = await _storage.read(key: _key);
      return raw == null || raw.isEmpty ? {} : raw.split(',').toSet();
    } catch (_) {
      return {};
    }
  }

  @override
  Future<void> markRead(
    Iterable<String> read, {
    required Set<String> keep,
  }) async {
    try {
      final ids = mergeReadIds(await readIds(), read, keep);
      await _storage.write(key: _key, value: ids.join(','));
    } catch (_) {}
  }
}
