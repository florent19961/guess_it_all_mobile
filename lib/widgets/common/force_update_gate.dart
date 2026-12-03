import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:upgrader/upgrader.dart';

import '../../theme/app_theme.dart';
import 'app_button.dart';

/// [UpgraderOS] qui lit la plateforme via `defaultTargetPlatform` (règle 8),
/// au lieu du `dart:io` d'upgrader : c'est lui qui choisit le store
/// (App Store sur iOS, Play Store sur Android) et le mode d'ouverture du lien.
class TargetPlatformOS extends UpgraderOS {
  @override
  bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  bool get isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
}

/// [Upgrader] qui ne relit pas les préférences de l'ancien popup
/// (`lastTimeAlerted`, `userIgnoredVersion`…) : elles ne servent plus, et une
/// valeur illisible faisait échouer `initialize()` (`DateTime.parse` non gardé),
/// donc perdre la détection et la relecture au premier plan pour la session.
class ForceUpdateUpgrader extends Upgrader {
  ForceUpdateUpgrader({
    super.storeController,
    super.upgraderOS,
    super.languageCode,
  });

  @override
  Future<bool> getSavedPrefs() async => true;
}

/// Mise à jour obligatoire : si le store propose une version plus récente que
/// celle installée, un écran plein écran remplace l'app, sans aucun moyen de
/// le fermer. Placé dans `MaterialApp.builder`, il couvre aussi les dialogues
/// et les routes poussées.
///
/// - On ne garde d'upgrader que la **détection** (`isUpdateAvailable`), jamais
///   `shouldDisplayUpgrade` : ce dernier relit le « Plus tard » (3 jours) et
///   l'« Ignorer » mémorisés par l'ancien popup.
/// - Upgrader relit le store au retour au premier plan et republie son état :
///   l'écran revient donc à chaque ouverture et à chaque reprise.
/// - Hors ligne ou store illisible, la version en ligne est inconnue : aucun
///   blocage.
/// - [enabled] vaut `false` en debug et en test : rien n'est lu, rien ne bloque.
class ForceUpdateGate extends StatefulWidget {
  final Upgrader upgrader;
  final bool enabled;
  final Widget? child;

  const ForceUpdateGate({
    required this.upgrader,
    required this.enabled,
    required this.child,
    super.key,
  });

  @override
  State<ForceUpdateGate> createState() => _ForceUpdateGateState();
}

class _ForceUpdateGateState extends State<ForceUpdateGate>
    with WidgetsBindingObserver {
  bool _blocked = false;

  @override
  void initState() {
    super.initState();
    if (!widget.enabled) return;
    WidgetsBinding.instance.addObserver(this);
    // Jamais attendu : l'app s'affiche tout de suite, l'écran arrive si le
    // store répond. Une erreur (préférences illisibles…) laisse passer.
    unawaited(widget.upgrader.initialize().catchError((_) => false));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool _hasStoreLink() {
    final url = widget.upgrader.currentAppStoreListingURL;
    final uri = url == null ? null : Uri.tryParse(url);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }

  /// Retour système (Android) : absorbé tant que l'écran est affiché.
  @override
  Future<bool> didPopRoute() async => _blocked;

  @override
  Widget build(BuildContext context) {
    final child = widget.child ?? const SizedBox.shrink();
    if (!widget.enabled) return child;
    return StreamBuilder<UpgraderState>(
      initialData: widget.upgrader.state,
      stream: widget.upgrader.stateStream,
      builder: (context, _) {
        // Sans lien exploitable vers le store, « Mettre à jour » ne ferait
        // rien : on ne bloque pas une app sans issue.
        final blocked = widget.upgrader.isUpdateAvailable() && _hasStoreLink();
        if (blocked && !_blocked) {
          // Retour prédictif (Android 16, targetSdk 36) : sans ce signal, le
          // système ferme l'app au lieu de passer par [didPopRoute].
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _blocked) {
              const NavigationNotification(canHandlePop: true)
                  .dispatch(this.context);
            }
          });
        }
        _blocked = blocked;
        return Stack(
          children: [
            // L'app reste montée (rien n'est perdu si le blocage tombe), mais
            // invisible, intouchable et figée.
            NotificationListener<NavigationNotification>(
              onNotification: (_) => _blocked,
              child: Offstage(
                offstage: blocked,
                child: TickerMode(enabled: !blocked, child: child),
              ),
            ),
            if (blocked)
              Positioned.fill(
                child: _ForceUpdateScreen(
                  onUpdate: widget.upgrader.sendUserToAppStore,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ForceUpdateScreen extends StatelessWidget {
  final VoidCallback onUpdate;

  const _ForceUpdateScreen({required this.onUpdate});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.backgroundMain,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.system_update,
                  size: 72, color: AppColors.secondaryCyan),
              const SizedBox(height: 24),
              const Text(
                'Une nouvelle version est disponible',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Bangers',
                  fontSize: 32,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 32),
              AppButton(
                text: 'Mettre à jour',
                size: AppButtonSize.large,
                onPressed: onUpdate,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
