import 'dart:convert';

import 'package:flutter/services.dart';

class SttModelInfo {
  const SttModelInfo({
    required this.languageCode,
    required this.type,
    required this.modelFile,
    required this.modelUrl,
    required this.tokensFile,
    required this.tokensUrl,
    required this.modelSizeBytes,
    required this.modelSha256,
    required this.tokensSizeBytes,
    required this.tokensSha256,
    this.modelFallbackUrl,
    this.tokensFallbackUrl,
  });

  final String languageCode;
  final String type;
  final String modelFile;
  final String modelUrl;
  final String tokensFile;
  final String tokensUrl;
  final int modelSizeBytes;
  final String modelSha256;
  final int tokensSizeBytes;
  final String tokensSha256;
  final String? modelFallbackUrl;
  final String? tokensFallbackUrl;

  bool get isIndic => languageCode != 'en';

  factory SttModelInfo.fromJson(
    String languageCode,
    Map<String, dynamic> json, {
    String? hostingBase,
  }) {
    final modelUrl = json['modelUrl'] as String;
    final tokensUrl = json['tokensUrl'] as String;
    return SttModelInfo(
      languageCode: languageCode,
      type: json['type'] as String? ?? 'nemo_ctc',
      modelFile: json['modelFile'] as String,
      modelUrl:
          hostingBase == null ? modelUrl : '$hostingBase/${json['modelFile']}',
      modelFallbackUrl: hostingBase == null ? null : modelUrl,
      tokensFile: json['tokensFile'] as String,
      tokensUrl: hostingBase == null
          ? tokensUrl
          : '$hostingBase/${json['tokensFile']}',
      tokensFallbackUrl: hostingBase == null ? null : tokensUrl,
      modelSizeBytes: json['modelSizeBytes'] as int,
      modelSha256: json['modelSha256'] as String,
      tokensSizeBytes: json['tokensSizeBytes'] as int,
      tokensSha256: json['tokensSha256'] as String,
    );
  }
}

class ModelCatalogService {
  ModelCatalogService({
    this.hostingSite = const String.fromEnvironment(
      'FIREBASE_HOSTING_SITE',
      defaultValue: 'itantra-voice-6e83a1',
    ),
  });

  final String hostingSite;

  static String? hostingBase(String site, String version) {
    if (site.isEmpty) return null;
    if (!RegExp(r'^[a-z0-9][a-z0-9-]{0,28}[a-z0-9]$').hasMatch(site) ||
        !RegExp(r'^\d+\.\d+\.\d+$').hasMatch(version)) {
      throw const FormatException(
          'Invalid Firebase Hosting site ID or model version.');
    }
    return 'https://$site.web.app/models/v$version';
  }

  static const String _manifestPath = 'assets/models/stt/model_manifest.json';

  Map<String, SttModelInfo>? _cache;

  Future<Map<String, SttModelInfo>> load() async {
    if (_cache != null) {
      return _cache!;
    }

    final String rawManifest = await rootBundle.loadString(_manifestPath);

    final Map<String, dynamic> root =
        jsonDecode(rawManifest) as Map<String, dynamic>;

    final Map<String, dynamic> languages =
        root['languages'] as Map<String, dynamic>? ?? <String, dynamic>{};

    final Map<String, SttModelInfo> catalog = <String, SttModelInfo>{};
    final base = hostingBase(hostingSite, root['version'] as String);

    for (final MapEntry<String, dynamic> entry in languages.entries) {
      final Map<String, dynamic> languageData =
          Map<String, dynamic>.from(entry.value as Map);

      catalog[entry.key] = SttModelInfo.fromJson(
        entry.key,
        languageData,
        hostingBase: base,
      );
    }

    if (catalog.isEmpty) {
      throw StateError('No STT models found in model manifest.');
    }

    _cache = Map.unmodifiable(catalog);
    return _cache!;
  }

  Future<SttModelInfo> get(String languageCode) async {
    final Map<String, SttModelInfo> catalog = await load();

    final SttModelInfo? model = catalog[languageCode.toLowerCase()];

    if (model == null) {
      throw StateError(
        'No STT model configuration found for "$languageCode".',
      );
    }

    return model;
  }
}
