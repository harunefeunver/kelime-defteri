import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_ce_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'notify.dart';
import 'store.dart';
import 'ui/errors.dart';
import 'ui/guide.dart';
import 'ui/kit.dart';
import 'ui/progress.dart';
import 'ui/settings.dart';
import 'ui/today.dart';
import 'ui/words.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(['Andika', 'Hanken Grotesk'], 'SIL Open Font License 1.1, https://openfontlicense.org');
    yield const LicenseEntryWithLineBreaks(['ipa-dict'], 'MIT License, https://github.com/open-dict-data/ipa-dict');
  });
  await Hive.initFlutter('kelime-defteri');
  final store = Store();
  await store.open();
  runApp(App(store: store));
  await Notify.init();
  await Notify.daily(store.reminder, store.reminderMinute);
}

class App extends StatelessWidget {
  const App({super.key, required this.store});
  final Store store;

  @override
  Widget build(BuildContext context) => StoreScope(
        store: store,
        child: Builder(builder: (context) {
          final s = StoreScope.of(context);
          return MaterialApp(
            title: 'Kelime Defteri',
            debugShowCheckedModeBanner: false,
            locale: const Locale('tr'),
            supportedLocales: const [Locale('tr'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            theme: notebookTheme(Brightness.light),
            darkTheme: notebookTheme(Brightness.dark),
            themeMode: switch (s.themeMode) { 'light' => ThemeMode.light, 'dark' => ThemeMode.dark, _ => ThemeMode.system },
            home: s.onboarded ? const Shell() : const WelcomeScreen(),
          );
        }),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Uygulama geceyi arkada geçirdiyse tarih ve kart sayıları yenilensin.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) StoreScope.read(context).set({});
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _tab == 0,
        onPopInvokedWithResult: (did, _) {
          if (!did) setState(() => _tab = 0);
        },
        child: Scaffold(
          body: IndexedStack(index: _tab, children: [
            TodayScreen(goTo: (i) => setState(() => _tab = i)),
            const WordsScreen(), const ErrorsScreen(), const ProgressScreen(), const GuideScreen(),
          ]),
          bottomNavigationBar: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(border: Border(top: BorderSide(color: Notebook.of(context).line))),
            child: NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'Bugün'),
                NavigationDestination(icon: Icon(Icons.style_outlined), selectedIcon: Icon(Icons.style), label: 'Kelimeler'),
                NavigationDestination(icon: Icon(Icons.edit_outlined), selectedIcon: Icon(Icons.edit), label: 'Hatalar'),
                NavigationDestination(icon: Icon(Icons.bar_chart_outlined), selectedIcon: Icon(Icons.bar_chart), label: 'İlerleme'),
                NavigationDestination(icon: Icon(Icons.map_outlined), selectedIcon: Icon(Icons.map), label: 'Rehber'),
              ],
            ),
          ),
        ),
      );
}
