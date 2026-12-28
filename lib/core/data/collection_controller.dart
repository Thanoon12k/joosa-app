import 'package:get/get.dart';

import '../../features/auth/controllers/auth_controller.dart';
import 'app_error.dart';
import 'backend.dart';
import 'data_source.dart';
import 'local_cache.dart';

/// Base for the list controllers: loading state, Arabic errors, and falling
/// back to the last downloaded copy when the device is offline.
abstract class CollectionController<T> extends GetxController {
  final items = <T>[].obs;
  final isLoading = false.obs;
  final error = RxnString();

  /// True while [items] comes from the device cache (no connection).
  final isOffline = false.obs;

  DataSource get ds => Get.find<Backend>().source;

  String get cacheName;
  Future<List<T>> fetch();
  T fromRow(Map<String, dynamic> row);
  Map<String, dynamic> toRow(T item);

  int? get _generatorId => Get.find<AuthController>().profile.value?.generatorId;

  Future<void> load() async {
    final source = ds;
    final gid = _generatorId;
    bool isCurrent() => identical(ds, source) && _generatorId == gid;
    isLoading.value = true;
    error.value = null;
    try {
      final list = await fetch();
      if (!isCurrent()) return;
      items.assignAll(list);
      isOffline.value = false;
      if (gid != null && !source.isDemo) {
        await LocalCache.saveList(gid, cacheName, list.map(toRow).toList());
      }
    } catch (e) {
      if (!isCurrent()) return;
      error.value = describeError(e);
      if (!source.isDemo && isNetworkError(e) && gid != null) {
        final cached = await LocalCache.readList(gid, cacheName);
        if (cached != null && isCurrent()) {
          items.assignAll(cached.map(fromRow));
          isOffline.value = true;
        }
      }
    } finally {
      if (isCurrent()) isLoading.value = false;
    }
  }

  void clear() {
    items.clear();
    isLoading.value = false;
    error.value = null;
    isOffline.value = false;
  }
}
