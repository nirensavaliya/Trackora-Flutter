import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:provider/provider.dart';
import 'package:trackora/core/constants/app_colors.dart';
import 'package:trackora/core/widgets/app_loader.dart';

import '../../../core/widgets/workforce_app_bar.dart';
import '../../../data/models/designation_model.dart';
import '../providers/designation_provider.dart';
import 'package:trackora/core/constants/App_Font.dart';

class DesignationView extends StatefulWidget {
  const DesignationView({super.key});

  @override
  State<DesignationView> createState() => _DesignationViewState();
}

class _DesignationViewState extends State<DesignationView> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final provider = context.read<DesignationProvider>();
      provider.search('');
      provider.load();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DesignationProvider>();

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      resizeToAvoidBottomInset: false,
      appBar: WorkforceAppBar(
        title: 'Designations',
        showAction: false,
        onTap: () {},
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.appColor,
        foregroundColor: Colors.white,
        onPressed: provider.isLoading ? null : () => _openForm(),
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New designation',
          style: TextStyle(fontFamily: FontFamily.poppinsSemiBold, fontSize: 14),
        ),
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 15, 15, 10),
                child: TextField(
                  controller: _searchController,
                  onChanged: provider.search,
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsMedium,
                    fontSize: 14,
                    color: Color(0xFF1F2A30),
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search designations',
                    hintStyle: const TextStyle(
                      fontFamily: FontFamily.poppinsRegular,
                      fontSize: 14,
                      color: AppColors.textGrey,
                    ),
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: provider.query.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              _searchController.clear();
                              provider.search('');
                            },
                          ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    enabledBorder: _border(
                      AppColors.textGrey.withValues(alpha: 0.20),
                    ),
                    focusedBorder: _border(AppColors.appColor),
                  ),
                ),
              ),
              Expanded(child: _buildList(provider)),
            ],
          ),
          if (provider.isLoading) const AppLoaderOverlay(),
        ],
      ),
    );
  }

  OutlineInputBorder _border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: color),
  );

  Widget _buildList(DesignationProvider provider) {
    final items = provider.items;

    return RefreshIndicator(
      color: AppColors.appColor,
      onRefresh: provider.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(15, 0, 15, 90),
        children: [
          if (provider.error != null) ...[
            const SizedBox(height: 30),
            Text(
              provider.error!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: FontFamily.poppinsMedium,
                fontSize: 13,
                color: AppColors.danger,
              ),
            ),
            TextButton(
              onPressed: provider.load,
              child: const Text(
                'Retry',
                style: TextStyle(
                  fontFamily: FontFamily.poppinsSemiBold,
                  color: AppColors.appColor,
                ),
              ),
            ),
          ] else if (items.isEmpty && !provider.isLoading) ...[
            const SizedBox(height: 60),
            const Text(
              'No designations found',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: FontFamily.poppinsMedium,
                fontSize: 14,
                color: AppColors.textGrey,
              ),
            ),
          ],
          for (final item in items)
            _DesignationCard(
              item: item,
              onRename: () => _openForm(item),
              onDelete: () => _confirmDelete(item),
            ),
        ],
      ),
    );
  }

  Future<void> _openForm([Designation? item]) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final provider = context.read<DesignationProvider>();
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DesignationDialog(provider: provider, item: item),
    );
    if (saved == true && mounted) {
      _toast(item == null ? 'Designation added' : 'Designation renamed');
    }
  }

  Future<void> _confirmDelete(Designation item) async {
    final provider = context.read<DesignationProvider>();
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Delete designation?',
          style: TextStyle(
            fontFamily: FontFamily.poppinsBold,
            fontSize: 17,
            color: Color(0xFF1F2A30),
          ),
        ),
        content: Text(
          '"${item.name}" will be deleted.',
          style: const TextStyle(
            fontFamily: FontFamily.poppinsRegular,
            fontSize: 14,
            color: Color(0xFF1F2A30),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Cancel',
              style: TextStyle(
                fontFamily: FontFamily.poppinsSemiBold,
                color: AppColors.textGrey,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Delete',
              style: TextStyle(
                fontFamily: FontFamily.poppinsSemiBold,
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
    if (yes != true) return;

    final error = await provider.delete(item);
    if (!mounted) return;
    _toast(error ?? 'Designation deleted', isError: error != null);
  }

  void _toast(String message, {bool isError = false}) {
    Fluttertoast.showToast(
      msg: message,
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.BOTTOM,
      backgroundColor: isError ? AppColors.danger : AppColors.appColor,
      textColor: Colors.white,
    );
  }
}

class _DesignationCard extends StatelessWidget {
  const _DesignationCard({
    required this.item,
    required this.onRename,
    required this.onDelete,
  });

  final Designation item;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final people = item.employeeCount == 1 ? 'person' : 'people';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textGrey.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: AppColors.appColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.badge_outlined,
              color: AppColors.appColor,
              size: 23,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsBold,
                    fontSize: 14,
                    color: Color(0xFF1F2A30),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.employeeCount} $people',
                  style: const TextStyle(
                    fontFamily: FontFamily.poppinsRegular,
                    fontSize: 12,
                    color: AppColors.textGrey,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Rename',
            onPressed: onRename,
            icon: const Icon(Icons.edit_outlined, color: AppColors.appColor),
          ),
          IconButton(
            tooltip: 'Delete',
            onPressed: onDelete,
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }
}

class _DesignationDialog extends StatefulWidget {
  const _DesignationDialog({required this.provider, this.item});

  final DesignationProvider provider;
  final Designation? item;

  @override
  State<_DesignationDialog> createState() => _DesignationDialogState();
}

class _DesignationDialogState extends State<_DesignationDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final _nameFocus = FocusNode();
  Animation<double>? _animation;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.item?.name ?? '');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_animation != null) return;
    _animation = ModalRoute.of(context)!.animation!
      ..addStatusListener(_onDialogOpened);
  }

  void _onDialogOpened(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      _nameFocus.requestFocus();
    }
  }

  @override
  void dispose() {
    _animation?.removeStatusListener(_onDialogOpened);
    _nameFocus.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final item = widget.item;
    if (item != null && item.name == name) {
      Navigator.pop(context, false);
      return;
    }

    setState(() => _saving = true);
    final error = item == null
        ? await widget.provider.create(name)
        : await widget.provider.rename(item, name);
    if (!mounted) return;

    if (error == null) {
      Navigator.pop(context, true);
      return;
    }

    setState(() => _saving = false);
    Fluttertoast.showToast(
      msg: error,
      backgroundColor: AppColors.danger,
      textColor: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isRename = widget.item != null;

    return PopScope(
      canPop: !_saving,
      child: Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 8, 16),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isRename ? 'Rename designation' : 'New designation',
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsBold,
                          fontSize: 18,
                          color: AppColors.appColor,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _saving
                          ? null
                          : () => Navigator.pop(context, false),
                      icon: const Icon(Icons.close_rounded, size: 22),
                      color: AppColors.textGrey,
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 10, top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Name',
                        style: TextStyle(
                          fontFamily: FontFamily.poppinsSemiBold,
                          fontSize: 12,
                          color: Color(0xFF1F2A30),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _nameController,
                        focusNode: _nameFocus,
                        enabled: !_saving,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _save(),
                        style: const TextStyle(
                          fontFamily: FontFamily.poppinsMedium,
                          fontSize: 14,
                          color: Color(0xFF1F2A30),
                        ),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                            ? 'Name is required'
                            : null,
                        decoration: InputDecoration(
                          hintText: 'Enter designation name',
                          hintStyle: const TextStyle(
                            fontFamily: FontFamily.poppinsRegular,
                            fontSize: 13,
                            color: AppColors.textGrey,
                          ),
                          errorStyle: const TextStyle(
                            fontFamily: FontFamily.poppinsRegular,
                            fontSize: 12,
                            color: AppColors.danger,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF5F8F7),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 13,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFE2E8E6),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFE2E8E6),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.appColor,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () => Navigator.pop(context, false),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.appColor,
                                side: const BorderSide(
                                  color: AppColors.appColor,
                                ),
                                minimumSize: const Size.fromHeight(46),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(
                                  fontFamily: FontFamily.poppinsSemiBold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _saving ? null : _save,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.appColor,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                minimumSize: const Size.fromHeight(46),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _saving
                                  ? const SizedBox(
                                      height: 18,
                                      width: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Save',
                                      style: TextStyle(
                                        fontFamily: FontFamily.poppinsSemiBold,
                                        fontSize: 14,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
