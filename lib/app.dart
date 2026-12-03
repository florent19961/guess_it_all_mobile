import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:upgrader/upgrader.dart';
import 'theme/app_theme.dart';
import 'providers/game_provider.dart';
import 'utils/constants.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/rules_screen.dart';
import 'screens/players_screen.dart';
import 'screens/words_screen.dart';
import 'screens/teams_screen.dart';
import 'screens/game_screen.dart';
import 'screens/countdown_screen.dart';
import 'screens/turn_screen.dart';
import 'screens/verification_screen.dart';
import 'screens/giver_blocked_screen.dart';
import 'screens/turn_reveal_screen.dart';
import 'screens/malus_step_screen.dart';
import 'screens/transition_screen.dart';
import 'screens/score_reveal_screen.dart';
import 'screens/challenge_route_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/categories_screen.dart';
import 'screens/history_screen.dart';
import 'screens/fiesta_ensembles_screen.dart';
import 'widgets/common/force_update_gate.dart';

class GuessItAllApp extends StatelessWidget {
  const GuessItAllApp({super.key});

  // Détection d'une version plus récente sur le store (mise à jour
  // obligatoire, voir ForceUpdateGate).
  static final _upgrader = ForceUpdateUpgrader(
    storeController: UpgraderStoreController(
      onAndroid: () => UpgraderPlayStore(),
      oniOS: () => UpgraderAppStore(),
    ),
    upgraderOS: TargetPlatformOS(),
    languageCode: 'fr',
  );

  @override
  Widget build(BuildContext context) {
    return Consumer<GameProvider>(
      builder: (context, provider, child) {
        return MaterialApp(
          title: 'Guess It All',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          // Au-dessus du Navigator : couvre aussi dialogues et routes poussées.
          builder: (context, child) => ForceUpdateGate(
            upgrader: _upgrader,
            enabled: !kDebugMode,
            child: child,
          ),
          home: _buildCurrentScreen(provider.game.currentScreen),
        );
      },
    );
  }

  Widget _buildCurrentScreen(String screen) {
    switch (screen) {
      case AppConstants.screenHome:
        return const HomeScreen();
      case AppConstants.screenSettings:
        return const SettingsScreen();
      case AppConstants.screenRules:
        return const RulesScreen();
      case AppConstants.screenPlayers:
        return const PlayersScreen();
      case AppConstants.screenWords:
        return const WordsScreen();
      case AppConstants.screenTeams:
        return const TeamsScreen();
      case AppConstants.screenGame:
        return const GameScreen();
      case AppConstants.screenCountdown:
        return const CountdownScreen();
      case AppConstants.screenTurn:
        return const TurnScreen();
      case AppConstants.screenVerification:
        return const VerificationScreen();
      case AppConstants.screenTransition:
        return const TransitionScreen();
      case AppConstants.screenGiverBlocked:
        return const GiverBlockedScreen();
      case AppConstants.screenTurnReveal:
        return const TurnRevealScreen();
      case AppConstants.screenMalusStep:
        return const MalusStepScreen();
      case AppConstants.screenChallenge:
        return const ChallengeRouteScreen();
      case AppConstants.screenResults:
        return const EndOfGameScreen();
      case AppConstants.screenStats:
        return const StatsScreen();
      case AppConstants.screenCategories:
        return const CategoriesScreen();
      case AppConstants.screenHistory:
        return const HistoryScreen();
      // Fiesta : ouvert depuis Avancés (Paramètres), l'ensemble choisi attend
      // dans `pendingFiesta` jusqu'à « Commencer » (équipes).
      case AppConstants.screenFiestaEnsembles:
        return Builder(builder: (context) {
          final provider = context.read<GameProvider>();
          return FiestaEnsemblesScreen(
            selected: provider.pendingFiesta,
            onBack: () {
              provider.goToScreen(AppConstants.screenSettings);
              provider.refreshPendingEnsemble();
            },
            onValidate: (rules) {
              provider.setPendingFiesta(rules);
              provider.goToScreen(AppConstants.screenSettings);
            },
          );
        });
      default:
        return const HomeScreen();
    }
  }
}
