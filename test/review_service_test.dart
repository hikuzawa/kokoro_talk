import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:kokoro_talk/src/services/review_service.dart';
import 'package:kokoro_talk/src/services/storage_service.dart';

import 'test_support.dart';

void main() {
  late Directory tempDir;
  late StorageService storage;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('kokoro_review_test_');
    storage = StorageService();
    await storage.init(databasePath: tempDir.path);
  });

  tearDown(() async {
    await Hive.close();
    await removeTempDir(tempDir);
  });

  test('requests review on 3rd settings open and enforces 90-day cooldown', () async {
    var requested = 0;
    var current = DateTime.utc(2026, 12, 28);
    final service = ReviewService(
      storage,
      isAvailable: () async => true,
      requestReview: () async => requested++,
      openStoreListing: (_) async {},
      now: () => current,
    );

    expect(await service.maybeRequestReview(), isFalse);
    expect(await service.maybeRequestReview(), isFalse);
    expect(requested, 0);

    expect(await service.maybeRequestReview(), isTrue);
    expect(requested, 1);

    // Within 90-day cooldown
    current = current.add(const Duration(days: 30));
    expect(await service.maybeRequestReview(), isFalse);
    expect(requested, 1);

    // After cooldown expires
    current = current.add(const Duration(days: 61));
    expect(await service.maybeRequestReview(), isTrue);
    expect(requested, 2);
  });

  test('handles plugin errors gracefully without throwing', () async {
    final service = ReviewService(
      storage,
      isAvailable: () async => throw Exception('not supported in test'),
      requestReview: () async {},
      openStoreListing: (_) async => throw Exception('store error'),
    );

    expect(await service.maybeRequestReview(), isFalse);
    expect(await service.openStoreReview(), isFalse);
  });
}
