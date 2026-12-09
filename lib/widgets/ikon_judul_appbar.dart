import 'package:flutter/material.dart';

Widget ikonProfilBerbingkai({Key? key}) {
  return Container(
    key: key,
    width: 36,
    height: 36,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.12),
      shape: BoxShape.circle,
      border: Border.all(
        color: Colors.white.withValues(alpha: 0.9),
        width: 1.5,
      ),
    ),
    child: const Icon(Icons.person_outline, size: 22),
  );
}

Widget judulAppBarBerikon(IconData ikon, Widget judul, {Widget? ikonKustom}) {
  return Row(
    children: [
      ikonKustom ?? Icon(ikon, size: 22),
      const SizedBox(width: 12),
      Expanded(child: judul),
    ],
  );
}
