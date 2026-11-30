import 'package:flutter/material.dart';

import 'campus_tokens.dart';

abstract final class CampusStyle {
  static const double cardRadius = CampusTokens.defaultCardRadius;
  static const double heroRadius = CampusTokens.defaultHeroRadius;
  static const double pageInset = CampusTokens.defaultPageInset;
  static const double sectionGap = CampusTokens.sectionGap;

  static LinearGradient hero(BuildContext context) =>
      CampusTokens.of(context).heroGradient;
  static Color practice(BuildContext context) =>
      CampusTokens.of(context).success;
  static Color laboratory(BuildContext context) =>
      CampusTokens.of(context).accent;
}
