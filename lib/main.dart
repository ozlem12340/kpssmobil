import 'dart:async';
import 'dart:convert';
import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KPSSApp());
  unawaited(
    NotificationService.instance.init().catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      debugPrint('Bildirim servisi başlatılamadı: $error\n$stackTrace');
    }),
  );
}

class KPSSApp extends StatelessWidget {
  const KPSSApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'KPSS Takip',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B1020),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B5CF6),
          brightness: Brightness.dark,
        ),
        fontFamily: 'Roboto',
      ),
      home: const DashboardPage(),
    );
  }
}

class Subject {
  final String name;
  final String icon;
  final Color color;
  final List<String> topics;

  const Subject({
    required this.name,
    required this.icon,
    required this.color,
    required this.topics,
  });
}

/// Bir konunun çalışma / aralıklı tekrar bilgisi.
/// [last]    = son çalışma (veya son tekrar) tarihi
/// [stage]   = tamamlanan tekrar sayısı
/// [enabled] = kullanıcı bu konuyu aralıklı tekrara ekledi mi
class ReviewInfo {
  DateTime last;
  int stage;
  bool enabled;

  ReviewInfo(this.last, this.stage, [this.enabled = false]);

  Map<String, dynamic> toJson() => {
        'last': _ymd(last),
        'stage': stage,
        'enabled': enabled,
      };

  static ReviewInfo fromJson(Map<String, dynamic> json) {
    final parsed = DateTime.parse(json['last'] as String);
    return ReviewInfo(
      DateTime(parsed.year, parsed.month, parsed.day),
      ((json['stage'] as num?) ?? 0).toInt().clamp(0, 10),
      (json['enabled'] as bool?) ?? false,
    );
  }
}

/// Seçilebilir aralıklı tekrar planı.
class _ReviewPlan {
  final String name;
  final List<int> days;
  final String description;

  const _ReviewPlan(this.name, this.days, this.description);
}

const List<_ReviewPlan> _plans = [
  _ReviewPlan(
    'Standart',
    [1, 3, 7],
    'Kısa sürede pekiştirir; sınava az kaldıysa uygun.',
  ),
  _ReviewPlan(
    'Uzun vadeli ⭐',
    [1, 3, 7, 14, 30],
    'Kalıcı hafıza için önerilen plan; sınava aylar varsa en iyisi.',
  ),
  _ReviewPlan(
    'Yoğun',
    [1, 2, 4, 7, 14],
    'Sınava yakın dönem için sık tekrar.',
  ),
];
const Map<String, String> _topicSummaries = {
  // Türkçe
  'Sözcükte Anlam': 'Gerçek, mecaz, terim anlam; eş ve zıt anlam; söz öbekleri.',
  'Cümlede Anlam': 'Neden-sonuç, amaç-sonuç, koşul, öznel-nesnel yargılar.',
  'Paragraf': 'Ana düşünce, yardımcı düşünce, anlatım biçimleri, yapı.',
  'Ses Bilgisi': 'Ünlü uyumları, yumuşama, benzeşme, ses düşmesi ve türemesi.',
  'Yazım Kuralları': 'Büyük harf, de/ki/mi yazımı, birleşik sözcükler, sayılar.',
  'Noktalama İşaretleri': 'Nokta, virgül, noktalı virgül, iki nokta, kesme işareti.',
  'Sözcükte Yapı': 'Kök, yapım ve çekim ekleri; basit, türemiş, birleşik sözcük.',
  'İsimler': 'Varlık ve kavram adları, isim tamlamaları, hâl ekleri.',
  'Sıfatlar': 'İsmi niteler veya belirtir; sıfat tamlaması, adlaşmış sıfat.',
  'Zamirler': 'İsmin yerini tutar: kişi, işaret, belgisiz, soru zamiri.',
  'Zarflar': 'Fiili, sıfatı veya zarfı etkiler: durum, zaman, miktar, yön.',
  'Edat, Bağlaç ve Ünlem': 'Edat anlam ilgisi kurar, bağlaç bağlar, ünlem duygu bildirir.',
  'Fiiller': 'İş, oluş, durum; kip, kişi, çatı ve ek fiil.',
  'Fiilimsiler': 'İsim-fiil, sıfat-fiil, zarf-fiil.',
  'Cümlenin Ögeleri': 'Yüklem, özne, nesne, dolaylı tümleç, zarf tümleci.',
  'Cümle Türleri': 'Yapı, yüklemin türü ve yeri, anlam bakımından cümleler.',
  'Anlatım Bozuklukları': 'Gereksiz sözcük, çelişki, özne-yüklem uyumsuzluğu, eksik öge.',
  'Sözel Mantık': 'Verilen koşullardan tablo kurup kesin ve olası durumları bulma.',

  // Matematik
  'Temel Kavramlar': 'Sayı kümeleri, tek-çift, pozitif-negatif, asal ve ardışık sayılar.',
  'Sayı Basamakları': 'Basamak değeri, sayı çözümleme: ab = 10a + b.',
  'Bölme ve Bölünebilme': 'Bölünen = bölen × bölüm + kalan; bölünebilme kuralları.',
  'EBOB - EKOK': 'En büyük ortak bölen, en küçük ortak kat ve problemleri.',
  'Rasyonel Sayılar': 'Kesirlerde dört işlem, sıralama, ondalık gösterim.',
  'Basit Eşitsizlikler': 'Negatif sayıyla çarpınca veya bölünce yön değişir.',
  'Mutlak Değer': 'Sayının sıfıra uzaklığı; sonuç negatif olamaz.',
  'Üslü Sayılar': 'Tabanlar aynıysa çarpmada üsler toplanır, bölmede çıkarılır.',
  'Köklü Sayılar': 'Kök dışına çıkarma, dört işlem, paydayı rasyonel yapma.',
  'Çarpanlara Ayırma': 'Ortak parantez, iki kare farkı, tam kare ifadeler.',
  'Oran ve Orantı': 'Doğru ve ters orantı; içler dışlar çarpımı.',
  'Denklemler': 'Birinci dereceden denklemler ve denklem sistemleri.',
  'Problemler': 'Sayı, yaş, işçi, hız, yüzde, kâr-zarar ve karışım.',
  'Kümeler': 'Birleşim, kesişim, fark, tümleyen, Venn şeması.',
  'Fonksiyonlar': 'Tanım ve değer kümesi, bileşke ve ters fonksiyon.',
  'Permütasyon': 'Sıralamanın önemli olduğu dizilişler.',
  'Kombinasyon': 'Sıralamanın önemsiz olduğu seçimler.',
  'Olasılık': 'İstenen durum sayısı / tüm durum sayısı.',
  'İstatistik': 'Ortalama, medyan, mod, açıklık ve grafik yorumlama.',
  'Sayısal Mantık': 'Örüntü, şekil ve tablo ilişkilerini çözme.',

  // Geometri
  'Doğruda Açılar': 'Yöndeş, ters, iç ters açılar; bütünler ve tümler.',
  'Üçgenler': 'Üçgen çeşitleri, eşlik, benzerlik, kenar bağıntıları.',
  'Üçgende Açılar': 'İç açılar 180°; dış açı komşu olmayan iki iç açının toplamı.',
  'Üçgende Alan': 'Taban × yükseklik / 2; yükseklikler eşitse alanlar tabanla orantılı.',
  'Özel Üçgenler': 'Dik, ikizkenar, eşkenar; Pisagor, 30-60-90, 45-45-90.',
  'Dörtgenler': 'Kare, dikdörtgen, paralelkenar, eşkenar dörtgen, yamuk.',
  'Çokgenler': 'İç açılar toplamı (n−2)×180°; dış açılar toplamı 360°.',
  'Çember ve Daire': 'Merkez ve çevre açı, çevre 2πr, alan πr².',
  'Analitik Geometri': 'Nokta, uzaklık, orta nokta, eğim, doğru denklemi.',
  'Katı Cisimler': 'Prizma, silindir, piramit, koni, küre; alan ve hacim.',

  // Tarih
  'İslamiyet Öncesi Türk Tarihi': 'İskitler, Hunlar, Göktürkler, Uygurlar; töre ve kurultay.',
  'İlk Türk İslam Devletleri': 'Karahanlılar, Gazneliler, Büyük Selçuklular.',
  'Türkiye Tarihi': 'Anadolu beylikleri, Anadolu Selçuklu, Haçlı Seferleri.',
  'Osmanlı Devleti Kuruluş': '1299-1453: Osman Bey’den İstanbul’un fethine.',
  'Osmanlı Devleti Yükselme': '1453-1579: Fatih, Yavuz, Kanuni dönemleri.',
  'Osmanlı Devleti Duraklama': '1579-1699: isyanlar, ıslahatlar, Karlofça.',
  'Osmanlı Devleti Gerileme': '1699-1792: toprak kayıpları, Lale Devri, Yaş Antlaşması.',
  'Osmanlı Devleti Dağılma': '1792-1922: milliyetçilik, Tanzimat, Meşrutiyet.',
  'Osmanlı Kültür ve Medeniyet': 'Devlet yönetimi, ordu, toprak sistemi, eğitim, sanat.',
  '20. Yüzyılda Osmanlı': 'Trablusgarp, Balkan Savaşları, I. Dünya Savaşı.',
  'Kurtuluş Savaşı Hazırlık Dönemi': 'Samsun, Amasya, Erzurum, Sivas ve TBMM’nin açılışı.',
  'Kurtuluş Savaşı Cepheleri': 'Doğu, Güney, Batı cepheleri; İnönü, Sakarya, Büyük Taarruz.',
  'Atatürk İlke ve İnkılapları': 'Altı ilke; siyasi, hukuki, eğitim ve toplumsal inkılaplar.',
  'Atatürk Dönemi İç Politika': 'Çok partili hayat denemeleri, Şeyh Sait, Menemen.',
  'Atatürk Dönemi Dış Politika': 'Lozan, Musul, Montrö, Balkan Antantı, Sadabat, Hatay.',
  'Çağdaş Türk ve Dünya Tarihi': 'II. Dünya Savaşı, Soğuk Savaş, küreselleşme.',

  // Coğrafya
  'Türkiye’nin Coğrafi Konumu': '36-42° Kuzey, 26-45° Doğu; matematik ve özel konum.',
  'Türkiye’nin Yer Şekilleri': 'Dağlar, ovalar, platolar; iç ve dış kuvvetler.',
  'İklim ve Bitki Örtüsü': 'Akdeniz, Karadeniz, karasal iklim; maki, orman, bozkır.',
  'Türkiye’nin Akarsuları': 'Rejim, döküldüğü deniz, hidroelektrik potansiyeli.',
  'Göller ve Barajlar': 'Oluşumlarına göre göller ve başlıca barajlar.',
  'Toprak Tipleri': 'Zonal, intrazonal, azonal topraklar ve dağılışı.',
  'Nüfus ve Yerleşme': 'Nüfus yapısı, yoğunluk, kır ve kent yerleşmeleri.',
  'Göçler': 'İç ve dış göçlerin nedenleri ve sonuçları.',
  'Tarım': 'Tarımı etkileyen etmenler, ürünler ve yetiştiği yerler.',
  'Hayvancılık': 'Büyükbaş, küçükbaş, arıcılık, balıkçılık ve dağılışı.',
  'Madenler ve Enerji Kaynakları': 'Bor, krom, kömür, petrol; yenilenebilir enerji.',
  'Sanayi': 'Sanayi kolları, kuruluş yeri etmenleri, bölgesel dağılış.',
  'Ulaşım': 'Kara, demir, deniz, hava yolu; geçitler ve limanlar.',
  'Ticaret': 'İç ve dış ticaret, ihracat ve ithalat ürünleri.',
  'Turizm': 'Doğal ve kültürel değerler, turizm türleri.',
  'Bölgeler Coğrafyası': 'Yedi bölgenin doğal ve ekonomik özellikleri.',
  'Doğal Afetler': 'Deprem, heyelan, sel, çığ; risk alanları.',

  // Vatandaşlık
  'Hukukun Temel Kavramları': 'Hukuk kuralları, yaptırım, kaynaklar, hak ve ehliyet.',
  'Anayasa Hukuku': 'Anayasa tarihi, 1982 Anayasası ve temel ilkeler.',
  'Temel Hak ve Özgürlükler': 'Kişi, sosyal-ekonomik ve siyasi haklar; sınırlanması.',
  'Yasama': 'TBMM: 600 milletvekili, 5 yıl; kanun yapma ve denetim.',
  'Yürütme': 'Cumhurbaşkanı: seçimi, görevleri, kararnameler.',
  'Yargı': 'Yüksek mahkemeler, HSK, yargı bağımsızlığı.',
  'İdare Hukuku': 'İdarenin yapısı, işlemleri, kamu görevlileri, denetim.',
  'Merkezi Yönetim': 'Başkent teşkilatı ve taşra: il, ilçe, vali, kaymakam.',
  'Yerel Yönetimler': 'İl özel idaresi, belediye, köy.',
  'Uluslararası Kuruluşlar': 'BM, NATO, AB ve diğer örgütler; amaç ve üyelik.',

  // Güncel Bilgiler
  'Türkiye’de Güncel Gelişmeler': 'Yılın siyasi, ekonomik ve toplumsal olayları.',
  'Dünyada Güncel Gelişmeler': 'Zirveler, seçimler, küresel olaylar.',
  'Bilim ve Teknoloji': 'Uzay, savunma sanayisi, yeni buluşlar.',
  'Kültür ve Sanat': 'UNESCO listeleri, festivaller, sanat olayları.',
  'Spor': 'Büyük turnuvalar, şampiyonlar, sporcu başarıları.',
  'Önemli Ödüller': 'Nobel ve diğer ulusal, uluslararası ödüller.',
  'Önemli Kişiler ve Eserler': 'Yazar, sanatçı, bilim insanı ve eserleri.',
};
String _ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// Bugün tekrar edilmesi gereken bir konu.
class _DueItem {
  final Subject subject;
  final String topic;
  final String key;
  final ReviewInfo info;
  final int daysLate; // 0 = bugün, >0 = gecikmiş

  const _DueItem({
    required this.subject,
    required this.topic,
    required this.key,
    required this.info,
    required this.daysLate,
  });
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late SharedPreferences prefs;
  bool isLoading = true;

  final List<Subject> subjects = [
    Subject(
      name: 'Türkçe',
      icon: '📚',
      color: const Color(0xFF38BDF8),
      topics: [
        'Sözcükte Anlam',
        'Cümlede Anlam',
        'Paragraf',
        'Ses Bilgisi',
        'Yazım Kuralları',
        'Noktalama İşaretleri',
        'Sözcükte Yapı',
        'İsimler',
        'Sıfatlar',
        'Zamirler',
        'Zarflar',
        'Edat, Bağlaç ve Ünlem',
        'Fiiller',
        'Fiilimsiler',
        'Cümlenin Ögeleri',
        'Cümle Türleri',
        'Anlatım Bozuklukları',
        'Sözel Mantık',
      ],
    ),
    Subject(
      name: 'Matematik',
      icon: '📐',
      color: const Color(0xFFA78BFA),
      topics: [
        'Temel Kavramlar',
        'Sayı Basamakları',
        'Bölme ve Bölünebilme',
        'EBOB - EKOK',
        'Rasyonel Sayılar',
        'Basit Eşitsizlikler',
        'Mutlak Değer',
        'Üslü Sayılar',
        'Köklü Sayılar',
        'Çarpanlara Ayırma',
        'Oran ve Orantı',
        'Denklemler',
        'Problemler',
        'Kümeler',
        'Fonksiyonlar',
        'Permütasyon',
        'Kombinasyon',
        'Olasılık',
        'İstatistik',
        'Sayısal Mantık',
      ],
    ),
    Subject(
      name: 'Geometri',
      icon: '📏',
      color: const Color(0xFF34D399),
      topics: [
        'Doğruda Açılar',
        'Üçgenler',
        'Üçgende Açılar',
        'Üçgende Alan',
        'Özel Üçgenler',
        'Dörtgenler',
        'Çokgenler',
        'Çember ve Daire',
        'Analitik Geometri',
        'Katı Cisimler',
      ],
    ),
    Subject(
      name: 'Tarih',
      icon: '🏛️',
      color: const Color(0xFFFBBF24),
      topics: [
        'İslamiyet Öncesi Türk Tarihi',
        'İlk Türk İslam Devletleri',
        'Türkiye Tarihi',
        'Osmanlı Devleti Kuruluş',
        'Osmanlı Devleti Yükselme',
        'Osmanlı Devleti Duraklama',
        'Osmanlı Devleti Gerileme',
        'Osmanlı Devleti Dağılma',
        'Osmanlı Kültür ve Medeniyet',
        '20. Yüzyılda Osmanlı',
        'Kurtuluş Savaşı Hazırlık Dönemi',
        'Kurtuluş Savaşı Cepheleri',
        'Atatürk İlke ve İnkılapları',
        'Atatürk Dönemi İç Politika',
        'Atatürk Dönemi Dış Politika',
        'Çağdaş Türk ve Dünya Tarihi',
      ],
    ),
    Subject(
      name: 'Coğrafya',
      icon: '🌍',
      color: const Color(0xFF2DD4BF),
      topics: [
        'Türkiye’nin Coğrafi Konumu',
        'Türkiye’nin Yer Şekilleri',
        'İklim ve Bitki Örtüsü',
        'Türkiye’nin Akarsuları',
        'Göller ve Barajlar',
        'Toprak Tipleri',
        'Nüfus ve Yerleşme',
        'Göçler',
        'Tarım',
        'Hayvancılık',
        'Madenler ve Enerji Kaynakları',
        'Sanayi',
        'Ulaşım',
        'Ticaret',
        'Turizm',
        'Bölgeler Coğrafyası',
        'Doğal Afetler',
      ],
    ),
    Subject(
      name: 'Vatandaşlık',
      icon: '⚖️',
      color: const Color(0xFFFB7185),
      topics: [
        'Hukukun Temel Kavramları',
        'Anayasa Hukuku',
        'Temel Hak ve Özgürlükler',
        'Yasama',
        'Yürütme',
        'Yargı',
        'İdare Hukuku',
        'Merkezi Yönetim',
        'Yerel Yönetimler',
        'Uluslararası Kuruluşlar',
      ],
    ),
    Subject(
      name: 'Güncel Bilgiler',
      icon: '📰',
      color: const Color(0xFFF472B6),
      topics: [
        'Türkiye’de Güncel Gelişmeler',
        'Dünyada Güncel Gelişmeler',
        'Uluslararası Kuruluşlar',
        'Bilim ve Teknoloji',
        'Kültür ve Sanat',
        'Spor',
        'Önemli Ödüller',
        'Önemli Kişiler ve Eserler',
      ],
    ),
  ];

  final Map<String, bool> completed = {};

  // KRONOMETRE DEĞİŞKENLERİ
  int _baseElapsedSeconds = 0;
  DateTime? _sessionStartedAt;
  bool _stopwatchRunning = false;
  Timer? _stopwatchTimer;

  // İSTATİSTİK DEĞİŞKENLERİ
  // Anahtar: 'yyyy-MM-dd', değer: o gün çalışılan saniye
  Map<String, int> _dailySeconds = {};
  // 0 = bu hafta, -1 = geçen hafta, ...
  int _weekOffset = 0;

  // ARALIKLI TEKRAR DEĞİŞKENLERİ
  // Anahtar: '${ders}_$konu'
  final Map<String, ReviewInfo> _reviews = {};
  // Seçili tekrar planı (_plans içindeki sıra). Varsayılan: Uzun vadeli
  int _planIndex = 1;
  List<int> get _intervals => _plans[_planIndex].days;
  static const int _maxVisibleReviews = 5;
  bool _showAllReviews = false;

  static const List<String> _weekdayShort = [
    'Pzt',
    'Sal',
    'Çar',
    'Per',
    'Cum',
    'Cmt',
    'Paz',
  ];

  static const List<String> _monthShort = [
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ];

  // HATIRLATMA DEĞİŞKENLERİ
  bool _reminderEnabled = false;
  TimeOfDay _reminderTime = const TimeOfDay(hour: 20, minute: 0);

  int get _currentElapsedSeconds {
    if (!_stopwatchRunning || _sessionStartedAt == null) {
      return _baseElapsedSeconds;
    }

    return _baseElapsedSeconds +
        DateTime.now().difference(_sessionStartedAt!).inSeconds;
  }

  String _formatDuration(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    return '${hours.toString().padLeft(2, '0')}:'
        '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  // ---------------- İSTATİSTİK YARDIMCILARI ----------------

  String _dayKey(DateTime d) => _ymd(d);

  /// Bir oturumu gece yarısı sınırlarına göre günlere böler.
  Map<String, int> _splitSession(DateTime start, DateTime end) {
    final result = <String, int>{};
    var cursor = start;

    while (cursor.isBefore(end)) {
      final nextMidnight = DateTime(cursor.year, cursor.month, cursor.day + 1);
      final segmentEnd = nextMidnight.isBefore(end) ? nextMidnight : end;
      final secs = segmentEnd.difference(cursor).inSeconds;

      if (secs > 0) {
        final key = _dayKey(cursor);
        result[key] = (result[key] ?? 0) + secs;
      }
      cursor = segmentEnd;
    }

    return result;
  }

  /// Çalışmakta olan oturumun (henüz kaydedilmemiş) günlere dağılımı.
  Map<String, int> _liveSessionSplit() {
    if (!_stopwatchRunning || _sessionStartedAt == null) return const {};
    return _splitSession(_sessionStartedAt!, DateTime.now());
  }

  int _secondsForDay(DateTime day, Map<String, int> live) {
    final key = _dayKey(day);
    return (_dailySeconds[key] ?? 0) + (live[key] ?? 0);
  }

  Future<void> _saveDailyStats() async {
    // Yaklaşık 1 yıldan eski kayıtları temizle
    final limit = DateTime.now().subtract(const Duration(days: 400));
    final limitKey = _dayKey(limit);
    _dailySeconds.removeWhere((key, _) => key.compareTo(limitKey) < 0);

    await prefs.setString('daily_seconds', jsonEncode(_dailySeconds));
  }

  /// Çalışan oturumu günlük istatistiklere işler (duraklat / sıfırla'da çağrılır).
  Future<void> _commitSessionToStats() async {
    if (!_stopwatchRunning || _sessionStartedAt == null) return;

    final split = _splitSession(_sessionStartedAt!, DateTime.now());
    if (split.isEmpty) return;

    split.forEach((key, secs) {
      _dailySeconds[key] = (_dailySeconds[key] ?? 0) + secs;
    });

    await _saveDailyStats();
  }

  /// Seçili haftanın pazartesi günü.
  DateTime get _selectedWeekStart {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    return DateTime(monday.year, monday.month, monday.day + _weekOffset * 7);
  }

  String _formatShort(int seconds) {
    if (seconds <= 0) return '0 dk';
    if (seconds < 60) return '$seconds sn';

    final h = seconds ~/ 3600;
    final m = (seconds % 3600) ~/ 60;

    if (h == 0) return '$m dk';
    if (m == 0) return '$h sa';
    return '$h sa $m dk';
  }

  /// Grafik üstü için çok kısa biçim.
  String _formatCompact(int seconds) {
    if (seconds <= 0) return '';
    if (seconds >= 3600) {
      return '${(seconds / 3600).toStringAsFixed(1)}sa';
    }
    final m = seconds ~/ 60;
    return m == 0 ? '<1dk' : '${m}dk';
  }

  /// Bugünden geriye doğru, çalışma yapılan ardışık gün sayısı.
  int _currentStreak(Map<String, int> live) {
    final now = DateTime.now();
    var streak = 0;

    for (var i = 0; i < 365; i++) {
      final day = DateTime(now.year, now.month, now.day - i);
      final secs = _secondsForDay(day, live);

      if (secs > 0) {
        streak++;
      } else if (i == 0) {
        // Bugün henüz çalışılmadıysa seriyi bozma, dünden say.
        continue;
      } else {
        break;
      }
    }

    return streak;
  }

  // ---------------- ARALIKLI TEKRAR YARDIMCILARI ----------------

  DateTime get _today {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// İki takvim günü arasındaki fark (b - a), saat dilimi/yaz saati güvenli.
  int _daysBetween(DateTime a, DateTime b) {
    return DateTime.utc(b.year, b.month, b.day)
        .difference(DateTime.utc(a.year, a.month, a.day))
        .inDays;
  }

  /// Sonraki tekrar tarihi. Tüm tekrarlar bittiyse null.
  DateTime? _dueDate(ReviewInfo info) {
    if (info.stage >= _intervals.length) return null;
    final l = info.last;
    return DateTime(l.year, l.month, l.day + _intervals[info.stage]);
  }

  String _formatDate(DateTime d) => '${d.day} ${_monthShort[d.month - 1]}';

  /// Bugüne göre göreli gün metni. diff = hedef - bugün.
  String _relativeDay(int diff) {
    if (diff == 0) return 'bugün';
    if (diff == 1) return 'yarın';
    if (diff == -1) return 'dün';
    if (diff < 0) return '${-diff} gün gecikti';
    return '$diff gün sonra';
  }

  /// Bugün (ve gecikmiş) tekrar edilecek konular; en çok geciken başta.
  List<_DueItem> _dueItems() {
    final today = _today;
    final items = <_DueItem>[];

    for (final subject in subjects) {
      for (final topic in subject.topics) {
        final key = '${subject.name}_$topic';
        if (!(completed[key] ?? false)) continue;

        final info = _reviews[key];
        if (info == null || !info.enabled) continue;

        final due = _dueDate(info);
        if (due == null) continue;

        final diff = _daysBetween(due, today); // >0 ise gecikmiş
        if (diff >= 0) {
          items.add(
            _DueItem(
              subject: subject,
              topic: topic,
              key: key,
              info: info,
              daysLate: diff,
            ),
          );
        }
      }
    }

    items.sort((a, b) => b.daysLate.compareTo(a.daysLate));
    return items;
  }

  int _dueCountForSubject(Subject subject) {
    final today = _today;
    var count = 0;

    for (final topic in subject.topics) {
      final key = '${subject.name}_$topic';
      if (!(completed[key] ?? false)) continue;
      final info = _reviews[key];
      if (info == null || !info.enabled) continue;
      final due = _dueDate(info);
      if (due == null) continue;
      if (_daysBetween(due, today) >= 0) count++;
    }

    return count;
  }

  int _tomorrowCount() {
    final today = _today;
    var count = 0;

    for (final info in _reviews.entries) {
      if (!(completed[info.key] ?? false)) continue;
      if (!info.value.enabled) continue;
      final due = _dueDate(info.value);
      if (due == null) continue;
      if (_daysBetween(today, due) == 1) count++;
    }

    return count;
  }

  Future<void> _saveReviews() async {
    final map = _reviews.map((k, v) => MapEntry(k, v.toJson()));
    await prefs.setString('topic_reviews', jsonEncode(map));
  }

  /// Bir tekrarı tamamla: son çalışma = bugün, aşama +1.
  Future<void> _completeReview(String key) async {
    final info = _reviews[key];
    if (info == null) return;

    setState(() {
      info.last = _today;
      info.stage = info.stage < _intervals.length
          ? info.stage + 1
          : _intervals.length;
    });

    await _saveReviews();

    final due = _dueDate(info);
    if (due == null) {
      _snack('Harika! Bu konunun tüm tekrarları tamamlandı 🎉');
    } else {
      _snack(
        'Kaydedildi. Sonraki tekrar: ${_formatDate(due)} '
        '(${_relativeDay(_daysBetween(_today, due))})',
      );
    }
  }

  /// Aralıklı tekrara eklenmiş (ve tamamlanmış) konu sayısı.
  int _enabledCount() => _reviews.entries
      .where((e) => (completed[e.key] ?? false) && e.value.enabled)
      .length;

  /// Tamamlanmış ama henüz tekrara eklenmemiş konu sayısı.
  int _pendingRepeatCount(Subject subject) {
    var n = 0;
    for (final topic in subject.topics) {
      final key = '${subject.name}_$topic';
      final info = _reviews[key];
      if ((completed[key] ?? false) && info != null && !info.enabled) n++;
    }
    return n;
  }

  /// Bir konuyu aralıklı tekrara ekle / çıkar.
  Future<void> _setRepeat(String key, bool value) async {
    final info = _reviews[key];
    if (info == null) return;

    setState(() {
      info.enabled = value;
      if (value) info.stage = 0;
    });
    await _saveReviews();

    if (!value) {
      _snack('Aralıklı tekrardan çıkarıldı.');
      return;
    }

    final due = _dueDate(info);
    if (due != null) {
      final diff = _daysBetween(_today, due);
      _snack(
        'Aralıklı tekrara eklendi. İlk tekrar: ${_relativeDay(diff)} '
        '(${_formatDate(due)})',
      );
    }
  }

  /// Dersteki tamamlanmış tüm konuları aralıklı tekrara ekle.
  Future<void> _addCompletedToRepeat(Subject subject) async {
    var added = 0;

    setState(() {
      for (final topic in subject.topics) {
        final key = '${subject.name}_$topic';
        final info = _reviews[key];
        if ((completed[key] ?? false) && info != null && !info.enabled) {
          info.enabled = true;
          info.stage = 0;
          added++;
        }
      }
    });

    if (added == 0) return;
    await _saveReviews();
    _snack('$added konu aralıklı tekrara eklendi.');
  }

  /// Tekrar planını değiştir.
  Future<void> _changePlan(int index) async {
    if (index == _planIndex) return;
    setState(() => _planIndex = index);
    await prefs.setInt('review_plan', index);
  }

  /// Son çalışma tarihini elle değiştir.
  Future<void> _pickLastStudyDate(String key) async {
    final info = _reviews[key];
    if (info == null) return;

    final today = _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: info.last.isAfter(today) ? today : info.last,
      firstDate: DateTime(today.year, today.month, today.day - 400),
      lastDate: today,
      helpText: 'Son çalışma tarihi',
    );
    if (picked == null || !mounted) return;

    setState(() {
      info.last = DateTime(picked.year, picked.month, picked.day);
    });
    await _saveReviews();
  }

  @override
  void initState() {
    super.initState();
    loadProgress();
  }

  Future<void> loadProgress() async {
    prefs = await SharedPreferences.getInstance();

    _planIndex = (prefs.getInt('review_plan') ?? 1).clamp(0, _plans.length - 1);

    for (final subject in subjects) {
      for (final topic in subject.topics) {
        final key = '${subject.name}_$topic';
        completed[key] = prefs.getBool(key) ?? false;
      }
    }

    // KAYITLI GÜNLÜK İSTATİSTİKLERİ YÜKLE
    try {
      final raw = prefs.getString('daily_seconds');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        _dailySeconds = decoded.map(
          (key, value) => MapEntry(key, (value as num).toInt()),
        );
      }
    } catch (e) {
      debugPrint('İstatistikler yüklenemedi: $e');
      _dailySeconds = {};
    }

    // KAYITLI TEKRAR BİLGİLERİNİ YÜKLE
    try {
      final raw = prefs.getString('topic_reviews');
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        decoded.forEach((key, value) {
          try {
            _reviews[key] =
                ReviewInfo.fromJson(Map<String, dynamic>.from(value as Map));
          } catch (_) {
            // Bozuk kaydı atla
          }
        });
      }
    } catch (e) {
      debugPrint('Tekrar bilgileri yüklenemedi: $e');
      _reviews.clear();
    }

    // GEÇİŞ: eski sürümde tamamlanmış ama tekrar kaydı olmayan konular
    // bugün çalışılmış gibi başlatılır (tarihi sonradan düzenleyebilirsin).
    var migrated = false;
    completed.forEach((key, isDone) {
      if (isDone && !_reviews.containsKey(key)) {
        _reviews[key] = ReviewInfo(_today, 0);
        migrated = true;
      }
    });
    // Tamamlanmamış konuların artık tekrar kaydını temizle
    final stale = _reviews.keys.where((k) => !(completed[k] ?? false)).toList();
    for (final k in stale) {
      _reviews.remove(k);
      migrated = true;
    }
    if (migrated) await _saveReviews();

    // KAYITLI KRONOMETRE BİLGİLERİNİ YÜKLE
    _baseElapsedSeconds = prefs.getInt('stopwatch_elapsed_seconds') ?? 0;

    _stopwatchRunning = prefs.getBool('stopwatch_running') ?? false;

    final savedStartMillis = prefs.getInt('stopwatch_start_millis');

    if (_stopwatchRunning && savedStartMillis != null) {
      _sessionStartedAt =
          DateTime.fromMillisecondsSinceEpoch(savedStartMillis);

      _stopwatchTimer = Timer.periodic(
        const Duration(seconds: 1),
        (_) {
          if (mounted) {
            setState(() {});
          }
        },
      );
    } else {
      _stopwatchRunning = false;
      _sessionStartedAt = null;
    }

    if (mounted) {
      setState(() => isLoading = false);
    }

    unawaited(_loadReminder());
  }

  Future<void> _loadReminder() async {
    try {
      await NotificationService.instance.restoreOnStart();
      final r = await NotificationService.instance.loadPrefs();
      _reminderEnabled = r.enabled;
      _reminderTime = r.time;
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Hatırlatma yüklenemedi: $e');
    }
  }

  Future<void> toggleTopic(String subject, String topic) async {
    final key = '${subject}_$topic';
    final newValue = !(completed[key] ?? false);

    setState(() {
      completed[key] = newValue;
      if (newValue) {
        // İlk çalışma: son çalışma = bugün (tekrar için ayrıca seçilmeli)
        _reviews[key] = ReviewInfo(_today, 0);
      } else {
        _reviews.remove(key);
      }
    });

    await prefs.setBool(key, newValue);
    await _saveReviews();
  }

  // KRONOMETREYİ BAŞLAT / DEVAM ETTİR
  Future<void> startStopwatch() async {
    if (_stopwatchRunning) return;

    _sessionStartedAt = DateTime.now();
    _stopwatchRunning = true;

    await prefs.setBool('stopwatch_running', true);
    await prefs.setInt(
      'stopwatch_start_millis',
      _sessionStartedAt!.millisecondsSinceEpoch,
    );

    _stopwatchTimer?.cancel();

    _stopwatchTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (mounted) {
          setState(() {});
        }
      },
    );

    if (mounted) setState(() {});
  }

  // KRONOMETREYİ DURAKLAT
  Future<void> pauseStopwatch() async {
    if (!_stopwatchRunning) return;

    // Oturumu günlük istatistiklere işle (durumu değiştirmeden önce)
    await _commitSessionToStats();

    _baseElapsedSeconds = _currentElapsedSeconds;
    _stopwatchRunning = false;
    _sessionStartedAt = null;

    _stopwatchTimer?.cancel();

    await prefs.setInt(
      'stopwatch_elapsed_seconds',
      _baseElapsedSeconds,
    );
    await prefs.setBool('stopwatch_running', false);
    await prefs.remove('stopwatch_start_millis');

    if (mounted) setState(() {});
  }

  // KRONOMETREYİ SIFIRLA
  Future<void> resetStopwatch() async {
    // Çalışıyorsa, o ana kadarki süre istatistiklerde kalsın
    await _commitSessionToStats();

    _stopwatchTimer?.cancel();

    _baseElapsedSeconds = 0;
    _sessionStartedAt = null;
    _stopwatchRunning = false;

    await prefs.setInt('stopwatch_elapsed_seconds', 0);
    await prefs.setBool('stopwatch_running', false);
    await prefs.remove('stopwatch_start_millis');

    if (mounted) setState(() {});
  }

  // ---------------- HATIRLATMA ----------------

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _showPermissionDialog() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bildirim izni gerekli'),
        content: const Text(
          'Hatırlatma gönderebilmemiz için bildirim iznini açman gerekiyor.\n\n'
          'Ayarlar > Bildirimler bölümünden KPSS Takip için bildirimleri aç.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              NotificationService.instance.openSettings();
            },
            child: const Text('Ayarları Aç'),
          ),
        ],
      ),
    );
  }

  /// İzin akışı + zamanlama. Başarılıysa true.
  Future<bool> _ensurePermissionAndSchedule(TimeOfDay time) async {
    final svc = NotificationService.instance;

    var granted = await svc.hasPermission();
    if (!granted) {
      if (await svc.isPermanentlyDenied()) {
        await _showPermissionDialog();
        return false;
      }
      granted = await svc.requestPermission();
      if (!granted) {
        await _showPermissionDialog();
        return false;
      }
    }

    final ok = await svc.scheduleDaily(time);
    if (!ok) _snack('Hatırlatma kurulamadı. Lütfen tekrar dene.');
    return ok;
  }

  Future<void> _toggleReminder(bool value) async {
    if (value) {
      final ok = await _ensurePermissionAndSchedule(_reminderTime);
      if (!mounted) return;
      setState(() => _reminderEnabled = ok);
      if (ok) {
        _snack(
          'Her gün ${_reminderTime.format(context)} için hatırlatma kuruldu.',
        );
      }
    } else {
      await NotificationService.instance.cancelReminder();
      if (!mounted) return;
      setState(() => _reminderEnabled = false);
      _snack('Hatırlatma kapatıldı.');
    }
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
      helpText: 'Hatırlatma saati',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;

    setState(() => _reminderTime = picked);

    if (_reminderEnabled) {
      final ok = await _ensurePermissionAndSchedule(picked);
      if (!mounted) return;
      setState(() => _reminderEnabled = ok);
      if (ok) {
        _snack('Hatırlatma ${picked.format(context)} olarak güncellendi.');
      }
    } else {
      // Sadece saati kaydet; hatırlatma açılınca kullanılacak
      await prefs.setInt('reminder_hour', picked.hour);
      await prefs.setInt('reminder_minute', picked.minute);
    }
  }

  /// Sağ üstteki zil ikonuna basınca açılan hatırlatma ayarları.
  Future<void> _showReminderSettings() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF151D32),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            const amber = Color(0xFFFBBF24);
            final timeText =
                '${_reminderTime.hour.toString().padLeft(2, '0')}:'
                '${_reminderTime.minute.toString().padLeft(2, '0')}';

            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 14, 22, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Container(
                          width: 43,
                          height: 43,
                          decoration: BoxDecoration(
                            color: amber.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.notifications_active_rounded,
                            color: amber,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Bildirim Ayarları',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Günlük çalışma hatırlatması',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white54,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C2740),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: amber.withOpacity(0.2)),
                      ),
                      child: SwitchListTile(
                        value: _reminderEnabled,
                        onChanged: (v) async {
                          await _toggleReminder(v);
                          if (ctx.mounted) setSheet(() {});
                        },
                        title: const Text(
                          'Günlük hatırlatma',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          _reminderEnabled
                              ? 'Her gün $timeText bildirim gelir'
                              : 'Kapalı',
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.white54,
                          ),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C2740),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white10),
                      ),
                      child: ListTile(
                        onTap: () async {
                          await _pickReminderTime();
                          if (ctx.mounted) setSheet(() {});
                        },
                        leading: const Icon(
                          Icons.access_time_rounded,
                          color: amber,
                        ),
                        title: const Text(
                          'Hatırlatma saati',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              timeText,
                              style: const TextStyle(
                                color: amber,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.edit_rounded,
                              size: 16,
                              color: amber,
                            ),
                          ],
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Saati değiştirdiğinde hatırlatma açıksa yeni saate göre otomatik güncellenir.',
                      style: TextStyle(fontSize: 11, color: Colors.white38),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _stopwatchTimer?.cancel();
    super.dispose();
  }

  int get totalTopics =>
      subjects.fold(0, (sum, subject) => sum + subject.topics.length);

  int get completedTopics => completed.values.where((value) => value).length;

  double get overallProgress =>
      totalTopics == 0 ? 0 : completedTopics / totalTopics;

  int subjectCompleted(Subject subject) {
    return subject.topics
        .where((topic) => completed['${subject.name}_$topic'] ?? false)
        .length;
  }

  double subjectProgress(Subject subject) {
    return subjectCompleted(subject) / subject.topics.length;
  }

  String percentage(double value) => '${(value * 100).round()}%';

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF11182B),
        title: const Row(
          children: [
            Icon(Icons.school_rounded, color: Color(0xFFA78BFA)),
            SizedBox(width: 10),
            Text(
              'KPSS TAKİP',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Bildirim ayarları',
            icon: Icon(
              _reminderEnabled
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_none_rounded,
              color: _reminderEnabled
                  ? const Color(0xFFFBBF24)
                  : Colors.white70,
            ),
            onPressed: _showReminderSettings,
          ),
          IconButton(
            tooltip: 'Bilgi',
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              showAboutDialog(
                context: context,
                applicationName: 'KPSS Takip',
                applicationVersion: '1.3.0',
                applicationLegalese: 'Kişisel çalışma takip uygulaması.',
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // Karşılama alanı
         const ExamCountdownCard(),
const SizedBox(height: 16),

          // Genel ilerleme kartı
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF6545C5),
                  Color(0xFF34256D),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.deepPurple.withOpacity(0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'GENEL ÇALIŞMA İLERLEMEN',
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.bold,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      percentage(overallProgress),
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.trending_up,
                      size: 36,
                      color: Colors.white70,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: overallProgress,
                    minHeight: 10,
                    backgroundColor: Colors.white24,
                    color: const Color(0xFF86EFAC),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _statItem(
                      Icons.check_circle_outline,
                      '$completedTopics',
                      'Tamamlanan',
                    ),
                    const Spacer(),
                    _statItem(
                      Icons.menu_book,
                      '${totalTopics - completedTopics}',
                      'Kalan konu',
                    ),
                    const Spacer(),
                    _statItem(
                      Icons.library_books,
                      '$totalTopics',
                      'Toplam konu',
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // BUGÜN TEKRAR EDİLECEKLER
          _buildReviewCard(),

          const SizedBox(height: 16),

          // ÇALIŞMA KRONOMETRESİ
          _buildStopwatchCard(),

          const SizedBox(height: 16),

          // GÜNLÜK VE HAFTALIK İSTATİSTİKLER
          _buildStatsCard(),

          const SizedBox(height: 28),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Derslerim',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${subjects.length} Ders',
                style: TextStyle(color: Colors.grey.shade400),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // PROFESYONEL DERS KARTLARI
          ...subjects.map((subject) {
            final done = subjectCompleted(subject);
            final progress = subjectProgress(subject);
            final remaining = subject.topics.length - done;
            final isCompleted = progress == 1;
            final dueCount = _dueCountForSubject(subject);

            return Container(
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF151D32),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: subject.color.withOpacity(0.25),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: subject.color.withOpacity(0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 7),
                  ),
                ],
              ),
              child: Theme(
                data: Theme.of(context).copyWith(
                  dividerColor: Colors.transparent,
                ),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(
                    18,
                    0,
                    18,
                    18,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  collapsedShape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  leading: Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: subject.color.withOpacity(0.13),
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(
                        color: subject.color.withOpacity(0.25),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        subject.icon,
                        style: const TextStyle(fontSize: 26),
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: Text(
                          subject.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      if (dueCount > 0)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFFFB923C).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.event_repeat_rounded,
                                color: Color(0xFFFB923C),
                                size: 13,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$dueCount tekrar',
                                style: const TextStyle(
                                  color: Color(0xFFFB923C),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (isCompleted)
                        Container(
                          margin: const EdgeInsets.only(left: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF34D399).withOpacity(0.13),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.verified_rounded,
                                color: Color(0xFF34D399),
                                size: 14,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'Bitti',
                                style: TextStyle(
                                  color: Color(0xFF34D399),
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '$done / ${subject.topics.length} konu tamamlandı',
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontSize: 11,
                              ),
                            ),
                            Text(
                              percentage(progress),
                              style: TextStyle(
                                color: subject.color,
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 9),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 7,
                            backgroundColor: Colors.white10,
                            color: subject.color,
                          ),
                        ),
                      ],
                    ),
                  ),
                  children: [
                    const Divider(color: Colors.white12),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'KONU LİSTESİ',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                        Text(
                          '$remaining konu kaldı',
                          style: TextStyle(
                            color: subject.color,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    if (_pendingRepeatCount(subject) > 0)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => _addCompletedToRepeat(subject),
                          icon: const Icon(Icons.repeat_rounded, size: 16),
                          label: Text(
                            'Tamamlananları tekrara ekle '
                            '(${_pendingRepeatCount(subject)})',
                            style: const TextStyle(fontSize: 11),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFFB923C),
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    ...subject.topics.asMap().entries.map((entry) {
                      return _buildTopicRow(subject, entry.key, entry.value);
                    }),
                    if (isCompleted)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(top: 8),
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          color: const Color(0xFF34D399).withOpacity(0.10),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                            color: const Color(0xFF34D399).withOpacity(0.25),
                          ),
                        ),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.emoji_events_rounded,
                              color: Color(0xFF34D399),
                              size: 21,
                            ),
                            SizedBox(width: 9),
                            Text(
                              'Tebrikler! Bu dersi tamamladın.',
                              style: TextStyle(
                                color: Color(0xFF34D399),
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 20),
          Center(
            child: Text(
              'Her gün biraz daha ileri! 💜',
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // KONU SATIRI (onay kutusu + son çalışma / sonraki tekrar bilgisi)
  Widget _buildTopicRow(Subject subject, int index, String topic) {
    final key = '${subject.name}_$topic';
    final isDone = completed[key] ?? false;
    final info = isDone ? _reviews[key] : null;
    const orange = Color(0xFFFB923C);

    String? subtitleText;
    Color subtitleColor = Colors.white38;
    var needsReview = false;

    if (info != null) {
      final due = _dueDate(info);
      final last = 'Son çalışma: ${_formatDate(info.last)}';

      if (!info.enabled) {
        subtitleText = last;
      } else if (due == null) {
        subtitleText = '$last · Tekrarlar tamam ✓';
        subtitleColor = const Color(0xFF34D399);
      } else {
        final diff = _daysBetween(_today, due); // <=0 ise tekrar zamanı
        needsReview = diff <= 0;
        subtitleText =
            '$last · ${info.stage + 1}. tekrar: ${_relativeDay(diff)}';
        if (needsReview) subtitleColor = orange;
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: isDone
            ? subject.color.withOpacity(0.07)
            : const Color(0xFF1C2740),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: needsReview
              ? orange.withOpacity(0.35)
              : isDone
                  ? subject.color.withOpacity(0.22)
                  : Colors.white.withOpacity(0.04),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          children: [
            Checkbox(
              value: isDone,
              onChanged: (_) => toggleTopic(subject.name, topic),
              activeColor: subject.color,
              checkColor: const Color(0xFF0B1020),
              visualDensity: VisualDensity.compact,
            ),
            Text(
              '${index + 1}'.padLeft(2, '0'),
              style: TextStyle(
                color: isDone ? subject.color : Colors.grey.shade600,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => toggleTopic(subject.name, topic),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        topic,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color:
                              isDone ? Colors.grey.shade500 : Colors.white,
                          decoration: isDone
                              ? TextDecoration.lineThrough
                              : TextDecoration.none,
                        ),
                      ),
                      if (_topicSummaries[topic] != null) ...[
  const SizedBox(height: 3),
  Text(
    _topicSummaries[topic]!,
    style: const TextStyle(
      fontSize: 11,
      height: 1.3,
      color: Colors.white60,
    ),
  ),
],
                      if (subtitleText != null) ...[
                        const SizedBox(height: 3),
                        InkWell(
                          onTap: () => _pickLastStudyDate(key),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    subtitleText,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: subtitleColor,
                                      fontWeight: needsReview
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.edit_calendar_rounded,
                                  size: 11,
                                  color: subtitleColor,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (info != null)
              IconButton(
                tooltip: info.enabled
                    ? 'Aralıklı tekrardan çıkar'
                    : 'Aralıklı tekrara ekle',
                visualDensity: VisualDensity.compact,
                iconSize: 20,
                color: info.enabled ? orange : Colors.white38,
                onPressed: () => _setRepeat(key, !info.enabled),
                icon: Icon(
                  info.enabled
                      ? Icons.repeat_on_rounded
                      : Icons.repeat_rounded,
                ),
              ),
            if (needsReview)
              IconButton(
                tooltip: 'Tekrar ettim',
                visualDensity: VisualDensity.compact,
                iconSize: 22,
                color: orange,
                onPressed: () => _completeReview(key),
                icon: const Icon(Icons.task_alt_rounded),
              ),
          ],
        ),
      ),
    );
  }

  // BUGÜN TEKRAR EDİLECEKLER KARTI
  Widget _buildReviewCard() {
    const accent = Color(0xFFFB923C);

    final due = _dueItems();
    final tomorrow = _tomorrowCount();
    final enabledCount = _enabledCount();
    final visible = _showAllReviews || due.length <= _maxVisibleReviews
        ? due
        : due.sublist(0, _maxVisibleReviews);

    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        color: const Color(0xFF151D32),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.event_repeat_rounded,
                  color: accent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Bugün Tekrar Edilecekler',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Seçtiğin konular · ${_intervals.join(' · ')}. günlerde',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.white54,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: due.isEmpty
                      ? Colors.white.withOpacity(0.06)
                      : accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${due.length}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: due.isEmpty ? Colors.grey : accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: List.generate(_plans.length, (i) {
              final selected = i == _planIndex;
              return ChoiceChip(
                label: Text(
                  _plans[i].name,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: selected ? accent : Colors.white70,
                  ),
                ),
                selected: selected,
                showCheckmark: false,
                onSelected: (_) => _changePlan(i),
                selectedColor: accent.withOpacity(0.18),
                backgroundColor: Colors.white.withOpacity(0.04),
                side: BorderSide(
                  color: selected ? accent : Colors.white12,
                ),
                visualDensity: VisualDensity.compact,
              );
            }),
          ),
          const SizedBox(height: 8),
          Text(
            '${_plans[_planIndex].days.join(' · ')} gün — '
            '${_plans[_planIndex].description}',
            style: const TextStyle(fontSize: 10, color: Colors.white54),
          ),
          const SizedBox(height: 14),
          if (due.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF34D399).withOpacity(0.08),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: const Color(0xFF34D399).withOpacity(0.2),
                ),
              ),
              child: Text(
                enabledCount == 0
                    ? 'Tekrar etmek istediğin konuların yanındaki 🔁 simgesine '
                        'dokun; tamamladığın konular burada planına göre görünür.'
                    : 'Bugün tekrar edilecek konu yok 🎉',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF34D399),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            ...visible.map((item) {
              final late = item.daysLate;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF1C2740),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: late > 0
                        ? const Color(0xFFFB7185).withOpacity(0.3)
                        : item.subject.color.withOpacity(0.18),
                  ),
                ),
                child: Row(
                  children: [
                    Text(item.subject.icon, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.topic,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${item.subject.name} · ${item.info.stage + 1}. tekrar'
                            '${late > 0 ? ' · $late gün gecikti' : ''}',
                            style: TextStyle(
                              fontSize: 10,
                              color: late > 0
                                  ? const Color(0xFFFB7185)
                                  : Colors.white54,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    FilledButton.tonal(
                      onPressed: () => _completeReview(item.key),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        foregroundColor: accent,
                        backgroundColor: accent.withOpacity(0.15),
                      ),
                      child: const Text(
                        'Tekrar ettim',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          if (due.length > _maxVisibleReviews)
            Align(
              alignment: Alignment.center,
              child: TextButton(
                onPressed: () =>
                    setState(() => _showAllReviews = !_showAllReviews),
                child: Text(
                  _showAllReviews
                      ? 'Daha az göster'
                      : '+${due.length - _maxVisibleReviews} konu daha',
                ),
              ),
            ),
          if (tomorrow > 0) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.schedule_rounded,
                    size: 14, color: Colors.white38),
                const SizedBox(width: 6),
                Text(
                  'Yarın tekrar edilecek: $tomorrow konu',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.white54,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  // GÜNLÜK VE HAFTALIK İSTATİSTİK KARTI
  Widget _buildStatsCard() {
    const accent = Color(0xFF38BDF8);
    const barMaxHeight = 100.0;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final live = _liveSessionSplit();

    final weekStart = _selectedWeekStart;
    final weekDays = List.generate(
      7,
      (i) => DateTime(weekStart.year, weekStart.month, weekStart.day + i),
    );
    final values = weekDays.map((d) => _secondsForDay(d, live)).toList();

    final weekTotal = values.fold<int>(0, (a, b) => a + b);
    final todaySeconds = _secondsForDay(today, live);

    // Ortalama: bu hafta için geçen günler, geçmiş haftalar için 7 gün
    final daysCounted = _weekOffset == 0 ? now.weekday : 7;
    final avgSeconds = daysCounted == 0 ? 0 : weekTotal ~/ daysCounted;

    var bestIndex = -1;
    var bestValue = 0;
    for (var i = 0; i < values.length; i++) {
      if (values[i] > bestValue) {
        bestValue = values[i];
        bestIndex = i;
      }
    }

    // Grafik ölçeği: en az 30 dakikalık eksen
    final maxValue = values.fold<int>(1800, (a, b) => b > a ? b : a);

    final weekEnd = weekDays.last;
    final rangeLabel =
        '${weekStart.day} ${_monthShort[weekStart.month - 1]} – '
        '${weekEnd.day} ${_monthShort[weekEnd.month - 1]}';
    final weekTitle = _weekOffset == 0
        ? 'Bu hafta'
        : _weekOffset == -1
            ? 'Geçen hafta'
            : rangeLabel;

    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        color: const Color(0xFF151D32),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withOpacity(0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.bar_chart_rounded,
                  color: accent,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Çalışma İstatistikleri',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Günlük ve haftalık çalışma süren',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white54,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Bugün / Hafta özet kutuları
          Row(
            children: [
              Expanded(
                child: _summaryTile(
                  label: 'BUGÜN',
                  value: _formatShort(todaySeconds),
                  color: const Color(0xFF34D399),
                  icon: Icons.today_rounded,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _summaryTile(
                  label: weekTitle.toUpperCase(),
                  value: _formatShort(weekTotal),
                  color: accent,
                  icon: Icons.date_range_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Hafta gezinme
          Row(
            children: [
              IconButton(
                tooltip: 'Önceki hafta',
                visualDensity: VisualDensity.compact,
                onPressed: () => setState(() => _weekOffset--),
                icon: const Icon(Icons.chevron_left_rounded),
                color: Colors.white70,
              ),
              Expanded(
                child: Text(
                  rangeLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Sonraki hafta',
                visualDensity: VisualDensity.compact,
                onPressed:
                    _weekOffset >= 0 ? null : () => setState(() => _weekOffset++),
                icon: const Icon(Icons.chevron_right_rounded),
                color: Colors.white70,
                disabledColor: Colors.white24,
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Haftalık çubuk grafik
          SizedBox(
            height: barMaxHeight + 44,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (i) {
                final day = weekDays[i];
                final value = values[i];
                final isToday = day == today;
                final isFuture = day.isAfter(today);

                final barHeight = value <= 0
                    ? 4.0
                    : (value / maxValue * barMaxHeight).clamp(6.0, barMaxHeight);

                final barColor = isToday
                    ? const Color(0xFF34D399)
                    : value > 0
                        ? accent
                        : Colors.white12;

                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      SizedBox(
                        height: 16,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _formatCompact(value),
                            style: const TextStyle(
                              fontSize: 9,
                              color: Colors.white70,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        width: 22,
                        height: barHeight,
                        decoration: BoxDecoration(
                          color: isFuture
                              ? Colors.white10
                              : barColor,
                          borderRadius: BorderRadius.circular(7),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _weekdayShort[i],
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              isToday ? FontWeight.bold : FontWeight.w500,
                          color: isToday
                              ? const Color(0xFF34D399)
                              : Colors.white54,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 18),
          const Divider(color: Colors.white12, height: 1),
          const SizedBox(height: 16),

          // Alt istatistikler
          Row(
            children: [
              Expanded(
                child: _miniStat(
                  Icons.speed_rounded,
                  'Günlük ort.',
                  _formatShort(avgSeconds),
                ),
              ),
              Expanded(
                child: _miniStat(
                  Icons.emoji_events_outlined,
                  'En verimli gün',
                  bestIndex == -1
                      ? '—'
                      : '${_weekdayShort[bestIndex]} · ${_formatShort(bestValue)}',
                ),
              ),
              Expanded(
                child: _miniStat(
                  Icons.local_fire_department_rounded,
                  'Seri',
                  '${_currentStreak(live)} gün',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryTile({
    required String label,
    required String value,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, size: 18, color: Colors.white54),
        const SizedBox(height: 6),
        Text(
          value,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 10,
            color: Colors.white54,
          ),
        ),
      ],
    );
  }

  // PROFESYONEL KRONOMETRE KARTI
  Widget _buildStopwatchCard() {
    final elapsed = _currentElapsedSeconds;

    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        color: const Color(0xFF151D32),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFA78BFA).withOpacity(0.25),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.deepPurple.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: const Color(0xFFA78BFA).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.timer_rounded,
                  color: Color(0xFFA78BFA),
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Çalışma Kronometresi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Çalışma süreni takip et',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white54,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _stopwatchRunning
                      ? const Color(0xFF34D399).withOpacity(0.12)
                      : Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.circle,
                      size: 7,
                      color: _stopwatchRunning
                          ? const Color(0xFF34D399)
                          : Colors.grey,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _stopwatchRunning ? 'Çalışıyor' : 'Hazır',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: _stopwatchRunning
                            ? const Color(0xFF34D399)
                            : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
          Center(
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                vertical: 22,
                horizontal: 10,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF292044),
                    Color(0xFF1B2340),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(19),
              ),
              child: Column(
                children: [
                  Text(
                    _formatDuration(elapsed),
                    style: const TextStyle(
                      fontSize: 39,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 2,
                      fontFeatures: [
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'TOPLAM ÇALIŞMA SÜRESİ',
                    style: TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.5,
                      color: Colors.white54,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 49,
                  child: FilledButton.icon(
                    onPressed:
                        _stopwatchRunning ? pauseStopwatch : startStopwatch,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF7654D8),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: Icon(
                      _stopwatchRunning
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(
                      _stopwatchRunning ? 'Duraklat' : 'Başlat',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 49,
                  child: OutlinedButton.icon(
                    onPressed: resetStopwatch,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: const BorderSide(
                        color: Colors.white24,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(
                      Icons.refresh_rounded,
                      size: 19,
                    ),
                    label: const Text(
                      'Sıfırla',
                      style: TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const Icon(
                Icons.info_outline,
                color: Color(0xFFA78BFA),
                size: 15,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Çalışma süren otomatik olarak kaydedilir.',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statItem(IconData icon, String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 15, color: Colors.white70),
            const SizedBox(width: 5),
            Text(
              value,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            color: Colors.white70,
          ),
        ),
      ],
    );
  }
}
class ExamCountdownCard extends StatefulWidget {
  const ExamCountdownCard({super.key});

  @override
  State<ExamCountdownCard> createState() => _ExamCountdownCardState();
}

class _ExamCountdownCardState extends State<ExamCountdownCard> {
  DateTime? _examDate;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final date = DateTime.tryParse(prefs.getString('exam_date') ?? '');
    if (mounted) setState(() => _examDate = date);
  }

  Future<void> _pick() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final saved = _examDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: saved != null && !saved.isBefore(today) ? saved : today,
      firstDate: today,
      lastDate: DateTime(today.year + 3, 12, 31),
      helpText: 'Sınav tarihini seç',
    );
    if (picked == null || !mounted) return;

    setState(() => _examDate = picked);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('exam_date', _ymd(picked));
  }

  @override
  Widget build(BuildContext context) {
    final date = _examDate;
    final now = DateTime.now();
    final days = date == null
        ? null
        : DateTime.utc(date.year, date.month, date.day)
            .difference(DateTime.utc(now.year, now.month, now.day))
            .inDays;

    final String title;
    if (days == null) {
      title = 'Sınav tarihini seç';
    } else if (days > 0) {
      title = 'Sınava $days gün kaldı';
    } else if (days == 0) {
      title = 'Sınav bugün, başarılar!';
    } else {
      title = 'Yeni sınav tarihini seç';
    }

    return Card(
      margin: EdgeInsets.zero,
      color: const Color(0xFF151D32),
      child: ListTile(
        onTap: _pick,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: const Icon(Icons.flag_rounded, color: Color(0xFFA78BFA), size: 30),
        title: Text(
          title,
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        subtitle: const Text('Her gün biraz daha yaklaş.'),
        trailing: const Icon(Icons.edit_calendar_rounded, size: 20),
      ),
    );
  }
}