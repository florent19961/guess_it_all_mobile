class AppConstants {
  // Game settings defaults
  static const int defaultNumberOfTeams = 2;
  static const int defaultNumberOfPlayers = 6;
  static const int defaultTotalWords = 40;
  static const int defaultTurnDuration = 30;
  static const int defaultPassPenalty = 5;

  // Settings limits
  static const int minTeams = 2;
  static const int maxTeams = 4;
  static const int minPlayers = 4;
  static const int maxPlayers = 20;
  static const int minTotalWords = 20;
  static const int maxTotalWords = 100;
  static const int minTurnDuration = 20;
  static const int maxTurnDuration = 60;
  static const int minPassPenalty = 0;
  static const int maxPassPenalty = 10;

  // Timer
  static const int countdownDuration = 3;

  /// Le 3-2-1-GO, le même à chaque tour : un chiffre, et le « GO ! » à l'écran.
  static const Duration countdownTick = Duration(milliseconds: 500);
  static const Duration countdownGoHold = Duration(milliseconds: 400);
  static const int timerRefreshMs = 100;

  // Storage keys
  static const String settingsKey = 'guessItAll_settings';
  static const String gameSessionKey = 'guessItAll_gameSession';
  static const String gameStateKey = 'guessItAll_gameState';
  static const String savedPlayerNamesKey = 'guessItAll_savedPlayerNames';
  static const String advancedSettingsSeenKey =
      'guessItAll_advancedSettingsSeen';
  static const String tutorialSeenKey = 'guessItAll_tutorialSeen';
  static const String fiestaTutorialSeenKey = 'guessItAll_fiestaTutorialSeen';
  static const String firstGameDoneKey = 'guessItAll_firstGameDone';
  static const String firstGameIdKey = 'guessItAll_firstGameId';
  static const String firstGameHelpShownKey = 'guessItAll_firstGameHelpShown';

  // Screen names
  static const String screenHome = 'home';
  static const String screenSettings = 'settings';
  static const String screenRules = 'rules';
  static const String screenPlayers = 'players';
  static const String screenWords = 'words';
  static const String screenTeams = 'teams';
  static const String screenGame = 'game';
  static const String screenCountdown = 'countdown';
  static const String screenTurn = 'turn';
  static const String screenVerification = 'verification';
  static const String screenTransition = 'transition';
  // Fiesta : le piège d'« Interdit de faire deviner », après le décompte.
  static const String screenGiverBlocked = 'giverBlocked';
  // Fiesta : « Ce qui t'attend », entre « Commencer le tour » et le décompte,
  // quand un malus reçu joue. Persisté : une app tuée y revient.
  static const String screenTurnReveal = 'turnReveal';
  // Fiesta : « Infliger un malus », juste après « Valider » sur la
  // vérification. Persisté : une app tuée y revient.
  static const String screenMalusStep = 'malusStep';
  static const String screenChallenge = 'challenge';
  static const String screenResults = 'results';
  static const String screenStats = 'stats';
  static const String screenCategories = 'categories';
  static const String screenHistory = 'history';
  // Les anciens écrans « gameMode », « fiestaChoice », « fiestaAuto » et
  // « fiestaRecap » ont disparu (2026-11-04) : un nom relu d'une version
  // d'avant tombe sur l'accueil (`_buildCurrentScreen`, cas par défaut).
  static const String screenFiestaEnsembles = 'fiestaEnsembles';

  // Word choice modes
  static const String wordChoiceCustom = 'Personnalisé';
  static const String wordChoiceRandom = 'Aléatoire';

  // Default categories
  static const List<String> defaultCategories = [
    '7eme_art',
    'geographie',
    'nature',
    'metiers_sports',
    'celebrites',
    'noms_communs',
    'univers_arcade',
    'expressions',
    'dictionnaire',
    'musique',
    //'metro_parisien',
    'marques',
    'science_medecine',
  ];

  // Difficulty levels
  static const int difficultyEasy = 1;
  static const int difficultyMedium = 2;
  static const int difficultyHard = 3;
  static const int difficultyAstronomic = 4;

  static const Map<int, String> difficultyLabels = {
    1: 'Facile',
    2: 'Moyen',
    3: 'Difficile',
    4: 'Extrême',
  };

  static const Map<int, String> difficultyEmojis = {
    1: '👶',
    2: '🧐',
    3: '😰',
    4: '🤯',
  };

  static const List<int> defaultDifficultyLevels = [1, 2]; // Facile + Moyen

  // Round modes
  static const Map<int, String> roundModes = {
    1: 'Description libre',
    2: 'Un seul mot',
    3: 'Mime',
  };

  static const Map<int, String> roundDescriptions = {
    1: 'Faites deviner le mot à votre équipe en le décrivant avec autant de mots que vous voulez. Attention : vous ne pouvez pas dire le mot lui-même ni un mot de la même famille !',
    2: 'Vous n\'avez droit qu\'à UN SEUL mot pour faire deviner. Choisissez-le bien ! Les mots de la même famille que le mot à deviner sont interdits.',
    3: 'Faites deviner le mot uniquement par le mime et les gestes. Interdiction de parler ou de faire des sons !',
  };
}
