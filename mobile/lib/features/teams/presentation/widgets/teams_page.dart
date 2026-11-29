import 'package:flutter/material.dart';
import 'package:tandem/core/theme/app_spacing.dart';
import 'package:tandem/core/theme/theme_context.dart';
import 'package:tandem/core/widgets/app_scaffold.dart';
import 'package:tandem/core/widgets/app_text.dart';

/// The frame the team screens share: a heading, an optional subtitle, a
/// scrollable body, and the primary action pinned at the bottom (spec section
/// 6).
///
/// Same layout contract as the auth feature's page. It is a copy on purpose:
/// features must not import each other. A shared wrapper would be an optional
/// request to M, and this class would then be replaced.
class TeamsPage extends StatelessWidget {
  const TeamsPage({
    required this.title,
    required this.children,
    required this.actions,
    super.key,
    this.subtitle,
    this.onBack,
    this.leading,
    this.centered = false,
    this.embedded = false,
  });

  final String title;
  final String? subtitle;

  /// Body content below the heading.
  final List<Widget> children;

  /// Pinned below the body: the primary button and any secondary link.
  final List<Widget> actions;

  /// Null hides the back button (nothing to go back to).
  final VoidCallback? onBack;

  /// Shown above the heading, for example an icon.
  final Widget? leading;

  /// Centres the content with centred text. The actions stay pinned.
  final bool centered;

  /// Renders inside the existing tab-shell Scaffold instead of creating a
  /// second Scaffold. The shell gives this page a bounded viewport.
  final bool embedded;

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
        AppText(subtitle!, textAlign: align, style: type.caption()),
      ],
      const SizedBox(height: AppSpacing.md),
      ...children,
    ];
  }

  Widget _pageColumn(List<Widget> content) {
    // The tab page builds all of its (short) content up front and scrolls it
    // with a plain scroll view. A lazy ListView builds nothing when the
    // viewport it is given has no height yet.
    final scrolling = embedded
        ? SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: content,
            ),
          )
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Expanded(
          child:
              scrolling ??
              (centered
                  ? LayoutBuilder(
                      builder: (context, box) => SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: box.maxHeight),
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
                    )),
        ),
        const SizedBox(height: AppSpacing.sm),
        ...actions,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = _content(context);

    if (embedded) {
      // Same structure AppScaffold gives the full-screen pages (safe area,
      // padding, a Column whose Expanded child holds the body), minus the
      // second Scaffold: the tab shell already has one. Every widget here
      // passes bounded constraints down, so the Expanded ListView in
      // _pageColumn always gets a real height.
      return SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: maxContentWidth,
                    ),
                    child: _pageColumn(content),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return AppScaffold(
      onBack: onBack,
      body: Align(
        alignment: AlignmentDirectional.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxContentWidth),
          child: _pageColumn(content),
        ),
      ),
    );
  }
}
