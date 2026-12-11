import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

final messengerKey = GlobalKey<ScaffoldMessengerState>();

/// Success toast.
void toast(String message) {
  messengerKey.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      width: 360,
      backgroundColor: AppColors.text,
      content: Row(children: [
        const Icon(Icons.check_circle, color: AppColors.success, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(message)),
      ]),
    ));
}

/// Deletes [row] from [rows] straight away and offers Undo in a toast. The real
/// [commit] runs when the undo window closes; if it fails the row comes back.
void deleteWithUndo<T>({
  required void Function(VoidCallback) onUpdate,
  required List<T> rows,
  required T row,
  required String message,
  required Future<String?> Function() commit,
  VoidCallback? afterChange,
  String? restoredMessage,
  Duration window = const Duration(seconds: 6),
}) {
  final index = rows.indexOf(row);
  if (index < 0) return;

  var undone = false;
  void putBack() {
    if (rows.contains(row)) return;
    rows.insert(index < rows.length ? index : rows.length, row);
    onUpdate(() => afterChange?.call());
  }

  onUpdate(() {
    rows.removeAt(index);
    afterChange?.call();
  });

  Future<void> finish() async {
    String? error;
    try {
      error = await commit();
    } catch (e) {
      error = '$e';
    }
    if (error != null) {
      putBack();
      toast('Delete failed: $error');
    }
  }

  final messenger = messengerKey.currentState;
  final timer = Timer(window, () {
    if (undone) return;
    messenger?.hideCurrentSnackBar();
    finish();
  });

  if (messenger == null) return;
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(SnackBar(
    behavior: SnackBarBehavior.floating,
    width: 360,
    backgroundColor: AppColors.text,
    duration: window,
    content: Row(children: [
      const Icon(Icons.delete_outline, color: Colors.white70, size: 18),
      const SizedBox(width: 10),
      Expanded(child: Text(message)),
    ]),
    action: SnackBarAction(
      label: 'Undo',
      textColor: const Color(0xFF9EC5FF),
      onPressed: () {
        undone = true;
        timer.cancel();
        putBack();
        toast(restoredMessage ?? 'Delete undone');
      },
    ),
  ));
}

class AppCard extends StatelessWidget {
  const AppCard({super.key, this.title, this.note, required this.child});
  final String? title, note;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
        boxShadow: const [BoxShadow(color: Color(0x0D202B3C), blurRadius: 3, offset: Offset(0, 1))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null) ...[
            Row(children: [
              Expanded(child: Text(title!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
              if (note != null)
                Flexible(child: Text(note!, textAlign: TextAlign.end, style: const TextStyle(fontSize: 12, color: AppColors.textMuted))),
            ]),
            const SizedBox(height: 14),
          ],
          child,
        ],
      ),
    );
  }
}

/// Side by side on wide screens, stacked when there is not enough room.
class Columns extends StatelessWidget {
  const Columns({super.key, required this.children, this.flex, this.minWidth = 340});
  final List<Widget> children;
  final List<int>? flex;
  final double minWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      if (box.maxWidth < minWidth * children.length) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: spaced(children),
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: 18),
            Expanded(flex: flex?[i] ?? 1, child: children[i]),
          ],
        ],
      );
    });
  }
}

List<Widget> spaced(List<Widget> children, [double gap = 18]) => [
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0) SizedBox(height: gap),
        children[i],
      ],
    ];

class StatData {
  const StatData(this.label, this.value, this.note, [this.color = AppColors.textMuted]);
  final String label, value, note;
  final Color color;
}

class StatGrid extends StatelessWidget {
  const StatGrid(this.stats, {super.key});
  final List<StatData> stats;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final fit = ((box.maxWidth + 14) / 184).floor().clamp(1, stats.length);
      final width = (box.maxWidth - 14 * (fit - 1)) / fit;
      return Wrap(spacing: 14, runSpacing: 14, children: [
        for (final s in stats)
          SizedBox(
            width: width,
            child: AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(s.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w500)),
                const SizedBox(height: 6),
                FittedBox(fit: BoxFit.scaleDown, child: Text(s.value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700))),
                const SizedBox(height: 4),
                Row(children: [
                  Container(width: 7, height: 7, decoration: BoxDecoration(color: s.color, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Expanded(child: Text(s.note, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.textMuted))),
                ]),
              ]),
            ),
          ),
      ]);
    });
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});
  final String status;

  static const _green = (Color(0xFFE3F5EC), Color(0xFF0C6B45));
  static const _orange = (Color(0xFFFDF1DD), Color(0xFF8A5407));
  static const _red = (Color(0xFFFCE8E8), Color(0xFFA92D2D));
  static const _blue = (Color(0xFFE8EEF8), Color(0xFF2C4F85));
  static const _gray = (Color(0xFFEDF0F5), Color(0xFF4B566A));

  static (Color, Color) tone(String s) => switch (s) {
        'Active' || 'Present' || 'Approved' || 'Paid' || 'Completed' || 'Published' || 'Valid' || 'Accepted' || 'On track' => _green,
        'Pending' || 'Late' || 'Expiring' || 'Under Review' => _orange,
        'Absent' || 'Rejected' || 'Expired' || 'Needs improvement' => _red,
        'On leave' || 'Scheduled' || 'Interview' || 'In progress' => _blue,
        _ => _gray,
      };

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = tone(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(status, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg)),
    );
  }
}

class Avatar extends StatefulWidget {
  const Avatar(this.name, {super.key, this.radius = 17, this.image});
  final String name;
  final double radius;

  /// Profile picture shown inside the circle. Null (or a failed load) keeps the initials.
  final ImageProvider? image;

  static const _colors = [
    AppColors.primary, AppColors.secondary, Color(0xFF0C6B45), Color(0xFF8A5407),
    Color(0xFF6A4C93), Color(0xFF9C3D54), Color(0xFF2D6A75),
  ];

  @override
  State<Avatar> createState() => _AvatarState();
}

class _AvatarState extends State<Avatar> {
  bool _failed = false;

  @override
  void didUpdateWidget(Avatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.image != widget.image) _failed = false;
  }

  @override
  Widget build(BuildContext context) {
    final initials = widget.name.split(' ').where((w) => w.isNotEmpty).take(2).map((w) => w[0]).join();
    final seed = widget.name.codeUnits.fold(0, (a, b) => a + b);
    final showImage = widget.image != null && !_failed;
    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: Avatar._colors[seed % Avatar._colors.length],
      backgroundImage: showImage ? widget.image : null,
      onBackgroundImageError: showImage ? (_, __) => setState(() => _failed = true) : null,
      child: showImage ? null : Text(initials, style: TextStyle(color: Colors.white, fontSize: widget.radius * .7, fontWeight: FontWeight.w600)),
    );
  }
}

class PersonCell extends StatelessWidget {
  const PersonCell(this.name, {super.key, this.subtitle, this.image});
  final String name;
  final String? subtitle;
  final ImageProvider? image;

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      Avatar(name, image: image),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
          if (subtitle != null)
            Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
        ]),
      ),
    ]);
  }
}

/// Compact button used inside tables and lists.
class SmallButton extends StatelessWidget {
  const SmallButton(this.label, this.onPressed, {super.key, this.danger = false});
  final String label;
  final VoidCallback? onPressed;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: danger ? const Color(0xFFA92D2D) : AppColors.secondary,
        minimumSize: const Size(0, 30),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        textStyle: const TextStyle(fontSize: 12),
      ),
      child: Text(label),
    );
  }
}

class ListRow extends StatelessWidget {
  const ListRow({super.key, required this.title, required this.subtitle, this.avatar, this.image, this.badge, this.actions = const [], this.bold = true});
  final String title, subtitle;
  final String? avatar, badge;
  final ImageProvider? image;
  final List<Widget> actions;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final text = Row(children: [
      Avatar(avatar ?? title, image: image),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontWeight: bold ? FontWeight.w600 : FontWeight.w400)),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ]),
      ),
    ]);
    final extras = Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
      if (badge != null) StatusBadge(badge!),
      ...actions,
    ]);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
      child: LayoutBuilder(builder: (context, box) {
        if (box.maxWidth < 480) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            text,
            if (badge != null || actions.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: extras),
          ]);
        }
        return Row(children: [Expanded(child: text), const SizedBox(width: 8), extras]);
      }),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, this.title = 'Nothing here yet', this.message = "Records appear here once they're added.", this.actionLabel, this.onAction});
  final String title, message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => _Message(Icons.inbox_outlined, AppColors.textSecondary, title, message, actionLabel, onAction);
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => _Message(Icons.error_outline, AppColors.danger, "We couldn't load this data", "The server didn't respond. Your changes are safe.", 'Try again', onRetry);
}

class _Message extends StatelessWidget {
  const _Message(this.icon, this.color, this.title, this.message, this.actionLabel, this.onAction);
  final IconData icon;
  final Color color;
  final String title, message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 36, color: color),
        const SizedBox(height: 8),
        Text(title, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w600)),
        Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted)),
        if (actionLabel != null) ...[
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ]),
    );
  }
}

class LoadingState extends StatelessWidget {
  const LoadingState({super.key});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const LinearProgressIndicator(),
        for (final f in const [.4, 1.0, 1.0, .85, 1.0, .7])
          FractionallySizedBox(
            widthFactor: f,
            child: Container(height: 24, margin: const EdgeInsets.only(top: 12), decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(6))),
          ),
      ]),
    );
  }
}

class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.title, required this.subtitle, this.actions = const [], required this.children});
  final String title, subtitle;
  final List<Widget> actions;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Text(title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
              Text(subtitle, style: const TextStyle(color: AppColors.textMuted)),
            ]),
            Wrap(spacing: 8, runSpacing: 8, children: actions),
          ],
        ),
        const SizedBox(height: 18),
        ...spaced(children),
      ]),
    );
  }
}

/// Page-level tabs. Content below grows with the page scroll.
class PageTabs extends StatelessWidget {
  const PageTabs({super.key, required this.labels, required this.selected, required this.onSelect});
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 4, children: [
      for (var i = 0; i < labels.length; i++)
        InkWell(
          onTap: () => onSelect(i),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(width: 3, color: i == selected ? AppColors.primary : Colors.transparent))),
            child: Text(labels[i], style: TextStyle(fontWeight: FontWeight.w600, color: i == selected ? AppColors.primary : AppColors.textMuted)),
          ),
        ),
    ]);
  }
}
