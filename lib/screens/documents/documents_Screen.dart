import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/App_Font.dart';
import 'package:trackora/core/constants/api_constants.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/storage/local_storage.dart';
import 'package:trackora/core/utills/file_download.dart';
import 'package:trackora/core/widgets/app_dialog.dart';
import 'package:trackora/core/widgets/app_loader.dart';
import 'package:trackora/core/widgets/workforce_app_bar.dart';
import 'package:trackora/data/models/documents_model.dart';
import 'package:trackora/screens/documents/providers/documents_providers.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  final _folderSearch = TextEditingController();
  final _documentSearch = TextEditingController();

  @override
  void dispose() {
    _folderSearch.dispose();
    _documentSearch.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<DocumentsProvider>();
      provider.loadFolders();
      provider.selectFolder(null);
    });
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

  BoxDecoration get _decoration => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: AppColors.border),
  );

  void _toast(String message, {bool error = false}) {
    Fluttertoast.showToast(
      msg: message,
      backgroundColor: error ? AppColors.danger : AppColors.appColor,
      textColor: Colors.white,
    );
  }

  Future<void> _download(String url) async {
    final result = await context.read<DocumentsProvider>().downloadAttachment(
      url,
    );
    if (!mounted) return;
    if (result.bytes == null) {
      _toast(result.error ?? 'Unable to download attachment', error: true);
      return;
    }
    try {
      // Use the path only, so the ?exp=&sig= part stays out of the file name.
      final segments = Uri.parse(url).pathSegments;
      await saveDownloadedFile(
        fileName: segments.isEmpty ? 'document' : segments.last,
        bytes: result.bytes!,
      );
      if (mounted) _toast('Downloaded');
    } catch (_) {
      if (mounted) _toast('Unable to save attachment', error: true);
    }
  }

  bool get _canAddFolder {
    final role = GetStorageData.readString(
      GetStorageData.userType,
    )?.toString().toUpperCase();
    return role == 'ADMIN' || role == 'HR';
  }

  /// Opens the folder dialog. Pass a folder to edit it.
  Future<void> _openFolderDialog([OrgFolder? folder]) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AddFolderDialog(folder: folder),
    );
    if (saved == true && mounted) {
      _toast(folder == null ? 'Folder added' : 'Folder updated');
    }
  }

  /// White message card with a red cross and a close button.
  void _showError(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.white,
        elevation: 6,
        showCloseIcon: true,
        closeIconColor: AppColors.muted,
        duration: const Duration(seconds: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
        content: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.danger.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.highlight_off_rounded,
                color: AppColors.danger,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message, style: _text(13))),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteFolder(OrgFolder folder) async {
    if (folder.documentCount > 0) {
      _showError('Move or delete the documents in this folder first');
      return;
    }

    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Delete folder',
      message: 'Delete "${folder.name}"?',
      confirmLabel: 'Delete',
      confirmColor: AppColors.danger,
    );
    if (confirmed != true || !mounted) return;

    final error = await context.read<DocumentsProvider>().deleteFolder(
      folder.id,
    );
    if (!mounted) return;
    if (error != null) {
      _showError(error);
      return;
    }
    _toast('Folder deleted');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DocumentsProvider>();

    return DefaultTabController(
      length: 2,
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
                  decoration: _decoration,
                  child: TabBar(
                    indicator: BoxDecoration(
                      color: AppColors.appColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    indicatorSize: TabBarIndicatorSize.tab,
                    dividerColor: Colors.transparent,
                    labelColor: Colors.white,
                    unselectedLabelColor: AppColors.muted,
                    labelStyle: const TextStyle(
                      fontFamily: FontFamily.poppinsBold,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                    tabs: const [
                      Tab(height: 36, text: 'Folders'),
                      Tab(height: 36, text: 'Documents'),
                    ],
                  ),
                ),
                Expanded(
                  child: TabBarView(
                    children: [_folders(provider), _documents(provider)],
                  ),
                ),
              ],
            ),
            if (provider.isFoldersLoading ||
                provider.isDocumentsLoading ||
                provider.isDownloading ||
                provider.isDeletingFolder ||
                provider.isDeletingDocument)
              const AppLoaderOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _list(Future<void> Function() onRefresh, List<Widget> children) =>
      RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
          children: children,
        ),
      );

  Widget _empty(String title, String message) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
    decoration: _decoration,
    child: Column(
      children: [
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

  /// Search field with the Add button beside it.
  Widget _toolbar(
      TextEditingController controller,
      String hint,
      String addLabel,
      VoidCallback onAdd,
      ) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.border),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 46,
              child: TextField(
                controller: controller,
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.search,
                style: _text(13),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: _text(13, color: AppColors.muted),
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: controller.text.isEmpty
                      ? null
                      : IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(controller.clear),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: EdgeInsets.zero,
                  border: border,
                  enabledBorder: border,
                ),
              ),
            ),
          ),
          if (_canAddFolder) ...[
            const SizedBox(width: 10),
            SizedBox(
              height: 46,
              child: ElevatedButton(
                onPressed: onAdd,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.appColor,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(addLabel),
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool _matches(TextEditingController search, List<String> values) {
    final query = search.text.trim().toLowerCase();
    return query.isEmpty ||
        values.any((value) => value.toLowerCase().contains(query));
  }

  Widget _folders(DocumentsProvider provider) {
    final folders = provider.folders
        .where((f) => _matches(_folderSearch, [f.name, f.description]))
        .toList();
    return _list(provider.loadFolders, [
      _toolbar(
        _folderSearch,
        'Search folders',
        'Add Folder',
            () => _openFolderDialog(),
      ),
      if (provider.foldersError != null)
        _empty('Folders unavailable', provider.foldersError!)
      else if (provider.folders.isEmpty && !provider.isFoldersLoading)
        _empty('No folders', 'Company folders will appear here.')
      else if (folders.isEmpty && _folderSearch.text.trim().isNotEmpty)
          _empty('No matches', 'Try a different search.')
        else
          for (final folder in folders)
            Builder(
              builder: (tabContext) => _folderCard(tabContext, provider, folder),
            ),
    ]);
  }

  Widget _folderCard(
      BuildContext tabContext,
      DocumentsProvider provider,
      OrgFolder folder,
      ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: _decoration,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            provider.selectFolder(folder);
            DefaultTabController.of(tabContext).animateTo(1);
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppColors.appColor.withValues(
                        alpha: 0.12,
                      ),
                      child: const Icon(
                        Icons.folder_outlined,
                        color: AppColors.appColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            folder.name,
                            style: _text(14, weight: FontWeight.w800),
                          ),
                          if (folder.description.isNotEmpty)
                            Text(folder.description, style: _text(12)),
                          Text(
                            folder.documentCount == 1
                                ? '1 document'
                                : '${folder.documentCount} documents',
                            style: _text(11, color: AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                    if (_canAddFolder) ...[
                      IconButton(
                        tooltip: 'Edit folder',
                        onPressed: () => _openFolderDialog(folder),
                        icon: const Icon(
                          Icons.edit_outlined,
                          color: AppColors.appColor,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete folder',
                        onPressed: () => _deleteFolder(folder),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.danger,
                        ),
                      ),
                    ],
                  ],
                ),
                const Divider(height: 20, color: AppColors.border),
                _access('Company with access', [
                  provider.companyName.isEmpty
                      ? 'Your company'
                      : provider.companyName,
                ]),
                _access(
                  'Business units with access',
                  _accessNames(
                    folder.allCompany,
                    folder.businessUnitIds,
                    provider.businessUnitNames,
                    'All business units',
                  ),
                ),
                _access(
                  'Locations with access',
                  _accessNames(
                    folder.allCompany,
                    folder.branchIds,
                    provider.branchNames,
                    'All locations',
                  ),
                ),
                _access(
                  'Departments with access',
                  _accessNames(
                    folder.allCompany,
                    folder.departmentIds,
                    provider.departmentNames,
                    'All departments',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<String> _accessNames(
      bool allCompany,
      List<String> ids,
      Map<String, String> names,
      String allLabel,
      ) {
    if (allCompany || ids.isEmpty) return [allLabel];
    final found = [
      for (final id in ids)
        if (names[id] != null) names[id]!,
    ];
    // Names not loaded (or not permitted): still show that access is limited.
    final missing = ids.length - found.length;
    return [...found, if (missing > 0) '$missing selected'];
  }

  Widget _access(String title, List<String> values) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$title :', style: _text(12, weight: FontWeight.w800)),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final value in values)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(value, style: _text(11)),
              ),
          ],
        ),
      ],
    ),
  );

  Future<void> _openDocumentDialog([OrgDocument? document]) async {
    final provider = context.read<DocumentsProvider>();
    if (document == null && provider.folders.isEmpty) {
      _showError('Add a folder first');
      return;
    }
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DocumentDialog(document: document),
    );
    if (saved == true && mounted) {
      _toast(document == null ? 'Document added' : 'Document updated');
    }
  }

  Future<void> _deleteDocument(OrgDocument doc) async {
    final confirmed = await showAppConfirmDialog(
      context: context,
      title: 'Delete document',
      message: 'Delete "${doc.title}"?',
      confirmLabel: 'Delete',
      confirmColor: AppColors.danger,
    );
    if (confirmed != true || !mounted) return;

    final error = await context.read<DocumentsProvider>().deleteDocument(
      doc.id,
    );
    if (!mounted) return;
    if (error != null) {
      _showError(error);
      return;
    }
    _toast('Document deleted');
  }

  Widget _documents(DocumentsProvider provider) {
    final folder = provider.selectedFolder;
    final documents = provider.documents
        .where(
          (d) => _matches(_documentSearch, [
        d.title,
        d.description,
        d.folderName,
      ]),
    )
        .toList();
    return _list(provider.loadDocuments, [
      _toolbar(
        _documentSearch,
        'Search documents',
        'Add Document',
            () => _openDocumentDialog(),
      ),
      if (folder != null)
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InputChip(
              avatar: const Icon(Icons.folder_rounded, size: 18),
              label: Text(folder.name),
              deleteButtonTooltipMessage: 'Show all documents',
              onDeleted: () => provider.selectFolder(null),
            ),
          ),
        ),
      if (provider.documentsError != null)
        _empty('Documents unavailable', provider.documentsError!)
      else if (provider.documents.isEmpty && !provider.isDocumentsLoading)
        _empty('No documents', 'Documents will appear here.')
      else if (documents.isEmpty && _documentSearch.text.trim().isNotEmpty)
          _empty('No matches', 'Try a different search.')
        else
          for (final doc in documents) _documentCard(doc),
    ]);
  }

  Widget _documentCard(OrgDocument doc) {
    final date = doc.expiresOn;
    final canDownload = doc.allowDownload && doc.attachmentUrl.isNotEmpty;
    final expires = date == null
        ? '-'
        : '${date.year}-${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: _decoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                // Tap the name to download, when downloading is allowed.
                child: GestureDetector(
                  onTap: canDownload
                      ? () => _download(doc.attachmentUrl)
                      : null,
                  child: Text(
                    doc.title,
                    style: _text(
                      14,
                      weight: FontWeight.w800,
                      color: AppColors.appColor,
                    ),
                  ),
                ),
              ),
              if (_canAddFolder) ...[
                IconButton(
                  tooltip: 'Edit document',
                  onPressed: () => _openDocumentDialog(doc),
                  icon: const Icon(Icons.edit_outlined, size: 20),
                ),
                IconButton(
                  tooltip: 'Delete document',
                  onPressed: () => _deleteDocument(doc),
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                ),
              ],
            ],
          ),
          if (doc.description.isNotEmpty)
            Text(doc.description, style: _text(12)),
          const Divider(height: 20, color: AppColors.border),
          _detail(
            'Acknowledgement required',
            _pill(
              doc.acknowledgementRequired ? 'Yes' : 'No',
              doc.acknowledgementRequired ? AppColors.green : AppColors.muted,
            ),
          ),
          _detail(
            'Views / Acknowledgement',
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${doc.acknowledged} of ${doc.audience}',
                  style: _text(12),
                ),
                const SizedBox(width: 8),
                _pill(
                  doc.acknowledgementRequired ? 'Acknowledged' : 'Viewed',
                  AppColors.appColor,
                ),
              ],
            ),
          ),
          _detail('Expires on', Text(expires, style: _text(12))),
          _detail(
            'File size',
            Text(doc.fileSize.isEmpty ? '-' : doc.fileSize, style: _text(12)),
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, Widget value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: _text(11, color: AppColors.muted)),
        ),
        value,
      ],
    ),
  );

  Widget _pill(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: _text(10, weight: FontWeight.w800, color: color),
    ),
  );
}
typedef _Option = ({String id, String name});

class _AddFolderDialog extends StatefulWidget {
  const _AddFolderDialog({this.folder});

  /// Null when adding a new folder.
  final OrgFolder? folder;

  @override
  State<_AddFolderDialog> createState() => _AddFolderDialogState();
}

class _AddFolderDialogState extends State<_AddFolderDialog> {
  static const _departments = 'Departments';
  static const _locations = 'Locations';
  static const _businessUnits = 'Business units';

  // Locations are the company branches (sent as branchIds).
  static const _sources = {
    _departments: ApiConstants.departments,
    _locations: ApiConstants.branches,
    _businessUnits: ApiConstants.businessUnits,
  };

  final _name = TextEditingController();
  final _description = TextEditingController();
  final Map<String, List<_Option>> _options = {};
  final Map<String, String> _loadErrors = {};
  final Map<String, Set<String>> _selected = {
    for (final key in _sources.keys) key: <String>{},
  };
  bool _wholeCompany = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    final folder = widget.folder;
    if (folder != null) {
      _name.text = folder.name;
      _description.text = folder.description;
      _wholeCompany = folder.allCompany;
      _selected[_departments]!.addAll(folder.departmentIds);
      _selected[_locations]!.addAll(folder.branchIds);
      _selected[_businessUnits]!.addAll(folder.businessUnitIds);
    }
    for (final key in _sources.keys) {
      _load(key);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _load(String key) async {
    try {
      final list = await context.read<DocumentsProvider>().loadAudience(
        _sources[key]!,
      );
      if (mounted) setState(() => _options[key] = list);
    } catch (e) {
      debugPrint('$key LOAD ERROR: $e');
      if (!mounted) return;
      setState(
            () => _loadErrors[key] = e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<void> _save() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter folder name');
      return;
    }

    if (!_wholeCompany && _selected.values.every((ids) => ids.isEmpty)) {
      setState(() => _error = 'Select at least one group');
      return;
    }

    List<String> ids(String key) =>
        _wholeCompany ? <String>[] : _selected[key]!.toList();

    final error = await context.read<DocumentsProvider>().saveFolder(
      id: widget.folder?.id,
      name: _name.text,
      description: _description.text,
      allCompany: _wholeCompany,
      departmentIds: ids(_departments),
      branchIds: ids(_locations),
      businessUnitIds: ids(_businessUnits),
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, true);
  }

  Widget _audienceRadio(String label, bool value, bool saving) {
    void select(bool? _) => setState(() {
      _wholeCompany = value;
      _error = null;
    });

    return InkWell(
      onTap: saving ? null : () => select(value),
      borderRadius: BorderRadius.circular(8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Radio<bool>(
            value: value,
            groupValue: _wholeCompany,
            activeColor: AppColors.appColor,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            onChanged: saving ? null : select,
          ),
          Text(label, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  Widget _checkOption(_Option option, Set<String> selected, bool saving) {
    void toggle() => setState(() {
      if (!selected.remove(option.id)) selected.add(option.id);
      _error = null;
    });

    return InkWell(
      onTap: saving ? null : toggle,
      borderRadius: BorderRadius.circular(8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Checkbox(
            value: selected.contains(option.id),
            activeColor: AppColors.appColor,
            visualDensity: VisualDensity.compact,
            onChanged: saving ? null : (_) => toggle(),
          ),
          Flexible(
            child: Text(option.name, style: const TextStyle(fontSize: 13)),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }

  /// A bordered box with its title sitting on the top edge.
  Widget _group(String key, bool saving) {
    final options = _options[key];
    final loadError = _loadErrors[key];
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.border),
    );

    final Widget content;
    if (loadError != null) {
      content = Row(
        children: [
          Expanded(
            child: Text(
              loadError,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            ),
          ),
          TextButton(
            onPressed: () {
              setState(() => _loadErrors.remove(key));
              _load(key);
            },
            child: const Text('Try again'),
          ),
        ],
      );
    } else if (options == null) {
      content = const LinearProgressIndicator();
    } else if (options.isEmpty) {
      content = const Text('None available', style: TextStyle(fontSize: 12));
    } else {
      content = Wrap(
        spacing: 4,
        children: [
          for (final option in options)
            _checkOption(option, _selected[key]!, saving),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: key,
          labelStyle: const TextStyle(color: AppColors.muted),
          floatingLabelBehavior: FloatingLabelBehavior.always,
          contentPadding: const EdgeInsets.fromLTRB(8, 14, 8, 8),
          border: border,
          enabledBorder: border,
        ),
        child: SizedBox(width: double.infinity, child: content),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saving = context.watch<DocumentsProvider>().isSavingFolder;

    return AppDialogShell(
      title: widget.folder == null ? 'Add folder' : 'Edit folder',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppDialogLabel('Folder name'),
          const SizedBox(height: 6),
          TextField(
            controller: _name,
            enabled: !saving,
            decoration: appDialogFieldDecoration(hint: 'Policies'),
          ),
          const SizedBox(height: 12),
          const AppDialogLabel('Description'),
          const SizedBox(height: 6),
          TextField(
            controller: _description,
            enabled: !saving,
            minLines: 2,
            maxLines: 4,
            decoration: appDialogFieldDecoration(hint: 'Description'),
          ),
          const SizedBox(height: 12),
          const AppDialogLabel('Who can see this folder'),
          const SizedBox(height: 6),
          Wrap(
            children: [
              _audienceRadio('Whole company', true, saving),
              _audienceRadio('Selected groups', false, saving),
            ],
          ),
          if (!_wholeCompany)
            for (final key in _sources.keys) _group(key, saving),
          const SizedBox(height: 8),
          if (_error != null)
            Text(
              _error!,
              style: const TextStyle(color: AppColors.danger, fontSize: 12),
            ),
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

class _DocumentDialog extends StatefulWidget {
  const _DocumentDialog({this.document});

  /// Null when adding a new document.
  final OrgDocument? document;

  @override
  State<_DocumentDialog> createState() => _DocumentDialogState();
}

class _DocumentDialogState extends State<_DocumentDialog> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  DateTime? _expiresOn;
  bool _acknowledgementRequired = false;
  bool _allowDownload = true;
  String? _folderId;
  String? _filePath;
  String? _fileName;
  String? _error;

  @override
  void initState() {
    super.initState();
    final doc = widget.document;
    if (doc != null) {
      _name.text = doc.title;
      _description.text = doc.description;
      _expiresOn = doc.expiresOn;
      _acknowledgementRequired = doc.acknowledgementRequired;
      _allowDownload = doc.allowDownload;
    } else {
      _folderId = context.read<DocumentsProvider>().selectedFolder?.id;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  String _two(int n) => n.toString().padLeft(2, '0');

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiresOn ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) setState(() => _expiresOn = picked);
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
    );
    if (result.isEmpty || !mounted) return;
    final file = result.first;
    setState(() {
      if (file.path == null) {
        _error = 'Could not read the selected file';
      } else {
        _filePath = file.path;
        _fileName = file.name;
        _error = null;
      }
    });
  }

  Future<void> _save() async {
    if (widget.document == null && _folderId == null) {
      setState(() => _error = 'Select a folder');
      return;
    }
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Enter document name');
      return;
    }

    final date = _expiresOn;
    final error = await context.read<DocumentsProvider>().saveDocument(
      id: widget.document?.id,
      folderId: _folderId,
      name: _name.text,
      description: _description.text,
      expiresOn: date == null
          ? ''
          : '${date.year}-${_two(date.month)}-${_two(date.day)}',
      acknowledgementRequired: _acknowledgementRequired,
      allowDownload: _allowDownload,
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

  Widget _check(String label, bool value, ValueChanged<bool>? onChanged) =>
      InkWell(
        onTap: onChanged == null ? null : () => onChanged(!value),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(
              value: value,
              activeColor: AppColors.appColor,
              visualDensity: VisualDensity.compact,
              onChanged: onChanged == null
                  ? null
                  : (v) => onChanged(v ?? false),
            ),
            Flexible(child: Text(label, style: const TextStyle(fontSize: 13))),
            const SizedBox(width: 8),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DocumentsProvider>();
    final saving = provider.isSavingDocument;
    final date = _expiresOn;
    // Adding from "all documents" needs a folder choice.
    final needsFolder =
        widget.document == null && provider.selectedFolder == null;

    return AppDialogShell(
      title: widget.document == null ? 'Add document' : 'Edit document',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (needsFolder) ...[
            const AppDialogLabel('Folder'),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              value: _folderId,
              isExpanded: true,
              decoration: appDialogFieldDecoration(hint: 'Select folder'),
              items: [
                for (final folder in provider.folders)
                  DropdownMenuItem(value: folder.id, child: Text(folder.name)),
              ],
              onChanged: saving
                  ? null
                  : (value) => setState(() => _folderId = value),
            ),
            const SizedBox(height: 12),
          ],
          const AppDialogLabel('Document name'),
          const SizedBox(height: 6),
          TextField(
            controller: _name,
            enabled: !saving,
            decoration: appDialogFieldDecoration(),
          ),
          const SizedBox(height: 12),
          const AppDialogLabel('Description'),
          const SizedBox(height: 6),
          TextField(
            controller: _description,
            enabled: !saving,
            decoration: appDialogFieldDecoration(),
          ),
          const SizedBox(height: 12),
          const AppDialogLabel('Expires on'),
          const SizedBox(height: 6),
          InkWell(
            onTap: saving ? null : _pickDate,
            child: InputDecorator(
              decoration: appDialogFieldDecoration(),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      date == null
                          ? 'dd/mm/yyyy'
                          : '${_two(date.day)}/${_two(date.month)}/${date.year}',
                    ),
                  ),
                  const Icon(Icons.calendar_today_outlined, size: 16),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const AppDialogLabel('Attachment (JPG, PNG or PDF)'),
          const SizedBox(height: 6),
          CustomPaint(
            foregroundPainter: _DashedBorder(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.appColor.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  TextButton(
                    onPressed: saving ? null : _pickFile,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.appColor,
                      backgroundColor: AppColors.appColor.withValues(
                        alpha: 0.1,
                      ),
                    ),
                    child: const Text('Choose file'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _fileName ??
                          (widget.document?.attachmentUrl.isNotEmpty == true
                              ? 'Current file kept'
                              : 'No file chosen'),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            children: [
              _check(
                'Acknowledgement required',
                _acknowledgementRequired,
                saving
                    ? null
                    : (v) => setState(() => _acknowledgementRequired = v),
              ),
              _check(
                'Allow download',
                _allowDownload,
                saving ? null : (v) => setState(() => _allowDownload = v),
              ),
            ],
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

class _DashedBorder extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.appColor.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      );
    for (final metric in path.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 8) {
        canvas.drawPath(metric.extractPath(at, at + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}