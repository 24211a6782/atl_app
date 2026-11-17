import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../admin_service.dart';

Future<bool?> showCaretakerFormDialog(
  BuildContext context, {
  Map<String, dynamic>? initialData,
  required Future<void> Function(
    String name,
    String email,
    String? password,
  ) onSave,
}) async {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController(
    text: initialData?['name']?.toString() ?? '',
  );
  final emailController = TextEditingController(
    text: initialData?['email']?.toString() ?? '',
  );
  final passwordController = TextEditingController();
  final isCreating = initialData == null;
  var busy = false;
  String? error;

  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(isCreating ? 'Add caretaker' : 'Edit caretaker'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Name'),
                    textCapitalization: TextCapitalization.words,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a name.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: emailController,
                    readOnly: !isCreating,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (value) {
                      final email = value?.trim() ?? '';
                      return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                              .hasMatch(email)
                          ? null
                          : 'Enter a valid email address.';
                    },
                  ),
                  if (isCreating) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Temporary password',
                        helperText: 'At least 6 characters. Share it securely.',
                      ),
                      validator: (value) => (value?.length ?? 0) < 6
                          ? 'Use at least 6 characters.'
                          : null,
                    ),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(dialogContext).colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    if (!formKey.currentState!.validate()) return;
                    setDialogState(() {
                      busy = true;
                      error = null;
                    });
                    try {
                      await onSave(
                        nameController.text.trim(),
                        emailController.text.trim(),
                        isCreating ? passwordController.text : null,
                      );
                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext, true);
                      }
                    } catch (exception) {
                      if (dialogContext.mounted) {
                        setDialogState(() {
                          error = exception.toString().replaceFirst(
                            'Exception: ',
                            '',
                          );
                        });
                      }
                    } finally {
                      if (dialogContext.mounted) {
                        setDialogState(() => busy = false);
                      }
                    }
                  },
            child: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(isCreating ? 'Create' : 'Save'),
          ),
        ],
      ),
    ),
  );

  nameController.dispose();
  emailController.dispose();
  passwordController.dispose();
  return result;
}

Future<bool?> showChildFormDialog(
  BuildContext context, {
  Map<String, dynamic>? initialData,
  required Future<void> Function(
    String name,
    String dateOfBirth,
    String? caretakerId,
  ) onSave,
}) async {
  final formKey = GlobalKey<FormState>();
  final nameController = TextEditingController(
    text: initialData?['name']?.toString() ?? '',
  );
  final dobController = TextEditingController(
    text: initialData?['dateOfBirth']?.toString() ?? '',
  );
  final isCreating = initialData == null;
  String? selectedCaretakerId = initialData?['caretakerId']?.toString();
  var busy = false;
  String? error;

  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialogState) => AlertDialog(
        title: Text(isCreating ? 'Add child' : 'Edit child'),
        content: SizedBox(
          width: 440,
          child: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Name'),
                    textCapitalization: TextCapitalization.words,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Enter a name.'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: dobController,
                    decoration: const InputDecoration(
                      labelText: 'Date of birth (optional)',
                      hintText: 'YYYY-MM-DD',
                    ),
                  ),
                  const SizedBox(height: 12),
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: AdminService().getCaretakers(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Assigned caretaker (optional)',
                          ),
                          child: const Text(
                            'Caretakers could not be loaded.',
                          ),
                        );
                      }
                      final caretakers = snapshot.data?.docs ?? [];
                      final knownIds = caretakers.map((doc) => doc.id).toSet();
                      final assignedId = selectedCaretakerId;
                      final hasLegacyAssignment = assignedId != null &&
                          assignedId.isNotEmpty &&
                          !knownIds.contains(assignedId);
                      final items = <DropdownMenuItem<String?>>[
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Unassigned'),
                        ),
                        if (hasLegacyAssignment)
                          DropdownMenuItem<String?>(
                            value: assignedId,
                            child: const Text('Current caretaker (not listed)'),
                          ),
                        ...caretakers.map((doc) {
                          final data = doc.data();
                          final name = data['name']?.toString().trim();
                          final active = data['status']?.toString() != 'inactive' &&
                              data['status']?.toString() != 'disabled';
                          return DropdownMenuItem<String?>(
                            value: doc.id,
                            child: Text(
                              '${name == null || name.isEmpty ? 'Unnamed caretaker' : name}'
                              '${active ? '' : ' (inactive)'}',
                            ),
                          );
                        }),
                      ];
                      final validValue = items.any(
                        (item) => item.value == selectedCaretakerId,
                      )
                          ? selectedCaretakerId
                          : null;
                      return DropdownButtonFormField<String?>(
                        initialValue: validValue,
                        decoration: const InputDecoration(
                          labelText: 'Assigned caretaker (optional)',
                        ),
                        items: items,
                        onChanged: (value) => setDialogState(
                          () => selectedCaretakerId = value,
                        ),
                      );
                    },
                  ),
                  if (error != null) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(dialogContext).colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () async {
                    if (!formKey.currentState!.validate()) return;
                    setDialogState(() {
                      busy = true;
                      error = null;
                    });
                    try {
                      await onSave(
                        nameController.text.trim(),
                        dobController.text.trim(),
                        selectedCaretakerId,
                      );
                      if (dialogContext.mounted) {
                        Navigator.pop(dialogContext, true);
                      }
                    } catch (exception) {
                      if (dialogContext.mounted) {
                        setDialogState(() {
                          error = exception.toString().replaceFirst(
                            'Exception: ',
                            '',
                          );
                        });
                      }
                    } finally {
                      if (dialogContext.mounted) {
                        setDialogState(() => busy = false);
                      }
                    }
                  },
            child: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(isCreating ? 'Add child' : 'Save'),
          ),
        ],
      ),
    ),
  );

  nameController.dispose();
  dobController.dispose();
  return result;
}

Future<bool> confirmAdminAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton.tonal(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(confirmLabel),
            ),
          ],
        ),
      ) ??
      false;
}
