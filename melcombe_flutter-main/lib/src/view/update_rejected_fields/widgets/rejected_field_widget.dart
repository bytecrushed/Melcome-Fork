import 'dart:io';

import 'package:flutter/material.dart';
import 'package:iconsax_plus/iconsax_plus.dart';
import 'package:melcombe/constants/mel_colors.dart';
import 'package:melcombe/src/components/mel_button.dart';

class RejectedFieldWidget extends StatefulWidget {
  final String fieldName;
  final String displayName;
  final bool isDocumentField;
  final bool isBooleanField;
  final dynamic currentValue;
  final File? currentFile;
  final Function(dynamic) onValueChanged;
  final Function(File?) onFileChanged;

  const RejectedFieldWidget({
    super.key,
    required this.fieldName,
    required this.displayName,
    required this.isDocumentField,
    required this.isBooleanField,
    required this.currentValue,
    required this.currentFile,
    required this.onValueChanged,
    required this.onFileChanged,
  });

  @override
  State<RejectedFieldWidget> createState() => _RejectedFieldWidgetState();
}

class _RejectedFieldWidgetState extends State<RejectedFieldWidget> {
  late TextEditingController _textController;
  bool _booleanValue = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(
      text: widget.currentValue?.toString() ?? '',
    );
    _booleanValue = widget.currentValue ?? false;
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Field header
          Row(
            children: [
              Icon(IconsaxPlusBold.close_square, color: Colors.red, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.displayName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.red,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'REJECTED',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Field input based on type
          if (widget.isDocumentField) ...[
            _buildDocumentField(),
          ] else if (widget.isBooleanField) ...[
            _buildBooleanField(),
          ] else ...[
            _buildTextField(),
          ],
        ],
      ),
    );
  }

  Widget _buildTextField() {
    return TextFormField(
      controller: _textController,
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(
        hintText: 'Enter ${widget.displayName.toLowerCase()}',
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.red.withValues(alpha: 0.3)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.red, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 16,
        ),
      ),
      onChanged: (value) {
        widget.onValueChanged(value);
      },
    );
  }

  Widget _buildBooleanField() {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Please confirm:',
            style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
          ),
        ),
        Switch(
          value: _booleanValue,
          onChanged: (value) {
            setState(() {
              _booleanValue = value;
            });
            widget.onValueChanged(value);
          },
          activeThumbColor: MelColors.primaryColor,
        ),
        const SizedBox(width: 8),
        Text(
          _booleanValue ? 'Yes' : 'No',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: _booleanValue ? Colors.green : Colors.grey,
          ),
        ),
      ],
    );
  }

  Widget _buildDocumentField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.currentFile != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              children: [
                Icon(
                  IconsaxPlusBold.document,
                  color: Colors.grey.shade600,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    widget.currentFile!.path.split('/').last,
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade700),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    IconsaxPlusBold.trash,
                    color: Colors.red,
                    size: 18,
                  ),
                  onPressed: () {
                    widget.onFileChanged(null);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ],
        MelButton(
          text:
              widget.currentFile == null
                  ? 'Upload Document'
                  : 'Replace Document',
          onTap: () async {
            // Note: In a real implementation, you would use a file picker
            // For now, this is a placeholder
            _showFilePickerDialog();
          },
        ),
        const SizedBox(height: 8),
        Text(
          'Please upload a clear, readable document',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    );
  }

  void _showFilePickerDialog() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Select Document'),
            content: const Text(
              'File picker functionality would be implemented here. For now, this is a placeholder.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  // In a real implementation, you would handle file selection here
                  // For now, we'll just show a placeholder
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('File picker would be implemented here'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                child: const Text('Select'),
              ),
            ],
          ),
    );
  }
}
