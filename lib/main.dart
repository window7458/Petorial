import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'core/data/local_store.dart';
import 'core/services/device_notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ko');
  final store = await SharedPrefsStore.open();
  runApp(PetorialApp(store: store, device: DeviceNotifier.platformDefault()));
}
