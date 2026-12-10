import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import '../../../constants/mel_colors.dart';

class CustomButton extends StatelessWidget {
  final String text;
  final Function()? onTap;
  final Color color;
  final double height;
  final bool isLoading;
  final double borderRadius;
  final FontWeight fontWeight;

  const CustomButton({
    super.key,
    required this.text,
    required this.onTap,
    this.color = MelColors.primaryColor,
    this.height = 57,
    this.isLoading = false,
    this.borderRadius = 0,
    this.fontWeight = FontWeight.w700,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: height,
        width: double.infinity,
        padding: const EdgeInsets.all(3.0),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: Center(
          child:
              isLoading
                  ? SpinKitFadingCircle(
                    color: Theme.of(context).colorScheme.onPrimary,
                    size: 25,
                  )
                  : Text(
                    text,
                    style: TextStyle(
                      color: MelColors.buttonTextColor,
                      fontSize: 20,
                      fontWeight: fontWeight,
                    ),
                  ),
        ),
      ),
    );
  }
}
