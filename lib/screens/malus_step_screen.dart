import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/game_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common/app_button.dart';
import '../widgets/common/back_button.dart';
import '../widgets/common/game_dialogs.dart';
import '../widgets/fiesta/turn_cartridges.dart';
import '../widgets/help/coach_marks.dart';
import '../widgets/help/help_button.dart';
import '../widgets/help/help_content.dart';

/// Fiesta, « Infliger un malus » : juste après « Valider » sur la
/// vérification, l'équipe qui vient de jouer peut infliger ses malus
/// ([FiestaMalusZone]), avant l'avant-tour suivant ou la transition de manche.
/// Facultatif. Le retour mène à la vérification (état d'avant validation : les
/// envois d'ici disparaissent). Persisté : une app tuée y revient.
class MalusStepScreen extends StatefulWidget {
  const MalusStepScreen({super.key});

  @override
  State<MalusStepScreen> createState() => _MalusStepScreenState();
}

class _MalusStepScreenState extends State<MalusStepScreen> {
  final _keys = MalusStepKeys();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GameProvider>();
    final team = provider.malusSenderTeam;
    final player = provider.malusSenderPlayer;
    final teamColor =
        AppColors.getTeamColor(team == null ? 0 : provider.teams.indexOf(team));
    return PopScope(
      canPop: false,
      child: Material(
        color: AppColors.backgroundMain,
        child: Stack(
          children: [
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 72, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'INFLIGER UN MALUS',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.subtitle(fontSize: 34),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      [player?.name, team?.name].nonNulls.join(' · '),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: teamColor,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          child: FiestaMalusZone(
                            provider: provider,
                            helpKeys: _keys,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppButton(
                      key: _keys.next,
                      text:
                          provider.sentOnStep.isEmpty ? 'Passer' : 'Continuer',
                      variant: AppButtonVariant.primary,
                      size: AppButtonSize.large,
                      fullWidth: true,
                      onPressed: provider.leaveMalusStep,
                    ),
                  ],
                ),
              ),
            ),
            HelpButton(
              onPressed: () => CoachMarks.show(context, malusStepHelp(_keys)),
            ),
            if (provider.canGoBackToVerification)
              GameBackButton(
                key: _keys.back,
                onPressed: () =>
                    showBackToVerificationDialog(context, provider),
              ),
          ],
        ),
      ),
    );
  }
}
