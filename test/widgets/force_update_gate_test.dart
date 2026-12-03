import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_it_all_mobile/widgets/common/force_update_gate.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:upgrader/upgrader.dart';

/// Store factice : renvoie la version « en ligne » qu'on lui donne, ou rien
/// (hors ligne / store illisible), sans réseau.
class _FakeStore extends UpgraderStore {
  String? onlineVersion;
  String? listingUrl = 'https://example.invalid/store';

  @override
  Future<UpgraderVersionInfo> getVersionInfo({
    required state,
    required installedVersion,
    required country,
    required language,
  }) async =>
      UpgraderVersionInfo(
        installedVersion: installedVersion,
        appStoreVersion:
            Upgrader.parseVersion(onlineVersion, 'onlineVersion', false),
        appStoreListingURL: listingUrl,
      );
}

void main() {
  late _FakeStore store;

  Future<Upgrader> pumpGate(
    WidgetTester tester, {
    String? onlineVersion,
    String? listingUrl = 'https://example.invalid/store',
    Map<String, Object> prefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues(prefs);
    PackageInfo.setMockInitialValues(
      appName: 'Guess It All',
      packageName: 'com.example.guessitall',
      version: '1.6.0',
      buildNumber: '15',
      buildSignature: '',
    );
    store = _FakeStore()
      ..onlineVersion = onlineVersion
      ..listingUrl = listingUrl;
    final upgrader = ForceUpdateUpgrader(
      storeController: UpgraderStoreController(onAndroid: () => store),
      upgraderOS: MockUpgraderOS(android: true),
    );
    // initialize() hors de la fausse horloge (prefs, package info, store) ;
    // le gate réutilise ensuite le même Future.
    await tester.runAsync(() => upgrader.initialize().catchError((_) => false));
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => ForceUpdateGate(
        upgrader: upgrader,
        enabled: true,
        child: child,
      ),
      home: const Text('jeu'),
    ));
    return upgrader;
  }

  testWidgets(
      'version plus récente en ligne : écran bloquant, même si l\'ancien '
      'popup avait mémorisé « ignorer » et « plus tard »', (tester) async {
    await pumpGate(tester, onlineVersion: '1.7.0', prefs: {
      'userIgnoredVersion': '1.7.0',
      'lastTimeAlerted': DateTime.now().toString(),
      'lastVersionAlerted': '1.7.0',
    });

    expect(find.text('Une nouvelle version est disponible'), findsOneWidget);
    expect(find.text('Mettre à jour'), findsOneWidget);
    expect(find.text('jeu'), findsNothing);

    // Retour système : absorbé, l'écran reste.
    final handled = await tester.binding.handlePopRoute();
    await tester.pump();
    expect(handled, isTrue);
    expect(find.text('Une nouvelle version est disponible'), findsOneWidget);
  });

  testWidgets(
      'préférence de l\'ancien popup illisible : la détection tient quand même',
      (tester) async {
    await pumpGate(tester,
        onlineVersion: '1.7.0', prefs: {'lastTimeAlerted': 'corrompu'});
    expect(find.text('Une nouvelle version est disponible'), findsOneWidget);
  });

  testWidgets('version plus récente sans lien vers le store : aucun blocage',
      (tester) async {
    await pumpGate(tester, onlineVersion: '1.7.0', listingUrl: null);
    expect(find.text('jeu'), findsOneWidget);
    expect(find.text('Une nouvelle version est disponible'), findsNothing);
  });

  testWidgets('hors ligne ou store illisible : aucun blocage', (tester) async {
    await pumpGate(tester, onlineVersion: null);
    expect(find.text('jeu'), findsOneWidget);
    expect(find.text('Une nouvelle version est disponible'), findsNothing);
  });

  testWidgets('version à jour : aucun blocage', (tester) async {
    await pumpGate(tester, onlineVersion: '1.6.0');
    expect(find.text('jeu'), findsOneWidget);
    expect(find.text('Une nouvelle version est disponible'), findsNothing);
  });

  testWidgets('retour au premier plan : le store est relu à chaque fois',
      (tester) async {
    final upgrader = await pumpGate(tester, onlineVersion: null);
    expect(find.text('jeu'), findsOneWidget);

    store.onlineVersion = '1.7.0';
    await tester.runAsync(
        () => upgrader.didChangeAppLifecycleState(AppLifecycleState.resumed));
    await tester.pump();
    expect(find.text('Une nouvelle version est disponible'), findsOneWidget);
  });

  testWidgets('désactivé (debug, tests) : jamais de blocage', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final upgrader = Upgrader(
      storeController: UpgraderStoreController(
          onAndroid: () => _FakeStore()..onlineVersion = '9.0.0'),
      upgraderOS: MockUpgraderOS(android: true),
    );
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) =>
          ForceUpdateGate(upgrader: upgrader, enabled: false, child: child),
      home: const Text('jeu'),
    ));
    expect(find.text('jeu'), findsOneWidget);
  });

  test('store choisi par defaultTargetPlatform', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(TargetPlatformOS().currentOSType, UpgraderOSType.ios);
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(TargetPlatformOS().currentOSType, UpgraderOSType.android);
    debugDefaultTargetPlatformOverride = null;
  });
}
