import 'package:flutter/material.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';

class AchievementDetailScreen extends StatelessWidget {
  final Achievement a;
  const AchievementDetailScreen(this.a, {super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Achievement'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: AnimatedBuilder(
        animation: appState,
        builder: (_, __) {
          final ps = appState.mine;
          final n = a.count(ps);
          final t = a.tierFor(n);
          final hasNext = t + 1 < a.needs.length;
          final target = hasNext ? a.needs[t + 1] : a.needs.last;
          final ring = t >= 0 ? tierColors[t] : cBorder;
          var claimed = 0;
          for (var i = 0; i <= t; i++) {
            claimed += tierXp[i];
          }
          final counted = ps.where(a.test).toList();

          return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
            Panel(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                SizedBox(
                  height: 176,
                  child: Stack(alignment: Alignment.topCenter, children: [
                    Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: cBg,
                        border: Border.all(color: ring, width: 3),
                        boxShadow: t >= 0 ? [BoxShadow(color: ring.withAlpha(90), blurRadius: 28)] : null,
                      ),
                      child: Icon(a.icon, size: 68, color: t >= 0 ? ring : cMuted),
                    ),
                    Positioned(
                      bottom: 0,
                      child: Pill(t >= 0 ? '${a.title} ${tierNames[t]}' : 'Belum terbuka',
                          color: t >= 0 ? ring : cMuted, icon: Icons.workspace_premium, bg: cBg),
                    ),
                  ]),
                ),
                const SizedBox(height: 14),
                if (claimed > 0) Pill('+$claimed XP telah diklaim', color: cGreen, icon: Icons.stars),
                const SizedBox(height: 12),
                Text(a.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text(a.desc,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: cMuted, height: 1.4)),
              ]),
            ),
            const SizedBox(height: 12),
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Icon(Icons.trending_up, color: cOrange),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Target Berikutnya', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  ),
                  if (hasNext) Pill('Tier ${tierNames[t + 1]}', color: tierColors[t + 1]),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  Text('$n / $target ${a.unit}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const Spacer(),
                  Text('${(n / target * 100).clamp(0, 100).round()}%',
                      style: const TextStyle(fontWeight: FontWeight.w800, color: cGreen)),
                ]),
                const SizedBox(height: 8),
                GradBar(n / target),
                const SizedBox(height: 10),
                Text(
                  hasNext
                      ? 'Tersisa ${target - n} ${a.unit} lagi untuk membuka lencana ${tierNames[t + 1].toLowerCase()}.'
                      : 'Tier tertinggi sudah tercapai. Kamu legenda!',
                  style: const TextStyle(fontSize: 12.5, color: cMuted),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Expanded(
                    child: Text('Tingkatan Tier', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  ),
                  Text('${t + 1} dari ${a.needs.length} Selesai',
                      style: const TextStyle(fontSize: 12, color: cMuted)),
                ]),
                const SizedBox(height: 16),
                for (var i = 0; i < a.needs.length; i++) _tierRow(i, n, t),
              ]),
            ),
            const SizedBox(height: 12),
            Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Tempat yang Dihitung', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text('${counted.length} penandaan', style: const TextStyle(fontSize: 12.5, color: cMuted)),
                const SizedBox(height: 12),
                if (counted.isEmpty)
                  const Text('Belum ada tempat yang dihitung.', style: TextStyle(color: cMuted)),
                for (final p in counted.take(8))
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(color: cBg, borderRadius: BorderRadius.circular(12)),
                    child: Row(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: p.photo != null
                              ? Image.memory(p.photo!, fit: BoxFit.cover, gaplessPlayback: true)
                              : Container(color: cCard),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('${p.category.name} • ${fmtDate(p.date)}',
                              style: const TextStyle(fontSize: 12, color: cMuted)),
                        ]),
                      ),
                      const Icon(Icons.check_circle_outline, color: cGreen),
                    ]),
                  ),
              ]),
            ),
          ]);
        },
      ),
    );
  }

  Widget _tierRow(int i, int n, int t) {
    final need = a.needs[i];
    final done = i <= t;
    final active = i == t + 1;
    final col = done ? cGreen : (active ? cOrange : cMuted);
    final isLast = i == a.needs.length - 1;
    final String sub;
    if (done) {
      sub = i == t ? 'Tingkat aktif' : 'Tercapai';
    } else if (active) {
      sub = '$n/$need ${a.unit} tercapai, tersisa ${need - n} lagi!';
    } else {
      sub = 'Terbuka setelah Tier ${tierNames[i - 1]}';
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Column(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: col.withAlpha(35),
            border: Border.all(color: col.withAlpha(150)),
          ),
          child: Icon(done ? Icons.check : (active ? Icons.hourglass_bottom : Icons.lock_outline),
              size: 20, color: col),
        ),
        if (!isLast) Container(width: 2, height: 30, color: cBorder),
      ]),
      const SizedBox(width: 12),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(top: 2, bottom: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Text('Tier ${tierNames[i]} ($need ${a.unit})',
                    style: TextStyle(
                        fontWeight: FontWeight.w800, color: (done || active) ? Colors.white : cMuted)),
              ),
              Pill(done ? 'Selesai' : (active ? 'Sedang Berjalan' : 'Terkunci'), color: col),
            ]),
            const SizedBox(height: 3),
            Text(sub, style: TextStyle(fontSize: 12.5, color: active ? cOrange : cMuted)),
          ]),
        ),
      ),
    ]);
  }
}

class AchievementUnlockedScreen extends StatelessWidget {
  final Unlock u;
  const AchievementUnlockedScreen(this.u, {super.key});

  @override
  Widget build(BuildContext context) {
    final col = tierColors[u.tier];
    final hasNext = u.tier + 1 < u.a.needs.length;
    final next = hasNext ? u.a.needs[u.tier + 1] : u.a.needs.last;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.6),
            radius: 1.1,
            colors: [cTeal.withAlpha(70), cBg],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              const Pill('PENCAPAIAN BARU TERBUKA', color: cOrange, icon: Icons.auto_awesome),
              const SizedBox(height: 30),
              TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0.5, end: 1),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutBack,
                builder: (_, v, child) => Transform.scale(scale: v, child: child),
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: cCard,
                    border: Border.all(color: col, width: 4),
                    boxShadow: [BoxShadow(color: col.withAlpha(110), blurRadius: 44, spreadRadius: 4)],
                  ),
                  child: Icon(u.a.icon, size: 82, color: col),
                ),
              ),
              const SizedBox(height: 26),
              Pill('TIER ${tierNames[u.tier].toUpperCase()} TERCAPAI', color: col, icon: Icons.workspace_premium),
              const SizedBox(height: 12),
              Pill('+${tierXp[u.tier]} XP Petualang', color: cTealLight, icon: Icons.bolt),
              const SizedBox(height: 22),
              Text('${u.a.title} ${tierNames[u.tier]}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text('Selamat! Kamu sudah mencapai ${u.count} ${u.a.unit}.',
                  textAlign: TextAlign.center, style: const TextStyle(color: cMuted, fontSize: 15)),
              const SizedBox(height: 24),
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.flag, color: cOrange),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(hasNext ? 'Menuju Tier ${tierNames[u.tier + 1]}' : 'Tier Tertinggi!',
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    ),
                    Text('${u.count} / $next', style: const TextStyle(fontWeight: FontWeight.w800, color: cTealLight)),
                  ]),
                  const SizedBox(height: 12),
                  GradBar(u.count / next, b: hasNext ? tierColors[u.tier + 1] : cGreen),
                  const SizedBox(height: 8),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Text('Tier ${tierNames[u.tier]} (${u.a.needs[u.tier]})',
                        style: const TextStyle(fontSize: 12, color: cMuted)),
                    if (hasNext)
                      Text('${next - u.count} lagi',
                          style: const TextStyle(fontSize: 12, color: cOrange, fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
              const SizedBox(height: 22),
              FilledButton.icon(
                style: tealStyle(),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.explore, size: 20),
                label: const Text('Lanjut Menjelajah'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
