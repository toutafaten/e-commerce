/// Palette de couleurs centralisée de l'application (thème bleu e-commerce)
///
/// ⚙️ Pour changer la couleur principale de toute l'app, il suffit de
/// modifier les valeurs ci-dessous.
import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  /// Bleu principal — utilisé pour les boutons, icônes, éléments sélectionnés
  static const Color primary = Color(0xFF1E88E5);

  /// Bleu foncé — utilisé pour les prix, montants, accents forts
  static const Color primaryDark = Color(0xFF0D47A1);

  /// Bleu clair — utilisé pour les fonds légers, badges, surlignages
  static const Color primaryLight = Color(0xFF64B5F6);

  /// Couleurs neutres (texte / fonds)
  static const Color textDark = Color(0xFF2D3748);
  static const Color textGrey = Color(0xFF718096);
  static const Color background = Color(0xFFFBFBFB);
  static const Color backgroundAlt = Color(0xFFF5F5F5);
  static const Color surface = Color(0xFFFAFAFA);
}
