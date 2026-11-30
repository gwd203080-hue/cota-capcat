import 'package:ffmpeg_kit_flutter_new/ffprobe_kit.dart';
import 'package:file_picker/file_picker.dart';
import 'models.dart';

final _imgRe = RegExp(r'\.(jpe?g|png|webp|bmp)$', caseSensitive: false);

Future<List<MediaClip>> pickClips({bool imagesOnly = false}) async {
  final r = await FilePicker.platform.pickFiles(
      type: imagesOnly ? FileType.image : FileType.media, allowMultiple: true);
  if (r == null) return [];
  final out = <MediaClip>[];
  for (final f in r.files) {
    final p = f.path;
    if (p == null) continue;
    if (_imgRe.hasMatch(p)) {
      out.add(MediaClip(path: p, type: ClipType.image));
      continue;
    }
    double d = 1;
    bool audio = true;
    try {
      final s = await FFprobeKit.getMediaInformation(p);
      final info = await s.getMediaInformation();
      d = double.tryParse(info?.getDuration() ?? '') ?? 1;
      audio = (info?.getStreams() ?? []).any((x) => x.getType() == 'audio');
    } catch (_) {}
    out.add(MediaClip(path: p, type: ClipType.video, srcDuration: d, hasAudio: audio));
  }
  return out;
}

Future<String?> pickImage() async {
  final r = await FilePicker.platform.pickFiles(type: FileType.image);
  return r?.files.single.path;
}

Future<String?> pickAudio() async {
  final r = await FilePicker.platform.pickFiles(type: FileType.audio);
  return r?.files.single.path;
}
