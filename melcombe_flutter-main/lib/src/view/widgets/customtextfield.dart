import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../constants/mel_colors.dart';

class CustomTextField extends StatefulWidget {
  final String label;
  final IconData? icon, icon2;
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

  const CustomTextField({
    super.key,
    required this.label,
    this.icon,
    this.icon2,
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
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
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
      // labelText: widget.label,
      hintText: widget.label,
      // labelStyle: context.f14w400.copyWith(fontFamily: 'Inter'),
      // hintStyle: context.f14w400.copyWith(
      //   color: MelColors.text1Color.withValues(alpha: 0.5),
      //   fontFamily: 'Inter',
      // ),
      labelStyle: TextStyle(
        color: MelColors.textFormFieldLabelColor,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        fontFamily: 'Inter',
      ),
      hintStyle: TextStyle(
        color: MelColors.text1Color.withValues(alpha: 0.5),
        fontSize: 16,
        fontWeight: FontWeight.w400,
        fontFamily: 'Inter',
      ),
      prefixIcon:
          widget.prefixIcon ??
          Icon(widget.icon, size: 20, color: MelColors.primaryColor),
      suffixIcon:
          widget.suffixIcon ??
          (widget.icon2 != null
              ? Icon(widget.icon2, size: 20, color: MelColors.primaryColor)
              : null),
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

    return TextFormField(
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
        color: widget.enabled ? Colors.black : Colors.black38,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        fontFamily: 'Inter',
      ),
      decoration: inputDecoration,
      // decoration: InputDecoration(
      //   border: InputBorder.none,
      //   hintText: widget.label,
      //   contentPadding: const EdgeInsets.symmetric(
      //     horizontal: 20,
      //     vertical: -3,
      //   ),
      //   hintStyle: const TextStyle(
      //     color: Colors.black54,
      //     fontSize: 16,
      //     fontWeight: FontWeight.w400,
      //   ),
      //   prefixIcon: Icon(widget.icon, size: 20, color: Colors.black54),
      //   suffixIcon: Icon(widget.icon2, size: 20, color: Colors.black54),
      // ),
    );
  }
}
