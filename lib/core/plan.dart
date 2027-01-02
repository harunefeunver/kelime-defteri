/// Aşamalar, günlük rutin ve önerilen kaynaklar.
library;

const levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

/// EF SET 50 puanını seviyeye çevirir (EF SET aralıkları).
String levelForScore(int s) => s <= 30
    ? 'A1'
    : s <= 40
    ? 'A2'
    : s <= 50
    ? 'B1'
    : s <= 60
    ? 'B2'
    : s <= 70
    ? 'C1'
    : 'C2';

class Stage {
  const Stage(
    this.name,
    this.from,
    this.canDo,
    this.words,
    this.time60,
    this.time120,
    this.focus, {
    required this.hint,
  });
  final String name;

  /// Bu aşamada yeni kelimelerin başladığı seviye.
  final String from;
  final List<String> canDo;
  final String words;
  final String time60;
  final String time120;
  final String focus;

  /// Kendi aşamasını seçen kişi için kısa tarif.
  final String hint;
}

const stages = [
  Stage(
    '0 → A1',
    'A1',
    ['Kendimi tanıtabiliyorum', 'Basit sorular sorup cevaplayabiliyorum'],
    '500–1000',
    '3–4 ay',
    '1,5–2 ay',
    'Seslerin temeli, en sık 500 kelime ve temel cümle kalıpları. Çok kolay, resimli içerik ve yeni başlayan podcastleri dinle.',
    hint: 'İngilizceye yeni başlıyorum ya da çok az kelime biliyorum.',
  ),
  Stage(
    'A1 → A2',
    'A1',
    [
      'Alışveriş, yol ve iş gibi günlük işleri halledebiliyorum',
      'Kısa mesaj yazabiliyorum',
    ],
    '1000–2000',
    '3–4 ay',
    '1,5–2 ay',
    'Geçmiş ve gelecek zaman, kademeli kitapların ilk seviyeleri, her gün 10 dakika shadowing.',
    hint: 'Basit cümleler kurabiliyorum, günlük işlerde zorlanıyorum.',
  ),
  Stage(
    'A2 → B1',
    'A2',
    [
      'Bildiğim konularda sohbet edebiliyorum',
      'Yavaş ve net konuşmayı anlıyorum',
      'Deneyimlerimi anlatabiliyorum',
    ],
    '2000–3000',
    '5–7 ay',
    '3–4 ay',
    'Haftada 2 kez konuşma partneri, öğrenciler için haber ve podcastler, kısa yazılar yazıp düzelttirmek.',
    hint: 'Günlük konuşmaları anlıyorum, uzun sohbette takılıyorum.',
  ),
  Stage(
    'B1 → B2',
    'B1',
    [
      'Ana dili İngilizce olanlarla zorlanmadan konuşabiliyorum',
      'Dizi ve haberleri büyük ölçüde anlıyorum',
      'Fikrimi savunabiliyorum',
    ],
    '3000–5000',
    '5–7 ay',
    '3–4 ay',
    'Altyazılıdan altyazısıza geçiş, günde en az 30 dakika dinleme, 4/3/2 egzersizi ve kendi alanındaki İngilizce içerikler.',
    hint: 'Bildiğim konularda konuşabiliyorum, dizi ve haberler zor geliyor.',
  ),
  Stage(
    'B2 → C1',
    'B2',
    [
      'Karmaşık konularda akıcı konuşabiliyorum',
      'Uzun metinleri ve deyimleri anlıyorum',
      'İşte ve akademide İngilizce kullanabiliyorum',
    ],
    '5000–8000',
    '6–8 ay',
    '3–5 ay',
    'Ana dili İngilizce olanlar için yapılmış içerik, uzun makaleler, kalıp ifadeler, fikir savunan yazılar ve shadowing.',
    hint: 'Rahat anlıyor ve konuşuyorum, daha akıcı ve zengin olmak istiyorum.',
  ),
  Stage(
    'C1 → C2',
    'C1',
    [
      'İnce anlam farklarını ve imaları yakalıyorum',
      'Her konuda doğal ve kesin bir dille yazabiliyorum',
      'Hızlı ve aksanlı konuşmaları rahatça izliyorum',
    ],
    '8000+',
    '10–13 ay',
    '5–7 ay',
    'Edebiyat, köşe yazıları ve uzmanlık metinleri, az kullanılan kelimeler, üslup çalışması ve ana dili İngilizce olanlarla tartışma.',
    hint: 'Neredeyse her şeyi anlıyorum, nadir kelimeleri ve üslubu geliştirmek istiyorum.',
  ),
];

/// Ölçülen seviyeden başlanacak aşama: B1 çıkan biri "B1 → B2"den başlar.
int stageForLevel(String level) => switch (level) {
  'A1' => 1,
  'A2' => 2,
  'B1' => 3,
  'B2' => 4,
  _ => 5,
};

enum BlockId { vocab, listen, read, output, errors, fun, weekly }

/// Çıktı bloğunda o gün ne yapılacağı.
enum OutputTask { fourThreeTwo, writing, partner, summary, grammar }

OutputTask? outputFor(int weekday) => switch (weekday) {
  DateTime.monday => OutputTask.fourThreeTwo,
  DateTime.tuesday => OutputTask.writing,
  DateTime.wednesday || DateTime.saturday => OutputTask.partner,
  DateTime.thursday => OutputTask.summary,
  DateTime.friday => OutputTask.grammar,
  _ => null,
};

class Block {
  const Block(this.id, this.title, this.detail, this.minutes, {this.task});
  final BlockId id;
  final String title;
  final String detail;
  final int minutes;
  final OutputTask? task;
}

List<Block> blocksFor(int weekday, int dailyMinutes) {
  final long = dailyMinutes >= 120;
  final vocab = Block(
    BlockId.vocab,
    'Kelime tekrarı',
    'Önce günün tekrarları, sonra yeni kelimeler',
    long ? 20 : 15,
  );
  if (weekday == DateTime.sunday) {
    return [
      const Block(
        BlockId.vocab,
        'Kelime tekrarı',
        'Hafif gün: sadece tekrarlar',
        15,
      ),
      const Block(
        BlockId.fun,
        'Keyif için İngilizce',
        'Sevdiğin bir dizi ya da kitap',
        30,
      ),
      const Block(
        BlockId.weekly,
        'Haftalık kontrol',
        'Haftaya bak, rutini ayarla',
        5,
      ),
    ];
  }
  final task = outputFor(weekday)!;
  final (title, detail) = switch (task) {
    OutputTask.fourThreeTwo => (
      '4/3/2 konuşma',
      'Aynı konuyu 4, 3 ve 2 dakikada anlat',
    ),
    OutputTask.writing => ('Yazı', '150–250 kelime yaz, sonra düzelt'),
    OutputTask.partner => (
      'Konuşma partneri',
      '20–30 dakika konuş, hatalarını düzeltmesini iste',
    ),
    OutputTask.summary => (
      'Sesli özet',
      'Dinlediğin bir bölümü kendi cümlelerinle anlat',
    ),
    OutputTask.grammar => (
      'Hata ve gramer tekrarı',
      'Haftanın hatalarını çöz, cümleleri yeniden yaz',
    ),
  };
  return [
    vocab,
    Block(
      BlockId.listen,
      'Dinleme',
      long
          ? '10 dk shadowing, 30 dk podcast ya da dizi'
          : 'Podcast ya da video',
      long ? 40 : 20,
    ),
    Block(
      BlockId.read,
      'Okuma',
      long
          ? 'Kitap ya da makale, yeni kelimeleri karta ekle'
          : 'Kademeli kitap ya da kolay haber',
      long ? 25 : 10,
    ),
    Block(BlockId.output, title, detail, long ? 25 : 15, task: task),
    if (long)
      const Block(
        BlockId.errors,
        'Hata defteri',
        'Günün hatalarını yaz, bir gramer konusuna bak',
        10,
      ),
  ];
}

/// Zamanlayıcı ekranında gösterilen adımlar.
List<String> stepsFor(Block b, {required bool long}) => switch (b.id) {
  BlockId.listen => [
    if (long) 'İlk 10 dakika shadowing: metne bak, sonra konuşmacıyla aynı anda tekrar et.',
    'Altyazısız dinle.',
    'İngilizce altyazıyla ya da metinle dinle.',
    'Anlamadığın yerleri çöz.',
    'Yeniden altyazısız dinle.',
  ],
  BlockId.read => [
    'Sayfadaki kelimelerin neredeyse hepsini bildiğin bir metin seç.',
    'Sözlüğe nadiren bakarak hızlı oku.',
    'İkinci kez karşına çıkan kelimeyi karta ekle.',
  ],
  BlockId.fun => [
    'Keyif alacağın bir şey seç, not tutma.',
    'Altyazı gerekirse İngilizce olsun.',
  ],
  BlockId.output => [
    'Konuşmaya başlamadan bir konu belirle.',
    'Hatanı hemen düzeltmek yerine ipucu vermesini iste.',
    'Bittiğinde en az bir hatanı deftere yaz.',
  ],
  _ => const [],
};

const speakTopics = [
  'A decision that changed my life',
  'What I do on a typical working day',
  'A film or series I would recommend',
  'The best trip I have ever had',
  'How technology has changed my work',
  'A problem in my city and how to solve it',
  'Something I learned recently',
  'Should people work from home?',
  'A person who influenced me',
  'My plans for the next five years',
  'A time I failed and what I learned',
  'What makes a good friend?',
];

/// Aylık kayıt hep aynı konuda yapılır ki karşılaştırılabilsin.
const monthlyTopic = 'Who I am, what I do and why I am learning English';

const writingTopics = [
  'Describe your week in an email to a friend.',
  'Is social media good or bad for us? Give reasons.',
  'Write about a skill you would like to learn.',
  'Write an email asking your manager for a day off.',
  'What is the best way to learn a language?',
  'Describe a place that is important to you.',
  'Should public transport be free? Explain your opinion.',
  'Write a review of something you watched or read.',
];

const errorTopics = [
  'Zamanlar',
  'Articles (a, an, the)',
  'Edatlar',
  'Kelime seçimi',
  'Kelime sırası',
  'Fiil kalıpları',
  'Soru ve olumsuz',
  'Koşul cümleleri',
  'Telaffuz',
  'Yazım',
  'Diğer',
];

enum Skill {
  listen('Dinleme'),
  read('Okuma'),
  speak('Konuşma'),
  write('Yazma'),
  pronounce('Telaffuz'),
  test('Seviye testi'),
  words('Kelime listesi');

  const Skill(this.label);
  final String label;
}

class Resource {
  const Resource(
    this.id,
    this.skill,
    this.name,
    this.what,
    this.level,
    this.cost,
    this.url,
  );
  final String id;
  final Skill skill;
  final String name;
  final String what;
  final String level;
  final String cost;
  final String url;
}

const resources = [
  Resource(
    '6min',
    Skill.listen,
    '6 Minute English',
    'BBC’nin 6 dakikalık dinleme bölümleri',
    'A2–B2',
    'Ücretsiz',
    'https://podcasts.apple.com/podcast/262026947?l=en',
  ),
  Resource(
    'elllo',
    Skill.listen,
    'ELLLO',
    '3000’den fazla ders, çoğunda metin ve mini test',
    'A1–C1',
    'Ücretsiz',
    'https://www.elllo.org/',
  ),
  Resource(
    'bc',
    Skill.listen,
    'British Council LearnEnglish',
    'Dinleme, okuma, yazma ve gramer alıştırmaları',
    'A1–C1',
    'Ücretsiz',
    'https://learnenglish.britishcouncil.org/',
  ),
  Resource(
    'yt',
    Skill.listen,
    'YouTube kanalları',
    'BBC Learning English, Easy English, Jennifer ESL',
    'A2–C1',
    'Ücretsiz',
    'https://www.ef.com/wwen/blog/language/best-youtube-channels-to-learn-english-at-home/',
  ),
  Resource(
    'lr',
    Skill.listen,
    'Language Reactor',
    'Netflix ve YouTube’da çift altyazı (bilgisayarda Chrome)',
    'B1–C1',
    'Temel kullanım ücretsiz',
    'https://chromewebstore.google.com/detail/language-reactor/hoombieeljmmljlkjmnheibnpciblicm?hl=en',
  ),
  Resource(
    'graded',
    Skill.read,
    'Graded Reading',
    'Seviyeye göre kısa hikâyeler ve kitap bölümleri',
    'A1–C1',
    'Ücretsiz',
    'https://www.eslreading.org/home/readers.html',
  ),
  Resource(
    'nation',
    Skill.read,
    'Paul Nation kitapları',
    '1200 kelimeyle yazılmış 2 kitap (PDF)',
    'A2–B1',
    'Ücretsiz',
    'https://www.wgtn.ac.nz/lals/resources/paul-nations-resources/readers',
  ),
  Resource(
    'tandem',
    Skill.speak,
    'HelloTalk ve Tandem',
    'Ana dili İngilizce olanlarla konuşma değişimi',
    'A2–C1',
    'Ücretsiz sürüm yeterli',
    'https://www.talkdrill.com/blog/compare/hellotalk-vs-tandem/',
  ),
  Resource(
    'wi',
    Skill.write,
    'Write & Improve',
    'Yazına anında geri bildirim ve seviye tahmini',
    'A1–C1',
    'Ücretsiz',
    'https://writeandimprove.com/free',
  ),
  Resource(
    'youglish',
    Skill.pronounce,
    'YouGlish',
    'Kelimeyi gerçek videolarda duy',
    'Hepsi',
    'Ücretsiz',
    'https://youglish.com/',
  ),
  Resource(
    'rachel',
    Skill.pronounce,
    'Rachel’s English',
    'Amerikan telaffuzu videoları',
    'B1–C1',
    'Ücretsiz',
    'https://rachelsenglish.com/',
  ),
  Resource(
    'efset',
    Skill.test,
    'EF SET 50',
    '50 dakika, okuma ve dinleme',
    'Hepsi',
    'Ücretsiz',
    'https://www.efset.org/cefr/',
  ),
  Resource(
    'camb',
    Skill.test,
    'Cambridge genel test',
    'Hızlı bir kontrol',
    'Hepsi',
    'Ücretsiz',
    'https://cambridgeenglish.org/test-your-english/adult-learners/',
  ),
  Resource(
    'oxford',
    Skill.words,
    'Oxford 3000 ve 5000',
    'Hangi kelimeyi önce öğreneceğini gösteren liste',
    'A1–C1',
    'Ücretsiz',
    'https://www.oxfordlearnersdictionaries.com/about/wordlists/oxford3000-5000',
  ),
];
