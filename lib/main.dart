import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'src/app/zanzo_app.dart';
import 'src/shared/map/osm_tile_provider.dart';
import 'src/shared/settings/app_settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Local Firestore cache on mobile/desktop (not used on web the same way).
  if (!kIsWeb) {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
    );
  }

  await AppSettingsController.instance.load();
  await OsmTileCache.init();
  runApp(const ZanzoApp());
}
