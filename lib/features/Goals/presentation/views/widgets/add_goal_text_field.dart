import 'package:material_ui/material_ui.dart';
import 'package:trajectory/core/locale/l10n_ext.dart';
import 'package:trajectory/constant.dart';
import 'package:trajectory/core/utils/styles.dart';

const _fieldRadius = 10.0;
const _fieldBorderWidth = 1.0;
const _fieldPadding = EdgeInsets.symmetric(horizontal: 15);
const _enabledBorderColor = Color.fromARGB(255, 222, 222, 222);

class AddGoalTextField extends StatelessWidget {
  const AddGoalTextField({
    super.key,
    required this.label,
    required this.hintText,
    this.isRequired = false,
    this.initialValue,
    this.keyboardType,
    this.controller,
    this.validator,
    this.readable = false,
    this.bottomPadding = 20,
  });

  final bool readable;
  final double bottomPadding;
  final String label;
  final String hintText;
  final bool isRequired;
  final String? initialValue;
  final TextInputType? keyboardType;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: controller == null
          ? TextFormField(
              initialValue: initialValue,
              keyboardType: keyboardType,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: validator ?? (isRequired ? _requiredValidator : null),
              decoration: _inputDecoration(context),
            )
          : TextFormField(
              controller: controller,
              keyboardType: keyboardType,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: validator ?? (isRequired ? _requiredValidator : null),
              decoration: _inputDecoration(context),
            ),
    );
  }

  String? _requiredValidator(String? value) {
    return value == null || value.trim().isEmpty ? '$label is required' : null;
  }

  InputDecoration _inputDecoration(BuildContext context) {
    return InputDecoration(
      contentPadding: _fieldPadding,
      labelText: isRequired ? '$label *' : label,
      labelStyle: Styles.textStyle14(context).copyWith(
        color: readable
            ? Theme.of(context).colorScheme.onSurfaceVariant
            : Colors.grey[400],
      ),
      floatingLabelStyle: WidgetStateTextStyle.resolveWith(
        (states) => Styles.textStyle14(context).copyWith(
          color: states.contains(WidgetState.error)
              ? Colors.red
              : (readable
                    ? Theme.of(context).colorScheme.onSurface
                    : primaryColor),
        ),
      ),
      hintText: hintText,
      helperText: isRequired ? null : context.l10n.optionalField,
      helperMaxLines: 2,
      hintStyle: Styles.textStyle14(context).copyWith(
        color: readable
            ? Theme.of(context).colorScheme.onSurfaceVariant
            : Colors.grey[400],
        fontWeight: FontWeight.normal,
      ),
      focusedBorder: _border(primaryColor),
      enabledBorder: _border(_enabledBorderColor),
      errorBorder: _border(Colors.red),
      focusedErrorBorder: _border(Colors.red),
      errorStyle: Styles.textStyle12(context).copyWith(color: Colors.red),
      border: _border(Colors.grey),
    );
  }

  OutlineInputBorder _border(Color color) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(_fieldRadius),
      borderSide: BorderSide(color: color, width: _fieldBorderWidth),
    );
  }
}
