class FaceConstants {
  /// Cosine similarity is se upar ho to match (embeddings L2-normalized hain).
  /// 0.40 se start karo, apne data pe 0.35 se 0.50 ke beech tune karo.
  static const double cosineMatchThreshold = 0.40;

  /// UI mein threshold pe 80% dikhega.
  static const double matchPercentThreshold = 80.0;

  static const int embeddingSize = 512;
  static const int modelInputSize = 112;
  static const String modelAsset = 'assets/models/face_512.tflite';

  static const int embeddingSchemaVersion = 3;
  static const String profilePrefsKey = 'trackora_face_profile_v3';
  static const String schemaPrefsKey = 'trackora_face_schema';
}