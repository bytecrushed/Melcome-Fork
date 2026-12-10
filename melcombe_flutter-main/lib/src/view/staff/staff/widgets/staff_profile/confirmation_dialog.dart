import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/view/staff/staff/staff_notifier.dart';

class ConfirmationDialog extends ConsumerWidget {
  final int staffId;
  final String name;
  final TextEditingController subjectTextController;
  final TextEditingController messageTextController;
  final bool showMessageFields;
  const ConfirmationDialog({
    super.key,
    required this.staffId,
    required this.name,
    required this.subjectTextController,
    required this.messageTextController,
    required this.showMessageFields,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.rectangle,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 10.0,
              offset: const Offset(0.0, 10.0),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildIcon(),
              const SizedBox(height: 16),
              _buildTitle(),
              const SizedBox(height: 12),
              _buildMessage(),
              const SizedBox(height: 24),
              _buildActions(context, ref),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIcon() {
    final Color iconColor =
        showMessageFields ? Colors.red : MelColors.primaryColor;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: iconColor.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(
        showMessageFields
            ? IconsaxPlusBold
                .info_circle // Information icon for rejection details
            : IconsaxPlusBold.user_tick, // User tick icon for approval
        color: iconColor,
        size: 32,
      ),
    );
  }

  Widget _buildTitle() {
    return Text(
      showMessageFields ? 'Rejection Details' : 'Confirm Approval',
      style: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.bold,
        color: showMessageFields ? Colors.red : Colors.black87,
      ),
    );
  }

  Widget _buildMessage() {
    if (showMessageFields) {
      return Column(
        children: [
          Text(
            'Please provide a reason for declining the information for $name.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: Colors.black54),
          ),
          SizedBox(height: 16),
          TextField(
            controller: subjectTextController,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: 'Subject',
              hintText: 'Enter subject',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),
          SizedBox(height: 12),
          TextField(
            controller: messageTextController,
            maxLines: 3,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: 'Message',
              hintText: 'Enter detailed message',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),
        ],
      );
    } else {
      return Text(
        'Are you sure you want to confirm all information for $name is correct?',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 14, color: Colors.black54),
      );
    }
  }

  Widget _buildActions(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 12),
              side: BorderSide(color: MelColors.primaryColor),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: MelColors.primaryColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: () {
              if (showMessageFields) {
                if (subjectTextController.text.trim().isEmpty ||
                    messageTextController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Please fill in both subject and message fields',
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }
              }

              ref
                  .read(staffNotifierProvider.notifier)
                  .verifyField(
                    staffId: staffId,
                    message:
                        messageTextController.text.isEmpty
                            ? null
                            : messageTextController.text,
                    subject:
                        subjectTextController.text.isEmpty
                            ? null
                            : subjectTextController.text,
                  );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: MelColors.primaryColor,
              // showMessageFields ? Colors.red : MelColors.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: Text(
              showMessageFields ? 'Confirm' : 'Confirm Approval',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}
