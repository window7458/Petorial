import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app/app.dart';
import 'core/data/local_store.dart';
import 'core/services/device_notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ko');
  // 3D 사람·손 모델의 라이선스 (설정 → 오픈소스 라이선스)
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      '3D 모델'
    ], await rootBundle.loadString('assets/simulation/stage/LICENSES.txt'));
  });
  final store = await SharedPrefsStore.open();
  runApp(PetorialApp(store: store, device: DeviceNotifier.platformDefault()));
}
