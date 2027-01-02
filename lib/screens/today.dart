import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/plan.dart';
import '../core/store.dart';
import '../ui/common.dart';
import '../ui/theme.dart';
import 'block_timer.dart';
import 'notebook.dart';
import 'progress.dart';
import 'review.dart';
import 'settings.dart';
import 'speak.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final blocks = s.todayBlocks;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle.light,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _Board(s, blocks),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            child: Column(
              children: [
                if (s.running != null) ...[
                  _Running(s),
                  const SizedBox(height: 12),
                ],
                for (final b in blocks) ...[
                  _BlockRow(b),
                  const SizedBox(height: 10),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> openBlock(BuildContext context, Block b) => switch (b) {
  Block(id: BlockId.vocab) => context.push(const ReviewScreen()),
  Block(id: BlockId.weekly) => context.push(const WeeklyCheckScreen()),
  Block(id: BlockId.errors) ||
  Block(task: OutputTask.grammar) => context.push(ErrorQuizScreen(block: b.id)),
  Block(task: OutputTask.fourThreeTwo) => context.push(
    const SpeakScreen(SpeakMode.fourThreeTwo),
  ),
  Block(task: OutputTask.summary) => context.push(
    const SpeakScreen(SpeakMode.summary),
  ),
  Block(task: OutputTask.writing) => context.push(const WritingScreen()),
  _ => context.push(BlockTimerScreen(block: b)),
};

class _Board extends StatelessWidget {
  const _Board(this.s, this.blocks);
  final AppStore s;
  final List<Block> blocks;

  @override
  Widget build(BuildContext context) {
    final t = context.text;
    final total = blocks.fold(0, (a, b) => a + b.minutes);
    final left = blocks
        .where((b) => !s.isDone(b))
        .fold(0, (a, b) => a + b.minutes);
    final reviews = s.reviewsLeft, fresh = s.newToday;
    final (title, body) = reviews + fresh == 0
        ? (
            left == 0 ? 'Bugünlük tamam' : 'Kelimeler tamam',
            left == 0
                ? 'Yarın görüşürüz. Yolda dinlediğin her şey de sayılır.'
                : 'Rutinin kalanı için $left dakika ayır.',
          )
        : s.catchUp
        ? (
            'Kaldığın yerden devam',
            'Dün ara verdin, telafi etmeye çalışma. Bugün sadece ${_n(reviews)} tekrar yeter.',
          )
        : s.lightDay
        ? ('Hafif gün', 'Bugün yeni kelime yok, $reviews tekrar var.')
        : (
            total % 60 == 0
                ? 'Bugün ${total ~/ 60} saat'
                : 'Bugün $total dakika',
            '${[if (reviews > 0) '$reviews tekrar', if (fresh > 0) '$fresh yeni kelime'].join(' ve ')} seni bekliyor.',
          );
    return Container(
      color: context.pal.board,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.paddingOf(context).top + 6,
        20,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dateLong(s.now()),
                  style: t.bodyMedium?.copyWith(color: Chalk.white),
                ),
              ),
              IconButton(
                tooltip: 'Kaynaklar',
                color: Chalk.white,
                icon: const Icon(Icons.bookmarks_outlined),
                onPressed: () => context.push(const ResourcesScreen()),
              ),
              IconButton(
                tooltip: 'Ayarlar',
                color: Chalk.white,
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => context.push(const SettingsScreen()),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(title, style: t.headlineMedium?.copyWith(color: Chalk.white)),
          const SizedBox(height: 4),
          Text(body, style: t.bodyLarge?.copyWith(color: Chalk.white)),
          const SizedBox(height: 20),
          _DayStrip(s, blocks),
          const SizedBox(height: 20),
          if (reviews + fresh > 0)
            ChalkButton(
              'Kelimelere başla',
              onPressed: () => context.push(const ReviewScreen()),
            )
          else if (s.newLeft == 0 && (s.catchUp || s.lightDay))
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Chalk.white,
                side: const BorderSide(color: Chalk.white),
              ),
              onPressed: s.allowNewToday,
              child: const Text('Yine de yeni kelime aç'),
            ),
        ],
      ),
    );
  }

  String _n(int n) => n == 0 ? 'birkaç' : '$n';
}

/// Günün blokları, dakikalarıyla orantılı tebeşir çizgileri.
class _DayStrip extends StatelessWidget {
  const _DayStrip(this.s, this.blocks);
  final AppStore s;
  final List<Block> blocks;

  @override
  Widget build(BuildContext context) => Semantics(
    label:
        '${blocks.length} bloktan ${blocks.where(s.isDone).length} tanesi tamam',
    child: ExcludeSemantics(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (i, b) in blocks.indexed) ...[
            if (i > 0) const SizedBox(width: 5),
            Expanded(
              flex: b.minutes,
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 16,
                    decoration: BoxDecoration(
                      color: s.isDone(b)
                          ? blockColor(b.id)
                          : Colors.transparent,
                      border: Border.all(color: blockColor(b.id), width: 2),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${b.minutes}',
                    textScaler: TextScaler.noScaling,
                    style: context.text.labelSmall?.copyWith(
                      color: Chalk.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class _BlockRow extends StatelessWidget {
  const _BlockRow(this.b);
  final Block b;

  @override
  Widget build(BuildContext context) {
    final s = context.store;
    final done = s.isDone(b);
    final skill = switch (b.id) {
      BlockId.listen => Skill.listen,
      BlockId.read => Skill.read,
      _ when b.task == OutputTask.partner => Skill.speak,
      _ => null,
    };
    final res = skill == null ? null : s.picked(skill);
    final spent = s.today.minutes[b.id.name] ?? 0;
    return Panel(
      padding: 0,
      onTap: () => openBlock(context, b),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: blockColor(b.id), width: 10)),
        ),
        child: Row(
          children: [
            const SizedBox(width: 10),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 4, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.title, style: context.text.titleMedium),
                    const SizedBox(height: 2),
                    Text(b.detail, style: context.text.bodyMedium),
                    const SizedBox(height: 4),
                    Text(
                      [
                        spent > 0
                            ? '$spent / ${b.minutes} dakika'
                            : '${b.minutes} dakika',
                        if (res != null) res.name,
                      ].join(', '),
                      style: context.text.bodySmall,
                    ),
                  ],
                ),
              ),
            ),
            Center(
              widthFactor: 1,
              heightFactor: 1,
              child: IconButton(
                tooltip: done ? 'Tamamlanmadı yap' : 'Tamamlandı yap',
                iconSize: 30,
                icon: Icon(
                  done ? Icons.check_circle : Icons.circle_outlined,
                  color: done
                      ? Theme.of(context).colorScheme.primary
                      : context.pal.muted,
                ),
                onPressed: () => s.setDone(b.id, !done),
              ),
            ),
            const SizedBox(width: 6),
          ],
        ),
      ),
    );
  }
}

class _Running extends StatelessWidget {
  const _Running(this.s);
  final AppStore s;

  @override
  Widget build(BuildContext context) {
    final r = s.running!;
    final b = s.todayBlocks.where((b) => b.id == r.block).firstOrNull;
    final min = s.now().difference(r.start).inMinutes;
    return Panel(
      onTap: b == null ? null : () => context.push(BlockTimerScreen(block: b)),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '${b?.title ?? 'Blok'} sürüyor: ${hours(min)}',
              style: context.text.titleSmall,
            ),
          ),
          TextButton(onPressed: s.stopBlock, child: const Text('Sil')),
        ],
      ),
    );
  }
}
