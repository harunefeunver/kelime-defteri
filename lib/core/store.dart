import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'plan.dart';
import 'srs.dart';

class Word {
  const Word({
    required this.id,
    required this.text,
    required this.meaning,
    required this.sentence,
    required this.level,
    this.pos = '',
    this.ipa = '',
    this.custom = false,
    this.waiting = false,
  });
  final String id;
  final String text;
  final String meaning;

  /// Hedef kelime yıldızlar arasında: "I *agree* with you."
  final String sentence;
  final String level;
  final String pos;
  final String ipa;
  final bool custom;

  /// Bir kez görüldü; ikinci kez karşılaşınca karta dönüşür.
  final bool waiting;

  String get plain => sentence.replaceAll('*', '');

  /// Cümlenin hedef kelimeden öncesi, kendisi ve sonrası.
  (String, String, String) get parts {
    final m = RegExp(r'\*([^*]+)\*').firstMatch(sentence);
    if (m == null) return ('', text, '');
    return (
      sentence.substring(0, m.start),
      m.group(1)!,
      sentence.substring(m.end),
    );
  }

  static Word? parse(String line, String level) {
    final f = line.trim().split('|');
    if (f.length != 5) return null;
    return Word(
      id: f[0],
      text: f[0],
      pos: f[1],
      ipa: f[2],
      meaning: f[3],
      sentence: f[4],
      level: level,
    );
  }

  Map<String, dynamic> toJson() => {
    'text': text,
    'tr': meaning,
    'sen': sentence,
    'ipa': ipa,
    'wait': waiting,
  };

  factory Word.fromJson(String id, Map<String, dynamic> j) => Word(
    id: id,
    text: j['text'] as String,
    meaning: j['tr'] as String,
    sentence: j['sen'] as String? ?? '',
    ipa: j['ipa'] as String? ?? '',
    waiting: j['wait'] as bool? ?? false,
    level: 'Kendi',
    custom: true,
  );
}

/// Cümlede kelimeyi (ve basit çekimlerini) bulup yıldızlar; bulamazsa null.
String? markWord(String sentence, String word) {
  final s = sentence.replaceAll('*', '');
  final w = RegExp.escape(word.trim());
  if (w.isEmpty) return null;
  final stem = word.trim().length > 4
      ? RegExp.escape(word.trim().substring(0, word.trim().length - 1))
      : w;
  for (final pattern in [
    '\\b$w\\b',
    '\\b$w\\w{0,4}\\b',
    '\\b$stem\\w{0,4}\\b',
  ]) {
    final m = RegExp(pattern, caseSensitive: false).firstMatch(s);
    if (m != null) {
      return '${s.substring(0, m.start)}*${m.group(0)}*${s.substring(m.end)}';
    }
  }
  return null;
}

class DayLog {
  DayLog([Map<String, dynamic>? j])
    : minutes = {
        for (final e in ((j?['min'] as Map?) ?? {}).entries)
          e.key as String: (e.value as num).toInt(),
      },
      done = {...((j?['done'] as List?) ?? []).cast<String>()},
      reviews = j?['rev'] as int? ?? 0,
      correct = j?['ok'] as int? ?? 0,
      talks = j?['talk'] as int? ?? 0,
      allowNew = j?['allow'] as bool? ?? false;

  final Map<String, int> minutes;
  final Set<String> done;
  int reviews;
  int correct;

  /// Gerçek biriyle yapılan konuşma seansı.
  int talks;
  bool allowNew;

  int get total => minutes.values.fold(0, (a, b) => a + b);
  bool get active => total > 0 || reviews > 0 || done.isNotEmpty;

  Map<String, dynamic> toJson() => {
    'min': minutes,
    'done': done.toList(),
    'rev': reviews,
    'ok': correct,
    'talk': talks,
    'allow': allowNew,
  };

  /// İki cihazın aynı güne ait kaydını birleştirir; tekrar uygulanması güvenlidir.
  DayLog merge(DayLog o) {
    final r = DayLog(toJson());
    o.minutes.forEach((k, v) => r.minutes[k] = max(r.minutes[k] ?? 0, v));
    r.done.addAll(o.done);
    r.reviews = max(reviews, o.reviews);
    r.correct = max(correct, o.correct);
    r.talks = max(talks, o.talks);
    r.allowNew = allowNew || o.allowNew;
    return r;
  }
}

class ErrorNote {
  ErrorNote(this.id, this.wrong, this.right, this.topic, this.note, this.at);
  final String id;
  final String wrong;
  final String right;
  final String topic;
  final String note;
  final DateTime at;
}

class Writing {
  Writing(this.id, this.prompt, this.text, this.at);
  final String id;
  final String prompt;
  final String text;
  final DateTime at;
}

class Recording {
  Recording(this.id, this.kind, this.topic, this.file, this.seconds, this.at);
  final String id;

  /// 432, summary ya da monthly
  final String kind;
  final String topic;
  final String file;
  final int seconds;
  final DateTime at;
}

class LevelTest {
  LevelTest(this.id, this.score, this.at);
  final String id;
  final int score;
  final DateTime at;
  String get level => levelForScore(score);
}

int countWords(String s) =>
    RegExp(r"[A-Za-z0-9]+(?:['’-][A-Za-z0-9]+)*").allMatches(s).length;

/// Uygulamanın tüm durumu. Her kayıt SQLite'ta (tür, kimlik) → JSON olarak durur.
class AppStore extends ChangeNotifier {
  AppStore._(this._db, this.builtin, this.now);

  final Database _db;
  final List<Word> builtin;
  final DateTime Function() now;
  final Map<String, Map<String, Map<String, dynamic>>> _rows = {};

  final Map<String, Word> words = {};
  final Map<String, CardState> cards = {};
  final Map<String, DayLog> days = {};

  static const _kinds = {
    'card',
    'word',
    'known',
    'prio',
    'day',
    'error',
    'writing',
    'rec',
    'test',
    'set',
    'cando',
  };

  /// Ses dosyaları taşınmadığı için kayıtlar yedeğe girmez.
  static const _localOnly = {'rec'};

  static Future<AppStore> open({
    DatabaseFactory? factory,
    String? path,
    DateTime Function()? now,
    List<Word>? builtin,
  }) async {
    final f = factory ?? databaseFactory;
    // Dosya adı ve tablo sabittir: değişirse güncelleyen herkesin ilerlemesi kaybolur.
    // Yeni alanlar JSON'a varsayılan değerle eklenir (test/upgrade_test.dart).
    final db = await f.openDatabase(
      path ?? p.join(await f.getDatabasesPath(), 'aralik.db'),
      options: OpenDatabaseOptions(
        version: 1,
        singleInstance: path != inMemoryDatabasePath,
        onCreate: (db, _) => db.execute(
          'CREATE TABLE kv(kind TEXT, id TEXT, json TEXT, PRIMARY KEY(kind, id))',
        ),
      ),
    );
    final s = AppStore._(db, builtin ?? await _loadDeck(), now ?? DateTime.now);
    for (final r in await db.query('kv')) {
      _guard(() {
        (s._rows[r['kind'] as String] ??= {})[r['id'] as String] =
            jsonDecode(r['json'] as String) as Map<String, dynamic>;
      });
    }
    s._rebuild();
    return s;
  }

  /// Okunamayan tek bir kayıt uygulamanın açılmasını engellemesin. Kayıt silinmez,
  /// yalnızca atlanır.
  static void _guard(void Function() read) {
    try {
      read();
    } catch (e) {
      debugPrint('Kayıt okunamadı: ${e.runtimeType}');
    }
  }

  static Future<List<Word>> _loadDeck() async {
    final out = <Word>[];
    for (final l in levels) {
      final text = await rootBundle.loadString(
        'assets/words/${l.toLowerCase()}.txt',
      );
      for (final line in const LineSplitter().convert(text)) {
        final w = Word.parse(line, l);
        if (w != null) out.add(w);
      }
    }
    return out;
  }

  void _rebuild() {
    _queue = null;
    words
      ..clear()
      ..addEntries(builtin.map((w) => MapEntry(w.id, w)));
    _live('word').forEach(
      (id, j) => _guard(() => words[id] = Word.fromJson(id, j)),
    );
    cards.clear();
    _live('card').forEach((id, j) {
      if (!words.containsKey(id)) return;
      _guard(() => cards[id] = CardState.fromJson(id, j));
    });
    days.clear();
    _live('day').forEach((k, v) => _guard(() => days[k] = DayLog(v)));
  }

  Map<String, Map<String, dynamic>> _live(String kind) => {
    for (final e in (_rows[kind] ?? const {}).entries)
      if (e.value['del'] != true) e.key: e.value,
  };

  Future<void> _put(String kind, String id, Map<String, dynamic> j) async {
    final row = {...j, 'u': now().millisecondsSinceEpoch};
    (_rows[kind] ??= {})[id] = row;
    _queue = null;
    notifyListeners();
    await _db.insert('kv', {
      'kind': kind,
      'id': id,
      'json': jsonEncode(row),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Silinen kayıt işaretli kalır; yoksa diğer cihazın yedeği onu geri getirir.
  Future<void> _delete(String kind, String id) => _put(kind, id, {'del': true});

  String _newId() =>
      '${now().microsecondsSinceEpoch.toRadixString(36)}${Random().nextInt(1296).toRadixString(36)}';

  // ---- Ayarlar

  T _get<T>(String key, T fallback) {
    final v = _rows['set']?[key]?['v'];
    return v is T ? v : fallback;
  }

  Future<void> setting(String key, Object? value) =>
      _put('set', key, {'v': value});

  bool get onboarded => _get('onboarded', false);
  int get stageIndex => _get('stage', 0);
  Stage get stage => stages[stageIndex];
  int get dailyMinutes => _get('minutes', 60);
  int get newPerDay => _get('newPerDay', 12);
  bool get autoSpeak => _get('autoSpeak', true);
  bool get typeMature => _get('typeMature', true);
  String get accent => _get('accent', 'en-GB');
  bool get reminderOn => _get('reminder', false);
  int get reminderMinute => _get('reminderAt', 20 * 60);
  DateTime get startedAt => DateTime.fromMillisecondsSinceEpoch(
    _get('start', now().millisecondsSinceEpoch),
  );

  Future<void> finishOnboarding({
    required int stage,
    required int minutes,
    int? score,
  }) async {
    await setting('stage', stage);
    await setting('minutes', minutes);
    await setting('newPerDay', minutes >= 120 ? 15 : 12);
    await setting('start', now().millisecondsSinceEpoch);
    if (score != null) await addTest(score);
    await setting('onboarded', true);
  }

  // ---- Kaynak seçimi: her beceriden bir tane, en az 8 hafta

  Resource? picked(Skill s) {
    final id = _get<String?>('pick_${s.name}', null)?.split('|').first;
    return resources.where((r) => r.id == id).firstOrNull;
  }

  int pickDaysLeft(Skill s) {
    final v = _get<String?>('pick_${s.name}', null);
    if (v == null) return 0;
    return max(0, 56 - daysBetween(DateTime.parse(v.split('|')[1]), now()));
  }

  Future<void> pick(Resource r) =>
      setting('pick_${r.skill.name}', '${r.id}|${dayKey(now())}');

  // ---- Kelimeler

  bool _has(String kind, String id) {
    final r = _rows[kind]?[id];
    return r != null && r['del'] != true;
  }

  bool isKnown(String id) => _has('known', id);
  bool isPriority(String id) => _has('prio', id);

  Future<void> markKnown(String id, bool known) async {
    if (!known) return _delete('known', id);
    cards.remove(id);
    await _delete('card', id);
    await _put('known', id, {});
  }

  Future<void> learnNow(String id) async {
    if (isKnown(id)) await _delete('known', id);
    await _put('prio', id, {});
  }

  Word? findWord(String text) {
    final t = text.trim().toLowerCase();
    return words.values.where((w) => w.text.toLowerCase() == t).firstOrNull;
  }

  Future<void> saveWord({
    String? id,
    required String text,
    required String meaning,
    String sentence = '',
    bool waiting = false,
  }) async {
    final t = text.trim();
    final w = Word(
      id: id ?? 'u:${t.toLowerCase()}',
      text: t,
      meaning: meaning.trim(),
      sentence: sentence.trim().isEmpty
          ? ''
          : markWord(sentence.trim(), t) ?? sentence.trim(),
      level: 'Kendi',
      custom: true,
      waiting: waiting,
    );
    words[w.id] = w;
    await _put('word', w.id, w.toJson());
  }

  Future<void> deleteWord(String id) async {
    words.remove(id);
    cards.remove(id);
    await _delete('card', id);
    await _delete('word', id);
  }

  /// Her satır "kelime | anlam | cümle". Eklenen kelime sayısını döndürür.
  Future<int> importLines(String text) async {
    var n = 0;
    for (final line in const LineSplitter().convert(text)) {
      final f = line.split(RegExp(r'\s*[|;\t]\s*'));
      if (f.length < 2 || f[0].trim().isEmpty || f[1].trim().isEmpty) continue;
      if (findWord(f[0]) != null) continue;
      await saveWord(
        text: f[0],
        meaning: f[1],
        sentence: f.length > 2 ? f[2] : '',
      );
      n++;
    }
    return n;
  }

  // ---- Tekrar kuyruğu

  DayLog get today => days[dayKey(now())] ?? DayLog();

  Future<void> _saveToday(DayLog d) {
    final k = dayKey(now());
    days[k] = d;
    return _put('day', k, d.toJson());
  }

  /// Dün çalışılmadıysa bugün yeni kelime açılmaz; birikeni telafi etmek yerine tekrarlar eritilir.
  bool get catchUp {
    if (cards.isEmpty || today.allowNew) return false;
    final y = dayKey(addDays(now(), -1));
    if (days[y]?.active ?? false) return false;
    final t = dayKey(now());
    return days.entries.any((e) => e.key.compareTo(t) < 0 && e.value.active);
  }

  bool get lightDay => now().weekday == DateTime.sunday && !today.allowNew;

  Future<void> allowNewToday() {
    final d = today..allowNew = true;
    return _saveToday(d);
  }

  int get introducedToday {
    final t = dayOf(now());
    return cards.values.where((c) => dayOf(c.introduced) == t).length;
  }

  int get newLeft =>
      catchUp || lightDay ? 0 : max(0, newPerDay - introducedToday);

  /// Açılmamış kelimeler: önce kullanıcınınkiler, sonra aşamanın seviyesinden yukarı.
  List<Word> get newQueue => _queue ??= _buildQueue();

  /// Büyük destede her çizimde yeniden sıralanmasın diye saklanır.
  List<Word>? _queue;

  List<Word> _buildQueue() {
    final from = levels.indexOf(stage.from);
    final known = _live('known');
    final prio = _live('prio');
    int rank(Word w) =>
        w.custom || prio.containsKey(w.id) ? -1 : levels.indexOf(w.level);
    return words.values
        .where(
          (w) =>
              !cards.containsKey(w.id) &&
              !known.containsKey(w.id) &&
              !w.waiting &&
              (rank(w) == -1 || rank(w) >= from),
        )
        .toList()
      ..sort((a, b) {
        final r = rank(a).compareTo(rank(b));
        return r != 0 ? r : stableHash(a.id).compareTo(stableHash(b.id));
      });
  }

  int get newToday => min(newLeft, newQueue.length);

  List<CardState> get _dueReviews {
    final tomorrow = addDays(now(), 1);
    return cards.values
        .where((c) => !c.learning && c.due.isBefore(tomorrow))
        .toList()
      ..sort((a, b) {
        final d = a.due.compareTo(b.due);
        return d != 0 ? d : stableHash(a.id).compareTo(stableHash(b.id));
      });
  }

  List<CardState> get _learning =>
      cards.values.where((c) => c.learning).toList()
        ..sort((a, b) => a.due.compareTo(b.due));

  int get reviewsLeft => _dueReviews.length + _learning.length;
  int get left => reviewsLeft + newToday;

  /// Sıradaki kart: vakti gelen öğrenme kartı, tekrarlar, yeniler, kalan öğrenme kartları.
  CardState? nextCard({String? avoid}) {
    final t = now();
    final learning = _learning;
    final ready = learning.where((c) => !c.due.isAfter(t)).firstOrNull;
    if (ready != null) return ready;
    final due = _dueReviews;
    if (due.isNotEmpty) return due.first;
    if (newToday > 0) return Srs.fresh(newQueue.first.id, t);
    return learning.where((c) => c.id != avoid).firstOrNull ??
        learning.firstOrNull;
  }

  Future<void> answer(CardState c, Rating r) async {
    final next = Srs.answer(c, r, now());
    cards[c.id] = next;
    final d = today;
    d.reviews++;
    if (r != Rating.again) d.correct++;
    await _put('card', c.id, next.toJson());
    await _saveToday(d);
  }

  /// Son cevabı geri alır.
  Future<void> undo(CardState before, DayLog dayBefore) async {
    if (before.reps == 0) {
      cards.remove(before.id);
      await _delete('card', before.id);
    } else {
      cards[before.id] = before;
      await _put('card', before.id, before.toJson());
    }
    await _saveToday(dayBefore);
  }

  int get learnedCount => cards.values.where((c) => !c.learning).length;
  int get matureCount => cards.values.where((c) => c.mature).length;
  int get knownCount => _live('known').length;

  // ---- Günlük rutin

  List<Block> get todayBlocks => blocksFor(now().weekday, dailyMinutes);
  bool isDone(Block b) => today.done.contains(b.id.name);

  Future<void> setDone(BlockId id, bool done) {
    final d = today;
    done ? d.done.add(id.name) : d.done.remove(id.name);
    return _saveToday(d);
  }

  Future<void> addMinutes(
    BlockId id,
    int min, {
    bool done = true,
    bool talk = false,
  }) {
    final d = today;
    if (min > 0) d.minutes[id.name] = (d.minutes[id.name] ?? 0) + min;
    if (done) d.done.add(id.name);
    if (talk) d.talks++;
    return _saveToday(d);
  }

  /// Uygulama kapansa da süren bloğun başlangıcı kaybolmaz.
  ({BlockId block, DateTime start})? get running {
    final v = _get<String?>('running', null);
    if (v == null) return null;
    final f = v.split('|');
    return (
      block: BlockId.values.byName(f[0]),
      start: DateTime.fromMillisecondsSinceEpoch(int.parse(f[1])),
    );
  }

  Future<void> startBlock(BlockId b) =>
      setting('running', '${b.name}|${now().millisecondsSinceEpoch}');
  Future<void> stopBlock() => setting('running', null);

  // ---- Defter

  List<ErrorNote> get errors => [
    for (final e in _live('error').entries)
      ErrorNote(
        e.key,
        e.value['wrong'] as String,
        e.value['right'] as String,
        e.value['topic'] as String,
        e.value['note'] as String? ?? '',
        DateTime.fromMillisecondsSinceEpoch(e.value['at'] as int),
      ),
  ]..sort((a, b) => b.at.compareTo(a.at));

  Future<void> saveError({
    ErrorNote? old,
    required String wrong,
    required String right,
    required String topic,
    String note = '',
  }) => _put('error', old?.id ?? _newId(), {
    'wrong': wrong.trim(),
    'right': right.trim(),
    'topic': topic,
    'note': note.trim(),
    'at': (old?.at ?? now()).millisecondsSinceEpoch,
  });

  Future<void> deleteError(String id) => _delete('error', id);

  /// Son 30 günde en çok hata yapılan konu.
  (String, int)? get topErrorTopic {
    final since = addDays(now(), -30);
    final n = <String, int>{};
    for (final e in errors.where((e) => e.at.isAfter(since))) {
      n[e.topic] = (n[e.topic] ?? 0) + 1;
    }
    if (n.isEmpty) return null;
    final top = n.entries.reduce((a, b) => b.value > a.value ? b : a);
    return (top.key, top.value);
  }

  List<Writing> get writings => [
    for (final e in _live('writing').entries)
      Writing(
        e.key,
        e.value['prompt'] as String,
        e.value['text'] as String,
        DateTime.fromMillisecondsSinceEpoch(e.value['at'] as int),
      ),
  ]..sort((a, b) => b.at.compareTo(a.at));

  Future<String> saveWriting({
    Writing? old,
    String? id,
    required String prompt,
    required String text,
  }) async {
    final key = old?.id ?? id ?? _newId();
    await _put('writing', key, {
      'prompt': prompt,
      'text': text,
      'at': (old?.at ?? now()).millisecondsSinceEpoch,
    });
    return key;
  }

  Future<void> deleteWriting(String id) => _delete('writing', id);

  // ---- Kayıtlar ve ölçüm

  List<Recording> get recordings => [
    for (final e in _live('rec').entries)
      Recording(
        e.key,
        e.value['kind'] as String,
        e.value['topic'] as String,
        e.value['file'] as String,
        e.value['sec'] as int,
        DateTime.fromMillisecondsSinceEpoch(e.value['at'] as int),
      ),
  ]..sort((a, b) => a.at.compareTo(b.at));

  Future<void> addRecording(String kind, String topic, String file, int sec) =>
      _put('rec', _newId(), {
        'kind': kind,
        'topic': topic,
        'file': file,
        'sec': sec,
        'at': now().millisecondsSinceEpoch,
      });

  Future<void> deleteRecording(String id) => _delete('rec', id);

  List<LevelTest> get tests => [
    for (final e in _live('test').entries)
      LevelTest(
        e.key,
        e.value['score'] as int,
        DateTime.fromMillisecondsSinceEpoch(e.value['at'] as int),
      ),
  ]..sort((a, b) => a.at.compareTo(b.at));

  Future<void> addTest(int score) => _put('test', _newId(), {
    'score': score,
    'at': now().millisecondsSinceEpoch,
  });
  Future<void> deleteTest(String id) => _delete('test', id);

  bool canDo(int stage, int i) => _live('cando').containsKey('$stage:$i');
  Future<void> setCanDo(int stage, int i, bool v) =>
      v ? _put('cando', '$stage:$i', {}) : _delete('cando', '$stage:$i');

  /// Pazartesiyle başlayan haftanın özeti.
  ({int minutes, int learned, int talks, int activeDays, List<int> perDay})
  week([int back = 0]) {
    final t = dayOf(now());
    final monday = addDays(t, 1 - t.weekday - 7 * back);
    final end = addDays(monday, 7);
    final logs = [
      for (var i = 0; i < 7; i++) days[dayKey(addDays(monday, i))] ?? DayLog(),
    ];
    return (
      minutes: logs.fold(0, (a, d) => a + d.total),
      learned: cards.values
          .where(
            (c) => !c.introduced.isBefore(monday) && c.introduced.isBefore(end),
          )
          .length,
      talks: logs.fold(0, (a, d) => a + d.talks),
      activeDays: logs.where((d) => d.active).length,
      perDay: [for (final d in logs) d.total],
    );
  }

  // ---- Yedek

  String exportJson() => jsonEncode({
    'app': 'aralik',
    'version': 1,
    'rows': {
      for (final k in _rows.entries)
        if (!_localOnly.contains(k.key)) k.key: k.value,
    },
  });

  /// Yedeği birleştirir: her kayıtta yeni olan kazanır, günler toplanmadan eşlenir.
  Future<void> importJson(String source) async {
    final Object? data;
    try {
      data = jsonDecode(source);
    } on FormatException {
      throw const FormatException('Bu dosya bir Kelime Defteri yedeği değil.');
    }
    if (data is! Map || data['app'] != 'aralik' || data['rows'] is! Map) {
      throw const FormatException('Bu dosya bir Kelime Defteri yedeği değil.');
    }
    final changed = <(String, String, Map<String, dynamic>)>[];
    for (final kind in (data['rows'] as Map).entries) {
      if (!_kinds.contains(kind.key) || _localOnly.contains(kind.key)) continue;
      for (final e in (kind.value as Map).entries) {
        final k = kind.key as String, id = e.key as String;
        final theirs = (e.value as Map).cast<String, dynamic>();
        final ours = _rows[k]?[id];
        // Cihaza özel ayarlar: süren blok ve hatırlatıcı.
        if (k == 'set' && (id == 'running' || id.startsWith('reminder'))) {
          continue;
        }
        if (k == 'day' && ours != null) {
          final m = DayLog(ours).merge(DayLog(theirs)).toJson();
          m['u'] = max(ours['u'] as int, theirs['u'] as int);
          changed.add((k, id, m));
        } else if (ours == null || (theirs['u'] as int) > (ours['u'] as int)) {
          changed.add((k, id, theirs));
        }
      }
    }
    await _db.transaction((txn) async {
      final b = txn.batch();
      for (final (k, id, j) in changed) {
        b.insert('kv', {
          'kind': k,
          'id': id,
          'json': jsonEncode(j),
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await b.commit(noResult: true);
    });
    for (final (k, id, j) in changed) {
      (_rows[k] ??= {})[id] = j;
    }
    _rebuild();
    notifyListeners();
  }

  Future<void> close() => _db.close();
}
