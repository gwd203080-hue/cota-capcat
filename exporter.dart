import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'filters.dart';
import 'models.dart';

class Exporter {
  static const qualities = {'720p': 720, '1080p': 1080, '2K': 1440, '4K': 2160};
  static void cancel() => FFmpegKit.cancel();
  static int _ev(num v) => (v / 2).round() * 2;

  static List<String> _atempo(double sp) {
    final l = <String>[];
    var s = sp;
    while (s < 0.5) { l.add('atempo=0.5'); s /= 0.5; }
    while (s > 2) { l.add('atempo=2.0'); s /= 2; }
    if ((s - 1).abs() > 0.001) l.add('atempo=${s.toStringAsFixed(3)}');
    return l;
  }

  static Future<String> _textPng(Sticker s, int w, String dir, int i) async {
    const pad = 24.0;
    final tp = TextPainter(
      text: TextSpan(
          text: s.text,
          style: TextStyle(
              color: s.color,
              fontSize: s.fontSize * w / 360,
              fontWeight: FontWeight.w700,
              shadows: const [Shadow(color: Color(0xAA000000), blurRadius: 8)])),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: w * 0.9);
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    tp.paint(canvas, const Offset(pad, pad));
    final img = await rec.endRecording().toImage((tp.width + pad * 2).ceil(), (tp.height + pad * 2).ceil());
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File('$dir/text_$i.png');
    await f.writeAsBytes(bd!.buffer.asUint8List());
    return f.path;
  }

  static Future<String> run(Project p,
      {required int shortSide, required int fps, required void Function(double) onProgress}) async {
    final dir = (await getTemporaryDirectory()).path;
    final r = Project.ratios[p.ratio];
    int w, h;
    if (r[0] == r[1]) { w = h = shortSide; }
    else if (r[0] < r[1]) { w = shortSide; h = _ev(shortSide * r[1] / r[0]); }
    else { h = shortSide; w = _ev(shortSide * r[0] / r[1]); }
    final n = p.clips.length;
    final total = p.total;
    final out = '$dir/COTA_${DateTime.now().millisecondsSinceEpoch}.mp4';
    final args = <String>['-y'];
    for (final c in p.clips) {
      if (c.type == ClipType.image) {
        args.addAll(['-loop', '1', '-t', c.outDuration.toStringAsFixed(3), '-i', c.path]);
      } else {
        args.addAll(['-ss', c.start.toStringAsFixed(3), '-t', (c.end - c.start).toStringAsFixed(3), '-i', c.path]);
      }
    }
    var ti = 0;
    for (final s in p.stickers) {
      final path = s.isText ? await _textPng(s, w, dir, ti++) : s.imagePath!;
      args.addAll(['-loop', '1', '-t', total.toStringAsFixed(3), '-i', path]);
    }
    if (p.music != null) args.addAll(['-stream_loop', '-1', '-i', p.music!]);

    final f = <String>[];
    for (var i = 0; i < n; i++) {
      final c = p.clips[i];
      final fx = fxOf(c.filter).ff;
      final fxs = fx.isEmpty ? '' : '$fx,';
      final base = 'scale=$w:$h:force_original_aspect_ratio=increase,crop=$w:$h,setsar=1,fps=$fps,${fxs}format=yuv420p';
      if (c.type == ClipType.image) {
        f.add('[$i:v]$base[v$i]');
        f.add('anullsrc=r=48000:cl=stereo,atrim=duration=${c.outDuration.toStringAsFixed(3)}[a$i]');
      } else {
        f.add('[$i:v]setpts=(PTS-STARTPTS)/${c.speed},$base[v$i]');
        if (c.hasAudio) {
          final t = _atempo(c.speed);
          f.add('[$i:a]asetpts=PTS-STARTPTS,${t.isEmpty ? '' : '${t.join(',')},'}volume=${c.volume},aresample=48000,aformat=channel_layouts=stereo[a$i]');
        } else {
          f.add('anullsrc=r=48000:cl=stereo,atrim=duration=${c.outDuration.toStringAsFixed(3)}[a$i]');
        }
      }
    }
    f.add('${List.generate(n, (i) => '[v$i][a$i]').join()}concat=n=$n:v=1:a=1[vc][ac]');
    var vOut = 'vc';
    for (var k = 0; k < p.stickers.length; k++) {
      final s = p.stickers[k];
      final ii = n + k;
      final sc = s.isText ? '' : 'scale=${_ev(w * s.scale)}:-2,';
      f.add('[$ii:v]${sc}format=rgba[o$k]');
      f.add('[$vOut][o$k]overlay=x=(W-w)*${s.fx.toStringAsFixed(3)}:y=(H-h)*${s.fy.toStringAsFixed(3)}:enable=\'between(t,${s.from.toStringAsFixed(2)},${s.to.toStringAsFixed(2)})\'[ov$k]');
      vOut = 'ov$k';
    }
    var aOut = 'ac';
    if (p.music != null) {
      final mi = n + p.stickers.length;
      f.add('[$mi:a]aresample=48000,aformat=channel_layouts=stereo,volume=${p.musicVolume},atrim=duration=${total.toStringAsFixed(3)}[mus]');
      f.add('[ac][mus]amix=inputs=2:duration=first:dropout_transition=0,volume=2[am]');
      aOut = 'am';
    }
    args.addAll([
      '-filter_complex', f.join(';'),
      '-map', '[$vOut]', '-map', '[$aOut]',
      '-c:v', 'libx264', '-preset', 'faster', '-crf', '16', '-profile:v', 'high', '-pix_fmt', 'yuv420p',
      '-r', '$fps', '-c:a', 'aac', '-b:a', '256k', '-ar', '48000',
      '-movflags', '+faststart', '-t', total.toStringAsFixed(3), out,
    ]);

    final done = Completer<bool>();
    var lastLog = '';
    await FFmpegKit.executeWithArgumentsAsync(args, (s) async {
      final rc = await s.getReturnCode();
      done.complete(ReturnCode.isSuccess(rc));
    }, (l) {
      lastLog = l.getMessage();
      if (lastLog.length > 1500) lastLog = lastLog.substring(lastLog.length - 1500);
    }, (st) {
      final ms = st.getTime();
      onProgress(((ms / 1000) / total).clamp(0.0, 0.99).toDouble());
    });
    final ok = await done.future;
    if (!ok) throw Exception(lastLog.isEmpty ? 'cancelled' : lastLog);
    return out;
  }
}
