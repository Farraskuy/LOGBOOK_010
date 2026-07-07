import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'vision_pcd_service.dart';
import 'vision_result_controller.dart';

class VisionResultView extends StatefulWidget {
  const VisionResultView({super.key, required this.imagePath});

  final String imagePath;

  @override
  State<VisionResultView> createState() => _VisionResultViewState();
}

class _VisionResultViewState extends State<VisionResultView> {
  late final VisionResultController _controller;

  @override
  void initState() {
    super.initState();
    _controller = VisionResultController(imagePath: widget.imagePath);
    _controller.initialize();
  }

  Future<void> _onTechniqueSelected(PcdTechnique technique) async {
    if (_controller.isProcessing) {
      return;
    }

    final resultBytes = await _controller.processTechnique(technique);

    if (!mounted) {
      return;
    }

    final processingError = _controller.takeProcessingError();
    if (processingError != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(processingError)));
    }

    if (!mounted || resultBytes == null) {
      return;
    }

    await _showResultOffCanvas(technique, resultBytes);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _showResultOffCanvas(
    PcdTechnique technique,
    Uint8List imageBytes,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      enableDrag: true,
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.5,
          minChildSize: 0.35,
          maxChildSize: 0.85,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.black26,
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    technique.label,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text(
                      technique.description,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: scrollController,
                      physics: const BouncingScrollPhysics(),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.memory(imageBytes, fit: BoxFit.contain),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  IconData _iconForTechnique(PcdTechnique technique) {
    switch (technique) {
      case PcdTechnique.original:
        return Icons.image_outlined;
      case PcdTechnique.grayscale:
        return Icons.filter_b_and_w;
      case PcdTechnique.lowpass:
        return Icons.blur_on;
      case PcdTechnique.highpass:
        return Icons.auto_fix_high;
      case PcdTechnique.bandpass:
        return Icons.graphic_eq;
      case PcdTechnique.medianFilter:
        return Icons.grain;
      case PcdTechnique.histogramEqualization:
        return Icons.stacked_bar_chart;
      case PcdTechnique.gammaCorrection:
        return Icons.tonality;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Preview Hasil Capture')),
      body: ListenableBuilder(
        listenable: _controller,
        builder: (context, child) {
          if (_controller.isLoadingImage) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_controller.loadErrorMessage != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _controller.loadErrorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: double.infinity,
                      color: Colors.black,
                      child: Image.memory(
                        _controller.originalBytes!,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
              if (_controller.isProcessing)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: LinearProgressIndicator(minHeight: 3),
                ),
              const SizedBox(height: 10),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Pilih teknik PCD:',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 88,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: PcdTechnique.values.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final technique = PcdTechnique.values[index];
                    return OutlinedButton.icon(
                      onPressed: _controller.isProcessing
                          ? null
                          : () => _onTechniqueSelected(technique),
                      icon: Icon(_iconForTechnique(technique), size: 18),
                      label: Text(technique.label),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
            ],
          );
        },
      ),
    );
  }
}
