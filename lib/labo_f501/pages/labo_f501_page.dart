import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spas_web/administration/home.dart';
import 'package:spas_web/pointage_redesign/presentation/design_system.dart';
import 'package:spas_web/services/access_control.dart';

import '../providers/labo_f501_provider.dart';
import '../services/labo_f501_service.dart';
import '../widgets/labo_common.dart';
import '../widgets/labo_day_tables.dart';
import '../widgets/labo_device_tables.dart';
import '../widgets/labo_header.dart';

/// « Labo F501 »: live, read-only follow-up of the fingerprint terminals of
/// the lab (`labo/f501` in Firestore), separate from the agents' pointings.
class LaboF501Page extends StatefulWidget {
  const LaboF501Page({super.key});

  static const int pageIndex = 24;
  static const String title = 'Labo F501';

  @override
  State<LaboF501Page> createState() => _LaboF501PageState();
}

class _LaboF501PageState extends State<LaboF501Page> {
  LaboF501Provider? _provider;

  @override
  void initState() {
    super.initState();
    // Same rule as the admin-only drawer entries.
    if (AccessControl.canBypassTenantFilter) {
      _provider = LaboF501Provider()..start();
    }
  }

  @override
  void dispose() {
    _provider?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = _provider;
    if (provider == null) {
      return const PageModel(
        pageIndex: LaboF501Page.pageIndex,
        title: LaboF501Page.title,
        child: Center(child: Text('Accès réservé aux administrateurs.')),
      );
    }
    return ChangeNotifierProvider<LaboF501Provider>.value(
      value: provider,
      child: const PageModel(
        pageIndex: LaboF501Page.pageIndex,
        title: LaboF501Page.title,
        child: LaboF501View(),
      ),
    );
  }
}

/// Header and the four tabs; reads [LaboF501Provider] from the context.
class LaboF501View extends StatelessWidget {
  const LaboF501View({super.key});

  @override
  Widget build(BuildContext context) {
    return const DefaultTabController(
      length: 4,
      child: Column(
        children: [
          LaboF501Header(),
          _LaboTabBar(),
          Expanded(
            child: TabBarView(
              children: [
                _PointagesTab(),
                _EchecsTab(),
                _FichesTab(),
                _TerminauxTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LaboTabBar extends StatelessWidget {
  const _LaboTabBar();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LaboF501Provider>();
    String label(String name, LaboSection<Object?> section, int count) =>
        section.loading || section.error != null ? name : '$name ($count)';
    final silent =
        provider.terminaux.where((t) => t.isSilent(provider.now)).length;
    return Material(
      color: Colors.white,
      child: TabBar(
        labelColor: PointageColors.primary,
        unselectedLabelColor: PointageColors.textSecondary,
        indicatorColor: PointageColors.primary,
        tabs: [
          Tab(
            icon: const Icon(Icons.fingerprint),
            text: label('Pointages', provider.pointagesSection,
                provider.pointages.length),
          ),
          Tab(
            icon: const Icon(Icons.block),
            text: label(
                'Échecs', provider.echecsSection, provider.echecs.length),
          ),
          Tab(
            icon: const Icon(Icons.badge_outlined),
            text:
                label('Fiches', provider.fichesSection, provider.fiches.length),
          ),
          Tab(
            icon: Icon(Icons.tablet_android,
                color: silent > 0 ? PointageColors.error : null),
            text: label('Terminaux', provider.terminauxSection,
                provider.terminaux.length),
          ),
        ],
      ),
    );
  }
}

class _PointagesTab extends StatelessWidget {
  const _PointagesTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LaboF501Provider>();
    return LaboSectionView(
      section: provider.pointagesSection,
      items: provider.pointages,
      emptyText: 'Aucun pointage ce jour.',
      limitText: 'Seuls les ${LaboF501Service.dayLimit} pointages les plus '
          'récents du jour sont affichés et comptés.',
      onRetry: provider.refresh,
      tableBuilder: (items) => LaboPointagesTable(pointages: items),
    );
  }
}

class _EchecsTab extends StatelessWidget {
  const _EchecsTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LaboF501Provider>();
    return LaboSectionView(
      section: provider.echecsSection,
      items: provider.echecs,
      emptyText: 'Aucun échec de lecture ce jour.',
      limitText: 'Seuls les ${LaboF501Service.dayLimit} échecs les plus '
          'récents du jour sont affichés et comptés.',
      onRetry: provider.refresh,
      tableBuilder: (items) => LaboEchecsTable(echecs: items),
    );
  }
}

class _FichesTab extends StatelessWidget {
  const _FichesTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LaboF501Provider>();
    return LaboSectionView(
      section: provider.fichesSection,
      items: provider.fiches,
      header: const Text(
        'Toutes les fiches enrôlées, tous jours confondus, les dernières '
        'modifiées en premier.',
        style: PointageTextStyles.caption,
      ),
      emptyText: 'Aucune fiche enregistrée.',
      limitText: 'Seules les ${LaboF501Service.fichesLimit} fiches modifiées '
          'le plus récemment sont affichées.',
      onRetry: provider.refresh,
      tableBuilder: (items) => LaboFichesTable(fiches: items),
    );
  }
}

class _TerminauxTab extends StatelessWidget {
  const _TerminauxTab();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LaboF501Provider>();
    return LaboSectionView(
      section: provider.terminauxSection,
      items: provider.terminaux,
      header: const Text(
        'Un F501 envoie un signal toutes les 5 minutes quand un superviseur '
        'est connecté ; il est « silencieux » après 15 minutes sans signal.',
        style: PointageTextStyles.caption,
      ),
      emptyText: 'Aucun terminal n\'a encore envoyé de signal.',
      limitText: 'Seuls les ${LaboF501Service.terminauxLimit} terminaux les '
          'plus récents sont affichés.',
      onRetry: provider.refresh,
      tableBuilder: (items) =>
          LaboTerminauxTable(terminaux: items, now: provider.now),
    );
  }
}
