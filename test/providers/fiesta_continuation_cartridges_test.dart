import 'package:flutter_test/flutter_test.dart';
import 'package:guess_it_all_mobile/models/fiesta/fiesta_rules.dart';
import 'package:guess_it_all_mobile/models/fiesta/modifier_catalog.dart';
import 'package:guess_it_all_mobile/providers/game_provider.dart';
import 'package:guess_it_all_mobile/utils/constants.dart';

import '../helpers/test_prefs.dart';

/// 2 équipes d'un joueur, [wordsEach] mots chacun.
Future<GameProvider> givenProvider({int wordsEach = 3}) async {
  await givenPrefs();
  givenFakePlatformPlugins();
  final provider = GameProvider();
  await pumpEventQueue();
  provider.updateSettings(numberOfTeams: 2);
  for (final name in ['Ana', 'Bob']) {
    final id = (provider.addPlayer(name)['player'] as dynamic).id as String;
    provider.updatePlayerWords(
        id, [for (var i = 0; i < wordsEach; i++) 'mot-$name-$i']);
  }
  provider.createTeams();
  provider.randomizeTeams();
  return provider;
}

/// Sans tirage : [ids] en cartouche, [charges] par équipe pour la partie.
FiestaRules stock(List<String> ids, {int charges = 2, int boostCount = 0}) =>
    FiestaRules(
      drawCount: 0,
      trailingCount: boostCount,
      modifiers: {
        for (final id in ids) id: ModifierSetting(charges: charges),
      },
    );

/// L'équipe qui joue fait deviner [n] mots, tour validé ; sur l'étape
/// « Infliger un malus », [onStep] joue, puis on la quitte. Rend son id.
String playTurn(GameProvider p, [int n = 0, void Function()? onStep]) {
  final teamId = p.getCurrentTeam()!.id;
  p.startTurn();
  p.startTurnTimer();
  for (var i = 0; i < n; i++) {
    p.markWordAsGuessed();
  }
  if (p.game.currentScreen != AppConstants.screenVerification) p.endTurn();
  final guessed = List<String>.from(p.game.wordsGuessedThisTurn);
  p.savePreValidationState(guessed);
  p.validateWords(guessed);
  if (onStep != null) {
    expect(p.game.currentScreen, AppConstants.screenMalusStep);
    onStep();
  }
  p.leaveMalusStep();
  return teamId;
}

/// Le seul joueur de l'équipe [teamId].
String one(GameProvider p, String teamId) =>
    p.getTeamById(teamId)!.playerIds.single;

/// Restantes : bonus de l'avant-tour, ou malus de l'étape.
int left(GameProvider p, String id) =>
    [...p.reserve, ...p.malusReserve].firstWhere((c) => c.catalogId == id).left;

String? blocked(GameProvider p, String id) =>
    p.reserve.firstWhere((c) => c.catalogId == id).blockedReason;

void main() {
  test(
      'la menée qui vient de finir M1 a sa réserve complète dans sa '
      'continuation, cartouche gagnée à l\'instant comprise', () async {
    final p = await givenProvider();
    await p.startGame(fiesta: stock(['plus_10s'], charges: 0, boostCount: 1));
    final leader = playTurn(p, 4);
    final trailing = playTurn(p, 99);
    expect(p.game.currentScreen, AppConstants.screenTransition);
    expect(p.game.fiesta!.earned, isEmpty);
    p.nextRound();

    expect(p.getCurrentTeam()!.id, trailing);
    expect(p.getCurrentTeam()!.id, isNot(leader));
    expect(p.isContinuation, isTrue);
    // Tirée au hasard : un bonus s'allume sur l'avant-tour, un malus
    // s'inflige à l'étape de fin de tour.
    final earned = p.game.fiesta!.earned.single.catalogId;
    if (modifierById(earned)!.nature == ModifierNature.bonus) {
      expect(p.reserve.single.catalogId, earned);
      expect(p.reserve.single.left, 1);
    } else {
      expect(p.reserve, isEmpty);
      playTurn(p, 0, () {
        expect(p.malusReserve.single.catalogId, earned);
        expect(p.malusReserve.single.left, 1);
      });
    }
  });

  test(
      '+10 s allumé en continuation : temps reporté + 10 s, aperçu et chrono '
      'd\'accord, annulable avant le départ, dépensé au départ, récap juste',
      () async {
    final p = await givenProvider();
    await p.startGame(fiesta: stock(['plus_10s']));
    final team = playTurn(p, 99);
    p.nextRound();
    final carried = p.game.turnBonusTime!;

    p.toggleBonus('plus_10s');
    expect(p.turnTime.total, carried + 10);
    expect(p.turnTime.lines.map((l) => l.seconds), [carried, 10]);
    expect(left(p, 'plus_10s'), 1);
    p.toggleBonus('plus_10s');
    expect(p.turnTime.total, carried);
    expect(left(p, 'plus_10s'), 2);
    expect(p.game.fiesta!.chargesUsed, isEmpty);

    p.toggleBonus('plus_10s');
    await pumpEventQueue();
    final reloaded = GameProvider();
    await pumpEventQueue();
    expect(reloaded.turnTime.total, carried + 10, reason: 'app tuée');

    p.startTurn();
    expect(p.game.timeRemaining, carried + 10);
    p.startTurnTimer();
    expect(p.game.turnAllottedSeconds, carried + 10);
    final use = p.game.fiesta!.chargesUsed.single;
    expect((use.catalogId, use.teamId, use.round), ('plus_10s', team, 2));
    p.endTurn();
    p.savePreValidationState(const []);
    p.validateWords(const []);

    expect(p.game.fiesta!.turn.isEmpty, isTrue);
    expect(p.modifierRecap.last.title, 'Cartouches utilisées');
    expect(p.modifierRecap.last.detail,
        'Bonus de 10 s, ${p.getTeamById(team)!.name} en M2');
  });

  test(
      'une charge dépensée sur la partie de ce tour reste comptée une seule '
      'fois, son effet continue, elle ne se rallume pas ; un autre bonus '
      's\'allume', () async {
    final p = await givenProvider();
    await p.startGame(
        fiesta: stock(['double_points', 'plus_10s', 'free_pass']));
    p.toggleBonus('double_points');
    p.toggleBonus('plus_10s');
    playTurn(p, 99);
    p.nextRound();
    final carried = p.game.turnBonusTime!;

    expect(p.isContinuation, isTrue);
    expect(p.isDoublePointsOn, isTrue);
    expect(left(p, 'double_points'), 1, reason: 'pas de double décompte');
    expect(blocked(p, 'double_points'), 'déjà en cours ce tour');
    expect(blocked(p, 'plus_10s'), 'déjà en cours ce tour');
    expect(p.turnTime.total, carried, reason: 'le +10 s ne se rejoue pas');

    p.toggleBonus('double_points');
    p.toggleBonus('plus_10s');
    expect(p.isDoublePointsOn, isTrue, reason: 'ni éteint ni rallumé');
    expect(p.game.fiesta!.chargesUsed, hasLength(2));

    expect(p.isBonusArmed('double_points'), isFalse);
    p.toggleBonus('free_pass');
    expect(p.isBonusArmed('free_pass'), isTrue);
    p.startTurn();
    p.startTurnTimer();
    expect(p.isFreePassOn, isTrue);
    expect(p.game.fiesta!.chargesUsed, hasLength(3));
    expect(p.game.fiesta!.chargesUsed.last.round, 2);
  });

  test(
      'un −10 s déjà appliqué au tour ne se réapplique pas sur le report : '
      'temps reporté, + 10 s éventuels seulement', () async {
    final p = await givenProvider();
    await p.startGame(fiesta: stock(['minus_10s', 'plus_10s']));
    final b = p.teams.singleWhere((t) => t.id != p.getCurrentTeam()!.id).id;
    playTurn(p, 0, () {
      expect(p.inflictMalus('minus_10s', one(p, b)), isNull);
    });
    expect(p.getCurrentTeam()!.id, b);
    p.startTurn();
    expect(p.turnTime.total, 20);
    playTurn(p, 99);
    p.nextRound();
    final carried = p.game.turnBonusTime!;

    expect(p.isContinuation, isTrue);
    expect(p.receivedThisTurn.map((m) => m.catalogId), ['minus_10s']);
    expect(p.turnTime.total, carried);
    p.toggleBonus('plus_10s');
    expect(p.turnTime.total, carried + 10);
    p.startTurn();
    expect(p.game.currentScreen, AppConstants.screenCountdown,
        reason: 'tour déjà révélé : pas de « Ce qui t\'attend »');
  });

  test(
      'malus infligé à la fin de la continuation : annulable sur son étape, '
      'pèse sur le prochain tour de la cible. Celui de l\'étape de fin de '
      'manche n\'est plus annulable', () async {
    final p = await givenProvider();
    await p.startGame(fiesta: stock(['reversed', 'no_pass']));
    final a = p.getCurrentTeam()!.id;
    final b = p.teams.singleWhere((t) => t.id != a).id;
    playTurn(p, 99, () {
      expect(p.inflictMalus('reversed', one(p, b)), isNull);
    });
    p.nextRound();

    expect(p.isContinuation, isTrue);
    playTurn(p, 0, () {
      expect(p.malusSenderTeam!.id, a);
      expect(p.sentOnStep, isEmpty, reason: 'envoyé à l\'étape d\'avant');
      expect(left(p, 'reversed'), 1);

      expect(p.inflictMalus('no_pass', one(p, b)), isNull);
      expect(left(p, 'no_pass'), 1);
      expect(p.sentOnStep.map((m) => m.catalogId), ['no_pass']);
      p.cancelSent(p.sentOnStep.single);
      expect(left(p, 'no_pass'), 2);
      expect(p.game.fiesta!.chargesUsed.map((u) => u.catalogId), ['reversed']);
      expect(p.inflictMalus('no_pass', one(p, b)), isNull);
    });

    expect(p.getCurrentTeam()!.id, b);
    p.startTurn();
    expect(p.receivedThisTurn.map((m) => m.catalogId), ['reversed', 'no_pass']);
    playTurn(p);
    expect(p.game.fiesta!.active.where((m) => m.fromTeamId != null), isEmpty);
  });

  test(
      '×2 dépensé en continuation qui vide le pool : points doublés, tour clos ; '
      'la continuation suivante repart à vide et peut en rallumer un',
      () async {
    final p = await givenProvider(wordsEach: 1);
    await p.startGame(fiesta: stock(['double_points']));
    final team = playTurn(p, 99);
    List<int> rounds() => p.getTeamById(team)!.scoreByRound;
    expect(rounds(), [2, 0, 0]);
    p.nextRound();

    p.setDoublePoints(true);
    expect(p.isDoublePointsArmed, isTrue);
    playTurn(p, 99);
    expect(rounds(), [2, 4, 0]);
    expect(p.game.currentScreen, AppConstants.screenTransition);
    expect(p.game.fiesta!.turn.isEmpty, isTrue);
    p.nextRound();

    expect(p.isContinuation, isTrue);
    expect(p.isDoublePointsOn, isFalse);
    expect(left(p, 'double_points'), 1);
    expect(blocked(p, 'double_points'), isNull);
    p.setDoublePoints(true);
    playTurn(p, 99);
    expect(rounds(), [2, 4, 4]);
    expect(p.game.currentScreen, AppConstants.screenTransition);
    p.nextRound();
    expect(p.game.currentScreen, AppConstants.screenResults);
    final name = p.getTeamById(team)!.name;
    expect(p.modifierRecap.last.detail,
        'Mot compte double, $name en M2 · Mot compte double, $name en M3');
  });
}
