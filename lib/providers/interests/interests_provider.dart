import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/services/remote/firestore_service.dart';
import '../auth/auth_provider.dart';

final interestsProvider =
    StateNotifierProvider<InterestsNotifier, AsyncValue<List<String>>>((ref) {
  final authState = ref.watch(authProvider);
  final uid = authState.user?.uid;
  final isGuest = authState.status == AuthStatus.guest;
  final firestoreService = ref.watch(firestoreServiceProvider);
  return InterestsNotifier(uid: uid, isGuest: isGuest, firestoreService: firestoreService);
});

class InterestsNotifier extends StateNotifier<AsyncValue<List<String>>> {
  final String? uid;
  final bool isGuest;
  final FirestoreService _firestoreService;

  InterestsNotifier({this.uid, this.isGuest = false, required FirestoreService firestoreService})
      : _firestoreService = firestoreService,
        super(const AsyncValue.loading()) {
    _load();
  }

  Future<void> _load() async {
    try {
      if (isGuest || uid == null) {
        state = const AsyncValue.data([]);
      } else {
        final interests = await _firestoreService.getPreferences(uid!);
        state = AsyncValue.data(interests);
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> save(List<String> interests) async {
    state = AsyncValue.data(interests);
    try {
      if (!isGuest && uid != null) {
        await _firestoreService.savePreferences(uid!, interests);
      }
    } catch (e) {
      debugPrint('InterestsNotifier.save: $e');
    }
  }
}
