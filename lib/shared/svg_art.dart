import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// All illustrations are inline SVG: no asset downloads needed.
class SvgArt {
  static const cow = '''
<svg viewBox="0 0 120 120" xmlns="http://www.w3.org/2000/svg">
  <ellipse cx="22" cy="46" rx="14" ry="8" fill="#1F1F1F" transform="rotate(-25 22 46)"/>
  <ellipse cx="98" cy="46" rx="14" ry="8" fill="#1F1F1F" transform="rotate(25 98 46)"/>
  <path d="M38 24 Q34 8 44 6 Q46 16 46 26Z" fill="#F5E6B8"/>
  <path d="M82 24 Q86 8 76 6 Q74 16 74 26Z" fill="#F5E6B8"/>
  <ellipse cx="60" cy="56" rx="38" ry="38" fill="#FFFFFF" stroke="#1F1F1F" stroke-width="3"/>
  <path d="M30 40 Q38 24 52 34 Q48 50 34 52Z" fill="#1F1F1F"/>
  <circle cx="46" cy="52" r="5" fill="#1F1F1F"/><circle cx="74" cy="52" r="5" fill="#1F1F1F"/>
  <circle cx="47.5" cy="50.5" r="1.6" fill="#fff"/><circle cx="75.5" cy="50.5" r="1.6" fill="#fff"/>
  <ellipse cx="60" cy="82" rx="24" ry="17" fill="#F6B8B8" stroke="#1F1F1F" stroke-width="3"/>
  <ellipse cx="51" cy="82" rx="3.5" ry="5" fill="#1F1F1F"/><ellipse cx="69" cy="82" rx="3.5" ry="5" fill="#1F1F1F"/>
</svg>''';

  static const bottle = '''
<svg viewBox="0 0 64 100" xmlns="http://www.w3.org/2000/svg">
  <rect x="22" y="4" width="20" height="10" rx="3" fill="#2563A8"/>
  <path d="M24 14 H40 V28 Q54 36 54 52 V88 Q54 96 46 96 H18 Q10 96 10 88 V52 Q10 36 24 28Z" fill="#FFFFFF" stroke="#2563A8" stroke-width="3"/>
  <path d="M12 56 H52 V88 Q52 94 46 94 H18 Q12 94 12 88Z" fill="#EAF2FB"/>
  <circle cx="32" cy="72" r="8" fill="#F6B8B8"/>
</svg>''';

  static const glass = '''
<svg viewBox="0 0 64 80" xmlns="http://www.w3.org/2000/svg">
  <path d="M10 8 H54 L48 74 Q47 78 43 78 H21 Q17 78 16 74Z" fill="#FFFFFF" stroke="#2563A8" stroke-width="3"/>
  <path d="M13 26 H51 L47 72 Q46.5 75 43 75 H21 Q17.5 75 17 72Z" fill="#EAF2FB"/>
</svg>''';

  static const curd = '''
<svg viewBox="0 0 80 70" xmlns="http://www.w3.org/2000/svg">
  <path d="M8 24 H72 L66 60 Q65 66 59 66 H21 Q15 66 14 60Z" fill="#FFFFFF" stroke="#2563A8" stroke-width="3"/>
  <ellipse cx="40" cy="24" rx="32" ry="9" fill="#FFFBF2" stroke="#2563A8" stroke-width="3"/>
</svg>''';

  static const paneer = '''
<svg viewBox="0 0 80 70" xmlns="http://www.w3.org/2000/svg">
  <path d="M10 30 L40 14 L70 30 V54 L40 68 L10 54Z" fill="#FFF3C4" stroke="#C99A2E" stroke-width="3"/>
  <path d="M10 30 L40 44 L70 30 M40 44 V68" stroke="#C99A2E" stroke-width="3" fill="none"/>
</svg>''';

  static const ghee = '''
<svg viewBox="0 0 70 80" xmlns="http://www.w3.org/2000/svg">
  <rect x="16" y="8" width="38" height="12" rx="4" fill="#F59E0B"/>
  <path d="M12 20 H58 L54 72 Q53 76 49 76 H21 Q17 76 16 72Z" fill="#FFD966" stroke="#C99A2E" stroke-width="3"/>
</svg>''';

  static const flame = '''
<svg viewBox="0 0 48 60" xmlns="http://www.w3.org/2000/svg">
  <path d="M24 2 C28 16 44 22 44 38 A20 20 0 0 1 4 38 C4 28 12 24 14 14 C18 18 20 20 24 2Z" fill="#F59E0B"/>
  <path d="M24 26 C26 32 34 34 34 42 A10 10 0 0 1 14 42 C14 36 22 34 24 26Z" fill="#FDE68A"/>
</svg>''';

  static Widget draw(String svg, {double size = 64}) =>
      SvgPicture.string(svg, width: size, height: size);

  /// Map product category to illustration.
  static String forCategory(String c) {
    switch (c) {
      case 'curd':
        return curd;
      case 'paneer':
        return paneer;
      case 'ghee':
      case 'butter':
        return ghee;
      default:
        return bottle;
    }
  }
}
