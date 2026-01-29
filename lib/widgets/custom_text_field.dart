// lib/widgets/common/custom_text_field.dart
import 'package:flutter/material.dart';
import 'package:service_sphere/utils/colors.dart';

class CustomTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String labelText;
  final String? hintText;
  final String? errorText;
  final TextInputType? keyboardType;
  final bool obscureText;
  final bool readOnly;
  final bool enabled;
  final int? maxLines;
  final int? minLines;
  final int? maxLength;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final IconData? prefixIconData;
  final IconData? suffixIconData;
  final Color? prefixIconColor;
  final Color? suffixIconColor;
  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final void Function()? onTap;
  final void Function(String)? onSubmitted;
  final TextInputAction? textInputAction;
  final FocusNode? focusNode;
  final bool autoFocus;
  final bool showBorder;
  final Color? borderColor;
  final double borderRadius;
  final EdgeInsetsGeometry? contentPadding;
  final TextStyle? labelStyle;
  final TextStyle? hintStyle;
  final TextStyle? style;
  final TextAlign textAlign;
  final TextCapitalization textCapitalization;
  final bool expands;
  final bool autofocus;
  final bool enableInteractiveSelection;
  final TextAlignVertical? textAlignVertical;
  final bool showCounter;
  final InputDecoration? decoration;
  final Color? fillColor;
  final bool filled;
  final BoxConstraints? prefixIconConstraints;
  final BoxConstraints? suffixIconConstraints;

  const CustomTextField({
    Key? key,
    this.controller,
    required this.labelText,
    this.hintText,
    this.errorText,
    this.keyboardType,
    this.obscureText = false,
    this.readOnly = false,
    this.enabled = true,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.prefixIcon,
    this.suffixIcon,
    this.prefixIconData,
    this.suffixIconData,
    this.prefixIconColor,
    this.suffixIconColor,
    this.validator,
    this.onChanged,
    this.onTap,
    this.onSubmitted,
    this.textInputAction,
    this.focusNode,
    this.autoFocus = false,
    this.showBorder = true,
    this.borderColor,
    this.borderRadius = 12.0,
    this.contentPadding,
    this.labelStyle,
    this.hintStyle,
    this.style,
    this.textAlign = TextAlign.start,
    this.textCapitalization = TextCapitalization.none,
    this.expands = false,
    this.autofocus = false,
    this.enableInteractiveSelection = true,
    this.textAlignVertical,
    this.showCounter = false,
    this.decoration,
    this.fillColor,
    this.filled = true,
    this.prefixIconConstraints,
    this.suffixIconConstraints,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Build prefix icon
    Widget? builtPrefixIcon;
    if (prefixIcon != null) {
      builtPrefixIcon = prefixIcon;
    } else if (prefixIconData != null) {
      builtPrefixIcon = Icon(
        prefixIconData,
        color: prefixIconColor ?? AppColors.primary,
        size: 20,
      );
    }

    // Build suffix icon
    Widget? builtSuffixIcon;
    if (suffixIcon != null) {
      builtSuffixIcon = suffixIcon;
    } else if (suffixIconData != null) {
      builtSuffixIcon = Icon(
        suffixIconData,
        color: suffixIconColor ?? AppColors.secondary,
        size: 20,
      );
    }

    final InputDecoration effectiveDecoration = decoration ??
        InputDecoration(
          labelText: labelText,
          hintText: hintText,
          errorText: errorText,
          prefixIcon: builtPrefixIcon,
          suffixIcon: builtSuffixIcon,
          border: showBorder
              ? OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: BorderSide(
                    color: borderColor ?? AppColors.border,
                    width: 1.0,
                  ),
                )
              : InputBorder.none,
          enabledBorder: showBorder
              ? OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: BorderSide(
                    color: borderColor ?? AppColors.border,
                    width: 1.0,
                  ),
                )
              : InputBorder.none,
          focusedBorder: showBorder
              ? OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: BorderSide(
                    color: AppColors.primary,
                    width: 2.0,
                  ),
                )
              : InputBorder.none,
          errorBorder: showBorder
              ? OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: BorderSide(
                    color: AppColors.error,
                    width: 2.0,
                  ),
                )
              : InputBorder.none,
          focusedErrorBorder: showBorder
              ? OutlineInputBorder(
                  borderRadius: BorderRadius.circular(borderRadius),
                  borderSide: BorderSide(
                    color: AppColors.error,
                    width: 2.0,
                  ),
                )
              : InputBorder.none,
          filled: filled,
          fillColor: fillColor ??
              (enabled ? AppColors.surface : AppColors.background),
          contentPadding: contentPadding ??
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          labelStyle: labelStyle ??
              TextStyle(
                color: AppColors.secondary,
                fontSize: 14,
              ),
          hintStyle: hintStyle ??
              TextStyle(
                color: AppColors.hint,
                fontSize: 14,
              ),
          alignLabelWithHint: maxLines != null && maxLines! > 1,
          counterText: showCounter ? null : '',
          prefixIconConstraints: prefixIconConstraints ??
              const BoxConstraints(minWidth: 48, minHeight: 48),
          suffixIconConstraints: suffixIconConstraints ??
              const BoxConstraints(minWidth: 48, minHeight: 48),
          errorStyle: TextStyle(
            color: AppColors.error,
            fontSize: 12,
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (labelText.isNotEmpty && decoration?.labelText == null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Text(
              labelText,
              style: labelStyle ??
                  TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onBackground.withOpacity(0.8),
                  ),
            ),
          ),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscureText,
          readOnly: readOnly,
          enabled: enabled,
          maxLines: maxLines,
          minLines: minLines,
          maxLength: maxLength,
          validator: validator,
          onChanged: onChanged,
          onTap: onTap,
          onFieldSubmitted: onSubmitted,
          textInputAction: textInputAction,
          focusNode: focusNode,
          autofocus: autofocus,
          style: style ??
              TextStyle(
                fontSize: 16,
                color: enabled ? AppColors.onSurface : AppColors.disabled,
              ),
          textAlign: textAlign,
          textCapitalization: textCapitalization,
          expands: expands,
          enableInteractiveSelection: enableInteractiveSelection,
          textAlignVertical: textAlignVertical,
          decoration: effectiveDecoration.copyWith(
            labelText: decoration?.labelText == null && labelText.isNotEmpty
                ? null
                : effectiveDecoration.labelText,
          ),
        ),
      ],
    );
  }
}

// Pre-styled variants for common use cases
class CustomTextFieldVariants {
  static Widget email({
    required TextEditingController controller,
    String? labelText = 'Email',
    String? hintText = 'Enter your email',
    String? Function(String?)? validator,
    void Function(String)? onChanged,
    FocusNode? focusNode,
  }) {
    return CustomTextField(
      controller: controller,
      labelText: labelText!,
      hintText: hintText,
      prefixIconData: Icons.email,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      validator: validator,
      onChanged: onChanged,
      focusNode: focusNode,
    );
  }

  static Widget password({
    required TextEditingController controller,
    String? labelText = 'Password',
    String? hintText = 'Enter your password',
    bool obscureText = true,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
    VoidCallback? onToggleVisibility,
    FocusNode? focusNode,
  }) {
    return CustomTextField(
      controller: controller,
      labelText: labelText!,
      hintText: hintText,
      prefixIconData: Icons.lock,
      suffixIconData: obscureText ? Icons.visibility : Icons.visibility_off,
      obscureText: obscureText,
      keyboardType: TextInputType.visiblePassword,
      textInputAction: TextInputAction.done,
      validator: validator,
      onChanged: onChanged,
      suffixIconColor: AppColors.primary,
      onTap: onToggleVisibility != null
          ? () {
              // This will be handled by parent
            }
          : null,
      focusNode: focusNode,
    );
  }

  static Widget phone({
    required TextEditingController controller,
    String? labelText = 'Phone Number',
    String? hintText = 'Enter your phone number',
    String? Function(String?)? validator,
    void Function(String)? onChanged,
    FocusNode? focusNode,
  }) {
    return CustomTextField(
      controller: controller,
      labelText: labelText!,
      hintText: hintText,
      prefixIconData: Icons.phone,
      keyboardType: TextInputType.phone,
      textInputAction: TextInputAction.next,
      validator: validator,
      onChanged: onChanged,
      focusNode: focusNode,
    );
  }

  static Widget name({
    required TextEditingController controller,
    String? labelText = 'Full Name',
    String? hintText = 'Enter your full name',
    String? Function(String?)? validator,
    void Function(String)? onChanged,
    FocusNode? focusNode,
  }) {
    return CustomTextField(
      controller: controller,
      labelText: labelText!,
      hintText: hintText,
      prefixIconData: Icons.person,
      keyboardType: TextInputType.name,
      textInputAction: TextInputAction.next,
      validator: validator,
      onChanged: onChanged,
      focusNode: focusNode,
    );
  }

  static Widget search({
    required TextEditingController controller,
    String? hintText = 'Search...',
    void Function(String)? onChanged,
    VoidCallback? onClear,
  }) {
    return CustomTextField(
      controller: controller,
      labelText: '',
      hintText: hintText,
      prefixIconData: Icons.search,
      suffixIcon: controller.text.isNotEmpty
          ? IconButton(
              icon: Icon(Icons.clear, color: AppColors.secondary),
              onPressed: onClear ?? () => controller.clear(),
            )
          : null,
      onChanged: onChanged,
      showBorder: true,
      filled: true,
      fillColor: AppColors.surface,
      borderRadius: 25.0,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
    );
  }

  static Widget multiline({
    required TextEditingController controller,
    required String labelText,
    String? hintText,
    int maxLines = 4,
    int? minLines = 4,
    String? Function(String?)? validator,
    void Function(String)? onChanged,
    FocusNode? focusNode,
  }) {
    return CustomTextField(
      controller: controller,
      labelText: labelText,
      hintText: hintText,
      maxLines: maxLines,
      minLines: minLines,
      keyboardType: TextInputType.multiline,
      textInputAction: TextInputAction.newline,
      validator: validator,
      onChanged: onChanged,
      focusNode: focusNode,
      textAlignVertical: TextAlignVertical.top,
    );
  }

  static Widget dropdown({
    required String labelText,
    required String value,
    required List<DropdownMenuItem<String>> items,
    required void Function(String?) onChanged,
    String? hintText,
    String? errorText,
    bool enabled = true,
  }) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: labelText,
        hintText: hintText,
        errorText: errorText,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: BorderSide(color: AppColors.border, width: 1.0),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: BorderSide(color: AppColors.border, width: 1.0),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12.0),
          borderSide: BorderSide(color: AppColors.primary, width: 2.0),
        ),
        filled: true,
        fillColor: enabled ? AppColors.surface : AppColors.background,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        labelStyle: TextStyle(
          color: AppColors.secondary,
          fontSize: 14,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          items: items,
          onChanged: enabled ? onChanged : null,
          isExpanded: true,
          hint: hintText != null
              ? Text(
                  hintText,
                  style: TextStyle(color: AppColors.hint),
                )
              : null,
          style: TextStyle(
            fontSize: 16,
            color: enabled ? AppColors.onSurface : AppColors.disabled,
          ),
        ),
      ),
    );
  }
}

// Example usage in code:
/*
// Basic usage
CustomTextField(
  controller: _emailController,
  labelText: 'Email',
  hintText: 'Enter your email',
  prefixIconData: Icons.email,
  validator: (value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your email';
    }
    if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
      return 'Please enter a valid email';
    }
    return null;
  },
)

// Using pre-styled variant
CustomTextFieldVariants.email(
  controller: _emailController,
  validator: Validators.validateEmail,
)

// Search field
CustomTextFieldVariants.search(
  controller: _searchController,
  hintText: 'Search users...',
  onChanged: (value) {
    setState(() {});
  },
  onClear: () {
    _searchController.clear();
    setState(() {});
  },
)

// Multiline field
CustomTextFieldVariants.multiline(
  controller: _descriptionController,
  labelText: 'Description',
  hintText: 'Enter service description...',
  maxLines: 5,
)
*/