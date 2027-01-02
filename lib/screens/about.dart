import 'package:material_ui/material_ui.dart';

import '../ui/common.dart';
import '../ui/theme.dart';

const _sources = [
  (
    'CEFR-J ve Octanove listeleri',
    'https://github.com/openlanguageprofiles/olp-en-cefrj',
  ),
  ('Tatoeba cümleleri', 'https://tatoeba.org'),
  (
    'CMU Pronouncing Dictionary',
    'http://www.speech.cs.cmu.edu/cgi-bin/cmudict',
  ),
  ('CC BY-SA 4.0 lisansı', 'https://creativecommons.org/licenses/by-sa/4.0/'),
  ('CC BY 2.0 FR lisansı', 'https://creativecommons.org/licenses/by/2.0/fr/'),
];

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    return Scaffold(
      appBar: AppBar(title: const Text('Gizlilik ve lisanslar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
        children: [
          const SectionTitle('Gizlilik'),
          Panel(
            child: Text(
              'Hesap açman gerekmez. Kelimelerin, yazıların, ses kayıtların ve istatistiklerin yalnızca bu cihazda durur; bize ya da başkasına gönderilmez. Uygulamada reklam ve izleme yoktur.\n\n'
              'Mikrofon yalnızca konuşma egzersizini kaydederken kullanılır. Dış bağlantılar tarayıcında açılır ve o sitelerin kendi kuralları geçerlidir.\n\n'
              'Uygulamayı silersen veriler de silinir. Saklamak istersen önce yedek al.',
              style: t.bodyMedium,
            ),
          ),
          const SectionTitle('Yöntem'),
          Panel(
            child: Text(
              'Kelimeler aralıklı tekrarla sorulur: hatırladıkça aralık açılır, unutunca kısalır. Seviye etiketleri ve kısa seviye testi yaklaşıktır, resmi bir belge yerine geçmez.',
              style: t.bodyMedium,
            ),
          ),
          const SectionTitle('Kelime destesi'),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kelime listesi CEFR-J Wordlist 1.5 (Yukio Tono, Tokyo University of Foreign Studies) ve Octanove Vocabulary Profile C1/C2 listelerinden derlendi. Örnek cümlelerin çoğu Tatoeba\'dan, okunuşların çoğu CMU Pronouncing Dictionary\'den geliyor.\n\n'
                  'Türkçe anlamlar yapay zekâ yardımıyla yazıldı ve hata içerebilir; emin olmadığın kelimeye sözlükten de bak. Çoğu kelimede Amerikan, bir bölümünde İngiliz okunuşu var.\n\n'
                  'Deste CC BY-SA 4.0 lisansıyla sunulur: kaynak göstererek ve aynı lisansla paylaşarak kullanabilirsin.',
                  style: t.bodyMedium,
                ),
                const SizedBox(height: 8),
                for (final (label, url) in _sources)
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                    ),
                    onPressed: () => context.open(url),
                    child: Text(label),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () =>
                showLicensePage(context: context, applicationName: 'Kelime Defteri'),
            child: const Text('Açık kaynak lisansları'),
          ),
        ],
      ),
    );
  }
}
