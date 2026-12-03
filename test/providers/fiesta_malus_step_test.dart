import 'package:flutter_test/flutter_test.dart';
import 'package:guess_it_all_mobile/models/fiesta/fiesta_rules.dart';
import 'package:guess_it_all_mobile/providers/game_provider.dart';
import 'package:guess_it_all_mobile/utils/constants.dart';

import '../helpers/test_prefs.dart';

/// Étape « Infliger un malus » (retours 2026-12-03, D1) : en fin de tour,
/// l'équipe qui vient de jouer inflige ses malus.

/// 2 équipes de [names] (un joueur chacune par défaut), 3 mots chacun.
Future<GameProvider> givenProvider(
    [List<String> names = const ['Ana', 'Bob']]) async {
  await givenPrefs();
  givenFakePlatformPlugins();
  final provider = GameProvider();
  await pumpEventQueue();
  provider.updateSettings(numberOfTeams: 2);
  for (final name in names) {
    final id = (provider.addPlayer(name)['player'] as dynamic).id as String;
    provider.updatePlayerWords(id, [for (var i = 0; i < 3; i++) '$name-$i']);
  }
  provider.createTeams();
  provider.randomizeTeams();
  return provider;
}

/// Sans tirage : [ids] en cartouche, 2 par équipe pour la partie.
FiestaRules stock(List<String> ids) => FiestaRules(
      drawCount: 0,
      modifiers: {for (final id in ids) id: ModifierSetting(charges: 2)},
    );

/// L'équipe qui joue fait deviner [n] mots, tour validé : on reste sur
/// l'écran qui suit (l'étape, s'il y en a une).
void playTurn(GameProvider p, [int n = 0]) {
  p.startTurn();
  p.startTurnTimer();
  for (var i = 0; i < n; i++) {
    p.markWordAsGuessed();
  }
  if (p.game.currentScreen != AppConstants.screenVerification) p.endTurn();
  final guessed = List<String>.from(p.game.wordsGuessedThisTurn);
  p.savePreValidationState(guessed);
  p.validateWords(guessed);
}

String one(GameProvider p, String teamId) =>
    p.getTeamById(teamId)!.playerIds.single;

int left(GameProvider p, String id) =>
    p.malusReserve.firstWhere((c) => c.catalogId == id).left;

void main() {
  test(
      'envoyeur = l\'équipe et le joueur qui viennent de jouer (l\'équipe '
      'courante a déjà avancé), ChargeUse.turn = le tour joué ; app tuée : '
      'retour sur l\'étape, envoi unique et annulable ; il pèse au tour de la '
      'cible', () async {
    var p = await givenProvider();
    await p.startGame(fiesta: stock(['minus_10s', 'reversed']));
    final a = p.getCurrentTeam()!.id;
    final b = p.teams.singleWhere((t) => t.id != a).id;
    expect(p.reserve, isEmpty, reason: 'pas de malus sur l\'avant-tour');

    playTurn(p);
    expect(p.game.currentScreen, AppConstants.screenMalusStep);
    expect(p.getCurrentTeam()!.id, b);
    expect(p.malusSenderTeam!.id, a);
    expect(p.opponents.map((t) => t.id), [b]);
    expect(p.inflictMalus('minus_10s', one(p, b)), isNull);
    final sent = p.game.fiesta!.active.single;
    expect((sent.fromTeamId, sent.fromPlayerId, sent.playerId),
        (a, one(p, a), one(p, b)));
    final use = p.game.fiesta!.chargesUsed.single;
    expect((use.teamId, use.targetTeamId, use.turn), (a, b, 1));
    expect(left(p, 'minus_10s'), 1);

    // App tuée sur l'étape.
    await pumpEventQueue();
    p = GameProvider();
    await pumpEventQueue();
    expect(p.game.currentScreen, AppConstants.screenMalusStep);
    expect(p.game.fiesta!.chargesUsed, hasLength(1), reason: 'pas de doublon');
    p.cancelSent(p.sentOnStep.single);
    expect(left(p, 'minus_10s'), 2);
    expect(p.game.fiesta!.chargesUsed, isEmpty);
    expect(p.inflictMalus('minus_10s', one(p, b)), isNull);

    p.leaveMalusStep();
    expect(p.game.currentScreen, AppConstants.screenGame);
    expect(p.inflictMalus('reversed', one(p, b)), isNull);
    expect(p.game.fiesta!.active, hasLength(1),
        reason: 'hors de l\'étape : rien ne part');
    p.startTurn();
    expect(p.receivedThisTurn.map((m) => '${m.catalogId}<${m.fromTeamId}'),
        ['minus_10s<$a']);
    expect(p.turnTime.total, 20);
  });

  test(
      'retour à la vérification depuis l\'étape ou l\'avant-tour suivant : '
      'les malus envoyés disparaissent, cartouches rendues ; l\'étape revient '
      'après la nouvelle validation', () async {
    final p = await givenProvider();
    await p.startGame(fiesta: stock(['reversed']));
    final b = p.teams.singleWhere((t) => t.id != p.getCurrentTeam()!.id).id;

    playTurn(p);
    expect(p.inflictMalus('reversed', one(p, b)), isNull);
    p.restorePreValidationState();
    expect(p.game.currentScreen, AppConstants.screenVerification);
    expect(p.game.fiesta!.active, isEmpty);
    expect(p.game.fiesta!.chargesUsed, isEmpty);

    p.savePreValidationState(const []);
    p.validateWords(const []);
    expect(p.game.currentScreen, AppConstants.screenMalusStep);
    expect(left(p, 'reversed'), 2);
    expect(p.inflictMalus('reversed', one(p, b)), isNull);
    p.leaveMalusStep();
    p.restorePreValidationState();
    expect(p.game.currentScreen, AppConstants.screenVerification);
    expect(p.game.fiesta!.active, isEmpty);
    expect(p.game.fiesta!.chargesUsed, isEmpty);
  });

  test(
      'fin de manche : l\'étape passe avant la transition et propose les '
      'malus de la manche SUIVANTE (mimes à la fin de M2 seulement) ; la '
      'continuation a la sienne ; pas d\'étape à la fin de la partie',
      () async {
    final p = await givenProvider();
    await p.startGame(fiesta: stock(['mime_no_arms', 'reversed']));
    final a = p.getCurrentTeam()!.id;
    final b = p.teams.singleWhere((t) => t.id != a).id;
    List<String> offered() => p.malusReserve.map((c) => c.catalogId).toList();

    // Fin de M1 (avec report) : M2 ne mime pas.
    playTurn(p, 99);
    expect(p.game.currentScreen, AppConstants.screenMalusStep);
    expect(offered(), ['reversed']);
    p.leaveMalusStep();
    expect(p.game.currentScreen, AppConstants.screenTransition);
    p.nextRound();

    // Continuation de a en M2 : sa propre étape.
    expect(p.isContinuation, isTrue);
    playTurn(p);
    expect(p.game.currentScreen, AppConstants.screenMalusStep);
    expect(p.malusSenderTeam!.id, a);
    expect(offered(), ['reversed'], reason: 'milieu de M2 : pas de mime');
    p.leaveMalusStep();

    // b vide M2 : son étape propose le mime de M3.
    playTurn(p, 99);
    expect(p.malusSenderTeam!.id, b);
    expect(offered(), ['mime_no_arms', 'reversed']);
    p.leaveMalusStep();
    p.nextRound();

    // Fin de M3 : dernier tour, pas d'étape.
    playTurn(p, 99);
    expect(p.game.currentRound, 3);
    expect(p.game.currentScreen, AppConstants.screenTransition);
  });

  test(
      'report enchaîné (la continuation vide aussi M2, même index de tour) : '
      'l\'envoi de la fin de M1 n\'est pas annulable depuis l\'étape de la fin '
      'de M2', () async {
    final p = await givenProvider();
    await p.startGame(fiesta: stock(['minus_10s', 'reversed']));
    final b = p.teams.singleWhere((t) => t.id != p.getCurrentTeam()!.id).id;

    playTurn(p, 99);
    expect(p.inflictMalus('minus_10s', one(p, b)), isNull);
    expect(p.sentOnStep, hasLength(1));
    p.leaveMalusStep();
    p.nextRound();

    expect(p.isContinuation, isTrue);
    playTurn(p, 99);
    expect(p.game.currentRound, 2);
    expect(p.game.currentScreen, AppConstants.screenMalusStep);
    expect(p.sentOnStep, isEmpty);
  });

  test(
      'malus qui attend (sa cible ne fait pas deviner au tour suivant) : '
      'l\'étape suivante de l\'envoyeuse, même manche, ne le montre plus',
      () async {
    final p = await givenProvider(['Ana', 'Bob', 'Cid', 'Dan']);
    await p.startGame(fiesta: stock(['reversed']));
    final a = p.getCurrentTeam()!.id;

    playTurn(p);
    final next = p.getCurrentPlayer()!.id;
    final waiting =
        p.getCurrentTeam()!.playerIds.singleWhere((id) => id != next);
    expect(p.inflictMalus('reversed', waiting), isNull);
    p.leaveMalusStep();

    playTurn(p);
    if (p.game.currentScreen == AppConstants.screenMalusStep) {
      p.leaveMalusStep();
    }
    playTurn(p);
    expect(p.malusSenderTeam!.id, a);
    expect(p.game.fiesta!.active.single.playerId, waiting,
        reason: 'il attend toujours sa cible');
    expect(p.sentOnStep, isEmpty);
  });
}
