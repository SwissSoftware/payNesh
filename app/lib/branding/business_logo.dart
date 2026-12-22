import 'package:flutter/material.dart';

import '../l10n/language.dart';
import 'paynesh_logo.dart';

/// The logo the business uploaded, shown on the right of the home top bar,
/// before the user name and the logout button (change
/// show-business-logo-in-app-bar, design D1–D5).
///
/// It keeps its aspect ratio inside [height] × a width cap that depends on the
/// screen width. While it loads, or when it cannot be loaded, it takes no space
/// and is not announced, so the top bar looks as it does without a logo.
class BusinessLogo extends StatelessWidget {
  const BusinessLogo({
    super.key = const Key('business-logo'),
    required this.url,
    this.businessName,
    this.height = 28,
  });

  /// The absolute logo URL, e.g. `https://…/logos/<hash>.png`.
  final String url;
  final String? businessName;

  /// Maximum height; the same as the compact PayNesh mark.
  final double height;

  /// Gap to the title or action before it.
  static const gap = 12.0;

  /// Width cap from [PayneshLogo.compactBreakpoint] up, and below it.
  static const maxWidthWide = 120.0;
  static const maxWidthNarrow = 64.0;

  static double maxWidthFor(double screenWidth) =>
      screenWidth < PayneshLogo.compactBreakpoint
      ? maxWidthNarrow
      : maxWidthWide;

  @override
  Widget build(BuildContext context) {
    final maxWidth = maxWidthFor(MediaQuery.sizeOf(context).width);
    final name = businessName?.trim() ?? '';
    final label = name.isEmpty
        ? context.l10n.homeBusinessLogo
        : context.l10n.homeBusinessLogoLabel(name);
    return Image.network(
      url,
      fit: BoxFit.contain,
      frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
        if (frame == null && !wasSynchronouslyLoaded) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsetsDirectional.only(start: gap),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: height, maxWidth: maxWidth),
            child: Semantics(
              label: label,
              image: true,
              container: true,
              child: ExcludeSemantics(child: child),
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
    );
  }
}
