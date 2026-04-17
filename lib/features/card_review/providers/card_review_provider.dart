import 'dart:io';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:lisco_scanner/core/utils/card_parser.dart';
import 'package:lisco_scanner/core/utils/image_utils.dart';
import 'package:lisco_scanner/features/crm/models/extracted_card_data.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

enum OcrScriptOption { latin, devanagari, chinese }

class CardReviewState {
  final bool isLoading;
  final File? frontImage;
  final File? backImage;
  final ExtractedCardData? extracted;
  final String? error;
  final Map<String, String> overrides;

  const CardReviewState({
    required this.isLoading,
    required this.frontImage,
    required this.backImage,
    required this.extracted,
    required this.error,
    required this.overrides,
  });

  CardReviewState copyWith({
    bool? isLoading,
    File? frontImage,
    File? backImage,
    ExtractedCardData? extracted,
    String? error,
    Map<String, String>? overrides,
  }) {
    return CardReviewState(
      isLoading: isLoading ?? this.isLoading,
      frontImage: frontImage ?? this.frontImage,
      backImage: backImage ?? this.backImage,
      extracted: extracted ?? this.extracted,
      error: error,
      overrides: overrides ?? this.overrides,
    );
  }
}

class CardReviewController extends StateNotifier<CardReviewState> {
  CardReviewController()
      : super(const CardReviewState(
          isLoading: false,
          frontImage: null,
          backImage: null,
          extracted: null,
          error: null,
          overrides: {},
        ));

  static const Duration _ocrTimeout = Duration(seconds: 25);

  Future<void> setImagesAndRunOcr({
    required File? front,
    required File? back,
    required OcrScriptOption script,
    String? defaultCountry,
  }) async {
    state = state.copyWith(isLoading: true, frontImage: front, backImage: back, error: null);

    try {
      if (front == null && back == null) {
        throw StateError('No images provided for OCR. Please re-scan the card.');
      }
      final merged = await _runOcr(front: front, back: back, script: script);
      final parsed = CardParser.parse(merged, defaultCountry: defaultCountry);
      state = state.copyWith(isLoading: false, extracted: parsed, error: null, overrides: const {});
    } catch (e) {
      state = state.copyWith(isLoading: false, error: '$e');
    }
  }

  void setOverride({required String fieldKey, required String value}) {
    final next = Map<String, String>.from(state.overrides);
    next[fieldKey] = value;
    state = state.copyWith(overrides: next);
  }

  Future<String> _runOcr({
    required File? front,
    required File? back,
    required OcrScriptOption script,
  }) async {
    final parts = <String>[];

    final recognizer = TextRecognizer(script: _toMlKitScript(script));
    try {
      if (front != null) parts.add(await _ocrOne(front, recognizer));
      if (back != null) parts.add(await _ocrOne(back, recognizer));
    } finally {
      recognizer.close();
    }

    return parts.join('\n');
  }

  TextRecognitionScript _toMlKitScript(OcrScriptOption s) {
    switch (s) {
      case OcrScriptOption.chinese:
        return TextRecognitionScript.chinese;
      case OcrScriptOption.latin:
        return TextRecognitionScript.latin;
      case OcrScriptOption.devanagari:
        // ML Kit enum names vary by plugin version; latin is the safe default.
        return TextRecognitionScript.latin;
    }
  }

  Future<String> _ocrOne(File input, TextRecognizer recognizer) async {
    final dir = await getTemporaryDirectory();
    final out = File('${dir.path}/ocr_${const Uuid().v4()}.jpg');
    final processed = await ImageUtils.preprocessForOcr(input, output: out);

    final image = InputImage.fromFilePath(processed.path);
    final recognized = await recognizer.processImage(image).timeout(
          _ocrTimeout,
          onTimeout: () => throw TimeoutException(
            'OCR timed out after ${_ocrTimeout.inSeconds}s. Please try again (or re-scan with clearer focus).',
          ),
        );

    final buffer = StringBuffer();
    for (final block in recognized.blocks) {
      buffer.writeln(block.text);
    }
    return buffer.toString();
  }
}

final cardReviewProvider =
    StateNotifierProvider<CardReviewController, CardReviewState>((ref) {
  return CardReviewController();
});

