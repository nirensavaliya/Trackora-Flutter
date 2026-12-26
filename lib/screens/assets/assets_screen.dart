import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:trackora/data/models/asset_model.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/common_textfild.dart';
import '../../core/widgets/workforce_app_bar.dart';
import '../../data/models/asset_assign_request.dart';
import '../../data/models/asset_return_request.dart';
import 'provider/asset_provider.dart';

class AssetsScreen extends StatefulWidget {
  const AssetsScreen({super.key});

  @override
  State<AssetsScreen> createState() => _AssetsScreenState();
}

class _AssetsScreenState extends State<AssetsScreen>
    with SingleTickerProviderStateMixin {
  static const Color primary = Color(0xFF287C70);
  static const Color background = Color(0xFFF0F8F6);
  static const Color borderColor = Color(0xFFDCE8E4);
  static const Color textDark = Color(0xFF172522);
  static const Color textGrey = Color(0xFF75817D);

  static const Map<String, String> statusLabels = {
    'IN_STOCK': 'IN STOCK',
    'ISSUED': 'ISSUED',
    'REPAIR': 'IN REPAIR',
    'RETIRED': 'RETIRED',
  };

  final TextEditingController _searchController = TextEditingController();
  String? selectedStatus; // null means All
  String selectedSection = 'Assets';

  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _export() async {
    final message = await context.read<AssetProvider>().exportAssets();
    if (message != null) _pending(message);
  }

  Future<void> _openForm([AssetModel? asset]) async {
    final provider = context.read<AssetProvider>();

    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AssetFormDialog(
        asset: asset,
        onSubmit: asset == null ? provider.createAsset : provider.updateAsset,
      ),
    );

    if (saved == true) {
      _pending(asset == null ? 'Asset added' : 'Asset updated');
    }
  }

  Future<void> _openIssue(AssetModel asset) async {
    final issued = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => IssueAssetDialog(
        asset: asset,
        provider: context.read<AssetProvider>(),
      ),
    );

    if (issued == true) _pending('Asset issued');
  }

  Future<void> _openTakeBack(AssetModel asset) async {
    final returned = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          TakeBackDialog(asset: asset, provider: context.read<AssetProvider>()),
    );

    if (returned == true) _pending('Asset taken back');
  }

  void _pending(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  List<AssetModel> _filter(List<AssetModel> assets) {
    final query = _searchController.text.toLowerCase().trim();

    return assets.where((a) {
      final matchesSearch =
          query.isEmpty ||
          a.tag.toLowerCase().contains(query) ||
          a.name.toLowerCase().contains(query) ||
          a.serial.toLowerCase().contains(query);

      return matchesSearch &&
          (selectedStatus == null || a.status == selectedStatus);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AssetProvider>();

    return Scaffold(
      backgroundColor: background,
      appBar: WorkforceAppBar(
        title: 'Assets',
        actionLabel: 'Add Asset',
        showAction: true,
        decorated: true,
        onTap: _openForm,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: primary,
          onRefresh: provider.fetchAssets,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              _toolbar(provider),
              const SizedBox(height: 14),
              ..._content(provider),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _content(AssetProvider provider) {
    if (provider.isLoading && provider.assets.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.only(top: 60),
          child: Center(child: CircularProgressIndicator(color: primary)),
        ),
      ];
    }

    if (provider.errorMessage != null) {
      return [
        const SizedBox(height: 40),
        Text(provider.errorMessage!, textAlign: TextAlign.center),
        TextButton(onPressed: provider.fetchAssets, child: const Text('Retry')),
      ];
    }

    final data = _filter(provider.assets);

    if (data.isEmpty) {
      return const [
        SizedBox(height: 60),
        Text(
          'No assets found',
          textAlign: TextAlign.center,
          style: TextStyle(color: textGrey),
        ),
      ];
    }

    return data.map(_assetCard).toList();
  }

  Widget _sectionTabs() {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.start,

        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStateProperty.all(Colors.transparent),

        indicatorColor: primary,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: Colors.transparent,
        labelColor: primary,
        unselectedLabelColor: const Color(0xFF4F5956),
        labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        tabs: const [
          Tab(text: 'Assets'),
          Tab(text: 'Maintenance'),
          Tab(text: 'Incidents'),
          Tab(text: 'Disposals'),
          Tab(text: 'Vendors'),
          Tab(text: 'Categories'),
        ],
      ),
    );
  }

  Widget _toolbar(AssetProvider provider) {
    return Column(
      children: [
        _sectionTabs(),
        const SizedBox(height: 12),

        // Search + Add Asset
        Row(
          children: [
            Expanded(
              child: CommonTextField(
                controller: _searchController,
                hintText: 'Search tag, name, serial',
                prefix: const Icon(Icons.search, color: textGrey, size: 20),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(width: 5),
            Material(
              color: primary,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                onTap: _openForm,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'Add Assets',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: Container(
                height: 46,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    value: selectedStatus,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('All'),
                      ),
                      ...statusLabels.entries.map(
                        (e) => DropdownMenuItem<String?>(
                          value: e.key,
                          child: Text(e.value),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => selectedStatus = value);
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 5),
            Expanded(
              flex: 2,
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: provider.isExporting ? null : _export,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      border: Border.all(color: borderColor),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (provider.isExporting)
                          const SizedBox(
                            height: 17,
                            width: 17,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.appColor,
                            ),
                          )
                        else
                          const Icon(
                            Icons.file_download_outlined,
                            size: 19,
                            color: AppColors.appColor,
                          ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            provider.isExporting
                                ? 'Exporting...'
                                : 'Export Excel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.appColor,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _assetCard(AssetModel asset) {
    final cost = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 0,
    ).format(asset.cost);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor.withValues(alpha: 0.75)),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.035),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 7,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Container(
                  height: 38,
                  width: 38,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        primary.withValues(alpha: 0.14),
                        primary.withValues(alpha: 0.055),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    Icons.inventory_2_rounded,
                    color: primary,
                    size: 19,
                  ),
                ),
                const SizedBox(width: 6),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        asset.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: textDark,
                        ),
                      ),
                      Row(
                        children: [
                          _assetMetaLabel('TAG', asset.tag),
                          const SizedBox(width: 8),
                          _assetMetaLabel('TYPE', asset.type),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),
                _statusBadge(asset.status),
              ],
            ),
          ),

          // Details section
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 14),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F9F9),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Expanded(child: _info('SERIAL NUMBER', asset.serial)),
                Container(
                  height: 35,
                  width: 1,
                  color: borderColor,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                ),
                Expanded(child: _info('ASSET COST', cost)),
              ],
            ),
          ),

          // Assigned employee
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            child: Row(
              children: [
                Container(
                  height: 30,
                  width: 30,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0F3F3),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    size: 16,
                    color: textGrey,
                  ),
                ),
                const SizedBox(width: 5),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'HELD BY',
                        style: TextStyle(
                          fontSize: 9,
                          letterSpacing: 0.55,
                          color: textGrey,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        asset.holderName ?? 'Unassigned',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: textDark,
                        ),
                      ),
                      if (asset.issuedAt != null) ...[
                        Row(
                          children: [
                            Text(
                              'Issued: ${DateFormat('yyyy-MM-dd').format(asset.issuedAt!)}',
                              style: const TextStyle(
                                fontSize: 10,
                                color: textGrey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (asset.status == 'IN_STOCK') ...[
                  _assetActionButton(
                    label: 'Issue',
                    icon: Icons.output_rounded,
                    onTap: () => _openIssue(asset),
                    filled: false,
                  ),
                  const SizedBox(width: 5),
                ],

                if (asset.status == 'ISSUED') ...[
                  _assetActionButton(
                    label: 'Take back',
                    icon: Icons.keyboard_return_rounded,
                    onTap: () => _openTakeBack(asset),
                    filled: true,
                  ),
                  const SizedBox(width: 5),
                ],

                _assetActionButton(
                  label: 'Edit',
                  icon: Icons.edit_outlined,
                  onTap: () => _openForm(asset),
                  filled: asset.status != 'ISSUED',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _assetMetaLabel(String label, String value) {
    return Flexible(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label:',
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: textGrey,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              value.isEmpty ? '-' : value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _info(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 9,
                  letterSpacing: 0.45,
                  color: textGrey,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          value.isEmpty ? '-' : value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: textDark,
          ),
        ),
      ],
    );
  }

  Widget _statusBadge(String status) {
    const color = Color(0xFF2868B2);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Text(
        statusLabels[status] ?? status.replaceAll('_', ' '),
        style: const TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }


  Widget _assetActionButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    bool filled = false,
  }) {
    return Material(
      color: filled ? primary : const Color(0xFFF5F7F7),
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: filled ? primary : borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: filled ? Colors.white : textDark),
              const SizedBox(width: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: filled ? Colors.white : textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AssetFormDialog extends StatefulWidget {
  final AssetModel? asset;
  final Future<String?> Function(AssetModel) onSubmit;

  const AssetFormDialog({super.key, this.asset, required this.onSubmit});

  @override
  State<AssetFormDialog> createState() => _AssetFormDialogState();
}
class _AssetFormDialogState extends State<AssetFormDialog> {
  static const Color primary = Color(0xFF087F70);
  static const Color textDark = Color(0xFF26332F);
  static const Color textGrey = Color(0xFF65736E);
  static const Color borderColor = Color(0xFFDCE5E1);

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController tagController;
  late final TextEditingController nameController;
  late final TextEditingController typeController;
  late final TextEditingController serialController;
  late final TextEditingController costController;

  late DateTime purchaseDate;
  late String selectedStatus;

  bool get isEdit => widget.asset != null;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final asset = widget.asset;

    tagController = TextEditingController(text: asset?.tag ?? '');
    nameController = TextEditingController(text: asset?.name ?? '');
    typeController = TextEditingController(text: asset?.type ?? '');
    serialController = TextEditingController(text: asset?.serial ?? '');
    costController = TextEditingController(
      text: asset == null
          ? ''
          : asset.cost.toStringAsFixed(asset.cost % 1 == 0 ? 0 : 2),
    );

    purchaseDate = asset?.purchaseDate ?? DateTime.now();
    selectedStatus = asset?.status ?? 'IN_STOCK';
  }

  @override
  void dispose() {
    tagController.dispose();
    nameController.dispose();
    typeController.dispose();
    serialController.dispose();
    costController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogShell(
      title: isEdit ? 'Edit Asset' : 'Add Asset',
      maxWidth: 560,
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _fieldRow(
              _dialogField('Tag', tagController, 'Enter asset tag'),
              _dialogField('Type', typeController, 'Enter asset type'),
            ),
            const SizedBox(height: 17),

            _fieldRow(
              _dialogField('Name', nameController, 'Enter asset name'),
              _dialogField('Serial', serialController, 'Enter serial number'),
            ),
            const SizedBox(height: 17),

            _fieldRow(
              _dialogField(
                'Cost (₹)',
                costController,
                'Enter cost',
                number: true,
              ),
              _dateField(),
            ),

            if (isEdit) ...[const SizedBox(height: 17), _statusField()],

            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF5F3),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFFDAD4)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.redAccent,
                      size: 17,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.redAccent,
                          fontFamily: 'Inter_Medium',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 22),

            AppDialogActions(
              cancelLabel: 'Cancel',
              primaryLabel: isEdit ? 'Save Changes' : 'Add Asset',
              busy: _saving,
              onCancel: () => Navigator.pop(context),
              onPrimary: _save,
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldRow(Widget left, Widget right) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: 16),
        Expanded(child: right),
      ],
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Color(0xFF3D4945),
        ),
      ),
    );
  }

  Widget _dialogField(
    String label,
    TextEditingController controller,
    String hint, {
    bool number = false,
  }) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(label),
        TextFormField(
          controller: controller,
          keyboardType: number
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.text,
          inputFormatters: number
              ? [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))]
              : null,
          style: const TextStyle(fontSize: 13, color: textDark),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 12, color: Color(0xFFA0AAA5)),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 14,
            ),
            border: border(borderColor),
            enabledBorder: border(borderColor),
            focusedBorder: border(primary),
            errorBorder: border(Colors.redAccent),
            focusedErrorBorder: border(Colors.redAccent),
          ),
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.isEmpty) return 'Required';
            if (number && double.tryParse(text) == null) {
              return 'Invalid amount';
            }
            return null;
          },
        ),
      ],
    );
  }

  Widget _dateField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Purchased on'),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: _selectDate,
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    DateFormat('dd/MM/yyyy').format(purchaseDate),
                    style: const TextStyle(fontSize: 13, color: textDark),
                  ),
                ),
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: textGrey,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _selectDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: purchaseDate.isAfter(now) ? now : purchaseDate,
      firstDate: DateTime(2000),
      lastDate: now,
    );

    if (picked != null && mounted) {
      setState(() => purchaseDate = picked);
    }
  }

  Widget _statusField() {
    final options = <String, String>{
      'IN_STOCK': 'In Stock',
      'REPAIR': 'In Repair',
      'RETIRED': 'Retired',
    };

    options.putIfAbsent(
      selectedStatus,
      () => selectedStatus.replaceAll('_', ' '),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label('Status'),
        const SizedBox(height: 7),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selectedStatus,
              isExpanded: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: textGrey,
                size: 22,
              ),
              borderRadius: BorderRadius.circular(12),
              dropdownColor: Colors.white,
              style: const TextStyle(
                fontSize: 13,
                color: textDark,
                fontWeight: FontWeight.w600,
              ),
              items: options.entries.map((entry) {
                return DropdownMenuItem<String>(
                  value: entry.key,
                  child: Row(
                    children: [
                      Text(
                        entry.value,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: textDark,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
              selectedItemBuilder: (context) {
                return options.entries.map((entry) {
                  return Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      entry.value,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: textDark,
                      ),
                    ),
                  );
                }).toList();
              },
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedStatus = value;
                    _error = null;
                  });
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;

    final existing = widget.asset;
    final asset = AssetModel(
      id: existing?.id ?? '',
      tenantId: existing?.tenantId ?? '',
      tag: tagController.text.trim(),
      type: typeController.text.trim(),
      name: nameController.text.trim(),
      serial: serialController.text.trim(),
      cost: double.parse(costController.text.trim()),
      status: selectedStatus,
      purchaseDate: purchaseDate,
      notes: existing?.notes,
      holderName: existing?.holderName,
      issuedAt: existing?.issuedAt,
      createdAt: existing?.createdAt,
      updatedAt: existing?.updatedAt,
    );

    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await widget.onSubmit(asset);
    if (!mounted) return;

    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }
}

class IssueAssetDialog extends StatefulWidget {
  final AssetModel asset;

  /// Passed in because a dialog can't see the route's provider.
  final AssetProvider provider;

  const IssueAssetDialog({
    super.key,
    required this.asset,
    required this.provider,
  });

  @override
  State<IssueAssetDialog> createState() => _IssueAssetDialogState();
}
class _IssueAssetDialogState extends State<IssueAssetDialog> {
  static const Color textDark = Color(0xFF172522);
  static const Color borderColor = Color(0xFFDCE5E1);

  final _conditionController = TextEditingController(text: 'Good');

  String? _employeeId;
  DateTime _issuedAt = DateTime.now();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Wait for the first frame, as the provider notifies its listeners.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.provider.fetchEmployees();
    });
  }

  @override
  void dispose() {
    _conditionController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _issuedAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (picked != null && mounted) setState(() => _issuedAt = picked);
  }

  Future<void> _issue() async {
    if (_saving) return;

    if (_employeeId == null) {
      setState(() => _error = 'Please select an employee');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await widget.provider.issueAsset(
      widget.asset.id,
      AssetAssignRequest(
        employeeId: _employeeId!,
        issuedAt: _issuedAt,
        condition: _conditionController.text.trim(),
      ),
    );

    if (!mounted) return;

    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  BoxDecoration get _box => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(12),
    border: Border.all(color: borderColor),
  );

  Widget _field(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppDialogLabel(label),
        const SizedBox(height: 8),
        Container(
          height: 46,
          decoration: _box,
          alignment: Alignment.center,
          child: child,
        ),
      ],
    );
  }

  Widget _employeeField() {
    return ListenableBuilder(
      listenable: widget.provider,
      builder: (context, _) {
        final provider = widget.provider;

        if (provider.employeesError != null) {
          return _field(
            'Employee',
            TextButton(
              onPressed: provider.fetchEmployees,
              child: const Text('Could not load employees. Tap to retry'),
            ),
          );
        }

        return _field(
          'Employee',
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: provider.employees.any((e) => e.id == _employeeId)
                    ? _employeeId
                    : null,
                isExpanded: true,
                menuMaxHeight: 320,
                hint: Text(
                  provider.isEmployeesLoading
                      ? 'Loading employees...'
                      : provider.employees.isEmpty
                      ? 'No employees found'
                      : 'Select employee',
                  style: const TextStyle(
                    fontFamily: 'Inter_Regular',
                    fontSize: 13,
                    color: textDark,
                  ),
                ),
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
                style: const TextStyle(fontSize: 13, color: textDark),
                items: provider.employees.map((e) {
                  final name = e.user?.name ?? 'Unknown';
                  final code = e.employeeCode;

                  return DropdownMenuItem<String>(
                    value: e.id,
                    child: Text(
                      code == null ? name : '$name ($code)',
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
                onChanged: _saving
                    ? null
                    : (value) => setState(() {
                        _employeeId = value;
                        _error = null;
                      }),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogShell(
      title: 'Issue Asset',
      maxWidth: 560,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _employeeField(),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _field(
                  'Issued on',
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _saving ? null : _selectDate,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 13),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              DateFormat('dd/MM/yyyy').format(_issuedAt),
                              style: const TextStyle(
                                fontFamily: 'Inter_Regular',
                                fontSize: 13,
                                color: textDark,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 16,
                            color: AppColors.textGrey,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _field(
                  'Condition',
                  TextField(
                    controller: _conditionController,
                    enabled: !_saving,
                    style: const TextStyle(
                      fontFamily: 'Inter_Regular',
                      fontSize: 13,
                      color: textDark,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF5F3),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFFFFDAD4),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.redAccent,
                    size: 17,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        fontFamily: 'Inter_Medium',
                        fontSize: 12,
                        color: Colors.redAccent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 22),

          AppDialogActions(
            cancelLabel: 'Cancel',
            primaryLabel: 'Issue Asset',
            busy: _saving,
            onCancel: () => Navigator.pop(context),
            onPrimary: _issue,
          ),
        ],
      ),
    );
  }
}

class TakeBackDialog extends StatefulWidget {
  final AssetModel asset;

  /// Passed in because a dialog can't see the route's provider.
  final AssetProvider provider;

  const TakeBackDialog({
    super.key,
    required this.asset,
    required this.provider,
  });

  @override
  State<TakeBackDialog> createState() => _TakeBackDialogState();
}
class _TakeBackDialogState extends State<TakeBackDialog> {
  static const Color textDark = Color(0xFF172522);
  static const Color borderColor = Color(0xFFDCE5E1);

  final _conditionController = TextEditingController(text: 'Good');
  final _recoveryController = TextEditingController();

  DateTime _returnedAt = DateTime.now();
  String _status = 'IN_STOCK';
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _conditionController.dispose();
    _recoveryController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _returnedAt,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );

    if (picked != null && mounted) setState(() => _returnedAt = picked);
  }

  Future<void> _takeBack() async {
    if (_saving) return;

    final amountText = _recoveryController.text.trim();
    final amount = double.tryParse(amountText);

    if (amountText.isNotEmpty && amount == null) {
      setState(() => _error = 'Enter a valid recovery amount');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await widget.provider.returnAsset(
      widget.asset.id,
      AssetReturnRequest(
        returnedAt: _returnedAt,
        condition: _conditionController.text.trim(),
        status: _status,
        recoveryAmount: amount,
      ),
    );

    if (!mounted) return;

    if (error == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _saving = false;
        _error = error;
      });
    }
  }

  Widget _field(String label, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppDialogLabel(label),
        const SizedBox(height: 8),
        Container(
          height: 46,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor),
            color: const Color(0xFFF5F8F7),
          ),
          child: child,
        ),
      ],
    );
  }

  Widget _textInput(TextEditingController controller, {bool number = false}) {
    return TextField(
      controller: controller,
      enabled: !_saving,
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      inputFormatters: number
          ? [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))]
          : null,
      style: const TextStyle(fontSize: 13, color: textDark),
      decoration: const InputDecoration(
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 13),
      ),
    );
  }

  Widget _row(Widget left, Widget right) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: left),
        const SizedBox(width: 16),
        Expanded(child: right),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppDialogShell(
      title: 'Take Back Asset',
      maxWidth: 560,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Returned date and condition
          _row(
            _field(
              'Returned on',
              InkWell(
                onTap: _saving ? null : _selectDate,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          DateFormat('dd/MM/yyyy').format(_returnedAt),
                          style: const TextStyle(
                            fontFamily: 'Inter_Regular',
                            fontSize: 13,
                            color: textDark,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 16,
                        color: textDark,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _field(
              'Condition',
              _textInput(_conditionController),
            ),
          ),

          const SizedBox(height: 17),

          // Status and recovery amount
          _row(
            _field(
              'Goes to',
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 13),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _status,
                    isExpanded: true,
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: textDark,
                    ),
                    style: const TextStyle(
                      fontFamily: 'Inter_Regular',
                      fontSize: 13,
                      color: textDark,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'IN_STOCK',
                        child: Text('In Stock'),
                      ),
                      DropdownMenuItem(
                        value: 'REPAIR',
                        child: Text('In Repair'),
                      ),
                      DropdownMenuItem(
                        value: 'RETIRED',
                        child: Text('Retired'),
                      ),
                    ],
                    onChanged: _saving
                        ? null
                        : (value) {
                      if (value != null) {
                        setState(() => _status = value);
                      }
                    },
                  ),
                ),
              ),
            ),
            _field(
              'Recover from employee (₹, if damaged)',
              _textInput(_recoveryController, number: true),
            ),
          ),

          // Error message
          if (_error != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF5F3),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: const Color(0xFFFFDAD4),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.redAccent,
                    size: 17,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _error!,
                      style: const TextStyle(
                        fontFamily: 'Inter_Medium',
                        fontSize: 12,
                        color: Colors.redAccent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 22),

          // Actions
          AppDialogActions(
            cancelLabel: 'Cancel',
            primaryLabel: 'Take Back',
            busy: _saving,
            onCancel: () => Navigator.pop(context),
            onPrimary: _takeBack,
          ),
        ],
      ),
    );
  }
}