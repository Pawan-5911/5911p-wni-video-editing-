import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:ffmpeg_kit_flutter_full_gpl/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_full_gpl/return_code.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

void main() {
  runApp(const PawniVideoEditorApp());
}

class PawniVideoEditorApp extends StatelessWidget {
  const PawniVideoEditorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Pawni5911 Video Editor',
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.dark(
          primary: Colors.cyanAccent,
          secondary: Colors.blueAccent,
        ),
        scaffoldBackgroundColor: const Color(0xFF0D1117),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF161B22),
          elevation: 0,
        ),
        cardTheme: const CardTheme(
          color: Color(0xFF161B22),
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? _inputVideoPath;
  String? _outputVideoPath;
  VideoPlayerController? _videoController;
  bool _isProcessing = false;
  String _statusMessage = 'Select a video to begin editing.';

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _pickVideo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.video,
      allowMultiple: false,
    );

    if (result == null || result.files.isEmpty) {
      return;
    }

    final file = result.files.first;
    setState(() {
      _inputVideoPath = file.path;
      _outputVideoPath = null;
      _statusMessage = 'Video selected. Preview available below.';
    });

    await _initializeVideoController();
  }

  Future<void> _initializeVideoController() async {
    if (_inputVideoPath == null) return;
    _videoController?.dispose();
    _videoController = VideoPlayerController.file(File(_inputVideoPath!));
    await _videoController!.initialize();
    _videoController!.setLooping(true);
    setState(() {});
  }

  Future<void> _renderVideoWithWatermark() async {
    if (_inputVideoPath == null) {
      setState(() {
        _statusMessage = 'Please select a video first.';
      });
      return;
    }

    setState(() {
      _isProcessing = true;
      _statusMessage = 'Rendering high-quality 4K video with watermark...';
    });

    try {
      final directory = await getTemporaryDirectory();
      final outputFile = File('${directory.path}/pawni5911_edited.mp4');
      if (await outputFile.exists()) {
        await outputFile.delete();
      }

      final inputPath = _inputVideoPath!.replaceAll(' ', '\\ ');
      final outputPath = outputFile.path.replaceAll(' ', '\\ ');
      final filter =
          'scale=3840:2160:flags=lanczos,drawtext=text=\\\'Pawni5911\\\':fontcolor=white@0.75:fontsize=80:box=1:boxcolor=black@0.4:boxborderw=12:x=w-tw-40:y=h-th-40';
      final command =
          '-y -i "$inputPath" -vf "$filter" -c:v libx264 -preset slow -crf 18 -c:a aac -b:a 192k "$outputPath"';

      final session = await FFmpegKit.execute(command);
      final returnCode = await session.getReturnCode();

      if (ReturnCode.isSuccess(returnCode)) {
        setState(() {
          _outputVideoPath = outputFile.path;
          _statusMessage = 'Rendering complete. Tap play to preview the edited video.';
        });
      } else {
        final failStackTrace = await session.getFailStackTrace();
        setState(() {
          _statusMessage =
              'Rendering failed: ${returnCode?.getValue()}\n${failStackTrace ?? ''}';
        });
      }
    } catch (error) {
      setState(() {
        _statusMessage = 'Error while rendering: $error';
      });
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Widget _buildVideoPreview() {
    if (_videoController == null || !_videoController!.value.isInitialized) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Text(
          'No video loaded yet.',
          style: TextStyle(color: Colors.white70, fontSize: 16),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: AspectRatio(
            aspectRatio: _videoController!.value.aspectRatio,
            child: VideoPlayer(_videoController!),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            IconButton(
              icon: Icon(
                _videoController!.value.isPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.cyanAccent,
              ),
              onPressed: () {
                setState(() {
                  if (_videoController!.value.isPlaying) {
                    _videoController!.pause();
                  } else {
                    _videoController!.play();
                  }
                });
              },
            ),
            const SizedBox(width: 8),
            Text(
              'Source Preview',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white70),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pawni5911 Video Editor'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Professional 4K Rendering',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text(
                'Select a video, then render with a permanent Pawni5911 watermark and export at 4K quality.',
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _buildVideoPreview(),
                              const SizedBox(height: 20),
                              Text(
                                _statusMessage,
                                style: const TextStyle(color: Colors.white70),
                              ),
                              const SizedBox(height: 20),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.video_library),
                                label: const Text('Select Video'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.cyanAccent,
                                  foregroundColor: Colors.black,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                                onPressed: _isProcessing ? null : _pickVideo,
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                icon: const Icon(Icons.edit),
                                label: const Text('Edit with High Quality & Logo'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white10,
                                  foregroundColor: Colors.cyanAccent,
                                  padding: const EdgeInsets.symmetric(vertical: 16),
                                ),
                                onPressed: _isProcessing ? null : _renderVideoWithWatermark,
                              ),
                              if (_outputVideoPath != null) ...[
                                const SizedBox(height: 20),
                                Text(
                                  'Output saved at:',
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: Colors.white70),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _outputVideoPath ?? '',
                                  style: const TextStyle(color: Colors.cyanAccent),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _isProcessing
          ? Container(
              height: 60,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              color: const Color(0xFF161B22),
              child: Row(
                children: const [
                  CircularProgressIndicator(color: Colors.cyanAccent),
                  SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'Rendering high-quality video — please wait...',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }
}
