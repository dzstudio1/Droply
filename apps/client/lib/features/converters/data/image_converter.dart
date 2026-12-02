import 'ffmpeg_tool.dart';

class ImageConverter {
  final FfmpegTool tool;

  const ImageConverter({this.tool = const FfmpegTool()});

  static const supportedFormats = {
    '.png',
    '.jpg',
    '.jpeg',
    '.webp',
    '.bmp',
    '.tif',
    '.tiff',
    '.gif',
  };

  Future<String> convert({
    required String sourcePath,
    required String destinationPath,
    bool overwrite = false,
  }) {
    return tool.convertFile(
      sourcePath: sourcePath,
      destinationPath: destinationPath,
      allowedExtensions: supportedFormats,
      outputArguments: const ['-frames:v', '1'],
      overwrite: overwrite,
    );
  }
}
