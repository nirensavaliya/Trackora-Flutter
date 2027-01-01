
// lib/screens/helpdesk/widgets/add_ticket_dialog.dart
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../providers/helpdesk_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class AddTicketDialog extends StatefulWidget {
  const AddTicketDialog({super.key});

  @override
  State<AddTicketDialog> createState() => _AddTicketDialogState();
}

class _AddTicketDialogState extends State<AddTicketDialog> {
  final _subject = TextEditingController();
  final _description = TextEditingController();
  final List<PlatformFile> _files = [];

  List<MapEntry<String, String>> _employees = [];
  String? _requesterId;
  String? _categoryId;
  String _priority = 'MEDIUM';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _subject.dispose();
    _description.dispose();
    super.dispose();
  }

  String _message(Object e) => e.toString().replaceFirst('Exception: ', '');

  Future<void> _load() async {
    final provider = context.read<HelpdeskProvider>();
    if (provider.categories.isEmpty) provider.loadCategories();
    try {
      final list = await provider.loadEmployees();
      if (mounted) setState(() => _employees = list);
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    }
  }

  Future<void> _pickFiles() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    for (final file in result) {
      if (file.path == null) continue;
      if (await File(file.path!).length() > 5 * 1024 * 1024) {
        if (mounted) {
          setState(() => _error = '${file.name} is larger than 5 MB.');
        }
        continue;
      }
      if (mounted) setState(() => _files.add(file));
    }
  }

  Future<void> _save() async {
    if (_requesterId == null ||
        _categoryId == null ||
        _subject.text.trim().isEmpty) {
      setState(() => _error = 'Select a requester and category, and enter a subject.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final provider = context.read<HelpdeskProvider>();
    try {
      final attachments = <Map<String, String>>[];
      for (final file in _files) {
        final uploaded = await provider.uploadAttachment(
          path: file.path!,
          fileName: file.name,
        );
        attachments.add(uploaded.toJson());
      }

      await provider.createTicketForEmployee(
        requesterId: _requesterId!,
        categoryId: _categoryId!,
        priority: _priority,
        subject: _subject.text.trim(),
        description: _description.text.trim(),
        attachments: attachments,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = _message(e);
        });
      }
    }
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(11),
    borderSide: BorderSide(color: color),
  );

  InputDecoration _decoration([String? hint]) => InputDecoration(
    hintText: hint,
    contentPadding: const EdgeInsets.all(13),
    enabledBorder: _border(AppColors.borderColor),
    focusedBorder: _border(AppColors.primaryColor),
  );

  Widget _field(String label, Widget child) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: FontFamily.poppinsSemiBold,
            fontSize: 12,
            color: AppColors.textDark,
          ),
        ),
        const SizedBox(height: 7),
        child,
      ],
    ),
  );

  Widget _dropdown(
      String? value,
      String hint,
      Map<String, String> items,
      ValueChanged<String?> onChanged,
      ) =>
      DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        hint: Text(hint, style: const TextStyle(fontSize: 13)),
        decoration: _decoration(),
        items: [
          for (final e in items.entries)
            DropdownMenuItem(
              value: e.key,
              child: Text(
                e.value,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ),
        ],
        onChanged: _saving ? null : onChanged,
      );

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<HelpdeskProvider>().categories;

    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(19)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Add Ticket',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsBold,
                  fontSize: 19,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 18),
              _field(
                'Requester *',
                DropdownMenu<String>(
                  expandedInsets: EdgeInsets.zero,
                  enableFilter: true,
                  requestFocusOnTap: true,
                  menuHeight: 260,
                  hintText: 'Select Employee',
                  onSelected: (v) => _requesterId = v,
                  dropdownMenuEntries: [
                    for (final e in _employees)
                      DropdownMenuEntry(value: e.key, label: e.value),
                  ],
                ),
              ),
              _field(
                'Category *',
                _dropdown(_categoryId, 'Select category', {
                  for (final c in categories.where((c) => c.active))
                    c.id: c.name,
                }, (v) => setState(() => _categoryId = v)),
              ),
              _field(
                'Priority *',
                _dropdown(_priority, 'Medium', const {
                  'LOW': 'Low',
                  'MEDIUM': 'Medium',
                  'HIGH': 'High',
                  'URGENT': 'Urgent',
                }, (v) => setState(() => _priority = v ?? 'MEDIUM')),
              ),
              _field(
                'Subject *',
                TextField(
                  controller: _subject,
                  decoration: _decoration('e.g. Unable to access payroll portal'),
                ),
              ),
              _field(
                'Description',
                TextField(
                  controller: _description,
                  minLines: 4,
                  maxLines: 6,
                  decoration: _decoration(),
                ),
              ),
              _field(
                'Attachments',
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _saving ? null : _pickFiles,
                      icon: const Icon(Icons.attach_file_rounded, size: 18),
                      label: const Text('Choose files'),
                    ),
                    for (final file in _files)
                      InputChip(
                        label: Text(file.name, overflow: TextOverflow.ellipsis),
                        onDeleted: _saving
                            ? null
                            : () => setState(() => _files.remove(file)),
                      ),
                  ],
                ),
              ),
              if (_error != null)
                Text(
                  _error!,
                  style: const TextStyle(fontSize: 12, color: Color(0xFFB42318)),
                ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _saving ? null : () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryColor,
                    ),
                    child: Text(_saving ? 'Saving...' : 'Save'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}