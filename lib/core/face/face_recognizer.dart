import 'dart:io';

import 'package:trackora/core/face/face_constants.dart';
import 'package:trackora/core/face/face_matcher.dart';
import 'package:trackora/core/face/face_pipeline.dart';
import 'package:trackora/core/face/face_profile_store.dart';

class IdentifyResult {
  const IdentifyResult({
    required this.person,
    required this.similarity,
    required this.matchPercent,
  });

  final EnrolledPerson? person;
  final double similarity;
  final double matchPercent;
}

class FaceRecognizer {
  FaceRecognizer(this._pipeline);

  final FacePipeline _pipeline;
  final FaceMatcher _matcher = FaceMatcher();

  /// Enrollment: ek person ki alag-alag pose ki photos do.
  /// Success pe null, error pe message return karta hai.
  Future<String?> enroll({
    required String personId,
    required String name,
    required List<File> photos,
  }) async {
    final embeddings = <List<double>>[];
    for (final f in photos) {
      final e = await _pipeline.embeddingFromImageFile(f);
      if (e != null) embeddings.add(e);
    }
    if (embeddings.length < 3) {
      return 'Kam se kam 3 saaf photos chahiye (mili: ${embeddings.length})';
    }

    final existing = await FaceProfileStore.loadAll();
    for (final p in existing.where((p) => p.id != personId)) {
      final r = _matcher.match(
        liveEmbeddings: embeddings,
        enrolledEmbeddings: p.embeddings,
      );
      if (r.passed) {
        return 'Ye face pehle se "${p.name}" ke naam se enrolled hai';
      }
    }

    await FaceProfileStore.upsert(
      EnrolledPerson(id: personId, name: name, embeddings: embeddings),
    );
    return null;
  }

  /// Photo ke har face ko pehchano.
  Future<List<IdentifyResult>> identifyAll(File photo) async {
    final live = await _pipeline.embeddingsFromImageFile(photo);
    final people = await FaceProfileStore.loadAll();
    if (live.isEmpty || people.isEmpty) return [];

    final results = <IdentifyResult>[];
    for (final emb in live) {
      EnrolledPerson? best;
      var bestSim = -1.0;
      var secondSim = -1.0;

      for (final p in people) {
        var personBest = -1.0;
        for (final e in p.embeddings) {
          final s = _matcher.cosine(emb, e);
          if (s > personBest) personBest = s;
        }
        if (personBest > bestSim) {
          secondSim = bestSim;
          bestSim = personBest;
          best = p;
        } else if (personBest > secondSim) {
          secondSim = personBest;
        }
      }

      final ok = bestSim >= FaceConstants.cosineMatchThreshold &&
          (secondSim < 0 || (bestSim - secondSim) >= 0.05);

      results.add(IdentifyResult(
        person: ok ? best : null,
        similarity: bestSim,
        matchPercent: _matcher.similarityToPercent(bestSim),
      ));
    }
    return results;
  }

  /// 1:1 verify: photo mein koi face is person ka hai?
  Future<FaceMatchResult> verifyPerson(File photo, String personId) async {
    final live = await _pipeline.embeddingsFromImageFile(photo);
    final people = await FaceProfileStore.loadAll();

    EnrolledPerson? person;
    for (final p in people) {
      if (p.id == personId) {
        person = p;
        break;
      }
    }
    if (person == null || live.isEmpty) {
      return const FaceMatchResult(
        similarity: -1,
        matchPercent: 0,
        passed: false,
      );
    }
    return _matcher.match(
      liveEmbeddings: live,
      enrolledEmbeddings: person.embeddings,
    );
  }
}