import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  PaintingBinding.instance.imageCache.maximumSize = 1000;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 1024 * 1024 * 1024;

  runApp(const MaterialApp(home: MemoryBenchmarkPage()));
}

class MemoryBenchmarkPage extends StatefulWidget {
  const MemoryBenchmarkPage({super.key});

  @override
  State<MemoryBenchmarkPage> createState() => _MemoryBenchmarkPageState();
}

class _MemoryBenchmarkPageState extends State<MemoryBenchmarkPage> {
  bool hasRun = false;
  bool useCacheSize = false;
  int runId = 0;
  int loadedCount = 0;

  final urls = List.generate(
    5,
    (i) => 'https://picsum.photos/id/${i + 10}/4000/3000',
  );

  Future<void> runBenchmark(bool enableCacheSize) async {
    setState(() {
      hasRun = false;
      loadedCount = 0;
      runId++;
    });

    await Future.delayed(const Duration(milliseconds: 500));

    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();

    await Future.delayed(const Duration(milliseconds: 500));

    setState(() {
      useCacheSize = enableCacheSize;
      hasRun = true;
    });
  }

  void onImageLoaded() {
    loadedCount++;

    debugPrint(
      'Loaded: $loadedCount/${urls.length} '
      'mode=${useCacheSize ? "ON" : "OFF"}',
    );

    if (loadedCount == urls.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final cache = PaintingBinding.instance.imageCache;

        debugPrint('======================');
        debugPrint('Mode: ${useCacheSize ? "ON" : "OFF"}');
        debugPrint('Loaded images: $loadedCount');
        debugPrint('Entries: ${cache.currentSize}');
        debugPrint(
          'Memory: ${(cache.currentSizeBytes / 1024 / 1024).toStringAsFixed(2)} MB',
        );
        debugPrint('======================');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.of(context).devicePixelRatio;

    const imageSize = 200.0;

    final cacheWidth = (imageSize * dpr).round();
    final cacheHeight = (imageSize * dpr).round();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          hasRun
              ? 'Benchmark - ${useCacheSize ? "ON" : "OFF"}'
              : 'Benchmark',
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: () => runBenchmark(false),
                child: const Text('Run OFF'),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: () => runBenchmark(true),
                child: const Text('Run ON'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Loaded: $loadedCount/${urls.length}\n'
            'Mode: ${hasRun ? (useCacheSize ? "ON" : "OFF") : "-"}\n'
            'cacheSize: ${hasRun && useCacheSize ? "${cacheWidth}x$cacheHeight" : "disabled"}',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: hasRun
                ? SingleChildScrollView(
                    child: Column(
                      children: urls.map((url) {
                        return BenchmarkImage(
                          key: ValueKey(
                            '$runId-$url-${useCacheSize ? "on" : "off"}',
                          ),
                          imageUrl: url,
                          imageSize: imageSize,
                          cacheWidth: useCacheSize ? cacheWidth : null,
                          cacheHeight: useCacheSize ? cacheHeight : null,
                          onLoaded: onImageLoaded,
                        );
                      }).toList(),
                    ),
                  )
                : const Center(
                    child: Text('Press Run OFF or Run ON'),
                  ),
          ),
        ],
      ),
    );
  }
}

class BenchmarkImage extends StatefulWidget {
  final String imageUrl;
  final double imageSize;
  final int? cacheWidth;
  final int? cacheHeight;
  final VoidCallback onLoaded;

  const BenchmarkImage({
    super.key,
    required this.imageUrl,
    required this.imageSize,
    required this.onLoaded,
    this.cacheWidth,
    this.cacheHeight,
  });

  @override
  State<BenchmarkImage> createState() => _BenchmarkImageState();
}

class _BenchmarkImageState extends State<BenchmarkImage> {
  bool reported = false;

  void reportLoadedOnce() {
    if (reported) return;
    reported = true;
    widget.onLoaded();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.imageSize,
      height: widget.imageSize,
      margin: const EdgeInsets.only(bottom: 8),
      child: Image.network(
        widget.imageUrl,
        width: widget.imageSize,
        height: widget.imageSize,
        fit: BoxFit.cover,
        cacheWidth: widget.cacheWidth,
        cacheHeight: widget.cacheHeight,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
          if (wasSynchronouslyLoaded || frame != null) {
            reportLoadedOnce();
          }

          return child;
        },
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) {
            return child;
          }

          return const Center(
            child: CircularProgressIndicator(),
          );
        },
        errorBuilder: (context, error, stackTrace) {
          debugPrint('Error loading image: ${widget.imageUrl} - $error');
          reportLoadedOnce();

          return const Center(
            child: Icon(Icons.error),
          );
        },
      ),
    );
  }
}