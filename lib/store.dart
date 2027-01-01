import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:fsrs/fsrs.dart' as fsrs;
import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'plan.dart';

typedef Json = Map<String, dynamic>;

/// Gün 03.00'te değişir; gece yarısından sonra biten çalışma önceki güne yazılır.
DateTime studyDay(DateTime t) {
  final s = t.subtract(const Duration(hours: 3));
  return DateTime(s.year, s.month, s.day);
}

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

/// Öğrenildi sayılması için kartın hafızada kalma gücü (gün).
const learnedStability = 21.0;
const learnAhead = Duration(minutes: 20);

enum WordStatus { fresh, learning, learned, known, pending }

class Word {
  Word({
    required this.id,
    required this.pos,
    required this.meaning,
    required this.sentence,
    required this.level,
    required this.ipa,
    this.mine = false,
  });

  final String id; // kelimenin kendisi
  final String pos, meaning, sentence, level, ipa;
  final bool mine;

  /// Kalıcı kayıt: {u, f, known, pending, intro, ld, del, w...}
  Json rec = {};

  fsrs.Card? get card => rec['f'] == null ? null : fsrs.Card.fromMap(Json.from(rec['f'] as Map));
  double get stability => ((rec['f'] as Map?)?['stability'] as num?)?.toDouble() ?? 0;

  WordStatus get status {
    if (rec['pending'] == true) return WordStatus.pending;
    if (rec['known'] == true) return WordStatus.known;
    if (rec['f'] == null) return WordStatus.fresh;
    return stability >= learnedStability ? WordStatus.learned : WordStatus.learning;
  }

  /// Cümleyi (metin, hedef kelime mi) parçalarına ayırır.
  List<(String, bool)> get parts {
    final p = sentence.split('*');
    return [
      for (var i = 0; i < p.length; i++)
        if (p[i].isNotEmpty) (p[i], i.isOdd),
    ];
  }

  String get plainSentence => sentence.replaceAll('*', '');
}

class StudyQueue {
  StudyQueue(this.learning, this.reviews, this.fresh, this.waiting);
  final List<Word> learning; // zamanı gelmiş öğrenme adımı
  final List<Word> reviews;
  final List<Word> fresh;
  final List<Word> waiting; // 20 dk içinde gelecek öğrenme adımı
  int get total => learning.length + reviews.length + fresh.length + waiting.length;
  Word? get next =>
      learning.firstOrNull ?? reviews.firstOrNull ?? fresh.firstOrNull ?? waiting.firstOrNull;
}

/// Yeni kartın bugün neden kapalı olduğu.
enum NewPause { none, missedDay, sunday, backlog }

class Store extends ChangeNotifier {
  Store({DateTime Function()? clock}) : clock = clock ?? DateTime.now;

  final DateTime Function() clock;
  final Map<String, Word> words = {};
  final _scheduler = fsrs.Scheduler();
  final _preview = fsrs.Scheduler(enableFuzzing: false);

  late Box<String> _cards, _errors, _days, _tests, _meta;
  final Map<String, Json> errorsMap = {}, days = {}, testsMap = {};
  Json settings = {};

  DateTime get now => clock();
  DateTime get today => studyDay(now);
  String get todayKey => dayKey(today);

  // ---------------------------------------------------------------- açılış

  Future<void> open() async {
    _cards = await Hive.openBox<String>('cards');
    _errors = await Hive.openBox<String>('errors');
    _days = await Hive.openBox<String>('days');
    _tests = await Hive.openBox<String>('tests');
    _meta = await Hive.openBox<String>('meta');
    final deck = jsonDecode(await rootBundle.loadString('assets/words.json')) as List;
    for (final e in deck.cast<Map>()) {
      words[e['w'] as String] = Word(
        id: e['w'] as String,
        pos: e['p'] as String,
        meaning: e['t'] as String,
        sentence: e['s'] as String,
        level: e['l'] as String,
        ipa: e['i'] as String,
      );
    }
    _load();
  }

  void _load() {
    for (final k in _cards.keys.cast<String>()) {
      _applyCard(k, Json.from(jsonDecode(_cards.get(k)!) as Map));
    }
    for (final (box, map) in [(_errors, errorsMap), (_days, days), (_tests, testsMap)]) {
      map.clear();
      for (final k in box.keys.cast<String>()) {
        map[k] = Json.from(jsonDecode(box.get(k)!) as Map);
      }
    }
    settings = Json.from(jsonDecode(_meta.get('settings') ?? '{}') as Map);
    notifyListeners();
  }

  void _applyCard(String id, Json rec) {
    if (rec['mine'] == true) {
      if (rec['del'] == true) {
        words.remove(id);
        return;
      }
      words[id] = Word(
        id: id,
        pos: '',
        meaning: rec['t'] as String? ?? '',
        sentence: rec['s'] as String? ?? '',
        level: 'Benim',
        ipa: '',
        mine: true,
      );
    }
    words[id]?.rec = rec;
  }

  int get _stamp => now.millisecondsSinceEpoch;

  void _saveCard(Word w) {
    w.rec['u'] = _stamp;
    _cards.put(w.id, jsonEncode(w.rec));
  }

  // --------------------------------------------------------------- ayarlar

  T _s<T>(String k, T d) => settings[k] as T? ?? d;

  void set(Json values) {
    settings.addAll(values);
    _meta.put('settings', jsonEncode(settings));
    notifyListeners();
  }

  bool get onboarded => _s('onboarded', false);
  int get stageIndex => _s('stage', 3);
  Stage get stage => stages[stageIndex];
  int get hours => _s('hours', 1);
  int get newPerDay => _s('newPerDay', hours == 1 ? 12 : 18);
  int get reviewCap => _s('reviewCap', hours == 1 ? 100 : 150);
  bool get cloze => _s('cloze', true);
  bool get autoSpeak => _s('autoSpeak', true);
  bool get british => _s('british', false);
  bool get reminder => _s('reminder', false);
  int get reminderMinute => _s('reminderMinute', 20 * 60);
  String get themeMode => _s('theme', 'system');
  List<String> get levels => (settings['levels'] as List?)?.cast<String>() ?? stage.deck;

  void chooseStage(int i) => set({'stage': i, 'levels': stages[i].deck});

  List<String> get checkedGoals => (settings['goals'] as List?)?.cast<String>() ?? const [];
  void toggleGoal(String g) {
    final l = [...checkedGoals];
    l.contains(g) ? l.remove(g) : l.add(g);
    set({'goals': l});
  }

  // ------------------------------------------------------------ kart sırası

  Json _day(String key) => days[key] ??= {'u': 0, 'rev': 0, 'new': 0, 'sec': <String, dynamic>{}, 'done': <dynamic>[]};
  Json get todayRec => _day(todayKey);

  void _saveDay(String key) {
    days[key]!['u'] = _stamp;
    _days.put(key, jsonEncode(days[key]));
  }

  bool _active(Json d) =>
      (d['rev'] as int? ?? 0) > 0 || (d['new'] as int? ?? 0) > 0 || (d['sec'] as Map? ?? {}).isNotEmpty;

  /// Bugünden önceki son çalışmadan beri boş geçen gün sayısı.
  int get missedDays {
    final t = todayKey;
    String? last;
    for (final e in days.entries) {
      if (e.key.compareTo(t) < 0 && _active(e.value) && (last == null || e.key.compareTo(last) > 0)) {
        last = e.key;
      }
    }
    return last == null ? 0 : max(0, daysBetween(DateTime.parse(last), today) - 1);
  }

  bool get _hasHistory => days.entries.any((e) => e.key != todayKey && _active(e.value));

  NewPause get newPause {
    if (settings['newOverride'] == todayKey || !_hasHistory) return NewPause.none;
    if (missedDays > 0 && _reviewsToday) return NewPause.missedDay;
    if (today.weekday == DateTime.sunday) return NewPause.sunday;
    if (_dueReviews().length > reviewCap) return NewPause.backlog;
    return NewPause.none;
  }

  /// Ara verince yalnızca tekrar yapılır; bugün tekrarı gelen kart yoksa yeni kart açık kalır.
  bool get _reviewsToday {
    if ((todayRec['new'] as int? ?? 0) > 0) return false;
    if ((todayRec['rev'] as int? ?? 0) > 0 || secondsToday('vocab') > 0 || _dueReviews().isNotEmpty) return true;
    return words.values.any((w) {
      if (w.rec['f'] == null || w.rec['known'] == true) return false;
      final c = w.card!;
      return c.state != fsrs.State.review && !c.due.toLocal().isAfter(now);
    });
  }

  void allowNewToday() => set({'newOverride': todayKey});

  List<Word> _dueReviews() {
    final end = today.add(const Duration(days: 1, hours: 3));
    final l = <(DateTime, Word)>[];
    for (final w in words.values) {
      if (w.rec['f'] == null || w.rec['known'] == true) continue;
      final c = w.card!;
      if (c.state == fsrs.State.review && c.due.toLocal().isBefore(end)) l.add((c.due, w));
    }
    l.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final e in l) e.$2];
  }

  /// Öğrenilmeyi bekleyen kelimeler: önce kendi eklediklerin, sonra seviye sırasıyla deste.
  List<Word> get freshWords {
    final on = levels;
    final l = [
      for (final w in words.values)
        if (w.status == WordStatus.fresh && (w.mine || on.contains(w.level))) w,
    ];
    int rank(Word w) => w.mine ? -1 : cefr.indexOf(w.level);
    final order = {for (var i = 0; i < l.length; i++) l[i]: i};
    l.sort((a, b) {
      final r = rank(a).compareTo(rank(b));
      return r != 0 ? r : order[a]!.compareTo(order[b]!);
    });
    return l;
  }

  StudyQueue queue() {
    final t = now, ahead = t.add(learnAhead);
    final learning = <(DateTime, Word)>[], waiting = <(DateTime, Word)>[];
    for (final w in words.values) {
      if (w.rec['f'] == null || w.rec['known'] == true) continue;
      final c = w.card!;
      if (c.state == fsrs.State.review) continue;
      final due = c.due.toLocal();
      if (!due.isAfter(t)) {
        learning.add((due, w));
      } else if (!due.isAfter(ahead)) {
        waiting.add((due, w));
      }
    }
    for (final l in [learning, waiting]) {
      l.sort((a, b) => a.$1.compareTo(b.$1));
    }
    final revLeft = max(0, reviewCap - (todayRec['rev'] as int? ?? 0));
    final newLeft = newPause == NewPause.none ? max(0, newPerDay - (todayRec['new'] as int? ?? 0)) : 0;
    return StudyQueue(
      [for (final e in learning) e.$2],
      _dueReviews().take(revLeft).toList(),
      newLeft == 0 ? [] : freshWords.take(newLeft).toList(),
      [for (final e in waiting) e.$2],
    );
  }

  // ------------------------------------------------------------- cevaplama

  (String, Json, String, Json)? _undo;
  bool get canUndo => _undo != null;

  void _remember(Word w) {
    _undo = (w.id, Json.from(jsonDecode(jsonEncode(w.rec)) as Map), todayKey,
        Json.from(jsonDecode(jsonEncode(todayRec)) as Map));
  }

  void undo() {
    final u = _undo;
    if (u == null) return;
    final w = words[u.$1];
    if (w != null) {
      w.rec = u.$2;
      _saveCard(w);
    }
    days[u.$3] = u.$4;
    _saveDay(u.$3);
    _undo = null;
    notifyListeners();
  }

  void rate(Word w, fsrs.Rating r, {int seconds = 0}) {
    _remember(w);
    final old = w.card;
    final d = todayRec;
    if (old == null) {
      d['new'] = (d['new'] as int? ?? 0) + 1;
      w.rec['intro'] = todayKey;
    } else if (old.state == fsrs.State.review) {
      d['rev'] = (d['rev'] as int? ?? 0) + 1;
    }
    final t = now.toUtc();
    final c = _scheduler.reviewCard(old ?? fsrs.Card(cardId: 0, due: t), r, reviewDateTime: t).card;
    w.rec['f'] = c.toMap();
    if ((c.stability ?? 0) >= learnedStability) {
      w.rec['ld'] ??= todayKey;
    } else {
      w.rec.remove('ld');
    }
    _saveCard(w);
    _addSeconds('vocab', seconds);
    if (queue().total == 0) _markDone('vocab');
    _saveDay(todayKey);
    notifyListeners();
  }

  /// Düğmede gösterilecek yaklaşık tekrar aralığı.
  Duration preview(Word w, fsrs.Rating r) {
    final t = now.toUtc();
    final c = _preview.reviewCard(w.card ?? fsrs.Card(cardId: 0, due: t), r, reviewDateTime: t).card;
    return c.due.difference(t);
  }

  void markKnown(Word w, bool known) {
    _remember(w);
    if (known) {
      w.rec['known'] = true;
    } else {
      w.rec = {
        for (final e in w.rec.entries)
          if (!const ['known', 'f', 'ld', 'intro'].contains(e.key)) e.key: e.value,
      };
    }
    _saveCard(w);
    notifyListeners();
  }

  // ------------------------------------------------------- kendi kelimelerin

  Word? find(String w) {
    final k = w.trim().toLowerCase();
    return words.values.where((x) => x.id.toLowerCase() == k).firstOrNull;
  }

  static String markSentence(String word, String sentence) {
    if (sentence.contains('*') || sentence.isEmpty) return sentence;
    final m = RegExp('(?<![A-Za-z])${RegExp.escape(word)}[a-z]*', caseSensitive: false).firstMatch(sentence);
    return m == null ? sentence : sentence.replaceRange(m.start, m.end, '*${m[0]}*');
  }

  void addWord(String word, String meaning, String sentence, {bool pending = false}) {
    final id = word.trim();
    final w = Word(
        id: id, pos: '', meaning: meaning.trim(), sentence: markSentence(id, sentence.trim()), level: 'Benim', ipa: '', mine: true);
    final old = words[id]?.rec ?? {};
    w.rec = {...old, 'mine': true, 't': w.meaning, 's': w.sentence, 'pending': pending}..remove('del');
    words[id] = w;
    _saveCard(w);
    notifyListeners();
  }

  void promote(Word w) {
    w.rec['pending'] = false;
    _saveCard(w);
    notifyListeners();
  }

  void deleteWord(Word w) {
    w.rec = {'mine': true, 'del': true};
    _saveCard(w);
    words.remove(w.id);
    if (_undo?.$1 == w.id) _undo = null;
    notifyListeners();
  }

  /// Her satır: kelime ; anlam ; cümle (ayraç ; | veya sekme). (eklenen, atlanan) döner.
  (int, int) importLines(String text) {
    var ok = 0, skip = 0;
    for (final line in const LineSplitter().convert(text)) {
      if (line.trim().isEmpty || line.startsWith('#')) continue;
      final p = line.split(RegExp(r'[;|\t]')).map((e) => e.trim()).toList();
      if (p.length < 2 || p[0].isEmpty || p[1].isEmpty || find(p[0]) != null) {
        skip++;
        continue;
      }
      addWord(p[0], p[1], p.length > 2 ? p[2] : '');
      ok++;
    }
    return (ok, skip);
  }

  // ----------------------------------------------------------- günlük rutin

  List<Block> get todayBlocks => blocksFor(today.weekday, hours);
  bool isDone(String id) => (todayRec['done'] as List? ?? []).contains(id);
  int secondsToday(String id) => ((todayRec['sec'] as Map?)?[id] as int?) ?? 0;

  void _addSeconds(String id, int s) {
    if (s <= 0) return;
    final m = Json.from(todayRec['sec'] as Map? ?? {});
    m[id] = (m[id] as int? ?? 0) + s;
    todayRec['sec'] = m;
  }

  void _markDone(String id) {
    final l = [...(todayRec['done'] as List? ?? [])];
    if (!l.contains(id)) l.add(id);
    todayRec['done'] = l;
    if (id == 'output' && outputFor(today.weekday).speaking) todayRec['sp'] = 1;
  }

  void completeBlock(String id, int seconds) {
    _addSeconds(id, seconds);
    _markDone(id);
    _saveDay(todayKey);
    notifyListeners();
  }

  void toggleDone(String id) {
    if (isDone(id)) {
      todayRec['done'] = [...(todayRec['done'] as List)]..remove(id);
      if (id == 'output') todayRec.remove('sp');
    } else {
      _markDone(id);
    }
    _saveDay(todayKey);
    notifyListeners();
  }

  // ------------------------------------------------------------------ sayaç
  // Başlangıç anı saklanır; uygulama kapansa da süre doğru kalır.

  Json? get timer => settings['timer'] as Json?;

  void startTimer(String block, List<int> phases, String title) => set({
        'timer': <String, dynamic>{
          'block': block, 'phases': phases, 'title': title, 'base': 0, 'start': _stamp, 'day': todayKey,
        },
      });

  int get timerTotal => (timer!['phases'] as List).cast<int>().fold(0, (a, b) => a + b);
  bool get timerPaused => timer!['start'] == null;
  int get timerElapsed {
    final t = timer!;
    final run = t['start'] == null ? 0 : (_stamp - (t['start'] as int)) ~/ 1000;
    return min(timerTotal, (t['base'] as int) + run);
  }

  void toggleTimer() {
    final t = {...timer!};
    if (timerPaused) {
      t['start'] = _stamp;
    } else {
      t['base'] = timerElapsed;
      t['start'] = null;
    }
    set({'timer': t});
  }

  void finishTimer({required bool save}) {
    final t = timer;
    if (t == null) return;
    if (save) {
      final key = t['day'] as String, id = t['block'] as String, s = timerElapsed;
      if (key == todayKey) {
        completeBlock(id, s);
      } else {
        final d = _day(key);
        final m = Json.from(d['sec'] as Map? ?? {});
        m[id] = (m[id] as int? ?? 0) + s;
        d['sec'] = m;
        d['done'] = {...(d['done'] as List? ?? []), id}.toList();
        if (id == 'output' && outputFor(DateTime.parse(key).weekday).speaking) d['sp'] = 1;
        _saveDay(key);
      }
    }
    set({'timer': null});
  }

  // ------------------------------------------------- hata defteri, ölçümler

  List<Json> _alive(Map<String, Json> m) =>
      [for (final e in m.values) if (e['del'] != true) e]
        ..sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
  List<Json> get errors => _alive(errorsMap);
  List<Json> get tests => _alive(testsMap);

  void _put(Map<String, Json> m, Box<String> box, Json e) {
    e['id'] ??= '$_stamp-${Random().nextInt(1 << 30)}';
    e['date'] ??= now.toIso8601String();
    e['u'] = _stamp;
    m[e['id'] as String] = e;
    box.put(e['id'] as String, jsonEncode(e));
    notifyListeners();
  }

  void saveError(Json e) => _put(errorsMap, _errors, e);
  void saveTest(Json e) => _put(testsMap, _tests, e);

  /// Son 14 günün en sık hata konusu: bu haftanın gramer konusu.
  (String, int)? get topTopic {
    final from = now.subtract(const Duration(days: 14));
    final c = <String, int>{};
    for (final e in errors) {
      if (DateTime.parse(e['date'] as String).isAfter(from)) {
        c.update(e['topic'] as String, (v) => v + 1, ifAbsent: () => 1);
      }
    }
    if (c.isEmpty) return null;
    final top = c.entries.reduce((a, b) => b.value > a.value ? b : a);
    return (top.key, top.value);
  }

  List<Json> testsOf(String type) => [for (final t in tests) if (t['type'] == type) t];

  /// Seviye testi 10 haftada bir, konuşma kaydı ayda bir.
  int? daysUntil(String type) {
    final last = testsOf(type).firstOrNull;
    if (last == null) return null;
    return (type == 'efset' ? 70 : 30) - daysBetween(studyDay(DateTime.parse(last['date'] as String)), today);
  }

  // ------------------------------------------------------------- istatistik

  int count(WordStatus s) => words.values.where((w) => w.status == s).length;

  /// Haftanın pazartesisi.
  DateTime weekStart([int back = 0]) =>
      DateTime(today.year, today.month, today.day - (today.weekday - 1) - 7 * back);

  ({int seconds, int learned, int introduced, int speaking, List<int> perDay}) week([int back = 0]) {
    final s = weekStart(back);
    final keys = [for (var i = 0; i < 7; i++) dayKey(DateTime(s.year, s.month, s.day + i))];
    var sp = 0, intro = 0;
    final per = <int>[];
    for (final k in keys) {
      final d = days[k];
      per.add((d?['sec'] as Map? ?? {}).values.fold(0, (a, b) => a + (b as int)));
      sp += d?['sp'] as int? ?? 0;
      intro += d?['new'] as int? ?? 0;
    }
    return (
      seconds: per.fold(0, (a, b) => a + b),
      learned: words.values.where((w) => keys.contains(w.rec['ld'])).length,
      introduced: intro,
      speaking: sp,
      perDay: per,
    );
  }

  // ------------------------------------------------------------------ yedek

  String exportJson() => jsonEncode({
        'app': 'kelime-defteri',
        'v': 1,
        'cards': {for (final k in _cards.keys.cast<String>()) k: jsonDecode(_cards.get(k)!)},
        'errors': errorsMap,
        'days': days,
        'tests': testsMap,
        'settings': {...settings}..remove('timer'),
      });

  /// Yedeği bu cihazdakiyle birleştirir: her kayıtta en son değişen kazanır,
  /// gün kayıtlarında yüksek olan süre ve sayılar korunur.
  Future<void> importJson(String text) async {
    final j = jsonDecode(text);
    if (j is! Map || j['app'] != 'kelime-defteri') throw const FormatException('Bu dosya bir yedek değil');
    int u(Object? m) => ((m as Map?)?['u'] as int?) ?? 0;
    // Yazmadan önce her şeyi çöz: bozuk dosya yarım yedek bırakmasın.
    final writes = <(Box<String>, String, Json)>[];
    for (final (name, box) in [('cards', _cards), ('errors', _errors), ('tests', _tests)]) {
      for (final e in (j[name] as Map? ?? {}).entries) {
        final inc = Json.from(e.value as Map);
        if (name == 'cards' && inc['f'] != null) fsrs.Card.fromMap(Json.from(inc['f'] as Map));
        final cur = box.get(e.key as String);
        if (cur == null || u(jsonDecode(cur)) < u(inc)) writes.add((box, e.key as String, inc));
      }
    }
    for (final e in (j['days'] as Map? ?? {}).entries) {
      final inc = Json.from(e.value as Map), cur = days[e.key] ?? {};
      int mx(String k) => max(inc[k] as int? ?? 0, cur[k] as int? ?? 0);
      final a = inc['sec'] as Map? ?? {}, b = cur['sec'] as Map? ?? {};
      writes.add((_days, e.key as String, {
        'u': mx('u'), 'rev': mx('rev'), 'new': mx('new'), 'sp': mx('sp'),
        'sec': {for (final k in {...a.keys, ...b.keys}) k: max(a[k] as int? ?? 0, b[k] as int? ?? 0)},
        'done': {...(inc['done'] as List? ?? []), ...(cur['done'] as List? ?? [])}.toList(),
      }));
    }
    for (final (box, k, v) in writes) {
      await box.put(k, jsonEncode(v));
    }
    if (!onboarded) {
      await _meta.put('settings', jsonEncode(j['settings'] ?? {}));
    }
    _undo = null;
    _load();
  }
}
