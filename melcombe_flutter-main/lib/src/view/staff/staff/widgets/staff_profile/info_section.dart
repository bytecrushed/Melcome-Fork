import 'package:flutter/material.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/header_text.dart';

class InfoSection extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const InfoSection({super.key, required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HeaderText(
          title,
          fontSize: 16,
          // maxLines: 2,
          // textOverflow: TextOverflow.visible,
        ),
        const SizedBox(height: 12),
        Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(
              color: MelColors.text1Color.withValues(alpha: 0.3),
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // if (title.isNotEmpty) ...[
              //   Align(
              //     alignment: Alignment.centerRight,
              //     child: Text(
              //       title,
              //       style: const TextStyle(
              //         fontSize: 12,
              //         color: MelColors.primaryColor,
              //         fontWeight: FontWeight.bold,
              //       ),
              //     ),
              //   ),
              //   const SizedBox(height: 15),
              // ],
              ...children,
            ],
          ),
        ),
      ],
    );
  }

  // Widget _buildEmptyState() {
  //   return Center(
  //     child: Column(
  //       children: [
  //         Icon(
  //           IconsaxPlusLinear.document_1,
  //           size: 40,
  //           color: Colors.grey.shade400,
  //         ),
  //         SizedBox(height: 8),
  //         Text(
  //           'No information available',
  //           style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
  //         ),
  //       ],
  //     ),
  //   );
  // }
}
