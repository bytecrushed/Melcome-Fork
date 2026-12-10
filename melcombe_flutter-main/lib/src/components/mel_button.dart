import 'package:flutter/material.dart';
import 'package:melcombe/constants/mel_colors.dart';

class MelButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final bool isLoading;
  final bool isEnabled;
  const MelButton({
    super.key,
    required this.text,
    required this.onTap,
    this.isLoading = false,
    this.isEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: isEnabled && !isLoading ? onTap : null,
      child: Container(
        height: 48,
        width: double.infinity,
        decoration: BoxDecoration(
          color:
              isEnabled
                  ? MelColors.primaryColor
                  : MelColors.text1Color.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child:
              isLoading
                  ? CircularProgressIndicator.adaptive()
                  : Text(
                    text,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
        ),
      ),
    );
  }
}
