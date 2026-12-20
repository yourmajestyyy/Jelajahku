import 'dart:typed_data';
import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import 'package:image/image.dart' as img;
import '../theme.dart';
import '../widgets.dart' show fmtDate, initial;

/// "baru saja", "5m lalu", "2j lalu", "3h lalu", atau tanggal.
String agoShort(DateTime? d) {
  if (d == null) return 'baru saja';
  final s = DateTime.now().difference(d);
  if (s.inMinutes < 1) return 'baru saja';
  if (s.inMinutes < 60) return '${s.inMinutes}m lalu';
  if (s.inHours < 24) return '${s.inHours}j lalu';
  if (s.inDays < 7) return '${s.inDays}h lalu';
  return fmtDate(d);
}

/// 16:9 untuk foto landscape, 3:4 untuk foto potret (hanya baca header gambar, tidak decode penuh).
double photoAspect(Uint8List? b) {
  if (b == null) return 16 / 9;
  try {
    final info = img.findDecoderForData(b)?.startDecode(b);
    if (info != null && info.height > info.width) return 3 / 4;
  } catch (_) {}
  return 16 / 9;
}

/// Avatar inisial. [ring] = lingkaran oranye di luar (gaya "cerita").
class InitialAvatar extends StatelessWidget {
  final String name;
  final double size;
  final bool ring;
  const InitialAvatar(this.name, {super.key, this.size = 40, this.ring = false});

  @override
  Widget build(BuildContext context) {
    final inner = Container(
      alignment: Alignment.center,
      decoration: const BoxDecoration(shape: BoxShape.circle, color: cBrandOrange),
      child: m.Text(initial(name),
          style: bodyFont(size: size * 0.4, weight: FontWeight.w700, color: Colors.white)),
    );
    if (!ring) return SizedBox(width: size, height: size, child: inner);
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: cBrandOrange, width: 2)),
      child: inner,
    );
  }
}

/// Caption dengan #hashtag berwarna.
Widget captionText(String caption, TextStyle style, {int? maxLines, Color? tagColor}) {
  final spans = <InlineSpan>[];
  caption.splitMapJoin(RegExp(r'#[\p{L}0-9_]+', unicode: true), onMatch: (mt) {
    spans.add(TextSpan(text: mt[0], style: TextStyle(color: tagColor ?? cTealLight, fontWeight: FontWeight.w700)));
    return '';
  }, onNonMatch: (t) {
    spans.add(TextSpan(text: t));
    return '';
  });
  return m.Text.rich(
    TextSpan(children: spans),
    style: style,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
  );
}
