import 'package:flutter/material.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_scaffold.dart';

/// The frame all five auth screens share: a heading, an optional subtitle, a
/// scrollable form, and the primary action pinned at the bottom (spec section 6).
///
/// The form scrolls above the keyboard. On wide screens the content stays in a
/// centred column (contract M.1). Feature-local: a shared wrapper would be an
/// optional request to M.
class AuthPage extends StatelessWidget {
  const AuthPage({
    required this.title,
    required this.children,
    required this.actions,
    super.key,
    this.subtitle,
    this.onBack,
    this.leading,
    this.centered = false,
  });

  final String title;
  final String? subtitle;

  /// Form content below the heading.
  final List<Widget> children;

  /// Pinned below the form: the primary button and the secondary link.
  final List<Widget> actions;

  /// Null hides the back button (nothing to go back to).
  final VoidCallback? onBack;

  /// Shown above the heading, for example the icon of "Check your email".
  final Widget? leading;

  /// Centres the content in the middle of the screen with centred text, as in
  /// "Check your email" (screen 017). The actions stay pinned at the bottom.
  final bool centered;

  /// The widest the content gets on a tablet or a web window.
  static const double maxContentWidth = 520;

  List<Widget> _content(BuildContext context) {
    final type = context.type;
    final align = centered ? TextAlign.center : TextAlign.start;
    return <Widget>[
      if (leading != null) ...<Widget>[
        Center(child: leading),
        const SizedBox(height: AppSpacing.md),
      ],
      Semantics(
        header: true,
        child: Text(title, textAlign: align, style: type.heading(type.xxl)),
      ),
      if (subtitle != null) ...<Widget>[
        const SizedBox(height: AppSpacing.xs),
        Text(subtitle!, textAlign: align, style: type.caption()),
      ],
      const SizedBox(height: AppSpacing.md),
      ...children,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final content = _content(context);
    return AppScaffold(
      onBack: onBack,
      body: Align(
        alignment: AlignmentDirectional.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxContentWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: centered
                    ? LayoutBuilder(
                        builder: (context, box) => SingleChildScrollView(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: box.maxHeight,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: content,
                            ),
                          ),
                        ),
                      )
                    : ListView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        children: content,
                      ),
              ),
              const SizedBox(height: AppSpacing.sm),
              ...actions,
            ],
          ),
        ),
      ),
    );
  }
}
