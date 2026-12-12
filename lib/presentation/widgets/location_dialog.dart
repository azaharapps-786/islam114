import '../../core/l10n/app_strings.dart';
import 'package:flutter/material.dart';

typedef LocationChoice = ({double latitude, double longitude});

Future<LocationChoice?> chooseCoordinates(BuildContext context) =>
    showDialog<LocationChoice>(
      context: context,
      builder: (_) => const _CoordinatesDialog(),
    );

class _CoordinatesDialog extends StatefulWidget {
  const _CoordinatesDialog();

  @override
  State<_CoordinatesDialog> createState() => _CoordinatesDialogState();
}

class _CoordinatesDialogState extends State<_CoordinatesDialog> {
  final _form = GlobalKey<FormState>();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();

  @override
  void dispose() {
    _latitude.dispose();
    _longitude.dispose();
    super.dispose();
  }

  double? _coordinate(String? value) =>
      double.tryParse((value ?? '').trim().replaceAll(',', '.'));

  String? _validate(String? value, int maximum) {
    final position = _coordinate(value);
    return position == null || !position.isFinite || position.abs() > maximum
        ? 'Enter a value between -$maximum and $maximum.'
        : null;
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, (
        latitude: _coordinate(_latitude.text)!,
        longitude: _coordinate(_longitude.text)!,
      ));
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const AppText('Enter coordinates'),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextFormField(
            controller: _latitude,
            keyboardType: const TextInputType.numberWithOptions(
              signed: true,
              decimal: true,
            ),
            decoration: InputDecoration(labelText: context.tr('Latitude')),
            validator: (value) => _validate(value, 90),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _longitude,
            keyboardType: const TextInputType.numberWithOptions(
              signed: true,
              decimal: true,
            ),
            decoration: InputDecoration(labelText: context.tr('Longitude')),
            validator: (value) => _validate(value, 180),
            onFieldSubmitted: (_) => _submit(),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const AppText('Cancel'),
      ),
      FilledButton(onPressed: _submit, child: const AppText('Use location')),
    ],
  );
}
