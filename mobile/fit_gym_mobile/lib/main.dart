import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // The 3D exercise figure's licence notice, listed with the packages' licences.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'human-muscle-rig',
    ], await rootBundle.loadString('assets/models/human-muscle-rig.NOTICE.md'));
  });
  runApp(const FitGymApp());
}
