import 'package:material_ui/material_ui.dart';

import '../plan.dart';
import 'kit.dart';
import 'today.dart';

/// Planın bağlantısı derlerken verilir: --dart-define=PLAN_URL=...
const planUrl = String.fromEnvironment('PLAN_URL');

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context), k = Notebook.of(context), t = Theme.of(context).textTheme;
    Widget fold(String title, List<Widget> children, {String sub = '', bool open = false, Widget? mark}) => _Fold(title, sub, children, open, mark);
    return Scaffold(
      appBar: AppBar(title: const Text('Rehber')),
      body: ListView(children: [
        const SectionTitle('Aşamalar'),
        for (final (i, st) in stages.indexed)
          fold(st.name, sub: '${st.low}–${st.high} kelime, ${s.hours == 1 ? st.time1 : st.time2}', open: i == s.stageIndex,
              mark: i == s.stageIndex ? Icon(Icons.bookmark, color: k.margin, semanticLabel: 'şu anki aşaman') : null, [
            LineRow(child: Text(st.focus, style: t.bodyLarge)),
            for (final g in st.goals) LineRow(pad: 8, mark: Icon(Icons.flag_outlined, size: 20, color: k.pencil), child: Text(g, style: t.bodyLarge)),
            if (i != s.stageIndex)
              LineRow(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(onPressed: () => s.chooseStage(i), child: const Text('Bu aşamaya geç')))),
          ]),
        const SectionTitle('Haftalık yapı'),
        for (var d = 1; d <= 7; d++)
          LineRow(pad: 10, child: TwoLines(weekdays[d - 1], d == 7 ? 'Hafif gün: tekrar, keyif için dizi ya da kitap, haftalık kontrol' : outputFor(d).title)),
        const SectionTitle('Nasıl çalışılır'),
        for (final (title, key) in guideSections)
          fold(title, [for (final h in howTo[key]!) LineRow(pad: 10, child: Text(h, style: t.bodyLarge))]),
        const SectionTitle('Sık yapılan hatalar'),
        for (final (a, b) in mistakes) LineRow(pad: 10, child: TwoLines(a, b)),
        const SectionTitle('Kaynaklar'),
        const LineRow(child: Text('Her beceriden bir kaynak seç ve en az 8 hafta onunla devam et.')),
        for (final r in resources) ResourceRow(r),
        if (planUrl.isNotEmpty) LineRow(
          onTap: () => openUrl(context, planUrl), trailing: const Icon(Icons.open_in_new, size: 20),
          child: const TwoLines('Planın tamamı', 'Araştırmalar ve kaynakça')),
        const LineRow(rule: false, child: SizedBox(height: 40)),
      ]),
    );
  }
}

class _Fold extends StatefulWidget {
  const _Fold(this.title, this.sub, this.children, this.open, this.mark);
  final String title, sub;
  final List<Widget> children;
  final bool open;
  final Widget? mark;
  @override
  State<_Fold> createState() => _FoldState();
}

class _FoldState extends State<_Fold> {
  late bool _open = widget.open;
  @override
  Widget build(BuildContext context) => Column(children: [
        LineRow(
          mark: widget.mark, onTap: () => setState(() => _open = !_open),
          trailing: Icon(_open ? Icons.expand_less : Icons.expand_more, semanticLabel: _open ? 'kapat' : 'aç'),
          child: TwoLines(widget.title, widget.sub)),
        if (_open) ...widget.children,
      ]);
}
