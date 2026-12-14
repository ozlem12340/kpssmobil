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
  bool _isUpdatingReminder = false;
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

  String _dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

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

  @override
  void initState() {
    super.initState();
    loadProgress();
  }

  Future<void> loadProgress() async {
    prefs = await SharedPreferences.getInstance();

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
    });

    await prefs.setBool(key, newValue);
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
    if (_isUpdatingReminder) return;
    setState(() => _isUpdatingReminder = true);
    try {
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
    } catch (error, stackTrace) {
      debugPrint('Hatırlatma durumu değiştirilemedi: $error\n$stackTrace');
      if (mounted) {
        _snack(
          value
              ? 'Bildirim açılamadı. İzinleri kontrol edip tekrar dene.'
              : 'Hatırlatma kapatılamadı. Tekrar dene.',
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdatingReminder = false);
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
            tooltip: 'Bilgi',
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              showAboutDialog(
                context: context,
                applicationName: 'KPSS Takip',
                applicationVersion: '1.0.0',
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
          const Text(
            'Hedefine doğru ilerle! 🚀',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Bugün de kendin için bir adım at.',
            style: TextStyle(color: Colors.grey.shade400),
          ),
          const SizedBox(height: 22),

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

          // ÇALIŞMA KRONOMETRESİ
          _buildStopwatchCard(),

          const SizedBox(height: 16),

          // GÜNLÜK VE HAFTALIK İSTATİSTİKLER
          _buildStatsCard(),

          const SizedBox(height: 16),

          // GÜNLÜK HATIRLATMA
          _buildReminderCard(),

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
                      if (isCompleted)
                        Container(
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
                    const SizedBox(height: 12),
                    ...subject.topics.asMap().entries.map((entry) {
                      final index = entry.key;
                      final topic = entry.value;
                      final key = '${subject.name}_$topic';
                      final isDone = completed[key] ?? false;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isDone
                              ? subject.color.withOpacity(0.07)
                              : const Color(0xFF1C2740),
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: isDone
                                ? subject.color.withOpacity(0.22)
                                : Colors.white.withOpacity(0.04),
                          ),
                        ),
                        child: CheckboxListTile(
                          value: isDone,
                          onChanged: (_) {
                            toggleTopic(subject.name, topic);
                          },
                          activeColor: subject.color,
                          checkColor: const Color(0xFF0B1020),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 10,
                          ),
                          dense: true,
                          secondary: Text(
                            '${index + 1}'.padLeft(2, '0'),
                            style: TextStyle(
                              color: isDone
                                  ? subject.color
                                  : Colors.grey.shade600,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          title: Text(
                            topic,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: isDone
                                  ? Colors.grey.shade500
                                  : Colors.white,
                              decoration: isDone
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                            ),
                          ),
                        ),
                      );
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

  // GÜNLÜK HATIRLATMA KARTI
  Widget _buildReminderCard() {
    final timeText = '${_reminderTime.hour.toString().padLeft(2, '0')}:'
        '${_reminderTime.minute.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF151D32),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFFBBF24).withOpacity(0.25),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: const Color(0xFFFBBF24).withOpacity(0.15),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.notifications_active_rounded,
              color: Color(0xFFFBBF24),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Günlük Hatırlatma',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                InkWell(
                  onTap: _pickReminderTime,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Her gün $timeText',
                          style: const TextStyle(
                            color: Color(0xFFFBBF24),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.edit_rounded,
                          size: 14,
                          color: Color(0xFFFBBF24),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          _isUpdatingReminder
              ? const SizedBox(
                  width: 48,
                  height: 48,
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : Switch(
                  value: _reminderEnabled,
                  onChanged: _toggleReminder,
                ),
        ],
      ),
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
