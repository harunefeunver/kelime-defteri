/// Öğrenme planının uygulamada kullanılan içeriği.
/// Kaynak: "En Hızlı Yoldan İngilizce Öğrenme Planı".
library;

const cefr = ['A1', 'A2', 'B1', 'B2', 'C1'];

class Stage {
  const Stage(this.name, this.from, this.to, this.low, this.high, this.time1, this.time2, this.deck, this.goals, this.focus);
  final String name, from, to, time1, time2, focus;
  final int low, high; // kelime hedefi
  final List<String> deck, goals;
}

const stages = [
  Stage('0 → A1', 'Sıfır', 'A1', 0, 1000, '3–4 ay', '1,5–2 ay', ['A1'],
      ['Kendini tanıtmak', 'Basit sorular sormak ve cevaplamak'],
      'Telaffuz ve seslerin temeli, en sık 500 kelime, temel cümle kalıpları (to be, present simple, soru cümlesi). Girdi için çok kolay, resimli içerik ve yeni başlayanlara yönelik podcastler.'),
  Stage('A1 → A2', 'A1', 'A2', 1000, 2000, '3–4 ay', '1,5–2 ay', ['A1', 'A2'],
      ['Günlük işleri halletmek (alışveriş, yol, iş)', 'Kısa mesaj yazmak'],
      'Geçmiş ve gelecek zaman, kademeli okuma kitaplarının ilk seviyeleri. Her gün 10 dakika shadowing ile dinlemeyi aç.'),
  Stage('A2 → B1', 'A2', 'B1', 2000, 3000, '5–7 ay', '3–4 ay', ['A2', 'B1'],
      ['Bilinen konularda sohbet etmek', 'Yavaş ve net konuşmayı anlamak', 'Deneyimlerini anlatmak'],
      'Kelime sayısını 3000’e çıkar, haftada 2 kez konuşma partneri, öğrenciler için yapılmış haber ve podcastler. Kısa yazılar yazıp düzelttir.'),
  Stage('B1 → B2', 'B1', 'B2', 3000, 5000, '5–7 ay', '3–4 ay', ['B1', 'B2'],
      ['Ana dili İngilizce olanlarla zorlanmadan konuşmak', 'Dizi ve haberleri büyük ölçüde anlamak', 'Fikrini savunmak'],
      'Altyazılı dizi ve YouTube’dan altyazısıza geçiş, günde en az 30 dakika dinleme, 4/3/2 konuşma egzersizi, kendi alanındaki İngilizce içerikler.'),
  Stage('B2 → C1', 'B2', 'C1', 5000, 8000, '6–8 ay', '3–5 ay', ['B2', 'C1'],
      ['Karmaşık konularda akıcı konuşmak', 'Uzun metinleri ve deyimleri anlamak', 'İşte ve akademide İngilizce kullanmak'],
      'Ana dili İngilizce olanlar için yapılmış içerik, uzun makale ve kitaplar, kalıp ifadeler ve deyimler, fikir savunan yazılar, shadowing ile telaffuz ve akıcılık.'),
];

/// EF SET 50 puanı → (CEFR, aşama sırası).
(String, int) efset(int score) => switch (score) {
      <= 30 => ('A1', 1),
      <= 40 => ('A2', 2),
      <= 50 => ('B1', 3),
      <= 60 => ('B2', 4),
      <= 70 => ('C1', 4),
      _ => ('C2', 4),
    };

class Block {
  const Block(this.id, this.title, this.minutes, this.what);
  final String id, title, what;
  final int minutes;
}

class Output {
  const Output(this.title, this.speaking, {this.fluency = false});
  final String title;
  final bool speaking, fluency;
}

const _outputs = [
  Output('4/3/2 konuşma egzersizi, kayıt al', true, fluency: true),
  Output('150–250 kelimelik yazı, Write & Improve ile düzelt', false),
  Output('Konuşma partneri ya da öğretmenle konuşma', true),
  Output('Dinlediğin bir bölümü sesli özetle, kayıt al', true),
  Output('Haftanın hatalarından gramer tekrarı ve yeniden yazma', false),
  Output('Konuşma partneri ya da öğretmenle konuşma', true),
  Output('Haftalık kontrol', false),
];
Output outputFor(int weekday) => _outputs[weekday - 1];

List<Block> blocksFor(int weekday, int hours) {
  if (weekday == DateTime.sunday) {
    return [
      Block('vocab', 'Kelime', hours == 1 ? 15 : 20, 'Sadece tekrar'),
      const Block('fun', 'Keyif için', 30, 'Dizi ya da kitap'),
      const Block('check', 'Haftalık kontrol', 5, 'Saat, kelime ve konuşma sayına bak'),
    ];
  }
  final out = outputFor(weekday).title;
  return hours == 1
      ? [
          const Block('vocab', 'Kelime', 15, 'Önce tekrarlar, sonra yeni kartlar'),
          const Block('listen', 'Dinleme', 20, 'Seviyene uygun podcast ya da video'),
          const Block('read', 'Okuma', 10, 'Kademeli kitap ya da kolay haber'),
          Block('output', 'Konuşma ve yazma', 15, out),
        ]
      : [
          const Block('vocab', 'Kelime', 20, 'Önce tekrarlar, sonra yeni kartlar'),
          const Block('listen', 'Dinleme', 40, '10 dk shadowing, 30 dk podcast, dizi ya da YouTube'),
          const Block('read', 'Okuma', 25, 'Kitap ya da makale, bilmediklerini deftere ekle'),
          Block('output', 'Konuşma ve yazma', 25, out),
          const Block('grammar', 'Hata defteri ve gramer', 10, 'Günün hatalarını yaz, bir konuya bak'),
        ];
}

int weeklyTargetMinutes(int hours) => [
      for (var d = 1; d <= 7; d++) ...blocksFor(d, hours).map((b) => b.minutes),
    ].fold(0, (a, b) => a + b);

const blockNames = {
  'vocab': 'Kelime', 'listen': 'Dinleme', 'read': 'Okuma', 'output': 'Konuşma ve yazma',
  'grammar': 'Gramer', 'fun': 'Keyif', 'check': 'Kontrol',
};

/// Sayaç ekranında ve rehberde gösterilen çalışma biçimleri.
const howTo = <String, List<String>>{
  'vocab': [
    'Kelimeyi okuyarak değil, karta bakıp cevabı hatırlamaya çalışarak çalış.',
    'Okurken ya da dinlerken en az iki kez gördüğün kelimeyi karta ekle. Bir kez gördüğünü atla.',
    'Günlük yeni kart sayısını sabit tut (10–20).',
  ],
  'listen': [
    'Önce altyazısız dinle.',
    'Sonra İngilizce altyazıyla ya da metinle dinle.',
    'Anlamadığın yerleri çöz.',
    'Yine altyazısız dinle. Söylenenin kabaca %90’ını anlamıyorsan daha kolay bir şey seç.',
  ],
  'read': [
    'Sayfadaki kelimelerin %98’ini bildiğin kitapları seç; çok ve hızlı oku.',
    'Haftada 1–2 kez biraz zor bir metni kelime kelime çöz ve yeni kalıpları karta ekle.',
  ],
  'fluency': [
    'Bir konuyu 4 dakikada anlat. Telefonunla kayıt al.',
    'Aynısını 3 dakikada anlat.',
    'Aynısını 2 dakikada anlat, sonra bu kaydı dinle.',
  ],
  'talk': [
    'Senden hatalarını düzeltmesini, mümkünse doğrusunu hemen söylemek yerine ipucu vermesini iste.',
    'Takıldığın ve yanlış söylediğin cümleleri hata defterine yaz.',
  ],
  'summary': ['Dinlediğin ya da okuduğun şeyi 1–2 dakikada kendi cümlelerinle anlat.', 'Kayıt al ve bir kez dinle.'],
  'write': [
    '150–250 kelime yaz: günlük, e-posta ya da bir konu hakkında fikrin.',
    'Write & Improve ile geri bildirim al, düzeltilmiş halini yeniden yaz.',
    'Sık tekrarladığın hataları hata defterine ekle.',
  ],
  'grammar': [
    'En çok yaptığın hata bu haftanın konusu olsun.',
    'Kuralı oku, sonra 5–10 örnek cümle kur.',
    'Bu cümleleri konuşurken kullanmaya çalış.',
  ],
  'pronounce': [
    'Emin olmadığın kelimenin nasıl söylendiğini YouGlish’te dinle.',
    'Shadowing: 1–2 dakikalık bir kaydı metinle birkaç kez dinle, sonra konuşmacıyla aynı anda tekrar et.',
    'Türkçede olmayan seslere (th, w ile v farkı, kısa ve uzun ünlüler) özellikle çalış.',
  ],
  'fun': ['Hafif gün: İngilizce bir dizi ya da kitap seç ve keyfini çıkar.'],
  'check': ['İlerleme sekmesinde bu haftanın saatine, kelimelerine ve konuşma sayısına bak.'],
};

const guideSections = [
  ('Kelime', 'vocab'), ('Dinleme', 'listen'), ('Okuma', 'read'), ('Konuşma: 4/3/2', 'fluency'),
  ('Konuşma: partnerle', 'talk'), ('Yazma', 'write'), ('Gramer', 'grammar'), ('Telaffuz', 'pronounce'),
];

const mistakes = [
  ('Tekrar okumak ve altını çizmek', 'Tanıdık gelmek bilmek değildir. Kendini sınamadan geçen tekrar çok az kalıcıdır.'),
  ('Sadece gramer çalışmak', 'Kuralı bilmek konuşabilmek demek değil.'),
  ('Çok zor içerikle başlamak', 'Seviyene uygun içerik seç.'),
  ('Konuşmayı ertelemek', 'A2’den itibaren konuşmaya başla.'),
  ('Her gün yeni uygulama denemek', 'Bir dinleme kaynağı ve bir konuşma yolu seç, en az 8 hafta değiştirme.'),
  ('Çok yeni kart açmak', 'Günde 50 yeni kart birkaç hafta sonra saatlerce tekrar demek.'),
  ('Hatalardan korkmak', 'Hatanı yaz, düzelt, tekrar kullan.'),
  ('Düzensiz çalışmak', 'Haftada bir 7 saat, her gün 1 saatten çok daha az kalıcıdır.'),
];

const speakingTopics = [
  'A trip you will never forget', 'What you did last weekend', 'A person who influenced you',
  'Your job or studies, explained to a child', 'A film or series you recommend', 'Your city: the best and the worst',
  'A problem you solved recently', 'How you would spend a free month', 'A habit you want to change',
  'Technology you could not live without', 'A decision you regret', 'The best meal you have ever had',
  'Is working from home a good idea?', 'Something you are learning now', 'What you wanted to be as a child',
  'Should social media have an age limit?',
];

const errorTopics = [
  'Zamanlar', 'Edatlar', 'a / an / the', 'Kelime seçimi', 'Kelime sırası', 'Telaffuz', 'Yazım', 'Diğer',
];

class Resource {
  const Resource(this.name, this.url, this.what, this.level, this.cost, this.skills);
  final String name, url, what, level, cost;
  final List<String> skills;
}

const resources = [
  Resource('Oxford 3000 ve 5000', 'https://www.oxfordlearnersdictionaries.com/about/wordlists/oxford3000-5000',
      'Hangi kelimeyi önce öğreneceğini gösteren sıklık listesi', 'A1–C1', 'Ücretsiz', ['vocab']),
  Resource('British Council LearnEnglish', 'https://learnenglish.britishcouncil.org/',
      'Dinleme, okuma, yazma, gramer ve kelime alıştırmaları', 'A1–C1', 'Ücretsiz, canlı dersler ücretli', ['listen', 'read', 'grammar']),
  Resource('ELLLO', 'https://www.elllo.org/', '3000’den fazla dinleme dersi; çoğunda metin ve mini test', 'A1–C1', 'Ücretsiz', ['listen']),
  Resource('6 Minute English (BBC)', 'https://podcasts.apple.com/podcast/262026947?l=en', 'Günlük 6 dakikalık dinleme', 'A2–B2',
      'Ücretsiz podcast', ['listen', 'summary']),
  Resource('Öğrenciler için YouTube kanalları', 'https://www.ef.com/wwen/blog/language/best-youtube-channels-to-learn-english-at-home/',
      'BBC Learning English, Easy English, Jennifer ESL ve diğerleri', 'A2–C1', 'Ücretsiz', ['listen', 'fun']),
  Resource('Rachel’s English', 'https://rachelsenglish.com/', 'Amerikan telaffuzu; video ve podcast', 'B1–C1',
      'Ücretsiz, kursları ücretli', ['pronounce']),
  Resource('YouGlish', 'https://youglish.com/', 'Bir kelimenin gerçek videolarda söylenişi', 'Hepsi', 'Ücretsiz', ['pronounce']),
  Resource('Language Reactor', 'https://chromewebstore.google.com/detail/language-reactor/hoombieeljmmljlkjmnheibnpciblicm?hl=en',
      'Netflix ve YouTube’da çift dilli altyazı (bilgisayarda Chrome)', 'B1–C1', 'Temel kullanım ücretsiz', ['listen', 'fun']),
  Resource('Graded Reading', 'https://www.eslreading.org/home/readers.html', 'Seviyeye göre kısa hikayeler', 'A1–C1', 'Ücretsiz', ['read', 'fun']),
  Resource('Paul Nation’ın okuma kitapları', 'https://www.wgtn.ac.nz/lals/resources/paul-nations-resources/readers',
      '1200 kelimelik dağarcıkla yazılmış 2 kitap (PDF)', 'A2–B1', 'Ücretsiz', ['read']),
  Resource('Write & Improve', 'https://writeandimprove.com/free', 'Yazına anında geri bildirim ve seviye tahmini', 'A1–C1',
      'Ücretsiz', ['write', 'grammar']),
  Resource('HelloTalk ve Tandem', 'https://www.talkdrill.com/blog/compare/hellotalk-vs-tandem/', 'Konuşma partneri bulmak için iki uygulamanın karşılaştırması',
      'A2–C1', 'Ücretsiz sürüm yeterli', ['talk']),
  Resource('EF SET', 'https://www.efset.org/cefr/', 'Seviye testi', 'Hepsi', 'Ücretsiz', ['check']),
];

/// Bugünün çıktı bloğuna uyan rehber bölümü.
String guideKey(String block, int weekday) => block != 'output'
    ? block
    : switch (weekday) { 1 => 'fluency', 2 => 'write', 4 => 'summary', 5 => 'grammar', _ => 'talk' };

const weekdays = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];
const months = ['Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', 'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'];
String trDate(DateTime d, {bool day = false}) => '${d.day} ${months[d.month - 1]}${day ? ' ${weekdays[d.weekday - 1]}' : ''}';
String trMinutes(int seconds) {
  final m = (seconds / 60).round();
  if (m < 60) return '$m dk';
  return m % 60 == 0 ? '${m ~/ 60} sa' : '${m ~/ 60} sa ${m % 60} dk';
}
