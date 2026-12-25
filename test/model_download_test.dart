import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sih_voice_bridge/app/services/model_catalog_service.dart';
import 'package:sih_voice_bridge/app/services/model_download_service.dart';
import 'package:sih_voice_bridge/app/services/model_manager.dart';
import 'support/model_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late TestCatalog catalog;
  late TestDownloadBridge bridge;
  late ModelDownloadService service;

  ModelDownloadService newService() => ModelDownloadService(
      appDataDirectoryPath: bridge.getAppDataDirectoryPath,
      nativeBridgeService: bridge,
      catalogService: catalog,
      pollInterval: const Duration(milliseconds: 5));
  ModelManager manager(ModelDownloadService downloads) => ModelManager(
      appDataDirectoryPath: bridge.getAppDataDirectoryPath,
      nativeBridgeService: bridge,
      catalogService: catalog,
      downloadService: downloads);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    root = await Directory.systemTemp.createTemp('itantra-model-test-');
    catalog = TestCatalog();
    bridge = TestDownloadBridge(root, catalog);
    service = newService();
  });
  tearDown(() async {
    service.dispose();
    await bridge.dispose();
    await root.delete(recursive: true);
  });

  test('standard build selects the deployed Firebase site and GitHub mirror',
      () async {
    const configured = String.fromEnvironment('FIREBASE_HOSTING_SITE',
        defaultValue: 'itantra-voice-6e83a1');
    final model = await ModelCatalogService().get('en');
    if (configured.isEmpty) {
      expect(Uri.parse(model.modelUrl).host, 'github.com');
      expect(model.modelFallbackUrl, isNull);
    } else {
      expect(Uri.parse(model.modelUrl).host, '$configured.web.app');
      expect(Uri.parse(model.tokensUrl).host, '$configured.web.app');
      expect(Uri.parse(model.modelFallbackUrl!).host, 'github.com');
    }
  });

  test('Firebase Hosting uses versioned paths and keeps release mirrors',
      () async {
    final release = await ModelCatalogService(hostingSite: '').load();
    final hosted =
        await ModelCatalogService(hostingSite: 'itantra-test').load();
    expect(hosted.keys, unorderedEquals(release.keys));
    for (final entry in hosted.entries) {
      final original = release[entry.key]!;
      final item = entry.value;
      const base = 'https://itantra-test.web.app/models/v0.1.0';
      expect(item.modelUrl, '$base/${item.modelFile}');
      expect(item.tokensUrl, '$base/${item.tokensFile}');
      expect(item.modelFallbackUrl, original.modelUrl);
      expect(item.tokensFallbackUrl, original.tokensUrl);
      expect(item.modelSha256, original.modelSha256);
      expect(item.tokensSha256, original.tokensSha256);
      expect(original.modelFallbackUrl, isNull);
    }
    expect(hosted['hi']!.tokensUrl, hosted['bn']!.tokensUrl);
  });

  test('Hosting site is an ID, never a URL, path or arbitrary host', () {
    for (final invalid in [
      '../path',
      'not.valid',
      'x:8080',
      'user@host',
      'http://example.org'
    ]) {
      expect(() => ModelCatalogService.hostingBase(invalid, '0.1.0'),
          throwsFormatException);
    }
    expect(() => ModelCatalogService.hostingBase('demo-it', '../v'),
        throwsFormatException);
  });

  test('Firebase HTTP failure retries exactly once on each verified mirror',
      () async {
    final model = catalog.models['en']!;
    final mirrored = SttModelInfo(
      languageCode: 'en',
      type: model.type,
      modelFile: model.modelFile,
      tokensFile: model.tokensFile,
      modelSizeBytes: model.modelSizeBytes,
      tokensSizeBytes: model.tokensSizeBytes,
      modelSha256: model.modelSha256,
      tokensSha256: model.tokensSha256,
      modelUrl: 'https://demo-it.web.app/models/v0.1.0/${model.modelFile}',
      tokensUrl: 'https://demo-it.web.app/models/v0.1.0/${model.tokensFile}',
      modelFallbackUrl: model.modelUrl,
      tokensFallbackUrl: model.tokensUrl,
    );
    bridge.failHost = 'demo-it.web.app';
    await service.downloadModel(model: mirrored);
    expect(bridge.urls, [
      mirrored.modelUrl,
      model.modelUrl,
      mirrored.tokensUrl,
      model.tokensUrl
    ]);
    expect(await service.isModelDownloaded('en'), isTrue);
  });

  test('paused tokenizer can restart without losing verified model or queue',
      () async {
    await writeInternal(root, 'en/stt-en-model.int8.onnx',
        catalog.files['stt-en-model.int8.onnx']!);
    bridge.states['tokens_en'] = {
      'downloadId': 42,
      'status': 'paused',
      'reason': 2,
      'bytesDownloaded': 4,
      'totalBytes': 10,
    };
    final models = manager(service);
    addTearDown(models.dispose);
    var retried = false;
    models.addListener(() {
      if (!retried && models.canRestart) {
        retried = true;
        expect(models.statusFor('en'), contains('internet'));
        models.restartPaused();
      }
    });
    await models
        .downloadSelection(['en', 'hi']).timeout(const Duration(seconds: 10));
    expect(retried, isTrue);
    expect(bridge.cancelled, ['tokens_en']);
    expect(bridge.startOrder, ['tokens_en', 'hi', 'tokens_indic']);
    expect(models.downloadedLanguages, ['en', 'hi']);
    expect(models.canRestart, isFalse);
  });

  test('an existing model still downloads its missing tokenizer', () async {
    await writeInternal(root, 'en/stt-en-model.int8.onnx',
        catalog.files['stt-en-model.int8.onnx']!);
    expect(await service.isModelDownloaded('en'), isFalse);
    await service.downloadModel(model: catalog.models['en']!);
    expect(await service.isModelDownloaded('en'), isTrue);
    expect(bridge.starts['en'], isNull);
    expect(bridge.starts['tokens_en'], 1);
  });

  test('partial final files and abandoned part files never count as ready',
      () async {
    await writeInternal(root, 'en/stt-en-model.int8.onnx', [1, 2, 3]);
    await writeInternal(root, 'en/stt-en-model.int8.onnx.part',
        catalog.files['stt-en-model.int8.onnx']!);
    expect(await service.isModelDownloaded('en'), isFalse);
    await service.downloadModel(model: catalog.models['en']!);
    expect(await service.isModelDownloaded('en'), isTrue);
    expect(
        await File('${root.path}/stt_models/en/stt-en-model.int8.onnx.part')
            .exists(),
        isFalse);
    expect(await File((await service.getModelPath('en'))!).readAsBytes(),
        catalog.files['stt-en-model.int8.onnx']);
  });

  test('same-size corruption is rejected and native record reset for retry',
      () async {
    bridge.corrupt = true;
    await expectLater(
        service.downloadModel(model: catalog.models['en']!), throwsStateError);
    expect(bridge.cancelled, contains('en'));
    expect(
        await File('${root.path}/stt_models/en/stt-en-model.int8.onnx')
            .exists(),
        isFalse);
    bridge.corrupt = false;
    await service.downloadModel(model: catalog.models['en']!);
    expect(await service.isModelDownloaded('en'), isTrue);
    expect(bridge.starts['en'], 2);
  });

  test('sequential Indic downloads share one verified tokenizer', () async {
    final models = manager(service);
    addTearDown(models.dispose);
    await models.downloadSelection(['hi', 'gu']);
    expect(models.downloadedLanguages, containsAll(['hi', 'gu']));
    expect(bridge.starts['tokens_indic'], 1);
    expect(bridge.startOrder, ['hi', 'tokens_indic', 'gu']);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(ModelManager.selectionKey), ['hi', 'gu']);
    expect(prefs.getBool(ModelManager.pendingKey), isTrue);
    await models.markSetupComplete();
    expect(prefs.getBool(ModelManager.pendingKey), isFalse);
  });

  test(
      'recreation restores saved progress and continues the existing ID and queue',
      () async {
    SharedPreferences.setMockInitialValues({
      ModelManager.selectionKey: ['en', 'hi'],
      ModelManager.pendingKey: true,
    });
    bridge.states['en'] = {
      'downloadId': 77,
      'status': 'running',
      'bytesDownloaded': 40,
      'totalBytes': 100
    };
    final models = manager(service);
    addTearDown(models.dispose);
    await models.initialize();
    expect(models.selectedLanguages, ['en', 'hi']);
    expect(models.progressFor('en'), closeTo(0.396, 0.0001));
    expect(models.activeLanguage, 'en');
    final work = models.downloadSelection(models.selectedLanguages);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    await models.initialize();
    expect(models.progressFor('en'), closeTo(0.396, 0.0001));
    await bridge.complete('en', 'stt-en-model.int8.onnx');
    await work;
    expect(bridge.states['en']!['downloadId'], 77);
    expect(bridge.starts['en'], isNull);
    expect(models.downloadedLanguages, containsAll(['en', 'hi']));
    expect(models.progressFor('hi'), 1);
  });

  test('later initialize calls reconcile completion while app was backgrounded',
      () async {
    final models = manager(service);
    addTearDown(models.dispose);
    await models.initialize();
    expect(models.downloadedLanguages, isEmpty);
    await bridge.complete('en', 'stt-en-model.int8.onnx');
    await bridge.complete('tokens_en', 'stt-en-tokens.txt');
    await models.initialize();
    expect(models.downloadedLanguages, ['en']);
  });

  test(
      'queue survives observer disposal without cancelling the native transfer',
      () async {
    bridge.hold = true;
    final models = manager(service);
    final work = models.downloadSelection(['en', 'hi']);
    final expectation = expectLater(work, throwsStateError);
    final deadline = DateTime.now().add(const Duration(seconds: 3));
    while (!bridge.states.containsKey('en')) {
      if (DateTime.now().isAfter(deadline)) {
        fail('Native download did not start');
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList(ModelManager.selectionKey), ['en', 'hi']);
    models.dispose();
    await expectation;
    expect(bridge.cancelled, isEmpty);
    expect(bridge.states['en']!['status'], 'running');
  });

  test('failed Android downloads can be retried', () async {
    bridge.states['en'] = {'downloadId': 2, 'status': 'failed', 'reason': 1006};
    await expectLater(
        service.downloadModel(model: catalog.models['en']!), throwsStateError);
    expect(bridge.cancelled, contains('en'));
    await service.downloadModel(model: catalog.models['en']!);
    expect(await service.isModelDownloaded('en'), isTrue);
  });

  test('more than two languages are rejected before downloading', () async {
    final models = manager(service);
    addTearDown(models.dispose);
    await expectLater(
        models.downloadSelection(['en', 'hi', 'gu']), throwsStateError);
    expect(bridge.starts, isEmpty);
  });
}
