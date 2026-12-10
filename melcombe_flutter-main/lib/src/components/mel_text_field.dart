import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:melcombe/src/components/body_text.dart';

import '../../../constants/mel_colors.dart';

class MelcombeTextField extends StatefulWidget {
  final String label;
  final String? hintText;
  final Widget? prefixIcon;
  final double height;
  final bool obscureText;
  final TextEditingController? controller;
  final void Function(String)? onChanged;
  final String? Function(String?)? validator;
  final bool? filled;
  final Color? fillColor;
  final Color? borderColor;
  final Widget? suffixIcon;
  final TextStyle? style;
  final bool readOnly;
  final bool enabled;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int? maxLines;

  const MelcombeTextField({
    super.key,
    required this.label,
    this.hintText,

    this.prefixIcon,
    this.height = 48,
    this.obscureText = false,
    this.style,
    this.controller,
    this.onChanged,
    this.validator,
    this.filled = false,
    this.fillColor = Colors.white,
    this.borderColor,
    this.suffixIcon,
    this.readOnly = false,
    this.enabled = true,
    this.keyboardType,
    this.inputFormatters,
    this.maxLines = 1,
  });

  @override
  State<MelcombeTextField> createState() => _MelcombeTextFieldState();
}

class _MelcombeTextFieldState extends State<MelcombeTextField> {
  late FocusNode _focusNode;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode();
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inputDecoration = InputDecoration(
      hintText: widget.hintText ?? widget.label,
      hintStyle: TextStyle(
        color: MelColors.text1Color,
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 20 / 14,
      ),
      labelStyle: TextStyle(
        color: MelColors.textFormFieldLabelColor,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        fontFamily: 'Inter',
      ),

      prefixIcon: widget.prefixIcon,
      suffixIcon: widget.suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color:
              widget.borderColor ?? MelColors.text1Color.withValues(alpha: 0.5),
          width: 1.0,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color:
              widget.borderColor ?? MelColors.text1Color.withValues(alpha: 0.5),
          width: 1.0,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: widget.borderColor ?? MelColors.primaryColor,
          width: 1,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.error,
          width: 1.0,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.error,
          width: 1,
        ),
      ),
      filled: widget.filled ?? false,
      fillColor: widget.fillColor,
      contentPadding: const EdgeInsets.symmetric(
        vertical: 12.0,
        horizontal: 16.0,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.label.isNotEmpty) ...[
          BodyText(widget.label, color: Color(0xff475569)),
          SizedBox(height: 4),
        ],
        TextFormField(
          inputFormatters: widget.inputFormatters,
          controller: widget.controller,
          onChanged: widget.onChanged,
          focusNode: _focusNode,
          obscureText: widget.obscureText,
          readOnly: widget.readOnly,
          enabled: widget.enabled,
          validator: widget.validator,
          keyboardType: widget.keyboardType,
          maxLines: widget.obscureText ? 1 : widget.maxLines,
          autocorrect: false,
          enableSuggestions: false,
          onTapOutside: (_) {
            FocusManager.instance.primaryFocus?.unfocus();
          },
          style: TextStyle(
            color: widget.enabled ? MelColors.text2Color : Colors.black38,
            fontSize: 16,
            fontWeight: FontWeight.w400,
            fontFamily: 'Inter',
          ),
          decoration: inputDecoration,
        ),
      ],
    );
  }
}
