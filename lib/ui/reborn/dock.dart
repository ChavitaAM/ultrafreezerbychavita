import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class RebornDock extends StatelessWidget {
  final int selected;
  final List<String> labels;
  final ValueChanged<int> onSelected;
  const RebornDock({super.key, required this.selected, required this.labels, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final foreground = theme.colorScheme.onSurface;
    final duration = MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 360);
    const icons = [Icons.explore_outlined, Icons.search_rounded, Icons.queue_music_rounded];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Row(children: List.generate(3, (i) {
            final active = selected == i;
            return Expanded(child: Semantics(
              selected: active, button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () { if (!active) { HapticFeedback.selectionClick(); onSelected(i); } },
                child: AnimatedContainer(
                  duration: duration, curve: Curves.easeOutCubic,
                  height: 54,
                  decoration: BoxDecoration(color: active ? accent.withOpacity(.15) : Colors.transparent, borderRadius: BorderRadius.circular(18)),
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(icons[i], size: 24, color: active ? accent : foreground.withOpacity(.72)),
                    const SizedBox(height: 3),
                    Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: active ? accent : foreground.withOpacity(.72))),
                  ]),
                ),
              ),
            ));
          })),
        ),
      ),
    );
  }
}
