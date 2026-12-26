import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/utills/file_download.dart';
import 'package:trackora/core/widgets/app_dialog.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/data/models/documents_model.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/screens/documents/providers/documents_providers.dart';
import 'package:trackora/core/constants/App_Font.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<DocumentsProvider>();
      provider.loadMyDocuments();
      provider.loadLetters();
      provider.loadOrgDocuments();
    });
  }

  bool get _canAddOrgDocument {
    final role =
        GetStorageData.readString(
          GetStorageData.userType,
        )?.toString().toUpperCase() ??
        '';
    return role == 'ADMIN' || role == 'HR';
  }

  Future<void> _downloadAttachment(String url) async {
    final result = await context.read<DocumentsProvider>().downloadAttachment(
      url,
    );
    if (!mounted) return;
    if (result.error != null || result.bytes == null) {
      _toast(result.error ?? 'Unable to download attachment', error: true);
      return;
    }

    try {
      await saveDownloadedFile(
        fileName: fileNameFromUrl(url),
        bytes: result.bytes!,
      );
      if (!mounted) return;
      _toast('Downloaded');
    } catch (_) {
      if (!mounted) return;
      _toast('Unable to save attachment', error: true);
    }
  }

  Future<void> _openAddOrgDocument() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => const _AddOrgDocumentDialog(),
    );
    if (saved == true && mounted) {
      _toast('Organization document saved');
    }
  }

  TextStyle _text(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = AppColors.title,
  }) => TextStyle(
    fontFamily: FontFamily.interFor(weight),
    fontSize: size,
    fontWeight: weight,
    color: color,
  );

  void _toast(String message, {bool error = false}) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: error ? AppColors.danger : AppColors.appColor,
      textColor: Colors.white,
    );
  }

  Future<void> _downloadLetter(MyLetter letter) async {
    final result = await context.read<DocumentsProvider>().downloadLetterPdf(
      letter.id,
    );
    if (!mounted) return;
    if (result.error != null || result.bytes == null) {
      _toast(result.error ?? 'Unable to download letter', error: true);
      return;
    }

    final safeTitle = letter.title
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
        .replaceAll(RegExp(r'-+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
    final fileName =
        '${safeTitle.isEmpty ? 'letter' : safeTitle}-${letter.date.isEmpty ? letter.id : letter.date}.pdf';

    try {
      await saveDownloadedFile(fileName: fileName, bytes: result.bytes!);
      if (!mounted) return;
      _toast('Letter PDF downloaded');
    } catch (_) {
      if (!mounted) return;
      _toast('Unable to save letter PDF', error: true);
    }
  }

  Future<void> _openGenerateLetter() async {
    final provider = context.read<DocumentsProvider>();
    if (provider.employees.isEmpty) {
      await provider.loadLetters();
      if (!mounted) return;
      if (provider.employees.isEmpty) {
        _toast(provider.lettersError ?? 'No employees found', error: true);
        return;
      }
    }

    final generated = await showDialog<bool>(
      context: context,
      builder: (_) => const _GenerateLetterDialog(),
    );
    if (generated == true && mounted) {
      _toast('Letter generated');
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DocumentsProvider>();
    final pending = provider.pendingCount;
    final showLoader =
        provider.isDocumentsLoading ||
        provider.isLettersLoading ||
        provider.isOrgLoading ||
        provider.isSavingDocument ||
        provider.isDeletingDocument ||
        provider.isSavingOrgDocument ||
        provider.isGeneratingLetter ||
        provider.downloadingLetterId != null ||
        provider.isDownloadingAttachment;

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBg,
        appBar: const WorkforceAppBar(
          title: 'Documents',
          showAction: false,
          onTap: null,
        ),
        body: Stack(
          children: [
            Column(
              children: [
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: TabBar(
                    indicator: BoxDecoration(
                      color: AppColors.appColor,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    labelColor: Colors.white,
                    unselectedLabelColor: AppColors.muted,
                    labelPadding: EdgeInsets.zero,
                    labelStyle: TextStyle(
                      fontFamily: FontFamily.poppinsBold,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                    tabs: [
                      const Tab(height: 36, text: 'My Docs'),
                      const Tab(height: 36, text: 'Letters'),
                      // pending acknowledgment ki ginti
                      Tab(
                        height: 36,
                        text: pending > 0 ? 'Company ($pending)' : 'Company',
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _myDocuments(context, provider),
                      _letters(context, provider),
                      _orgDocuments(context, provider),
                    ],
                  ),
                ),
              ],
            ),
            if (showLoader) const AppLoaderOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _list(List<Widget> children) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
    children: children,
  );

  Widget _empty(String title, String message) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
    decoration: _decoration,
    child: Column(
      children: [
        _icon(Icons.description_outlined, AppColors.green),
        const SizedBox(height: 12),
        Text(title, style: _text(15, weight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(
          message,
          textAlign: TextAlign.center,
          style: _text(12, color: AppColors.muted),
        ),
      ],
    ),
  );

  BoxDecoration get _decoration => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: AppColors.border),
  );

  Widget _icon(IconData icon, Color color) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Icon(icon, color: color, size: 22),
  );

  Future<void> _openDocumentDialog({MyDocument? document}) async {
    final provider = context.read<DocumentsProvider>();
    if (provider.documentOptions.isEmpty) {
      await provider.loadMyDocuments();
      if (!mounted) return;
    }
    if (provider.documentOptions.isEmpty) {
      _toast(
        provider.documentsError ?? 'Document types unavailable',
        error: true,
      );
      return;
    }

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _AddDocumentDialog(document: document),
    );
    if (saved == true && mounted) {
      _toast(document == null ? 'Document saved' : 'Document updated');
    }
  }

  Future<void> _deleteDocument(MyDocument document) async {
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Delete document',
      message: 'Are you sure you want to delete this document?',
      confirmLabel: 'Delete',
      confirmColor: AppColors.danger,
    );
    if (confirmed != true || !mounted) return;

    final error = await context.read<DocumentsProvider>().deleteMyDocument(
      document.id,
    );
    if (!mounted) return;
    if (error != null) {
      _toast(error, error: true);
      return;
    }
    _toast('Document deleted');
  }

  Widget _myDocuments(BuildContext context, DocumentsProvider provider) {
    return _list([
      ElevatedButton.icon(
        onPressed: provider.isSavingDocument
            ? null
            : () => _openDocumentDialog(),
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text('Add document'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.appColor,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      const SizedBox(height: 12),
      if (provider.documentsError != null &&
          provider.documents.isEmpty &&
          !provider.isDocumentsLoading)
        _empty('Documents unavailable', provider.documentsError!)
      else if (provider.documents.isEmpty)
        _empty(
          'No documents yet',
          'Add your Aadhaar, PAN or certificates here.',
        )
      else
        for (final doc in provider.documents)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: _decoration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _icon(Icons.badge_outlined, AppColors.green),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            provider.documentTypeLabel(doc.documentType),
                            style: _text(13, weight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            doc.subtitle.isEmpty ? doc.title : doc.subtitle,
                            style: _text(11, color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit',
                      onPressed: () => _openDocumentDialog(document: doc),
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: AppColors.appColor,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Delete',
                      onPressed: () => _deleteDocument(doc),
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.danger,
                      ),
                    ),
                  ],
                ),
                if (doc.documentUrls.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => _downloadAttachment(doc.documentUrls.first),
                    child: Text(
                      'Download attachment',
                      style:
                          _text(
                            12,
                            weight: FontWeight.w800,
                            color: AppColors.appColor,
                          ).copyWith(
                            decoration: TextDecoration.underline,
                            decorationColor: AppColors.appColor,
                          ),
                    ),
                  ),
                ],
              ],
            ),
          ),
    ]);
  }

  Widget _letters(BuildContext context, DocumentsProvider provider) {
    return _list([
      ElevatedButton.icon(
        onPressed: provider.isGeneratingLetter ? null : _openGenerateLetter,
        icon: const Icon(Icons.add_rounded, size: 20),
        label: const Text('Generate letter'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.appColor,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      const SizedBox(height: 12),
      if (provider.employees.isNotEmpty) ...[
        Text('Employee', style: _text(12, color: AppColors.muted)),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value:
                  provider.employees.any(
                    (employee) => employee.id == provider.selectedEmployeeId,
                  )
                  ? provider.selectedEmployeeId
                  : null,
              isExpanded: true,
              hint: const Text('Select employee'),
              items: [
                for (final employee in provider.employees)
                  DropdownMenuItem(
                    value: employee.id,
                    child: Text(
                      employee.label,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: provider.isLettersLoading
                  ? null
                  : (value) {
                      if (value != null) provider.selectEmployee(value);
                    },
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (provider.lettersError != null &&
          provider.letters.isEmpty &&
          !provider.isLettersLoading)
        _empty('Letters unavailable', provider.lettersError!)
      else if (provider.letters.isEmpty)
        _empty('No letters yet', 'Generated letters will appear here.')
      else
        for (final letter in provider.letters)
          _card(
            icon: Icons.mail_outline_rounded,
            title: letter.title,
            subtitle: '${letter.date} · ${letter.issuedBy}',
            trailing: IconButton(
              tooltip: 'Download PDF',
              onPressed: provider.downloadingLetterId == null
                  ? () => _downloadLetter(letter)
                  : null,
              icon: Icon(Icons.download_rounded, color: AppColors.appColor),
            ),
          ),
    ]);
  }

  Widget _orgDocuments(BuildContext context, DocumentsProvider provider) {
    return _list([
      if (_canAddOrgDocument) ...[
        ElevatedButton.icon(
          onPressed: provider.isSavingOrgDocument ? null : _openAddOrgDocument,
          icon: const Icon(Icons.add_rounded, size: 20),
          label: const Text('Add organization document'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.appColor,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(46),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 12),
      ],
      if (provider.orgError != null &&
          provider.orgDocuments.isEmpty &&
          !provider.isOrgLoading)
        _empty('Company documents unavailable', provider.orgError!)
      else if (provider.orgDocuments.isEmpty)
        _empty('No company documents', 'Policies will appear here.')
      else
        for (final doc in provider.orgDocuments)
          _orgCard(context, provider, doc),
    ]);
  }

  Widget _card({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: _decoration,
      child: Row(
        children: [
          _icon(icon, AppColors.green),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: _text(13, weight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(subtitle, style: _text(11, color: AppColors.muted)),
              ],
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _orgCard(
    BuildContext context,
    DocumentsProvider provider,
    OrgDocument doc,
  ) {
    final done = !doc.needsAction;
    final sending = provider.isSending(doc.id);
    final color = done ? AppColors.green : AppColors.orange;
    final status = doc.acknowledgementRequired
        ? (doc.isAcknowledged ? 'Acknowledged' : 'Pending')
        : (doc.isViewed ? 'Viewed' : 'Not viewed');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: _decoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _icon(Icons.menu_book_outlined, color),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(doc.title, style: _text(14, weight: FontWeight.w800)),
                    Text(
                      doc.category,
                      style: _text(
                        11,
                        weight: FontWeight.w700,
                        color: AppColors.appColor,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: _text(10, weight: FontWeight.w800, color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(doc.description, style: _text(12, color: AppColors.muted)),
          if (doc.attachmentUrl.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => _downloadAttachment(doc.attachmentUrl),
              child: Text(
                'Download attachment',
                style:
                    _text(
                      12,
                      weight: FontWeight.w800,
                      color: AppColors.appColor,
                    ).copyWith(
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.appColor,
                    ),
              ),
            ),
          ],
          if (doc.needsAction) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: doc.acknowledgementRequired
                  ? ElevatedButton(
                      onPressed: sending
                          ? null
                          : () async {
                              final error = await provider.markOrgDocument(doc);
                              if (!context.mounted) return;
                              _toast(
                                error ?? '${doc.title} acknowledged',
                                error: error != null,
                              );
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.appColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Acknowledge'),
                    )
                  : OutlinedButton(
                      onPressed: sending
                          ? null
                          : () async {
                              final error = await provider.markOrgDocument(doc);
                              if (!context.mounted) return;
                              _toast(
                                error ?? '${doc.title} marked viewed',
                                error: error != null,
                              );
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.appColor,
                        side: const BorderSide(color: AppColors.appColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Mark viewed'),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

class _AddOrgDocumentDialog extends StatefulWidget {
  const _AddOrgDocumentDialog();

  @override
  State<_AddOrgDocumentDialog> createState() => _AddOrgDocumentDialogState();
}

class _AddOrgDocumentDialogState extends State<_AddOrgDocumentDialog> {
  final _folder = TextEditingController();
  final _name = TextEditingController();
  final _description = TextEditingController();
  bool _acknowledgementRequired = false;
  String? _filePath;
  String? _fileName;
  String? _error;

  @override
  void dispose() {
    _folder.dispose();
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (result.isEmpty) return;
    final file = result.first;
    if (file.path == null) {
      setState(() => _error = 'Could not read the selected file');
      return;
    }
    setState(() {
      _filePath = file.path;
      _fileName = file.name;
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_folder.text.trim().isEmpty) {
      setState(() => _error = 'Enter folder name');
      return;
    }
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter document name');
      return;
    }

    final error = await context.read<DocumentsProvider>().addOrgDocument(
      folderName: _folder.text,
      documentName: _name.text,
      description: _description.text,
      acknowledgementRequired: _acknowledgementRequired,
      filePath: _filePath,
      fileName: _fileName,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final saving = context.watch<DocumentsProvider>().isSavingOrgDocument;

    return AppDialogShell(
      title: 'Add organization document',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppDialogLabel('Folder'),
          const SizedBox(height: 6),
          TextField(
            controller: _folder,
            enabled: !saving,
            decoration: appDialogFieldDecoration(hint: 'Policies'),
          ),
          const SizedBox(height: 12),
          const AppDialogLabel('Document name'),
          const SizedBox(height: 6),
          TextField(
            controller: _name,
            enabled: !saving,
            decoration: appDialogFieldDecoration(hint: 'Document name'),
          ),
          const SizedBox(height: 12),
          const AppDialogLabel('Description'),
          const SizedBox(height: 6),
          TextField(
            controller: _description,
            enabled: !saving,
            minLines: 3,
            maxLines: 4,
            decoration: appDialogFieldDecoration(hint: 'Description'),
          ),
          const SizedBox(height: 12),
          const AppDialogLabel('Attachment'),
          const SizedBox(height: 6),
          OutlinedButton(
            onPressed: saving ? null : _pickFile,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.title,
              side: const BorderSide(color: AppColors.border),
              minimumSize: const Size.fromHeight(44),
              alignment: Alignment.centerLeft,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(_fileName ?? 'Choose file'),
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: saving
                ? null
                : () => setState(
                    () => _acknowledgementRequired = !_acknowledgementRequired,
                  ),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Checkbox(
                    value: _acknowledgementRequired,
                    activeColor: AppColors.appColor,
                    onChanged: saving
                        ? null
                        : (value) => setState(
                            () => _acknowledgementRequired = value ?? false,
                          ),
                  ),
                  const Expanded(
                    child: Text(
                      'Acknowledgement required',
                      style: TextStyle(
                        fontFamily: FontFamily.poppinsMedium,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            ),
          ],
          const SizedBox(height: 16),
          AppDialogActions(
            primaryLabel: 'Save',
            busy: saving,
            onPrimary: _save,
          ),
        ],
      ),
    );
  }
}

class _GenerateLetterDialog extends StatefulWidget {
  const _GenerateLetterDialog();

  @override
  State<_GenerateLetterDialog> createState() => _GenerateLetterDialogState();
}

class _GenerateLetterDialogState extends State<_GenerateLetterDialog> {
  final _content = TextEditingController();
  String? _employeeId;
  String _template = DocumentsProvider.letterTemplates.first;
  String? _error;

  @override
  void initState() {
    super.initState();
    final provider = context.read<DocumentsProvider>();
    _employeeId =
        provider.selectedEmployeeId ??
        (provider.employees.isEmpty ? null : provider.employees.first.id);
  }

  @override
  void dispose() {
    _content.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final employeeId = _employeeId;
    final content = _content.text.trim();
    if (employeeId == null || employeeId.isEmpty) {
      setState(() => _error = 'Select an employee');
      return;
    }
    if (content.isEmpty) {
      setState(() => _error = 'Enter letter content');
      return;
    }

    final error = await context.read<DocumentsProvider>().generateLetter(
      employeeId: employeeId,
      templateName: _template,
      content: content,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DocumentsProvider>();

    return AppDialogShell(
      title: 'Generate letter',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppDialogLabel('Employee'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value:
                provider.employees.any((employee) => employee.id == _employeeId)
                ? _employeeId
                : null,
            isExpanded: true,
            decoration: appDialogFieldDecoration(hint: 'Select employee'),
            items: [
              for (final employee in provider.employees)
                DropdownMenuItem(
                  value: employee.id,
                  child: Text(employee.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: provider.isGeneratingLetter
                ? null
                : (value) => setState(() => _employeeId = value),
          ),
          const SizedBox(height: 12),
          const AppDialogLabel('Template'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: _template,
            isExpanded: true,
            decoration: appDialogFieldDecoration(),
            items: [
              for (final template in DocumentsProvider.letterTemplates)
                DropdownMenuItem(value: template, child: Text(template)),
            ],
            onChanged: provider.isGeneratingLetter
                ? null
                : (value) {
                    if (value != null) setState(() => _template = value);
                  },
          ),
          const SizedBox(height: 12),
          const AppDialogLabel('Content'),
          const SizedBox(height: 6),
          TextField(
            controller: _content,
            minLines: 4,
            maxLines: 6,
            enabled: !provider.isGeneratingLetter,
            decoration: appDialogFieldDecoration(hint: 'Enter letter content'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            ),
          ],
          const SizedBox(height: 16),
          AppDialogActions(
            primaryLabel: 'Generate',
            busy: provider.isGeneratingLetter,
            onPrimary: _generate,
          ),
        ],
      ),
    );
  }
}

class _AddDocumentDialog extends StatefulWidget {
  const _AddDocumentDialog({this.document});

  final MyDocument? document;

  @override
  State<_AddDocumentDialog> createState() => _AddDocumentDialogState();
}

class _AddDocumentDialogState extends State<_AddDocumentDialog> {
  final _name = TextEditingController();
  final _documentNo = TextEditingController();
  final _company = TextEditingController();
  final _degree = TextEditingController();
  final _address = TextEditingController();
  String? _documentType;
  String _gender = '';
  String _dateOfBirth = '';
  String _issueDate = '';
  String _expiryDate = '';
  String? _filePath;
  String? _fileName;
  String? _error;

  bool get _editing => widget.document != null;

  @override
  void initState() {
    super.initState();
    final document = widget.document;
    final options = context.read<DocumentsProvider>().documentOptions;
    if (document != null) {
      _documentType = document.documentType;
      _name.text = document.name;
      _documentNo.text = document.documentNo;
      _company.text = document.companyName;
      _degree.text = document.degree;
      _address.text = document.address;
      _gender = document.gender;
      _dateOfBirth = document.dateOfBirth;
      _issueDate = document.issueDate;
      _expiryDate = document.expiryDate;
    } else {
      for (final option in options) {
        if (!option.disabled) {
          _documentType = option.value;
          break;
        }
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _documentNo.dispose();
    _company.dispose();
    _degree.dispose();
    _address.dispose();
    super.dispose();
  }

  String _displayDate(String value) {
    final parts = value.split('-');
    if (parts.length != 3) return value.isEmpty ? 'dd/mm/yyyy' : value;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  Future<void> _pickDate(String current, ValueChanged<String> onPicked) async {
    final now = DateTime.now();
    final parsed = DateTime.tryParse(current);
    final picked = await showDatePicker(
      context: context,
      initialDate: parsed ?? now,
      firstDate: DateTime(1950),
      lastDate: DateTime(now.year + 30),
    );
    if (picked == null) return;
    final month = picked.month.toString().padLeft(2, '0');
    final day = picked.day.toString().padLeft(2, '0');
    onPicked('${picked.year}-$month-$day');
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (result.isEmpty) return;
    final file = result.first;
    if (file.path == null) {
      setState(() => _error = 'Could not read the selected file');
      return;
    }
    setState(() {
      _filePath = file.path;
      _fileName = file.name;
      _error = null;
    });
  }

  Future<void> _save() async {
    if (_editing) {
      setState(() => _error = 'Edit document API is not available yet');
      return;
    }
    if (_documentType == null || _documentType!.isEmpty) {
      setState(() => _error = 'Select document type');
      return;
    }
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter name');
      return;
    }

    final error = await context.read<DocumentsProvider>().saveMyDocument(
      documentType: _documentType!,
      name: _name.text,
      documentNo: _documentNo.text,
      dateOfBirth: _dateOfBirth,
      gender: _gender,
      issueDate: _issueDate,
      expiryDate: _expiryDate,
      companyName: _company.text,
      degree: _degree.text,
      address: _address.text,
      filePath: _filePath,
      fileName: _fileName,
      existingUrls: widget.document?.documentUrls ?? const [],
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DocumentsProvider>();
    final saving = provider.isSavingDocument;
    final options = provider.documentOptions;

    return AppDialogShell(
      title: _editing ? 'Edit document' : 'Add document',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppDialogLabel('Document type'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: options.any((option) => option.value == _documentType)
                ? _documentType
                : null,
            isExpanded: true,
            decoration: appDialogFieldDecoration(hint: 'Select document type'),
            items: [
              for (final option in options)
                DropdownMenuItem(
                  value: option.value,
                  enabled: !option.disabled || option.value == _documentType,
                  child: Text(option.displayLabel),
                ),
            ],
            onChanged: saving || _editing
                ? null
                : (value) => setState(() => _documentType = value),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _textField('Name', _name, saving)),
              const SizedBox(width: 8),
              Expanded(child: _textField('Document no', _documentNo, saving)),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: _dateField(
                  'Date of birth',
                  _dateOfBirth,
                  saving,
                  (value) => setState(() => _dateOfBirth = value),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(child: _genderField(saving)),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: _dateField(
                  'Issue date',
                  _issueDate,
                  saving,
                  (value) => setState(() => _issueDate = value),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _dateField(
                  'Expiry date',
                  _expiryDate,
                  saving,
                  (value) => setState(() => _expiryDate = value),
                ),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: _textField('Company / Institute', _company, saving),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _textField('Degree / Job title', _degree, saving),
              ),
            ],
          ),
          _textField('Address', _address, saving),
          const AppDialogLabel('Upload file'),
          const SizedBox(height: 6),
          OutlinedButton(
            onPressed: saving ? null : _pickFile,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.title,
              side: const BorderSide(color: AppColors.border),
              minimumSize: const Size.fromHeight(44),
              alignment: Alignment.centerLeft,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(_fileName ?? 'Choose file'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            ),
          ],
          const SizedBox(height: 16),
          AppDialogActions(
            primaryLabel: 'Save',
            busy: saving,
            onPrimary: _save,
          ),
        ],
      ),
    );
  }

  Widget _textField(
    String label,
    TextEditingController controller,
    bool saving,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppDialogLabel(label),
          const SizedBox(height: 6),
          TextField(
            controller: controller,
            enabled: !saving,
            decoration: appDialogFieldDecoration(),
          ),
        ],
      ),
    );
  }

  Widget _dateField(
    String label,
    String value,
    bool saving,
    ValueChanged<String> onPicked,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppDialogLabel(label),
          const SizedBox(height: 6),
          InkWell(
            onTap: saving ? null : () => _pickDate(value, onPicked),
            borderRadius: BorderRadius.circular(12),
            child: InputDecorator(
              decoration: appDialogFieldDecoration(),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _displayDate(value),
                      style: TextStyle(
                        color: value.isEmpty
                            ? AppColors.muted
                            : AppColors.title,
                      ),
                    ),
                  ),
                  const Icon(Icons.calendar_today_outlined, size: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _genderField(bool saving) {
    const genders = ['male', 'female', 'other'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppDialogLabel('Gender'),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: genders.contains(_gender) ? _gender : null,
            isExpanded: true,
            decoration: appDialogFieldDecoration(hint: 'Select'),
            items: const [
              DropdownMenuItem(value: 'male', child: Text('Male')),
              DropdownMenuItem(value: 'female', child: Text('Female')),
              DropdownMenuItem(value: 'other', child: Text('Other')),
            ],
            onChanged: saving
                ? null
                : (value) => setState(() => _gender = value ?? ''),
          ),
        ],
      ),
    );
  }
}
