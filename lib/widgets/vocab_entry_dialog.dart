import 'package:flutter/material.dart';

import '../data/app_database.dart';
import '../models/vocab_entry.dart';

class VocabEntryInput {
  const VocabEntryInput({
    required this.german,
    required this.english,
  });

  final String german;
  final String english;
}

Future<VocabEntryInput?> showVocabEntryDialog(
  BuildContext context, {
  required AppDatabase database,
  VocabEntry? existing,
}) {
  return showDialog<VocabEntryInput>(
    context: context,
    builder: (context) => _VocabEntryDialog(
      database: database,
      existing: existing,
    ),
  );
}

class _VocabEntryDialog extends StatefulWidget {
  const _VocabEntryDialog({
    required this.database,
    this.existing,
  });

  final AppDatabase database;
  final VocabEntry? existing;

  @override
  State<_VocabEntryDialog> createState() => _VocabEntryDialogState();
}

class _VocabEntryDialogState extends State<_VocabEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _germanController;
  late final TextEditingController _englishController;
  final _englishFocus = FocusNode();
  String? _duplicateError;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _germanController = TextEditingController(text: widget.existing?.german);
    _englishController = TextEditingController(text: widget.existing?.english);
  }

  @override
  void dispose() {
    _germanController.dispose();
    _englishController.dispose();
    _englishFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_checking) return;
    if (_duplicateError != null) {
      setState(() => _duplicateError = null);
    }
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final german = _germanController.text.trim();
    final english = _englishController.text.trim();

    setState(() => _checking = true);
    final duplicate = await widget.database.findByGerman(
      german,
      excludeId: widget.existing?.id,
    );
    if (!mounted) return;

    if (duplicate != null) {
      setState(() {
        _checking = false;
        _duplicateError =
            '"${duplicate.german}" already exists (${duplicate.english}).';
      });
      return;
    }

    Navigator.of(context).pop(
      VocabEntryInput(german: german, english: english),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    return AlertDialog(
      title: Text(isEditing ? 'Edit entry' : 'Add word or phrase'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _germanController,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'German (DE)',
                  hintText: 'e.g. der Tisch, auf jeden Fall',
                  border: const OutlineInputBorder(),
                  errorText: _duplicateError,
                  errorMaxLines: 3,
                ),
                onChanged: (_) {
                  if (_duplicateError != null) {
                    setState(() => _duplicateError = null);
                  }
                },
                onFieldSubmitted: (_) => _englishFocus.requestFocus(),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter a German word or phrase';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _englishController,
                focusNode: _englishFocus,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'English translation (EN)',
                  hintText: 'e.g. the table, definitely',
                  border: OutlineInputBorder(),
                ),
                onFieldSubmitted: (_) => _submit(),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter an English translation';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _checking ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _checking ? null : _submit,
          child: Text(isEditing ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}
