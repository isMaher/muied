import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

class PickedAttachment {
  const PickedAttachment({
    required this.path,
    required this.name,
    required this.mimeType,
  });

  final String path;
  final String name;
  final String mimeType;
}

String mimeTypeForName(String name) {
  final ext = name.contains('.') ? name.split('.').last.toLowerCase() : '';
  return switch (ext) {
    'pdf' => 'application/pdf',
    'png' => 'image/png',
    'jpg' || 'jpeg' => 'image/jpeg',
    'webp' => 'image/webp',
    'heic' => 'image/heic',
    _ => 'application/octet-stream',
  };
}

bool isImageMime(String mime) => mime.startsWith('image/');

abstract class AttachmentPicker {
  Future<List<PickedAttachment>> pickFiles();
  Future<PickedAttachment?> takePhoto();
}

class DeviceAttachmentPicker implements AttachmentPicker {
  @override
  Future<List<PickedAttachment>> pickFiles() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg', 'webp', 'heic'],
    );
    return [
      for (final f in files)
        if (f.path != null)
          PickedAttachment(
            path: f.path!,
            name: f.name,
            mimeType: mimeTypeForName(f.name),
          ),
    ];
  }

  @override
  Future<PickedAttachment?> takePhoto() async {
    // Downscale camera photos: a 12 MP original is several MB on disk and
    // about 48 MB once decoded, with no gain for reading a document.
    final x = await ImagePicker().pickImage(
      source: ImageSource.camera,
      maxWidth: 2000,
      maxHeight: 2000,
      imageQuality: 85,
    );
    if (x == null) return null;
    return PickedAttachment(
      path: x.path,
      name: x.name,
      mimeType: mimeTypeForName(x.name),
    );
  }
}

final attachmentPickerProvider = Provider<AttachmentPicker>(
  (ref) => DeviceAttachmentPicker(),
);
