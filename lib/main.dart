import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'core/store.dart';
import 'screens/notebook.dart';
import 'screens/onboarding.dart';
import 'screens/progress.dart';
import 'screens/today.dart';
import 'screens/words.dart';
import 'ui/common.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await initializeDateFormatting('tr');
  _registerLicenses();
  runApp(AralikApp(store: await AppStore.open()));
}

/// Deste ve yazı tiplerinin lisansları da lisans sayfasında görünür.
void _registerLicenses() => LicenseRegistry.addLicense(() async* {
  const files = {
    'Kelime Defteri kelime destesi': 'deck',
    'CMU Pronouncing Dictionary': 'cmudict',
    'Andika': 'andika',
    'Gabarito': 'gabarito',
  };
  for (final MapEntry(:key, :value) in files.entries) {
    yield LicenseEntryWithLineBreaks([
      key,
    ], await rootBundle.loadString('assets/licenses/$value.txt'));
  }
});

class AralikApp extends StatelessWidget {
  const AralikApp({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) => StoreScope(
    store: store,
    child: MaterialApp(
      title: 'Kelime Defteri',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      locale: const Locale('tr'),
      supportedLocales: const [Locale('tr')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const Home(),
    ),
  );
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> with WidgetsBindingObserver {
  var _tab = 0;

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

  /// Gece yarısı geçtiyse ekran yeni güne göre çizilsin.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!context.store.onboarded) return const OnboardingScreen();
    return Scaffold(
      body: switch (_tab) {
        0 => const TodayScreen(),
        1 => const WordsScreen(),
        2 => const NotebookScreen(),
        _ => const ProgressScreen(),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today), label: 'Bugün'),
          NavigationDestination(icon: Icon(Icons.style), label: 'Kelimeler'),
          NavigationDestination(icon: Icon(Icons.edit_note), label: 'Defter'),
          NavigationDestination(icon: Icon(Icons.insights), label: 'İlerleme'),
        ],
      ),
    );
  }
}
