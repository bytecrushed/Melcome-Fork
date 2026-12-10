import 'package:flutter/material.dart';
import 'package:melcombe/constants/mel_colors.dart';

class HeaderText extends StatelessWidget {
  final String text;
  final double fontSize;
  final int maxLines;
  final TextOverflow? textOverflow;
  final Color? color;
  const HeaderText(
    this.text, {
    super.key,
    this.fontSize = 30,
    this.maxLines = 2,
    this.textOverflow = TextOverflow.ellipsis,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: fontSize,
        color: color ?? MelColors.text2Color,
        fontWeight: FontWeight.w600,
        height: 38 / 30,
        letterSpacing: -1,
      ),
      maxLines: maxLines,
      overflow: textOverflow,
    );
  }
}
