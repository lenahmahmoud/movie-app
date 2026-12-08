import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Firestore security config', () {
    test('firestore.rules exists and has no permissive allow-all rules', () {
      final file = File('firestore.rules');
      expect(file.existsSync(), isTrue);
      final rules = file.readAsStringSync();

      expect(rules.contains("allow read, write: if true"), isFalse);
      expect(rules.contains('allow read, write: if false;'), isFalse);
      expect(rules.contains('match /users/{uid}'), isTrue);
      expect(rules.contains('match /reviews/{reviewId}'), isTrue);
      expect(rules.contains('match /watchlist/{movieId}'), isTrue);
      expect(rules.contains('function isOwner(uid)'), isTrue);
      expect(rules.contains('request.auth.uid == uid'), isTrue);
      expect(
        rules.contains("request.resource.data.userId == request.auth.uid"),
        isTrue,
      );
      expect(
        rules.contains("resource.data.userId == request.auth.uid"),
        isTrue,
      );
    });

    test('firestore.indexes.json contains required Phase 8 indexes', () {
      final file = File('firestore.indexes.json');
      expect(file.existsSync(), isTrue);
      final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      final indexes = (json['indexes'] as List).cast<Map<String, dynamic>>();

      bool hasIndex({
        required String collectionGroup,
        required String queryScope,
        required List<Map<String, String>> fields,
      }) {
        return indexes.any((idx) {
          if (idx['collectionGroup'] != collectionGroup) return false;
          if (idx['queryScope'] != queryScope) return false;
          final idxFields = (idx['fields'] as List)
              .cast<Map<String, dynamic>>()
              .map((f) => {'fieldPath': f['fieldPath'], 'order': f['order']})
              .toList();
          if (idxFields.length != fields.length) return false;
          for (var i = 0; i < fields.length; i++) {
            if (idxFields[i]['fieldPath'] != fields[i]['fieldPath']) {
              return false;
            }
            if (idxFields[i]['order'] != fields[i]['order']) {
              return false;
            }
          }
          return true;
        });
      }

      expect(
        hasIndex(
          collectionGroup: 'reviews',
          queryScope: 'COLLECTION',
          fields: [
            {'fieldPath': 'movieId', 'order': 'ASCENDING'},
            {'fieldPath': 'createdAt', 'order': 'DESCENDING'},
          ],
        ),
        isTrue,
        reason: 'Missing reviews movieId+createdAt index',
      );
      expect(
        hasIndex(
          collectionGroup: 'reviews',
          queryScope: 'COLLECTION',
          fields: [
            {'fieldPath': 'userId', 'order': 'ASCENDING'},
            {'fieldPath': 'createdAt', 'order': 'DESCENDING'},
          ],
        ),
        isTrue,
        reason: 'Missing reviews userId+createdAt index',
      );
      expect(
        hasIndex(
          collectionGroup: 'reviews',
          queryScope: 'COLLECTION',
          fields: [
            {'fieldPath': 'movieId', 'order': 'ASCENDING'},
            {'fieldPath': 'rating', 'order': 'ASCENDING'},
          ],
        ),
        isTrue,
        reason:
            'Missing reviews movieId+rating index (reported by runtime log)',
      );
      expect(
        hasIndex(
          collectionGroup: 'watchlist',
          queryScope: 'COLLECTION',
          fields: [
            {'fieldPath': 'status', 'order': 'ASCENDING'},
            {'fieldPath': 'addedAt', 'order': 'DESCENDING'},
          ],
        ),
        isTrue,
        reason: 'Missing watchlist status+addedAt index',
      );
    });
  });
}
