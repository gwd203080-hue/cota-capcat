import 'package:flutter/material.dart';

enum ClipType { video, image }

class MediaClip {
  MediaClip({required this.path, required this.type, double srcDuration = 3, this.hasAudio = true})
      : srcDuration = srcDuration < 0.5 ? 0.5 : srcDuration {
    end = type == ClipType.image ? 3 : this.srcDuration;
  }
  final String path;
  final ClipType type;
  final double srcDuration;
  final bool hasAudio;
  double start = 0, end = 3, speed = 1, volume = 1;
  String filter = 'none';
  double get outDuration => type == ClipType.image ? end - start : (end - start) / speed;
  MediaClip copy() => MediaClip(path: path, type: type, srcDuration: srcDuration, hasAudio: hasAudio)
    ..start = start
    ..end = end
    ..speed = speed
    ..volume = volume
    ..filter = filter;
}

class Sticker {
  Sticker({this.imagePath, this.text, this.color = Colors.white, this.fontSize = 48});
  final String? imagePath;
  final String? text;
  Color color;
  double fontSize;
  double fx = .5, fy = .5, scale = .4, from = 0, to = 3;
  bool get isText => text != null;
}

class Project extends ChangeNotifier {
  final clips = <MediaClip>[];
  final stickers = <Sticker>[];
  String? music;
  String? musicName;
  double musicVolume = .6;
  int ratio = 0;
  int sel = 0;
  static const ratios = [
    [9, 16],
    [16, 9],
    [1, 1],
    [4, 5]
  ];
  static const ratioNames = ['৯:১৬', '১৬:৯', '১:১', '৪:৫'];
  double get total => clips.fold(0.0, (a, c) => a + c.outDuration);
  void changed() => notifyListeners();
}
