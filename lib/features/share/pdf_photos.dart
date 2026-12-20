import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:path/path.dart' as p;

import '../../core/db/database.dart';
import '../records/data/attachment_store.dart';
import 'pdf_builder.dart';

/// Longest side of a photo in the PDF, in pixels.
const pdfPhotoMaxSide = 1200;

const _imageExtensions = {'.jpg', '.jpeg', '.png', '.heic', '.heif', '.webp', '.gif', '.bmp'};

/// Whether [a] should be drawn as a picture rather than listed by name.
bool isImageAttachment(Attachment a) {
  if (a.mimeType.startsWith('image/')) return true;
  if (a.mimeType.isNotEmpty) return false;
  final name = a.originalName.isNotEmpty ? a.originalName : a.filePath;
  return _imageExtensions.contains(p.extension(name).toLowerCase());
}

/// Name shown for an attachment that is not drawn.
String attachmentLabel(Attachment a) =>
    a.originalName.isNotEmpty ? a.originalName : p.basename(a.filePath);

bool _isJpeg(Uint8List b) => b.length > 2 && b[0] == 0xFF && b[1] == 0xD8;
bool _isPng(Uint8List b) =>
    b.length > 4 && b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47;

/// Shrinks [bytes] so the longest side is at most [maxSide].
///
/// Small JPEG and PNG files go in as they are; anything larger, or in a
/// format the PDF cannot embed, is decoded by the engine and passed on as
/// raw RGBA. Returns null when the bytes are not a readable image.
Future<PdfPhoto?> preparePdfPhoto(Uint8List bytes,
    {int maxSide = pdfPhotoMaxSide}) async {
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? desc;
  try {
    buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    desc = await ui.ImageDescriptor.encoded(buffer);
    final w = desc.width, h = desc.height;
    if (w <= 0 || h <= 0) return null;
    final longest = math.max(w, h);
    if (longest <= maxSide && (_isJpeg(bytes) || _isPng(bytes))) {
      return PdfPhoto.encoded(bytes);
    }
    final scale = math.min(1.0, maxSide / longest);
    final tw = math.max(1, (w * scale).round());
    final th = math.max(1, (h * scale).round());
    final codec = await desc.instantiateCodec(targetWidth: tw, targetHeight: th);
    final frame = await codec.getNextFrame();
    codec.dispose();
    final image = frame.image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    final iw = image.width, ih = image.height;
    image.dispose();
    if (data == null) return null;
    return PdfPhoto.raw(data.buffer.asUint8List(), iw, ih);
  } catch (_) {
    return null;
  } finally {
    desc?.dispose();
    buffer?.dispose();
  }
}

/// Photos and file names for the chosen records' attachments.
///
/// Images that cannot be read are listed by name, like PDF files.
Future<({Map<int, List<PdfPhoto>> photos, Map<int, List<String>> files})>
    collectPdfAttachments(
  List<Attachment> attachments,
  AttachmentStore store, {
  Future<PdfPhoto?> Function(Uint8List bytes) prepare = preparePdfPhoto,
}) async {
  final photos = <int, List<PdfPhoto>>{};
  final files = <int, List<String>>{};
  for (final a in attachments) {
    PdfPhoto? photo;
    if (isImageAttachment(a)) {
      try {
        final file = await store.resolve(a.filePath);
        if (await file.exists()) photo = await prepare(await file.readAsBytes());
      } catch (_) {}
    }
    if (photo != null) {
      photos.putIfAbsent(a.recordId, () => []).add(photo);
    } else {
      files.putIfAbsent(a.recordId, () => []).add(attachmentLabel(a));
    }
  }
  return (photos: photos, files: files);
}
