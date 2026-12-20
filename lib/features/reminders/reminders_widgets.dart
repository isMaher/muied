import 'package:flutter/material.dart';

ButtonStyle thinFilled(BuildContext context) => FilledButton.styleFrom(
  elevation: 0,
  shadowColor: Colors.transparent,
  textStyle: const TextStyle(fontWeight: FontWeight.w600),
  minimumSize: const Size(0, 44),
);

ButtonStyle thinOutlined(BuildContext context) => OutlinedButton.styleFrom(
  elevation: 0,
  shadowColor: Colors.transparent,
  textStyle: const TextStyle(fontWeight: FontWeight.w600),
  minimumSize: const Size(0, 44),
);

const bold = TextStyle(fontWeight: FontWeight.w600);

String two(int n) => n.toString().padLeft(2, '0');
String hhmm(DateTime d) => '${two(d.hour)}:${two(d.minute)}';
