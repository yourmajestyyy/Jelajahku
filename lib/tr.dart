import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart' as m;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Bahasa aktif: 'id' (asli) atau salah satu kode di [langOrder].
final m.ValueNotifier<String> lang = m.ValueNotifier('id');
const langOrder = ['en', 'zh', 'hi', 'es', 'fr', 'ar', 'bn', 'pt', 'ru', 'ur'];
const langNames = {
  'id': 'Indonesia', 'en': 'English', 'zh': '中文', 'hi': 'हिन्दी', 'es': 'Español', 'fr': 'Français',
  'ar': 'العربية', 'bn': 'বাংলা', 'pt': 'Português', 'ru': 'Русский', 'ur': 'اردو',
};
bool get isRtl => lang.value == 'ar' || lang.value == 'ur';

/// Naik tiap ada terjemahan baru, supaya teks yang menunggu digambar ulang.
final m.ValueNotifier<int> trTick = m.ValueNotifier(0);
final _cache = <String, String>{};
final _asked = <String>{};
final _queue = <String>[];
int _active = 0;
Timer? _tickT, _saveT;
SharedPreferences? _prefs;
final _letter = RegExp(r'\p{L}', unicode: true);

Future<void> initTranslations(SharedPreferences p) async {
  _prefs = p;
  try {
    final raw = p.getString('trcache');
    if (raw != null) _cache.addAll((jsonDecode(raw) as Map).cast<String, String>());
  } catch (_) {}
  lang.addListener(_asked.clear); // gagal sebelumnya boleh dicoba lagi
}

/// Teks asli Indonesia -> bahasa terpilih. Kamus kecil dulu, lalu cache,
/// lalu terjemahan otomatis (teks asli tampil dulu sampai hasilnya datang).
String tr(String s) {
  if (lang.value == 'id') return s;
  final l = _d[s];
  if (l != null) return l[langOrder.indexOf(lang.value)];
  if (s.startsWith('@') || !_letter.hasMatch(s)) return s;
  final k = '${lang.value}|$s';
  final c = _cache[k];
  if (c != null) return c;
  if (_asked.add(k)) {
    _queue.add(k);
    scheduleMicrotask(_pump);
  }
  return s;
}

void _pump() {
  while (_active < 4 && _queue.isNotEmpty) {
    final k = _queue.removeLast();
    _active++;
    _fetch(k).whenComplete(() {
      _active--;
      _pump();
    });
  }
}

Future<void> _fetch(String k) async {
  final sep = k.indexOf('|');
  final code = k.substring(0, sep), text = k.substring(sep + 1);
  try {
    final r = await http
        .get(Uri.https('translate.googleapis.com', '/translate_a/single',
            {'client': 'gtx', 'sl': 'id', 'tl': code == 'zh' ? 'zh-CN' : code, 'dt': 't', 'q': text}))
        .timeout(const Duration(seconds: 10));
    if (r.statusCode != 200) return;
    final out = ((jsonDecode(r.body) as List)[0] as List).map((e) => e[0] as String).join();
    _cache[k] = out;
    _tickT ??= Timer(const Duration(milliseconds: 250), () {
      _tickT = null;
      trTick.value++;
    });
    _saveT?.cancel();
    _saveT = Timer(const Duration(seconds: 2), () => _prefs?.setString('trcache', jsonEncode(_cache)));
  } catch (_) {}
}

/// Pengganti Text bawaan: otomatis menerjemahkan lewat [tr].
class Text extends m.StatelessWidget {
  final String data;
  final m.TextStyle? style;
  final m.TextAlign? textAlign;
  final int? maxLines;
  final m.TextOverflow? overflow;
  final bool? softWrap;
  const Text(this.data, {super.key, this.style, this.textAlign, this.maxLines, this.overflow, this.softWrap});

  static m.Widget rich(m.InlineSpan span,
          {m.TextStyle? style, m.TextAlign? textAlign, int? maxLines, m.TextOverflow? overflow}) =>
      m.Text.rich(span, style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow);

  @override
  m.Widget build(m.BuildContext context) => m.ValueListenableBuilder<int>(
        valueListenable: trTick,
        builder: (_, __, ___) =>
            m.Text(tr(data), style: style, textAlign: textAlign, maxLines: maxLines, overflow: overflow, softWrap: softWrap),
      );
}

const _d = <String, List<String>>{
  'Beranda': ['Home', '首页', 'होम', 'Inicio', 'Accueil', 'الرئيسية', 'হোম', 'Início', 'Главная', 'ہوم'],
  'Jelajah': ['Explore', '探索', 'खोजें', 'Explorar', 'Explorer', 'استكشف', 'অন্বেষণ', 'Explorar', 'Обзор', 'دریافت'],
  'Tambah': ['Add', '添加', 'जोड़ें', 'Añadir', 'Ajouter', 'إضافة', 'যোগ করুন', 'Adicionar', 'Добавить', 'شامل کریں'],
  'Peta': ['Map', '地图', 'नक्शा', 'Mapa', 'Carte', 'الخريطة', 'মানচিত্র', 'Mapa', 'Карта', 'نقشہ'],
  'Peta Saya': ['My Map', '我的地图', 'मेरा नक्शा', 'Mi mapa', 'Ma carte', 'خريطتي', 'আমার মানচিত্র', 'Meu mapa', 'Моя карта', 'میرا نقشہ'],
  'Profil': ['Profile', '个人资料', 'प्रोफ़ाइल', 'Perfil', 'Profil', 'الملف الشخصي', 'প্রোফাইল', 'Perfil', 'Профиль', 'پروفائل'],
  'Untuk Kamu': ['For You', '为你推荐', 'आपके लिए', 'Para ti', 'Pour toi', 'لك', 'আপনার জন্য', 'Para você', 'Для вас', 'آپ کے لیے'],
  'Mengikuti': ['Following', '关注中', 'फ़ॉलो कर रहे', 'Siguiendo', 'Abonnements', 'المتابَعون', 'অনুসরণ করছেন', 'Seguindo', 'Подписки', 'فالو کر رہے ہیں'],
  'Jurnal': ['Journal', '日志', 'जर्नल', 'Diario', 'Journal', 'اليوميات', 'জার্নাল', 'Diário', 'Дневник', 'جرنل'],
  'Jurnal Terbaru': ['Latest Journal', '最新日志', 'नवीनतम जर्नल', 'Diario reciente', 'Journal récent', 'أحدث اليوميات', 'সাম্প্রতিক জার্নাল', 'Diário recente', 'Последние записи', 'تازہ جرنل'],
  'Submit Saya': ['My Submissions', '我的提交', 'मेरी प्रविष्टियाँ', 'Mis envíos', 'Mes ajouts', 'إضافاتي', 'আমার জমা', 'Meus envios', 'Мои места', 'میری جمع شدہ'],
  'Ikuti': ['Follow', '关注', 'फ़ॉलो करें', 'Seguir', 'Suivre', 'متابعة', 'অনুসরণ', 'Seguir', 'Подписаться', 'فالو کریں'],
  'Pengikut': ['Followers', '粉丝', 'फ़ॉलोअर्स', 'Seguidores', 'Abonnés', 'المتابِعون', 'অনুসারী', 'Seguidores', 'Подписчики', 'فالوورز'],
  'Publik': ['Public', '公开', 'सार्वजनिक', 'Público', 'Public', 'عام', 'সর্বজনীন', 'Público', 'Публично', 'عوامی'],
  'Privat': ['Private', '私密', 'निजी', 'Privado', 'Privé', 'خاص', 'ব্যক্তিগত', 'Privado', 'Приватно', 'نجی'],
  'Keluar': ['Log out', '退出', 'लॉग आउट', 'Cerrar sesión', 'Se déconnecter', 'تسجيل الخروج', 'লগ আউট', 'Sair', 'Выйти', 'لاگ آؤٹ'],
  'Simpan': ['Save', '保存', 'सहेजें', 'Guardar', 'Enregistrer', 'حفظ', 'সংরক্ষণ', 'Salvar', 'Сохранить', 'محفوظ کریں'],
  'Batal': ['Cancel', '取消', 'रद्द करें', 'Cancelar', 'Annuler', 'إلغاء', 'বাতিল', 'Cancelar', 'Отмена', 'منسوخ'],
  'Bagikan': ['Share', '分享', 'साझा करें', 'Compartir', 'Partager', 'مشاركة', 'শেয়ার', 'Compartilhar', 'Поделиться', 'شیئر'],
  'Hapus': ['Delete', '删除', 'हटाएं', 'Eliminar', 'Supprimer', 'حذف', 'মুছুন', 'Excluir', 'Удалить', 'حذف کریں'],
  'Postingan Baru': ['New Post', '新帖子', 'नई पोस्ट', 'Nueva publicación', 'Nouvelle publication', 'منشور جديد', 'নতুন পোস্ট', 'Nova publicação', 'Новая публикация', 'نئی پوسٹ'],
  'Pratinjau': ['Preview', '预览', 'पूर्वावलोकन', 'Vista previa', 'Aperçu', 'معاينة', 'প্রিভিউ', 'Pré-visualizar', 'Предпросмотр', 'پیش منظر'],
  'Posting': ['Post', '发布', 'पोस्ट करें', 'Publicar', 'Publier', 'نشر', 'পোস্ট', 'Publicar', 'Опубликовать', 'پوسٹ کریں'],
  'Tanpa lokasi': ['No location', '无位置', 'कोई स्थान नहीं', 'Sin ubicación', 'Sans lieu', 'بدون موقع', 'কোনো অবস্থান নেই', 'Sem local', 'Без места', 'کوئی مقام نہیں'],
  'Ubah username': ['Change username', '修改用户名', 'यूज़रनेम बदलें', 'Cambiar usuario', 'Changer le pseudo', 'تغيير اسم المستخدم', 'ইউজারনেম বদলান', 'Alterar usuário', 'Сменить имя', 'یوزر نیم بدلیں'],
  'Ubah bio': ['Edit bio', '编辑简介', 'बायो बदलें', 'Editar bio', 'Modifier la bio', 'تعديل النبذة', 'বায়ো সম্পাদনা', 'Editar bio', 'Изменить био', 'بائیو تبدیل کریں'],
  'Muat ulang': ['Reload', '重新加载', 'फिर लोड करें', 'Recargar', 'Recharger', 'إعادة تحميل', 'রিলোড', 'Recarregar', 'Обновить', 'دوبارہ لوڈ کریں'],
  'Semua': ['All', '全部', 'सभी', 'Todos', 'Tous', 'الكل', 'সব', 'Todos', 'Все', 'سب'],
  'Bahasa': ['Language', '语言', 'भाषा', 'Idioma', 'Langue', 'اللغة', 'ভাষা', 'Idioma', 'Язык', 'زبان'],
};
