import 'package:campus_assistant/core/data/local_store.dart';
import 'package:campus_assistant/core/domain/local_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'preferences_provider.dart';

final localStoreProvider = Provider<LocalStore>(
  (ref) => testStoreFor(ref.watch(sharedPreferencesProvider)),
);
