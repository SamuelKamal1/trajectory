import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/motion/app_motion.dart';

/// Marks a child of [AnimatedChildren] as one that may fade in and collapse
/// out. Any other key (or none) is left exactly as it is.
class AnimatedItemKey extends ValueKey<String> {
  const AnimatedItemKey(super.value);
}

/// Builds a list from [children] (for example a ListView's children) where
/// keyed children fade in when they are added later and collapse out when
/// they are removed. Children without a key are never animated. It only draws: the children it is
/// given are always the real, current list. A removed child leaves a
/// non-interactive copy behind for one short animation, then disappears.
///
/// Every animated child must carry a unique [Key]. With reduced motion, or when many
/// children change at once (a reload, a new day), nothing animates.
class AnimatedChildren extends StatefulWidget {
  const AnimatedChildren({
    super.key,
    required this.children,
    required this.builder,
  });

  final List<Widget> children;

  /// Builds the list from the children plus any leaving copies.
  final Widget Function(BuildContext context, List<Widget> children) builder;

  @override
  State<AnimatedChildren> createState() => _AnimatedChildrenState();
}

class _Exit {
  _Exit(this.key, this.child, this.index, {this.anchor, this.after = true});
  final Key key;
  final Widget child;

  /// Position in the old list; only a last resort.
  final int index;

  /// The neighbouring animated row that is still in the list. The leaving
  /// copy sits right after it ([after]) or right before it, so rows that
  /// are added or removed elsewhere (for example a section appearing above)
  /// cannot move the copy to the wrong place.
  final Key? anchor;
  final bool after;
}

class _AnimatedChildrenState extends State<AnimatedChildren> {
  static const int _maxAnimated = 3;

  final List<_Exit> _exits = [];
  final Set<Key> _entering = {};

  @override
  void didUpdateWidget(AnimatedChildren old) {
    super.didUpdateWidget(old);
    if (AppMotion.reduced(context)) {
      _exits.clear();
      _entering.clear();
      return;
    }
    final oldKeys = {for (final c in old.children) c.key};
    final newKeys = {for (final c in widget.children) c.key};
    Key? neighbour(int from, int step) {
      for (var j = from + step; j >= 0 && j < old.children.length; j += step) {
        final k = old.children[j].key;
        if (k is AnimatedItemKey && newKeys.contains(k)) return k;
      }
      return null;
    }

    final removed = [
      for (var i = 0; i < old.children.length; i++)
        if (old.children[i].key is AnimatedItemKey &&
            !newKeys.contains(old.children[i].key))
          if (neighbour(i, -1) case final Key before)
            _Exit(old.children[i].key!, old.children[i], i, anchor: before)
          else
            _Exit(
              old.children[i].key!,
              old.children[i],
              i,
              anchor: neighbour(i, 1),
              after: false,
            ),
    ];
    final added = [
      for (final c in widget.children)
        if (c.key is AnimatedItemKey && !oldKeys.contains(c.key)) c.key!,
    ];
    if (removed.length <= _maxAnimated) _exits.addAll(removed);
    if (added.length <= _maxAnimated &&
        old.children.any((c) => c.key is AnimatedItemKey)) {
      _entering.addAll(added);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[
      for (final c in widget.children)
        _entering.contains(c.key) ? _FadeIn(key: c.key, child: c) : c,
    ];
    for (final e in _exits.reversed) {
      var at = e.index > items.length ? items.length : e.index;
      if (e.anchor != null) {
        final i = items.indexWhere((w) => w.key == e.anchor);
        if (i >= 0) at = e.after ? i + 1 : i;
      }
      items.insert(
        at,
        _Collapse(
          key: ValueKey('exit-${e.key}'),
          onDone: () {
            if (mounted) setState(() => _exits.remove(e));
          },
          child: e.child,
        ),
      );
    }
    return widget.builder(context, items);
  }
}

class _FadeIn extends StatelessWidget {
  const _FadeIn({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: AppMotion.short,
      curve: Curves.easeOut,
      builder: (context, t, child) => ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: t,
          child: Opacity(opacity: t, child: child),
        ),
      ),
      child: child,
    );
  }
}

class _Collapse extends StatefulWidget {
  const _Collapse({super.key, required this.child, required this.onDone});
  final Widget child;
  final VoidCallback onDone;

  @override
  State<_Collapse> createState() => _CollapseState();
}

class _CollapseState extends State<_Collapse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.short,
    value: 1,
  );

  @override
  void initState() {
    super.initState();
    _controller.reverse().whenComplete(() {
      if (mounted) widget.onDone();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInCubic,
    );
    return ExcludeSemantics(
      child: IgnorePointer(
        child: ClipRect(
          child: SizeTransition(
            sizeFactor: curved,
            alignment: Alignment.topCenter,
            child: FadeTransition(opacity: curved, child: widget.child),
          ),
        ),
      ),
    );
  }
}
