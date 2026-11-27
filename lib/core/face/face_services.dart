import 'package:trackora/core/face/embedding_service.dart';
import 'package:trackora/core/face/face_pipeline.dart';
import 'package:trackora/core/face/face_profile_store.dart';
import 'package:trackora/core/face/face_recognizer.dart';

late final FacePipeline facePipeline;
late final FaceRecognizer faceRecognizer;

Future<void> initFaceServices() async {
  await FaceProfileStore.migrateIfNeeded();
  facePipeline = FacePipeline(EmbeddingService());
  await facePipeline.init();
  faceRecognizer = FaceRecognizer(facePipeline);
}