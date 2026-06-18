// File description: Utility for validating image formats before upload. It checks supported extensions and
// MIME types so unsupported food photos are rejected early.

enum SupportedImageFormat {
  jpeg(extension: 'jpg', mediaSubtype: 'jpeg'),
  png(extension: 'png', mediaSubtype: 'png'),
  webp(extension: 'webp', mediaSubtype: 'webp');

  const SupportedImageFormat({
    required this.extension,
    required this.mediaSubtype,
  });

  final String extension;
  final String mediaSubtype;

  String get mimeType => 'image/$mediaSubtype';

  static SupportedImageFormat? fromBytes(List<int> bytes) {
    if (_hasJpegSignature(bytes)) return SupportedImageFormat.jpeg;
    if (_hasPngSignature(bytes)) return SupportedImageFormat.png;
    if (_hasWebpSignature(bytes)) return SupportedImageFormat.webp;
    return null;
  }

  static bool _hasJpegSignature(List<int> bytes) {
    return bytes.length >= 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff;
  }

  static bool _hasPngSignature(List<int> bytes) {
    return bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0d &&
        bytes[5] == 0x0a &&
        bytes[6] == 0x1a &&
        bytes[7] == 0x0a;
  }

  static bool _hasWebpSignature(List<int> bytes) {
    return bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50;
  }
}
