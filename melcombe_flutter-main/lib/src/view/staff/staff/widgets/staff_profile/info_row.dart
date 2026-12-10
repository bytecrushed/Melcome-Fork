import 'package:flutter/material.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/view/widgets/image.dart';

class InfoRow extends StatelessWidget {
  final IconData? icon;
  final String? iconPath;
  final String title;
  final String value;

  const InfoRow({
    super.key,
    this.icon,
    this.iconPath,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          icon == null ? AppImage(iconPath!, size: 20) : _buildIcon(),
          SizedBox(width: 12),
          _buildContent(),
        ],
      ),
    );
  }

  Widget _buildIcon() {
    return Icon(icon, size: 20, color: MelColors.primaryColor);
    // Container(
    //   padding: EdgeInsets.all(8),
    //   decoration: BoxDecoration(
    //     color: MelColors.primaryColor.withValues(alpha: 0.1),
    //     borderRadius: BorderRadius.circular(8),
    //   ),
    //   child: Icon(icon, size: 20, color: MelColors.primaryColor),
    // );
  }

  Widget _buildContent() {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          ),
          SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 10,
              color: MelColors.primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
