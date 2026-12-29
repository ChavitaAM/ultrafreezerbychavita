import 'package:flutter/material.dart';
import '../../api/deezer.dart';
import '../../api/definitions.dart';
import '../../settings.dart';
import '../../translations.i18n.dart';
import '../home_screen.dart' show HomePageItemWidget;
import '../settings_screen.dart';
import '../downloads_screen.dart';

class RebornHome extends StatefulWidget {
  const RebornHome({super.key});
  @override
  State<RebornHome> createState() => _RebornHomeState();
}

class _RebornHomeState extends State<RebornHome> {
  HomePage? page;
  bool loading = true;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async {
    try {
      final cached = await HomePage().load();
      if (mounted && cached.sections.isNotEmpty) setState(() => page = cached);
    } catch (_) {}
    try {
      if (settings.offlineMode) await deezerAPI.authorize();
      final fresh = await deezerAPI.homePage();
      if (mounted && fresh.sections.isNotEmpty) setState(() => page = fresh);
      if (fresh.sections.isNotEmpty) await fresh.save();
    } catch (_) {}
    finally { if (mounted) setState(() => loading = false); }
  }
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sections = page?.sections ?? [];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.graphic_eq_rounded, color: theme.colorScheme.primary, size: 28),
                    const SizedBox(width: 8),
                    const Expanded(child: Text('HiFi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 2))),
                    IconButton(tooltip: 'Download'.i18n, onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const DownloadsScreen())), icon: const Icon(Icons.download_rounded)),
                    IconButton(tooltip: 'Settings'.i18n, onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())), icon: const Icon(Icons.tune_rounded)),
                  ]),
                  const SizedBox(height: 26),
                  Text('Home'.i18n, style: theme.textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -1.5)),
                  const SizedBox(height: 12),
                  Container(width: 44, height: 4, decoration: BoxDecoration(color: theme.colorScheme.primary, borderRadius: BorderRadius.circular(4))),
                ]),
              )),
              if (sections.isEmpty)
                SliverFillRemaining(hasScrollBody: false, child: Center(child: loading ? const CircularProgressIndicator() : IconButton(onPressed: load, icon: const Icon(Icons.refresh_rounded)))),
              SliverList(delegate: SliverChildBuilderDelegate((context, index) {
                final section = sections[index];
                final items = section.items ?? [];
                if (items.isEmpty) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 26),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 12), child: Text(section.title ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -.5))),
                    SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      for (final item in items) if (item != null) Padding(padding: const EdgeInsets.only(right: 8), child: HomePageItemWidget(item)),
                    ])),
                  ]),
                );
              }, childCount: sections.length)),
              const SliverToBoxAdapter(child: SizedBox(height: 20)),
            ],
          ),
        ),
      ),
    );
  }
}
