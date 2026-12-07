import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../../firebase_options.dart';

/// Must match the region used in functions/src (Mumbai).
const kFunctionsRegion = 'asia-south1';

Future<void> initFirebase() async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('APP PROJECT ID: ${Firebase.app().options.projectId}');
  if (!kIsWeb) {
    FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
  }
}

FirebaseFunctions get functions => FirebaseFunctions.instanceFor(region: kFunctionsRegion);
