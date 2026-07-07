import 'dart:typed_data';
import 'dart:math' as math;

import 'package:opencv_dart/opencv.dart' as cv;

enum PcdTechnique {
  original,
  grayscale,
  lowpass,
  highpass,
  bandpass,
  medianFilter,
  histogramEqualization,
  gammaCorrection,
}

extension PcdTechniqueMeta on PcdTechnique {
  String get label {
    switch (this) {
      case PcdTechnique.original:
        return 'Original';
      case PcdTechnique.grayscale:
        return 'Grayscale';
      case PcdTechnique.lowpass:
        return 'Lowpass';
      case PcdTechnique.highpass:
        return 'Highpass';
      case PcdTechnique.bandpass:
        return 'Bandpass';
      case PcdTechnique.medianFilter:
        return 'Median Filter';
      case PcdTechnique.histogramEqualization:
        return 'Histogram Equalization';
      case PcdTechnique.gammaCorrection:
        return 'Gamma Correction';
    }
  }

  String get description {
    switch (this) {
      case PcdTechnique.original:
        return 'Menampilkan gambar asli hasil tangkapan kamera.';
      case PcdTechnique.grayscale:
        return 'Mengubah citra ke intensitas abu-abu.';
      case PcdTechnique.lowpass:
        return 'Meredam noise frekuensi tinggi dengan blur Gaussian.';
      case PcdTechnique.highpass:
        return 'Menonjolkan detail tepi dengan ekstraksi komponen frekuensi tinggi.';
      case PcdTechnique.bandpass:
        return 'Mempertahankan rentang frekuensi tertentu dengan Difference of Gaussian.';
      case PcdTechnique.medianFilter:
        return 'Mengurangi noise impulsif menggunakan median 3x3.';
      case PcdTechnique.histogramEqualization:
        return 'Meningkatkan kontras berdasarkan distribusi histogram intensitas.';
      case PcdTechnique.gammaCorrection:
        return 'Mengoreksi luminansi non-linear menggunakan transformasi gamma.';
    }
  }
}

class VisionPcdService {
  static Future<Uint8List> applyTechnique(
    Uint8List sourceBytes,
    PcdTechnique technique,
  ) async {
    if (technique == PcdTechnique.original) {
      return sourceBytes;
    }

    final source = cv.imdecode(sourceBytes, cv.IMREAD_COLOR);
    if (source.isEmpty) {
      throw Exception('Gagal membaca gambar hasil capture.');
    }

    cv.Mat? processed;
    try {
      switch (technique) {
        case PcdTechnique.original:
          processed = source.clone();
        case PcdTechnique.grayscale:
          processed = _applyGrayscale(source);
        case PcdTechnique.lowpass:
          processed = _applyLowpass(source);
        case PcdTechnique.highpass:
          processed = _applyHighpass(source);
        case PcdTechnique.bandpass:
          processed = _applyBandpass(source);
        case PcdTechnique.medianFilter:
          processed = _applyMedianFilter(source);
        case PcdTechnique.histogramEqualization:
          processed = _applyHistogramEqualization(source);
        case PcdTechnique.gammaCorrection:
          processed = _applyGammaCorrection(source);
      }

      final (success, encoded) = cv.imencode('.jpg', processed);
      if (!success) {
        throw Exception('Gagal meng-encode hasil pengolahan OpenCV.');
      }

      return encoded;
    } finally {
      processed?.dispose();
      source.dispose();
    }
  }

  static cv.Mat _applyGrayscale(cv.Mat source) {
    return cv.cvtColor(source, cv.COLOR_BGR2GRAY);
  }

  static cv.Mat _applyLowpass(cv.Mat source) {
    return cv.gaussianBlur(source, (9, 9), 0);
  }

  static cv.Mat _applyHighpass(cv.Mat source) {
    final blur = cv.gaussianBlur(source, (9, 9), 0);
    try {
      return cv.addWeighted(source, 1.7, blur, -0.7, 0);
    } finally {
      blur.dispose();
    }
  }

  static cv.Mat _applyBandpass(cv.Mat source) {
    final blurSmall = cv.gaussianBlur(source, (5, 5), 0);
    final blurLarge = cv.gaussianBlur(source, (15, 15), 0);
    try {
      return cv.absDiff(blurSmall, blurLarge);
    } finally {
      blurSmall.dispose();
      blurLarge.dispose();
    }
  }

  static cv.Mat _applyMedianFilter(cv.Mat source) {
    return cv.medianBlur(source, 3);
  }

  static cv.Mat _applyHistogramEqualization(cv.Mat source) {
    if (source.channels == 1) {
      return cv.equalizeHist(source);
    }

    final gray = cv.cvtColor(source, cv.COLOR_BGR2GRAY);
    try {
      return cv.equalizeHist(gray);
    } finally {
      gray.dispose();
    }
  }

  static cv.Mat _applyGammaCorrection(cv.Mat source) {
    final gamma = 0.8;
    final lutValues = List<int>.generate(
      256,
      (index) => (math.pow(index / 255.0, gamma) * 255.0).round().clamp(0, 255),
    );
    final lut = cv.Mat.fromList(1, 256, cv.MatType.CV_8UC1, lutValues);
    try {
      return cv.LUT(source, lut);
    } finally {
      lut.dispose();
    }
  }
}
