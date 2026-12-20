import 'package:flutter/material.dart' hide Text;
import 'package:flutter/material.dart' as m show Text;
import '../brand.dart';
import '../nav.dart';
import '../posts.dart';
import '../social.dart';
import '../tr.dart';
import '../data.dart';
import '../theme.dart';
import '../widgets.dart';
import 'detail_tempat.dart';
import 'tambah.dart';
import 'feed_common.dart';
import 'feed_sosial.dart';
import 'public_profile.dart' show openProfile;

class JournalView extends StatelessWidget {
  const JournalView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Expanded(
            child: AnimatedBuilder(
              animation: appState,
              builder: (_, __) {
                final ps = appState.mine;
                return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                  LevelCard(),
                  const SizedBox(height: 12),
                  Panel(
                    child: Row(children: [
                      Stat('Tempat', '${ps.length}'),
                      Stat('Kategori', '${appState.categoriesUsed}', color: cTealLight),
                      Stat('Hari Beruntun', '${appState.streak}', color: cOrange),
                      Stat('Total XP', '${appState.xp}', color: cGreen),
                    ]),
                  ),
                  const SizedBox(height: 22),
                  sectionTitle(Icons.menu_book, 'Jurnal Terbaru', trailing: '${ps.length} tempat'),
                  if (appState.error != null)
                    Panel(
                      borderColor: cDanger,
                      child: Text('Gagal memuat data: ${appState.error}', style: const TextStyle(color: cDanger)),
                    ),
                  if (ps.isEmpty)
                    Panel(
                      padding: const EdgeInsets.all(28),
                      child: Column(children: [
                        Icon(Icons.add_location_alt_outlined, size: 52, color: cMuted),
                        const SizedBox(height: 12),
                        const Text('Jurnalmu masih kosong',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text('Tandai tempat pertamamu dengan foto dan lokasi GPS.',
                            textAlign: TextAlign.center, style: TextStyle(color: cMuted)),
                        const SizedBox(height: 18),
                        FilledButton(
                          style: tealStyle(),
                          onPressed: () => Navigator.push(
                              context, MaterialPageRoute(builder: (_) => const AddPlaceScreen())),
                          child: const Text('Tambah Tempat Pertama'),
                        ),
                      ]),
                    )
                  else
                    for (final p in ps) JournalCard(p),
                ]);
              },
            ),
          ),
        ]),
      ),
    );
  }
}

class JournalCard extends StatelessWidget {
  final Place p;
  const JournalCard(this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => DetailTempatScreen(p))),
        child: Container(
          decoration: BoxDecoration(
            color: cCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              PlacePhoto(p, height: 190),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Colors.transparent, cBg.withAlpha(235)],
                      stops: const [0.4, 1],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 12,
                left: 12,
                child: Pill(p.category.name,
                    color: p.category.group.color, icon: p.category.icon, bg: Colors.black.withAlpha(150)),
              ),
              Positioned(top: 12, right: 12, child: VerifiedBadge(p.verified, onDark: true)),
              Positioned(
                left: 14,
                right: 14,
                bottom: 12,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  Text('${timeAgo(p.date)} · ${fmtDate(p.date)} ${fmtTime(p.date)}',
                      style: TextStyle(fontSize: 12.5, color: cMuted)),
                ]),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Icon(Icons.location_on, size: 16, color: cTealLight),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(coordText(p.pos.latitude, p.pos.longitude),
                      style: TextStyle(fontSize: 12.5, color: cMuted)),
                ),
                Icon(Icons.chevron_right, color: cMuted),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Post>> _forYou = Posts.load(following: false);
  late Future<List<Post>> _following = Posts.load(following: true);

  Future<void> _reload() async {
    final a = Posts.load(following: false), b = Posts.load(following: true);
    setState(() {
      _forYou = a;
      _following = b;
    });
    try {
      await Future.wait([a, b]);
    } catch (_) {}
  }

  void _newPost() => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewPostScreen()));

  Widget _header() => Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 13),
        decoration: BoxDecoration(color: cBg, border: Border(bottom: BorderSide(color: cBorder))),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          // Logo tetap berlatar putih di mode gelap (logo bertinta gelap).
          Container(
            padding: isDark.value ? const EdgeInsets.symmetric(horizontal: 8, vertical: 4) : EdgeInsets.zero,
            decoration: BoxDecoration(
              color: isDark.value ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const JelajahLogo(height: 24),
          ),
          Row(children: [
            Material(
              color: cCard,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: () => ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Notifikasi segera hadir'))),
                child: SizedBox(width: 40, height: 40, child: Icon(Icons.notifications_none, size: 20, color: cText)),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => shellTab.value = 3,
              child: AnimatedBuilder(
                animation: appState,
                builder: (_, __) => Container(
                  width: 36,
                  height: 36,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: cBrandOrange, width: 2)),
                  child: InitialAvatar(appState.userName, size: 28),
                ),
              ),
            ),
          ]),
        ]),
      );

  Widget _storyItem({required Widget avatar, required String label, required VoidCallback onTap, bool raw = true}) =>
      GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 64,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            avatar,
            const SizedBox(height: 4),
            raw
                ? m.Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: bodyFont(size: 12, weight: FontWeight.w600, color: cMuted, lineHeight: 14, letterSpacing: 0.3))
                : Text(label,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: bodyFont(size: 12, weight: FontWeight.w600, lineHeight: 14, letterSpacing: 0.3)),
          ]),
        ),
      );

  /// "Momen Perjalanan": tombol Ceritamu + penjelajah yang baru memposting.
  Widget _stories() => Container(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 13),
        decoration: BoxDecoration(border: Border(bottom: BorderSide(color: cBorder))),
        child: SizedBox(
          height: 74,
          child: FutureBuilder<List<Post>>(
            future: _forYou,
            builder: (_, s) {
              final seen = <String>{};
              final authors = <Post>[];
              for (final p in s.data ?? const <Post>[]) {
                if (p.uid != Social.me && seen.add(p.uid)) authors.add(p);
                if (authors.length >= 12) break;
              }
              return ListView(scrollDirection: Axis.horizontal, children: [
                _storyItem(
                  label: 'Ceritamu',
                  raw: false,
                  onTap: _newPost,
                  avatar: SizedBox(
                    width: 56,
                    height: 56,
                    child: Stack(clipBehavior: Clip.none, children: [
                      Container(
                        width: 56,
                        height: 56,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: cBorder)),
                        child: AnimatedBuilder(
                          animation: appState,
                          builder: (_, __) => InitialAvatar(appState.userName, size: 48),
                        ),
                      ),
                      Positioned(
                        right: -2,
                        bottom: -2,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: cBrandOrange,
                            shape: BoxShape.circle,
                            border: Border.all(color: cBg, width: 2),
                          ),
                          child: const Icon(Icons.add, size: 14, color: Colors.white),
                        ),
                      ),
                    ]),
                  ),
                ),
                for (final a in authors) ...[
                  const SizedBox(width: 12),
                  _storyItem(
                    label: a.userName,
                    onTap: () => openProfile(context, a.uid, a.userName),
                    avatar: InitialAvatar(a.userName, size: 56, ring: true),
                  ),
                ],
              ]);
            },
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(children: [
              _header(),
              _stories(),
              TabBar(
                labelColor: cText,
                unselectedLabelColor: cMuted,
                indicatorColor: cBrandOrange,
                indicatorWeight: 2,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: cBorder,
                labelStyle: bodyFont(weight: FontWeight.w600, lineHeight: 18, letterSpacing: 0.1),
                unselectedLabelStyle: bodyFont(weight: FontWeight.w600, lineHeight: 18, letterSpacing: 0.1),
                tabs: const [Tab(child: Text('Untuk Kamu')), Tab(child: Text('Mengikuti')), Tab(child: Text('Jurnal'))],
              ),
              Expanded(
                child: TabBarView(children: [
                  FeedList(future: _forYou, following: false, onRefresh: _reload),
                  FeedList(future: _following, following: true, onRefresh: _reload),
                  const JournalView(),
                ]),
              ),
            ]),
          ),
        ),
      );
}
