import 'package:flutter/material.dart';

import '../data/auth_api.dart';

/// Shared behaviour of the auth forms: one request at a time, errors keyed by
/// API field name, and a shake when something is rejected.
mixin AuthFormMixin<T extends StatefulWidget> on State<T> {
  bool submitting = false;
  String? formError;
  int rejections = 0;
  final Map<String, String> fieldErrors = {};

  /// Editing a field clears its error and the form-level one.
  void clearError(String field) {
    setState(() {
      fieldErrors.remove(field);
      formError = null;
    });
  }

  /// Shows the client-side problems in [checks] (field name to message or
  /// null). Returns true when there are none.
  bool validate(Map<String, String?> checks) {
    setState(() {
      formError = null;
      fieldErrors.clear();
      checks.forEach((field, message) {
        if (message != null) fieldErrors[field] = message;
      });
      if (fieldErrors.isNotEmpty) rejections++;
    });
    return fieldErrors.isEmpty;
  }

  /// Runs [request] with a busy state and shows its failure on the form.
  /// Returns whether it succeeded. The widget may be gone afterwards (signing
  /// in replaces the page), so callers capture what they need beforehand.
  Future<bool> submit(
    Future<void> Function() request, {
    required Set<String> fields,
  }) async {
    if (submitting) return false;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      submitting = true;
      formError = null;
    });
    try {
      await request();
      return true;
    } on AuthException catch (error) {
      if (!mounted) return false;
      setState(() {
        // Errors for fields this form does not have go in the banner
        final other = <String>[error.message];
        error.fieldErrors.forEach((field, message) {
          if (fields.contains(field)) {
            fieldErrors[field] = message;
          } else {
            other.add(message);
          }
        });
        final text = other.where((part) => part.isNotEmpty).join(' ');
        formError = text.isEmpty ? null : text;
        rejections++;
      });
      return false;
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }
}
