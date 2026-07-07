import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'vision_pcd_service.dart';

class VisionResultController extends ChangeNotifier {
  VisionResultController({required this.imagePath});

  final String imagePath;

  Uint8List? _originalBytes;
  final Map<PcdTechnique, Uint8List> _processedCache = {};

  bool _isLoadingImage = true;
  bool _isProcessing = false;
  String? _loadErrorMessage;
  String? _processingErrorMessage;

  Uint8List? get originalBytes => _originalBytes;
  bool get isLoadingImage => _isLoadingImage;
  bool get isProcessing => _isProcessing;
  String? get loadErrorMessage => _loadErrorMessage;

  Future<void> initialize() async {
    if (!_isLoadingImage) {
      return;
    }

    try {
      final bytes = await File(imagePath).readAsBytes();
      _originalBytes = bytes;
      _processedCache[PcdTechnique.original] = bytes;
      _loadErrorMessage = null;
    } catch (e) {
      _loadErrorMessage = 'Gagal membuka hasil foto: $e';
    } finally {
      _isLoadingImage = false;
      notifyListeners();
    }
  }

  Future<Uint8List?> processTechnique(PcdTechnique technique) async {
    if (_isLoadingImage || _isProcessing || _originalBytes == null) {
      return null;
    }

    final cached = _processedCache[technique];
    if (cached != null) {
      return cached;
    }

    _isProcessing = true;
    _processingErrorMessage = null;
    notifyListeners();

    try {
      final result = await VisionPcdService.applyTechnique(
        _originalBytes!,
        technique,
      );
      _processedCache[technique] = result;
      return result;
    } catch (e) {
      _processingErrorMessage = 'Gagal memproses citra: $e';
      return null;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  String? takeProcessingError() {
    final message = _processingErrorMessage;
    _processingErrorMessage = null;
    return message;
  }
}
