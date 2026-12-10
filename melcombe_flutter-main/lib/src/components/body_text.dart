import 'package:flutter/material.dart';
import 'package:melcombe/constants/mel_colors.dart';

class BodyText extends StatelessWidget {
  final String text;
  final Color? color;
  final double? fontSize;
  final FontWeight? fontWeight;
  final TextOverflow? overflow;
  final int? maxLines;
  const BodyText(
    this.text, {
    super.key,
    this.color,
    this.fontSize,
    this.fontWeight,
    this.overflow,
    this.maxLines,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: fontSize ?? 14,
        fontWeight: fontWeight ?? FontWeight.w500,
        color: color ?? MelColors.text1Color,
        height: 20 / 14,
        overflow: overflow,
      ),
      maxLines: maxLines,
    );
  }
}
