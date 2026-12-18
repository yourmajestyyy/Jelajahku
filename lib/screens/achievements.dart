import 'package:flutter/material.dart' hide Text;
import '../tr.dart';
import '../data.dart';
import '../theme.dart';

class AchievementScreen extends StatelessWidget {
  const AchievementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pencapaian')),
      body: AnimatedBuilder(
        animation: appState,
        builder: (_, __) {
          final ps = appState.mine;
          return ListView(padding: const EdgeInsets.only(bottom: 100), children: [
            for (final a in achievements) _tile(a, ps),
          ]);
        },
      ),
    );
  }

  Widget _tile(Achievement a, List<Place> ps) {
    final n = a.progress(ps);
    final t = a.tier(ps);
    final hasNext = t + 1 < a.needs.length;
    final target = hasNext ? a.needs[t + 1] : a.needs.last;
    final barColor = tierColors[hasNext ? t + 1 : t];
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(children: [
        CircleAvatar(
          radius: 28,
          backgroundColor: t >= 0 ? tierColors[t].withAlpha(50) : Colors.black12,
          child: Icon(a.icon, size: 28, color: t >= 0 ? tierColors[t] : Colors.black38),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text(a.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: kInk)),
              ),
              Text(t >= 0 ? tierNames[t] : 'Terkunci',
                  style: TextStyle(fontWeight: FontWeight.w700, color: t >= 0 ? tierColors[t] : Colors.black38)),
            ]),
            const SizedBox(height: 2),
            Text(a.desc, style: const TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: (n / target).clamp(0.0, 1.0),
              minHeight: 8,
              color: barColor,
              backgroundColor: Colors.black12,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(height: 4),
            Text('$n / $target', style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ]),
        ),
      ]),
    );
  }
}
