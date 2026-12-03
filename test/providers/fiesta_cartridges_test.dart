import 'package:flutter_test/flutter_test.dart';
import 'package:guess_it_all_mobile/models/fiesta/fiesta_rules.dart';
import 'package:guess_it_all_mobile/providers/game_provider.dart';
import 'package:guess_it_all_mobile/utils/constants.dart';

import '../helpers/test_prefs.dart';

/// Une équipe d'un joueur par nom, [wordsEach] mots chacun.
Future<GameProvider> givenProvider(List<String> names,
    {int wordsEach = 5}) async {
  await givenPrefs();
  givenFakePlatformPlugins();
  final provider = GameProvider();
  await pumpEventQueue();
  provider.updateSettings(numberOfTeams: names.length);
  for (final name in names) {
    final id = (provider.addPlayer(name)['player'] as dynamic).id as String;
    provider.updatePlayerWords(
        id, [for (var i = 0; i < wordsEach; i++) 'mot-$name-$i']);
  }
  provider.createTeams();
  provider.randomizeTeams();
  return provider;
}

/// Personnalisé, sans tirage : [ids] en cartouche, 2 par équipe pour la partie.
FiestaRules stock(List<String> ids) => FiestaRules(
      drawCount: 0,
      modifiers: {
        for (final id in ids) id: ModifierSetting(charges: 2),
      },
    );

/// L'équipe qui joue fait deviner [n] mots, puis le tour est validé ; sur
/// l'étape « Infliger un malus », [onStep] joue, puis on la quitte. Rend l'id
/// de l'équipe qui a joué.
String playTurn(GameProvider provider, [int n = 0, void Function()? onStep]) {
  final teamId = provider.getCurrentTeam()!.id;
  provider.startTurn();
  provider.startTurnTimer();
  for (var i = 0; i < n; i++) {
    provider.markWordAsGuessed();
  }
  if (provider.game.currentScreen != AppConstants.screenVerification) {
    provider.endTurn();
  }
  final guessed = List<String>.from(provider.game.wordsGuessedThisTurn);
  provider.savePreValidationState(guessed);
  provider.validateWords(guessed);
  if (onStep != null) {
    expect(provider.game.currentScreen, AppConstants.screenMalusStep);
    onStep();
  }
  provider.leaveMalusStep();
  return teamId;
}

/// Restantes : bonus de l'avant-tour, ou malus de l'étape.
int left(GameProvider p, String id) =>
    [...p.reserve, ...p.malusReserve].firstWhere((c) => c.catalogId == id).left;

List<String> received(GameProvider p) =>
    p.receivedThisTurn.map((m) => '${m.catalogId}<${m.fromTeamId}').toList();

String name(GameProvider p, String teamId) => p.getTeamById(teamId)!.name;

/// Le seul joueur de l'équipe [teamId] : ici personne et équipe se confondent.
String one(GameProvider p, String teamId) =>
    p.getTeamById(teamId)!.playerIds.single;

String who(GameProvider p, String teamId) =>
    p.getPlayerById(one(p, teamId))!.name;

void main() {
  test(
      '3 équipes : le malus vise le PROCHAIN tour de sa cible ; même malus '
      'déjà infligé → refus (message exact), cartouche non consommée ; un '
      'malus différent se cumule ; app tuée : envois et cartouches relus ; '
      'consommés à la fin du tour visé', () async {
    var p = await givenProvider(['Ana', 'Bob', 'Cid']);
    await p.startGame(fiesta: stock(['minus_10s', 'reversed']));
    // Ordre de jeu : a, b, c.
    final a = playTurn(p);
    final b = playTurn(p);
    final c = playTurn(p);
    expect(p.getCurrentTeam()!.id, a);

    playTurn(p, 0, () {
      expect(p.inflictMalus('minus_10s', one(p, c)), isNull);
      expect(left(p, 'minus_10s'), 1);
    });

    // b : même malus sur c → refusé, rien consommé ; un autre se cumule.
    p.startTurn();
    p.startTurnTimer();
    p.endTurn();
    p.savePreValidationState(const []);
    p.validateWords(const []);
    expect(
        p.inflictMalus('minus_10s', one(p, c)),
        'Impossible : Malus de 10 s est déjà infligé à ${who(p, c)} par '
        'l\'équipe ${name(p, a)}. Choisis un autre malus ou attends.');
    expect(left(p, 'minus_10s'), 2);
    expect(p.inflictMalus('reversed', one(p, c)), isNull);

    // App tuée sur l'étape de b.
    await pumpEventQueue();
    p = GameProvider();
    await pumpEventQueue();
    expect(p.malusSenderTeam!.id, b);
    expect(left(p, 'reversed'), 1);
    expect(p.sentOnStep.map((m) => (m.catalogId, m.teamId)), [('reversed', c)]);
    p.leaveMalusStep();

    // Tour de c : les deux malus reçus, révélés au lancement, le −10 s compte.
    expect(p.getCurrentTeam()!.id, c);
    p.startTurn();
    expect(received(p), ['minus_10s<$a', 'reversed<$b']);
    expect(p.isWordReversed, isTrue);
    expect(p.turnTime.total, 20);
    playTurn(p);

    // Consommés : plus rien au tour suivant de c ; les cartouches dépensées
    // restent dépensées.
    expect(p.getCurrentTeam()!.id, a);
    expect(p.game.fiesta!.cartridgesLeft('minus_10s', a), 1);
    playTurn(p);
    playTurn(p);
    expect(p.getCurrentTeam()!.id, c);
    expect([received(p), p.isWordReversed], [isEmpty, false]);
  });

  test(
      'Annulation sur l\'étape : la cartouche revient ; au départ du tour, '
      'la Passe gratuite allumée est dépensée UNE fois (1 passe ce tour '
      'seulement) ; l\'étape quittée, l\'envoi n\'est plus annulable',
      () async {
    final p = await givenProvider(['Ana', 'Bob']);
    await p.startGame(fiesta: stock(['free_pass', 'minus_10s']));
    final a = p.getCurrentTeam()!.id;
    final b = p.teams.firstWhere((t) => t.id != a).id;

    // Bonus : allumé = sort de la réserve, rien de dépensé avant le départ.
    p.toggleBonus('free_pass');
    expect(p.bonusesThisTurn, ['free_pass']);
    expect(left(p, 'free_pass'), 1);
    p.toggleBonus('free_pass');
    expect([p.bonusesThisTurn, left(p, 'free_pass')], [isEmpty, 2]);
    p.toggleBonus('free_pass');

    p.startTurn();
    p.startTurnTimer();
    expect(p.freePasses, 1);
    p.passWord();
    expect(p.currentPassPenalty, 5);
    p.endTurn();
    p.savePreValidationState(const []);
    p.validateWords(const []);

    // Étape : malus envoyé puis annulé, tout revient.
    expect(p.inflictMalus('minus_10s', one(p, b)), isNull);
    p.cancelSent(p.sentOnStep.single);
    expect(left(p, 'minus_10s'), 2);
    expect(p.game.fiesta!.active.where((m) => m.fromTeamId != null), isEmpty);
    expect(p.game.fiesta!.chargesUsed.map((u) => u.catalogId), ['free_pass']);
    expect(p.inflictMalus('minus_10s', one(p, b)), isNull);
    final sent = p.sentOnStep.single;
    p.leaveMalusStep();
    p.cancelSent(sent);
    expect(p.game.fiesta!.chargesUsed.map((u) => (u.catalogId, u.targetTeamId)),
        [('free_pass', null), ('minus_10s', b)],
        reason: 'étape quittée');

    // b subit le −10 s ; au tour suivant de a, la Passe gratuite n'a pas
    // été redépensée.
    p.startTurn();
    expect(p.turnTime.total, 20);
    playTurn(p);
    expect(p.getCurrentTeam()!.id, a);
    expect(p.freePasses, 0);
    expect(left(p, 'free_pass'), 1);
    expect(p.game.fiesta!.chargesUsed.where((u) => u.catalogId == 'free_pass'),
        hasLength(1));
  });

  test(
      'Manche 3 : un seul mime par tour de la cible — un second '
      'mime est refusé sans consommer, un mime vers une autre équipe passe',
      () async {
    final p = await givenProvider(['Ana', 'Bob', 'Cid'], wordsEach: 1);
    await p.startGame(fiesta: stock(['mime_no_arms', 'mime_eyes_closed']));
    for (var round = 1; round < 3; round++) {
      playTurn(p, 99);
      p.nextRound();
    }
    final t0 = playTurn(p); // continuation
    final x = playTurn(p, 0, () {
      expect(p.inflictMalus('mime_no_arms', one(p, t0)), isNull);
    });
    final y = playTurn(p, 0, () {
      expect(p.inflictMalus('mime_eyes_closed', one(p, t0)),
          startsWith('Impossible : '));
      expect(left(p, 'mime_eyes_closed'), 2);
      expect(p.inflictMalus('mime_eyes_closed', one(p, x)), isNull);
    });
    expect({t0, x, y}, hasLength(3));
    expect(p.game.fiesta!.active.where((m) => m.fromTeamId != null).length, 2);
  });

  test(
      'Mime de la réserve grisé si un mime de manche est en jeu là où il '
      'pèserait : à la fin de M2 (Dessiner tiré en M3), pas d\'étape',
      () async {
    final p = await givenProvider(['Ana', 'Bob'], wordsEach: 1);
    final rules = stock(['mime_no_arms']);
    await p.startGame(
      fiesta: rules.copyWith(drawCount: 1, modifiers: {
        ...rules.modifiers,
        'draw': const ModifierSetting(draw: true),
      }),
    );
    playTurn(p, 99);
    p.nextRound();
    p.startTurn();
    p.startTurnTimer();
    p.markWordAsGuessed();
    p.markWordAsGuessed();
    final guessed = List<String>.from(p.game.wordsGuessedThisTurn);
    p.savePreValidationState(guessed);
    p.validateWords(guessed);
    expect(p.game.currentScreen, AppConstants.screenTransition,
        reason: 'aucun malus utilisable : pas d\'étape');

    final mime = p.malusReserve.single;
    expect(mime.usable, isFalse);
    expect(mime.blockedReason, 'incompatible avec Dessiner cette manche');
  });

  test(
      'Malus interdit dans la manche où la cible rejoue (« Autre langue » '
      'envoyé en M2, cible qui rejoue en M3) : sans effet, il part à la fin '
      'de son tour', () async {
    final p = await givenProvider(['Ana', 'Bob', 'Cid'], wordsEach: 1);
    await p.startGame(fiesta: stock(['other_language']));
    playTurn(p, 99);
    p.nextRound();
    final victim = playTurn(p); // continuation M2
    playTurn(p, 0, () {
      expect(p.inflictMalus('other_language', one(p, victim)), isNull);
    });
    playTurn(p, 99); // la troisième équipe finit M2
    p.nextRound();
    while (p.getCurrentTeam()!.id != victim) {
      playTurn(p);
    }
    expect(p.game.currentRound, 3);
    expect(p.receivedThisTurn, isEmpty);
    playTurn(p);
    expect(p.game.fiesta!.active.where((m) => m.fromTeamId != null), isEmpty);
  });

  test(
      'Continuation : un malus reçu est jugé contre la manche courante. '
      '« Autre langue » reçu en M2 pèse sur la fin de M2, tombe dans la '
      'continuation en M3 (on y mime), puis part à la fin de ce tour',
      () async {
    final p = await givenProvider(['Ana', 'Bob'], wordsEach: 1);
    await p.startGame(fiesta: stock(['other_language']));
    final a = playTurn(p, 99); // a finit M1
    p.nextRound();
    expect(playTurn(p), a); // continuation de a en M2
    final b = p.getCurrentTeam()!.id;

    expect(
        playTurn(p, 0, () {
          expect(p.inflictMalus('other_language', one(p, a)), isNull);
        }),
        b);

    expect(p.getCurrentTeam()!.id, a);
    p.startTurn();
    expect(received(p), ['other_language<$b']);
    playTurn(p, 99); // a finit M2 sous le malus
    expect(
        p.game.fiesta!.active.where((m) => m.fromTeamId != null), hasLength(1),
        reason: 'la continuation est le même tour');
    p.nextRound();

    expect(p.game.currentRound, 3);
    expect(p.getCurrentTeam()!.id, a);
    expect(p.isContinuation, isTrue);
    expect(p.receivedThisTurn, isEmpty);
    playTurn(p);
    expect(p.game.fiesta!.active.where((m) => m.fromTeamId != null), isEmpty);
  });

  test(
      'Malus que personne ne peut recevoir : grisé AVANT le choix d\'équipe '
      '(retours 2026-11-07) ; à 3 équipes, seule la cible déjà visée est '
      'refusée', () async {
    // 2 équipes : la seule cible a déjà ce malus, la cartouche restante est
    // grisée avec la raison.
    var p = await givenProvider(['Ana', 'Bob']);
    await p.startGame(fiesta: stock(['minus_10s', 'reversed']));
    final b = p.teams.firstWhere((t) => t.id != p.getCurrentTeam()!.id);
    playTurn(p, 0, () {
      expect(p.inflictMalus('minus_10s', one(p, b.id)), isNull);
      final grey = p.malusReserve.firstWhere((c) => c.catalogId == 'minus_10s');
      expect([grey.left, grey.usable], [1, isFalse]);
      expect(grey.blockedReason, 'personne en face ne peut le recevoir');
      expect(p.malusReserve.firstWhere((c) => c.catalogId == 'reversed').usable,
          isTrue);
    });

    // 3 équipes : a vise c ; à l'étape de b, c est refusée, a reste possible.
    p = await givenProvider(['Ana', 'Bob', 'Cid']);
    await p.startGame(fiesta: stock(['minus_10s']));
    final a = playTurn(p);
    playTurn(p);
    final c = playTurn(p);
    expect(p.getCurrentTeam()!.id, a);
    playTurn(p, 0, () {
      expect(p.inflictMalus('minus_10s', one(p, c)), isNull);
    });
    playTurn(p, 0, () {
      expect(p.malusReserve.single.usable, isTrue);
      expect(p.targetRefusal('minus_10s', one(p, c)), 'Déjà Malus de 10 s');
      expect(p.targetRefusalLabel('minus_10s', one(p, c)), 'déjà −10 s');
      expect(p.inflictMalus('minus_10s', one(p, c)), startsWith('Impossible'),
          reason: 'grisé = refusé');
      expect(left(p, 'minus_10s'), 2, reason: 'rien consommé');
      expect(p.targetRefusal('minus_10s', one(p, a)), isNull);
    });
  });
}
