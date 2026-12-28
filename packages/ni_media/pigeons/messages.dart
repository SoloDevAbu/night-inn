import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    dartPackageName: 'ni_media',
    kotlinOut: 'android/src/main/kotlin/com/solodevabu/ni_media/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.solodevabu.ni_media'),
  ),
)
enum ExportProblem {
  cancelled,

  /// Another export is still running.
  busy,
  storageFull,

  /// The phone has no encoder for this size.
  encoderUnavailable,
  failed,

  /// This build cannot export.
  unsupported,
}

/// Frames are sent in art pixels, and Android enlarges them. A full-size frame
/// would be scale * scale times as many bytes.
class VideoFormat {
  const new({
    required this.width,
    required this.height,
    required this.scale,
    required this.framesPerSecond,
  });

  /// Of a frame. The video is [scale] times as wide, which must be even.
  final int width;

  /// Of a frame. The video is [scale] times as high, which must be even.
  final int height;

  /// How many video pixels wide and high each art pixel is, with sharp edges.
  final int scale;
  final int framesPerSecond;
}

class CueMessage {
  const new({required this.path, required this.startMs});

  final String path;
  final int startMs;
}

class ExportMessage {
  const new({this.path, this.mimeType, this.problem});

  final String? path;
  final String? mimeType;

  /// Set when [path] is not.
  final ExportProblem? problem;
}

@HostApi()
abstract class MediaHostApi {
  @async
  ExportProblem? beginVideo(VideoFormat format, List<CueMessage> audio);

  /// Returns once the frame is encoded. A problem ends the video and deletes
  /// it, so [cancelVideo] is not needed.
  @async
  ExportProblem? addFrame(Uint8List rgba);

  @async
  ExportMessage finishVideo();

  /// Ends the open video, if any, and deletes it. An [addFrame] or
  /// [finishVideo] that comes later reports [ExportProblem.cancelled].
  @async
  void cancelVideo();

  @async
  ExportMessage exportImage(Uint8List png);

  @async
  bool share(String path, String mimeType);

  @async
  void deleteExports();
}
