import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../models/fiesta/modifier_catalog.dart';
import '../../models/fiesta/modifier_instance.dart';
import '../../models/fiesta/turn_effects.dart';
import '../../models/team.dart';
import '../../providers/game_provider.dart';
import '../../theme/app_theme.dart';
import '../help/help_content.dart';
import 'modifier_badge.dart';

/// Écran avant le tour, Fiesta v2 (maquette `cartouches` B, variante a) :
/// zone « ACTIF PENDANT VOTRE PROCHAIN TOUR » (règles de manche, malus reçus
/// sur une continuation seulement, cachés sinon, bonus allumés) puis « VOTRE
/// RÉSERVE » (mes bonus ; les malus s'infligent en fin de tour,
/// [FiestaMalusZone]). Toucher = activer ; appui long = explication. La taille
/// des cercles s'adapte à la place ([_fit]) ; un cas extrême qui ne tient
/// toujours pas défile.
class FiestaTurnZone extends StatefulWidget {
  final GameProvider provider;
  final FiestaPreTurnKeys helpKeys;

  const FiestaTurnZone({
    required this.provider,
    required this.helpKeys,
    super.key,
  });

  /// La zone tient-elle dans [height] avec des cercles confortables ? Sinon
  /// l'écran avant le tour resserre sa carte d'équipe.
  static bool fitsIn(GameProvider provider,
      {required double width, required double height}) {
    final reserve = provider.reserve;
    return _FiestaTurnZoneState.neededHeight(
          width: width,
          bonus: reserve.length,
          thisTurn: provider.roundRulesThisTurn.length +
              provider.receivedThisTurn.length +
              provider.bonusesThisTurn.length +
              (provider.droppedThisTurn == null ? 0 : 1),
          blockedLine: provider.blockedGuesser != null,
          diameter: _comfortSize,
        ) <=
        height;
  }

  @override
  State<FiestaTurnZone> createState() => _FiestaTurnZoneState();
}

/// Ce que montre un cercle.
enum _Kind { rule, received, armed, reserve }

const _gap = 6.0;
const _maxSize = 50.0;
const _minSize = 36.0;

/// Sous ce diamètre, mieux vaut resserrer la carte d'équipe.
const _comfortSize = 44.0;

/// Puce « Envoyé » de l'étape « Infliger un malus » (nom coupé à 8
/// caractères).
const _sentChipWidth = 96.0;
const _sentChipHeight = 26.0;

/// Éléments de largeur [item] (espacés de [_gap]) par rangée de [space].
int _perRowOf(double space, double item) =>
    max(1, ((space + _gap) / (item + _gap)).floor());

/// Dernier recours pour la RÉSERVE seulement (jamais « Ce tour »).
const _reserveMinSize = 32.0;

/// Entre deux rangées de « Ce tour » : place pour l'étiquette « manche ».
const _thisTurnRunSpacing = _gap + 6;
const _ink = AppColors.backgroundMain;

/// Ce que partagent l'avant-tour (bonus) et l'étape « Infliger un malus » :
/// message du bas, explication à l'appui long, cercle touchable.
mixin _CartridgeActions<T extends StatefulWidget> on State<T> {
  OverlayEntry? _snack;
  Timer? _snackTimer;

  GameProvider get _p;

  /// Modificateurs en jeu, pour le texte commun d'une paire qui se cumule
  /// ([modifierDescription]).
  List<String> get _inPlay;

  @override
  void dispose() {
    _snackTimer?.cancel();
    _snack?.remove();
    super.dispose();
  }

  void _showSnack(String text) {
    _snackTimer?.cancel();
    _snack?.remove();
    late final OverlayEntry entry;
    void close() {
      if (_snack != entry) return;
      _snackTimer?.cancel();
      entry.remove();
      _snack = null;
    }

    // Glisser vers le bas ferme le message.
    entry = OverlayEntry(
      builder: (context) => Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: Dismissible(
          key: ObjectKey(entry),
          direction: DismissDirection.down,
          onDismissed: (_) => close(),
          child: Material(
            color: AppColors.gray700,
            child: SafeArea(
              top: false,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Text(text,
                    style: AppTextStyles.bodySmall
                        .copyWith(fontSize: 14, color: Colors.white)),
              ),
            ),
          ),
        ),
      ),
    );
    _snack = entry;
    Overlay.of(context).insert(entry);
    _snackTimer = Timer(const Duration(seconds: 3), close);
  }

  String _name(String id) => modifierById(id)?.name ?? id;

  /// Appui long : la feuille « nom + explication », sans action.
  void _explain(String id, _Kind kind, {String? from, String? blockedReason}) {
    final def = modifierById(id)!;
    final color = kind == _Kind.rule ? Colors.white : modifierColor(def.nature);
    final hint = AppTextStyles.bodySmall.copyWith(color: AppColors.gray400);
    String capitalized(String s) => s[0].toUpperCase() + s.substring(1);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.backgroundMain,
      shape: SheetTopBorder(color),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ModifierHeading(
                  id: id,
                  text: def.name,
                  style: AppTextStyles.subtitle(fontSize: 26),
                  iconSize: 28),
              // À 2 équipes, on sait d'où ça vient.
              if (from != null && _p.teams.length > 2)
                Text('Reçu de l\'équipe $from', style: hint),
              if (kind == _Kind.rule)
                Text('Toute la manche, pour toutes les équipes', style: hint),
              if (blockedReason != null)
                Text(capitalized(blockedReason),
                    textAlign: TextAlign.center,
                    style: hint.copyWith(color: AppColors.warning)),
              const SizedBox(height: 10),
              Text(modifierDescription(id, _inPlay),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(color: Colors.white)),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.of(sheet).pop(),
                child: Text('Compris',
                    style: AppTextStyles.bodySmall.copyWith(color: color)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Un cercle de « Ce tour » (marge entre cercles) ou de la réserve.
  Widget _slot(Widget circle,
          {Key? key,
          void Function(BuildContext circle)? onTap,
          required VoidCallback onLongPress}) =>
      Builder(
        key: key,
        builder: (circleContext) => Semantics(
          button: onTap != null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap == null ? null : () => onTap(circleContext),
            onLongPress: onLongPress,
            child: circle,
          ),
        ),
      );
}

class _FiestaTurnZoneState extends State<FiestaTurnZone>
    with _CartridgeActions {
  /// Clés des cercles « Ce tour » / « Réserve » d'un bonus, pour l'animation
  /// de passage d'une zone à l'autre.
  final _circleKeys = <String, GlobalKey>{};
  String? _flying;

  @override
  GameProvider get _p => widget.provider;

  @override
  List<String> get _inPlay => [
        ..._p.roundRulesThisTurn.map((m) => m.catalogId),
        ..._p.receivedThisTurn.map((m) => m.catalogId),
      ];

  GlobalKey _keyOf(String slot) => _circleKeys.putIfAbsent(slot, GlobalKey.new);

  /// Toucher un bonus de la réserve.
  void _useReserve(Cartridge c, BuildContext circle) {
    final name = _name(c.catalogId);
    if (c.blockedReason != null) {
      return _showSnack('$name : ${c.blockedReason}.');
    }
    if (c.left <= 0) return _showSnack('Plus de cartouche « $name ».');
    _moveBonus(c.catalogId, circle, to: 'on');
  }

  /// Allume / éteint un bonus, et le fait voler d'une zone à l'autre
  /// (~250 ms, sauf animations réduites).
  void _moveBonus(String id, BuildContext from, {required String to}) {
    final box = from.findRenderObject() as RenderBox?;
    final start = box?.localToGlobal(Offset.zero);
    _p.toggleBonus(id);
    if (start == null || MediaQuery.disableAnimationsOf(context)) return;
    setState(() => _flying = id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final dest =
          _keyOf('$to-$id').currentContext?.findRenderObject() as RenderBox?;
      if (!mounted || dest == null || !dest.attached) {
        if (mounted) setState(() => _flying = null);
        return;
      }
      final end = dest.localToGlobal(Offset.zero);
      final size = dest.size.width;
      final c = Cartridge(id, left: 1);
      late OverlayEntry entry;
      entry = OverlayEntry(
        builder: (_) => TweenAnimationBuilder<Offset>(
          tween: Tween(begin: start, end: end),
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          onEnd: () {
            entry.remove();
            if (mounted) setState(() => _flying = null);
          },
          builder: (_, offset, child) =>
              Positioned(left: offset.dx, top: offset.dy, child: child!),
          child: IgnorePointer(
            child: _Circle(
                id: id,
                kind: to == 'on' ? _Kind.armed : _Kind.reserve,
                size: size,
                cartridge: c),
          ),
        ),
      );
      Overlay.of(context).insert(entry);
    });
  }

  // ---------- Mise en page ----------

  @override
  Widget build(BuildContext context) {
    final rules = _p.roundRulesThisTurn;
    final received = _p.receivedThisTurn;
    final armed = _p.bonusesThisTurn;
    // Continuation seulement : ailleurs, l'avant-tour la cache.
    final dropped = _p.droppedThisTurn;
    final droppedKind =
        modifierById(dropped?.catalogId ?? '')?.nature == ModifierNature.bonus
            ? _Kind.armed
            : _Kind.received;
    final reserve = _p.reserve;
    final blockedGuesser = _p.blockedGuesser;
    final firstUnusable = reserve.where((c) => !c.usable).firstOrNull;

    return LayoutBuilder(builder: (context, box) {
      final thisTurnCount = rules.length +
          received.length +
          armed.length +
          (dropped == null ? 0 : 1);
      final (:size, :reserveSize, :showHelp) = _fit(
        width: box.maxWidth,
        height: box.maxHeight,
        bonus: reserve.length,
        thisTurn: thisTurnCount,
        blockedLine: blockedGuesser != null,
      );

      final keys = widget.helpKeys;
      final thisTurn = Container(
        // Pas de clé sur « Rien pour l'instant » : pas d'étape d'aide.
        key: thisTurnCount > 0 || blockedGuesser != null ? keys.thisTurn : null,
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: _ink.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.gray700),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _ZoneTitle('ACTIF PENDANT VOTRE PROCHAIN TOUR'),
            const SizedBox(height: 6),
            if (thisTurnCount == 0)
              SizedBox(
                height: size,
                child: Center(
                  child: Text('Rien pour l\'instant.',
                      style: AppTextStyles.bodySmall
                          .copyWith(fontSize: 12, color: AppColors.gray500)),
                ),
              )
            else
              Wrap(
                spacing: _gap,
                runSpacing: _thisTurnRunSpacing,
                children: [
                  for (final m in rules)
                    _slot(
                        key: m == rules.first ? keys.firstRule : null,
                        _Circle(id: m.catalogId, kind: _Kind.rule, size: size),
                        onLongPress: () => _explain(m.catalogId, _Kind.rule)),
                  for (final m in received)
                    _slot(
                        key: m == received.first ? keys.firstReceived : null,
                        _Circle(
                            id: m.catalogId, kind: _Kind.received, size: size),
                        onLongPress: () => _explain(m.catalogId, _Kind.received,
                            from: _p.getTeamById(m.fromTeamId!)?.name)),
                  if (dropped != null)
                    _slot(
                        _Circle(
                            id: dropped.catalogId,
                            kind: droppedKind,
                            size: size),
                        onLongPress: () =>
                            _explain(dropped.catalogId, droppedKind)),
                  for (final id in armed)
                    _slot(
                      key: id == armed.first ? keys.firstArmed : null,
                      KeyedSubtree(
                        key: _keyOf('on-$id'),
                        child: Opacity(
                          opacity: _flying == id ? 0 : 1,
                          child: _Circle(id: id, kind: _Kind.armed, size: size),
                        ),
                      ),
                      onTap: (circle) => _p.isBonusArmed(id)
                          ? _moveBonus(id, circle, to: 'res')
                          : null,
                      onLongPress: () => _explain(id, _Kind.armed),
                    ),
                ],
              ),
            if (blockedGuesser != null) ...[
              const SizedBox(height: 8),
              Text('${blockedGuesser.name} ne répond pas ce tour.',
                  key: keys.blockedGuesser,
                  style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 12, height: 1.3, color: AppColors.malus)),
            ],
          ],
        ),
      );

      if (reserve.isEmpty) return SingleChildScrollView(child: thisTurn);

      final content = Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          thisTurn,
          const SizedBox(height: 10),
          const _ZoneTitle('VOTRE RÉSERVE'),
          const SizedBox(height: 4),
          Wrap(
            key: keys.reserveBonus,
            spacing: _gap,
            runSpacing: _gap,
            children: [
              for (final c in reserve)
                _slot(
                  key: c == firstUnusable ? keys.firstUnusable : null,
                  KeyedSubtree(
                    key: _keyOf('res-${c.catalogId}'),
                    child: Opacity(
                      opacity: _flying == c.catalogId ? 0 : 1,
                      child: _Circle(
                          id: c.catalogId,
                          kind: _Kind.reserve,
                          size: reserveSize,
                          cartridge: c),
                    ),
                  ),
                  onTap: (circle) => _useReserve(c, circle),
                  onLongPress: () => _explain(c.catalogId, _Kind.reserve,
                      blockedReason: c.blockedReason),
                ),
            ],
          ),
          if (showHelp) ...[
            const SizedBox(height: 6),
            Text('Touche : activer · Appui long : explication',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 11, height: 1.4, color: AppColors.gray500)),
          ],
        ],
      );
      // [_fit] choisit le diamètre qui tient : rien à faire défiler dans les cas
      // réalistes. Au-delà, la zone défile : toute cartouche reste atteignable.
      return SingleChildScrollView(child: content);
    });
  }

  /// Hauteur de la zone : « Actif » (repliée sur plusieurs rangées s'il le faut,
  /// cercles de [diameter]), « Réserve » (cercles de [reserve], repliés), et
  /// l'aide si [help].
  static double neededHeight({
    required double width,
    required int bonus,
    required int thisTurn,
    required bool blockedLine,
    required double diameter,
    double? reserve,
    bool help = false,
  }) {
    final r = reserve ?? diameter;
    final thisTurnRows =
        max(1, (thisTurn / _perRowOf(width - 26, diameter)).ceil());
    const thisTurnFixed = 10 + 15 + 6 + 10 + 2;
    const reserveTitle = 10 + 15 + 4;
    final rows = (bonus / _perRowOf(width, r)).ceil();
    return thisTurnFixed +
        thisTurnRows * (diameter + _thisTurnRunSpacing) -
        _thisTurnRunSpacing +
        (blockedLine ? 8 + 16 : 0) +
        reserveTitle +
        rows * (r + _gap) -
        _gap +
        (help ? 6 + 16 : 0);
  }

  /// Plus grand diamètre (50 au plus, [_minSize] au moins) qui fait tenir la
  /// zone dans [height]. En dernier recours, la RÉSERVE seule descend jusqu'à
  /// [_reserveMinSize], puis l'aide (rappelée par le « ? ») disparaît.
  static ({double size, double reserveSize, bool showHelp}) _fit({
    required double width,
    required double height,
    required int bonus,
    required int thisTurn,
    required bool blockedLine,
  }) {
    double needed(double t, double r) => neededHeight(
          width: width,
          bonus: bonus,
          thisTurn: thisTurn,
          blockedLine: blockedLine,
          diameter: t,
          reserve: r,
          help: true,
        );

    var d = _maxSize;
    while (d > _minSize && needed(d, d) > height) {
      d -= 2;
    }
    var r = d;
    while (r > _reserveMinSize && needed(d, r) > height) {
      r -= 2;
    }
    return (size: d, reserveSize: r, showHelp: needed(d, r) <= height);
  }
}

/// Étape « Infliger un malus », en fin de tour : les malus de l'équipe qui
/// vient de jouer (réserve, cercles de l'avant-tour), puis les puces des malus
/// envoyés sur cette étape. Toucher un malus = feuille « Sur qui ? » ; toucher
/// une puce = annuler l'envoi ; appui long = explication.
class FiestaMalusZone extends StatefulWidget {
  final GameProvider provider;
  final MalusStepKeys helpKeys;

  const FiestaMalusZone({
    required this.provider,
    required this.helpKeys,
    super.key,
  });

  @override
  State<FiestaMalusZone> createState() => _FiestaMalusZoneState();
}

class _FiestaMalusZoneState extends State<FiestaMalusZone>
    with _CartridgeActions {
  @override
  GameProvider get _p => widget.provider;

  @override
  List<String> get _inPlay => const [];

  Future<void> _useMalus(Cartridge c) async {
    final name = _name(c.catalogId);
    if (c.blockedReason != null) {
      // Bloqué par la règle de la manche où il pèserait : il attend la suite.
      final later = c.blockedReason!.endsWith('cette manche')
          ? ' La cartouche te reste pour plus tard.'
          : '';
      return _showSnack('$name : ${c.blockedReason}.$later');
    }
    if (c.left <= 0) return _showSnack('Plus de cartouche « $name ».');
    final picked = await _pickPerson(c.catalogId);
    if (picked == null || !mounted) return;
    final refused = _p.inflictMalus(c.catalogId, picked);
    if (refused != null) _showSnack(refused);
  }

  /// La feuille « Sur qui ? » : pour chaque équipe adverse, son nom puis ses
  /// joueurs. Rien d'autre. Un joueur qui ne peut pas recevoir le malus est
  /// grisé, la raison en quelques mots sous son prénom
  /// ([GameProvider.targetRefusalLabel]) ; le toucher montre la phrase
  /// complète dans une bulle qui part seule ([GameProvider.targetRefusal]),
  /// sans rien envoyer.
  Future<String?> _pickPerson(String id) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.backgroundMain,
      shape: const SheetTopBorder(AppColors.malus),
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Sur qui ?',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.subtitle(fontSize: 26)),
              for (final team in _p.opponents)
                _TeamPeople(
                  team: team,
                  color: AppColors.getTeamColor(_p.teams.indexOf(team)),
                  refusalOf: (playerId) => _p.targetRefusal(id, playerId),
                  labelOf: (playerId) => _p.targetRefusalLabel(id, playerId),
                  nameOf: (playerId) => _p.getPlayerById(playerId)?.name ?? '',
                  onPick: (playerId) => Navigator.of(sheet).pop(playerId),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final malus = _p.malusReserve;
    final sent = _p.sentOnStep;
    final firstUnusable = malus.where((c) => !c.usable).firstOrNull;
    final keys = widget.helpKeys;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          key: keys.reserve,
          alignment: WrapAlignment.center,
          spacing: _gap,
          runSpacing: _gap,
          children: [
            for (final c in malus)
              _slot(
                key: c == firstUnusable ? keys.firstUnusable : null,
                _Circle(
                    id: c.catalogId,
                    kind: _Kind.reserve,
                    size: _maxSize,
                    cartridge: c),
                onTap: (_) => _useMalus(c),
                onLongPress: () => _explain(c.catalogId, _Kind.reserve,
                    blockedReason: c.blockedReason),
              ),
          ],
        ),
        if (sent.isNotEmpty) ...[
          const SizedBox(height: 14),
          Wrap(
            key: keys.sent,
            alignment: WrapAlignment.center,
            spacing: _gap,
            runSpacing: 4,
            children: [for (final m in sent) _sentChip(m)],
          ),
        ],
        const SizedBox(height: 10),
        Text('Touche : infliger · Appui long : explication',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall
                .copyWith(fontSize: 11, height: 1.4, color: AppColors.gray500)),
      ],
    );
  }

  /// Puce d'un malus envoyé : le prénom visé (envoi de la 1.4.0, sans joueur :
  /// l'équipe visée, ou « Envoyé » à 2 équipes). Un appui l'annule.
  Widget _sentChip(ModifierInstance m) {
    final index = _p.teams.indexWhere((t) => t.id == m.teamId);
    final team = _p.getTeamById(m.teamId!)?.name ?? '';
    final player = m.playerId == null ? null : _p.getPlayerById(m.playerId!);
    final label = player?.name ??
        (_p.teams.length == 2
            ? 'Envoyé'
            : '→ ${team.length > 8 ? '${team.substring(0, 8)}…' : team}');
    return GestureDetector(
      onTap: () => _p.cancelSent(m),
      child: Container(
        width: _sentChipWidth,
        height: _sentChipHeight,
        padding: const EdgeInsets.fromLTRB(3, 0, 8, 0),
        decoration: BoxDecoration(
          color: AppColors.malus.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: AppColors.malus.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.malus, width: 1.5),
              ),
              child:
                  ModifierIcon(m.catalogId, size: 15, color: AppColors.malus),
            ),
            Expanded(
              child: Text(
                ' $label',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 12,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: _p.teams.length == 2 && player == null
                        ? Colors.white
                        : AppColors.getTeamColor(index < 0 ? 0 : index)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ZoneTitle extends StatelessWidget {
  final String text;

  const _ZoneTitle(this.text);

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
          fontFamily: 'Poppins',
          fontSize: 10,
          height: 1.4,
          fontWeight: FontWeight.w600,
          letterSpacing: 1,
          color: AppColors.gray400,
        ),
      );
}

/// Cercle d'icône (maquette `.circ`) : règle de manche (neutre, « manche »),
/// malus reçu (teinté rouge, ↓), bonus allumé (teinté vert, ✓), cartouche en
/// réserve (sombre à liseré, pastille du nombre restant ; grisé si épuisé ou
/// incompatible).
class _Circle extends StatelessWidget {
  final String id;
  final _Kind kind;
  final double size;
  final Cartridge? cartridge;

  const _Circle({
    required this.id,
    required this.kind,
    required this.size,
    this.cartridge,
  });

  @override
  Widget build(BuildContext context) {
    final nature = modifierById(id)?.nature ?? ModifierNature.malus;
    final rule = kind == _Kind.rule;
    final color = rule ? Colors.white : modifierColor(nature);
    final filled = kind == _Kind.armed || kind == _Kind.received;
    final c = cartridge;
    final dimmed = kind == _Kind.reserve && c != null && !c.usable;
    final ring = dimmed ? AppColors.gray600 : color;

    final Widget? corner = switch (kind) {
      // L'étiquette déborde du cercle quand il rapetisse.
      _Kind.rule => Positioned(
          bottom: -7,
          left: -12,
          right: -12,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: _ink,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: Colors.white),
              ),
              child: const Text('manche',
                  style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 9,
                      height: 1.33,
                      fontWeight: FontWeight.w600,
                      color: Colors.white)),
            ),
          ),
        ),
      _Kind.reserve when c != null => Positioned(
          top: -4,
          right: -4,
          child: Container(
            constraints: const BoxConstraints(minWidth: 18),
            height: 18,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: dimmed ? AppColors.gray600 : color,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              c.blockedReason != null ? '⊘' : '${max(0, c.left)}',
              style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: dimmed ? Colors.white : _ink),
            ),
          ),
        ),
      _Kind.armed || _Kind.received => Positioned(
          bottom: -4,
          right: -4,
          child: Container(
            width: 20,
            height: 20,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _ink,
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 2),
            ),
            child: Text(kind == _Kind.armed ? '✓' : '↓',
                style: TextStyle(
                    fontSize: 11,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    color: color)),
          ),
        ),
      _ => null,
    };

    return Opacity(
      opacity: dimmed ? 0.35 : 1,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                // Teinté, pas plein : les icônes ne se recolorent pas, et le
                // chrono vert de « +10 s » disparaîtrait sur du vert.
                color: filled
                    ? Color.alphaBlend(color.withValues(alpha: 0.3), _ink)
                    : rule
                        ? Colors.white.withValues(alpha: 0.08)
                        : _ink,
                border: Border.all(color: ring, width: 2),
              ),
              child: ModifierIcon(id,
                  size: size * 0.78, color: filled ? Colors.white : color),
            ),
            if (corner != null) corner,
          ],
        ),
      ),
    );
  }
}

/// Une équipe adverse et ses joueurs dans la feuille « Sur qui ? ».
/// [refusalOf] : pourquoi un joueur ne peut pas recevoir le malus (grisé ; un
/// toucher montre la phrase dans une bulle qui disparaît seule) ; [labelOf] :
/// la même raison en quelques mots, toujours affichée sous son prénom.
class _TeamPeople extends StatelessWidget {
  final Team team;
  final Color color;
  final String? Function(String playerId) refusalOf;
  final String? Function(String playerId) labelOf;
  final String Function(String playerId) nameOf;
  final ValueChanged<String> onPick;

  const _TeamPeople({
    required this.team,
    required this.color,
    required this.refusalOf,
    required this.labelOf,
    required this.nameOf,
    required this.onPick,
  });

  Widget _pill(String playerId) {
    final refusal = refusalOf(playerId);
    final label = labelOf(playerId);
    // Grisé : prénom et liseré estompés, l'étiquette reste lisible.
    final tint = refusal == null ? color : color.withValues(alpha: 0.35);
    final pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: tint, width: 2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            nameOf(playerId),
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: tint,
            ),
          ),
          if (refusal != null && label != null)
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10,
                height: 1.2,
                color: AppColors.gray400,
              ),
            ),
        ],
      ),
    );
    if (refusal == null) {
      return GestureDetector(onTap: () => onPick(playerId), child: pill);
    }
    return Tooltip(
      message: refusal,
      triggerMode: TooltipTriggerMode.tap,
      showDuration: const Duration(seconds: 2),
      preferBelow: false,
      child: pill,
    );
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          Text(team.name,
              style:
                  TextStyle(fontFamily: 'Bangers', fontSize: 18, color: color)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [for (final id in team.playerIds) _pill(id)],
          ),
        ],
      );
}
