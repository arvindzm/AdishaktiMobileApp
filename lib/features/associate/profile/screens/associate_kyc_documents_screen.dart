import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../../../../core/storage/session_storage.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../employee/live_camera_dialog.dart';
import '../models/associate_kyc_model.dart';
import '../models/associate_profile_model.dart';
import '../services/associate_kyc_service.dart';
import '../services/associate_profile_service.dart';

/// Associate "KYC Documents" – same form as the web portal (Update KYC Details):
/// Personal Details, Bank Details, Document Details (Aadhar*, PAN*, 5 image uploads).
class AssociateKycDocumentsScreen extends StatefulWidget {
  const AssociateKycDocumentsScreen({super.key});

  @override
  State<AssociateKycDocumentsScreen> createState() => _AssociateKycDocumentsScreenState();
}

/// One picked image (bytes kept for preview – works on web and phone).
class _PickedDoc {
  const _PickedDoc(this.file, this.bytes);
  final XFile file;
  final Uint8List bytes;
}

class _AssociateKycDocumentsScreenState extends State<AssociateKycDocumentsScreen> {
  static const _relations = ['Father', 'Mother', 'Husband', 'Wife', 'Guardian'];
  static const _maxBytes = 5 * 1024 * 1024;
  static const _serverRoot = 'http://192.168.1.4:5001';

  final _formKey = GlobalKey<FormState>();

  final _firstName = TextEditingController();
  final _lastName = TextEditingController();
  final _mobile = TextEditingController();
  final _email = TextEditingController();
  final _fatherName = TextEditingController();
  final _address = TextEditingController();

  final _accountNo = TextEditingController();
  final _bankName = TextEditingController();
  final _bankBranch = TextEditingController();
  final _ifsc = TextEditingController();

  final _aadhaarNo = TextEditingController();
  final _panNo = TextEditingController();

  String? _relation;
  String _associateId = '';

  // key = field name sent to the server
  final Map<String, _PickedDoc?> _docs = {
    'aadharFront': null,
    'aadharBack': null,
    'panImage': null,
    'profilePic': null,
    'signature': null,
  };

  AssociateKycModel _kyc = const AssociateKycModel();
  bool _isLoading = true;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadKycData();
  }

  @override
  void dispose() {
    for (final c in [_firstName, _lastName, _mobile, _email, _fatherName, _address, _accountNo, _bankName, _bankBranch, _ifsc, _aadhaarNo, _panNo]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _loadKycData() async {
    setState(() => _isLoading = true);
    _associateId = (await SessionStorage.getUserId()) ?? '';
    try {
      final results = await Future.wait<Object?>([
        AssociateKycService.fetchKycDetails(),
        AssociateProfileService.fetchProfile().then<Object?>((p) => p).catchError((_) => null),
      ]);
      final kyc = results[0] as AssociateKycModel;
      final pr = results[1] as AssociateProfileModel?;
      String or(String a, String? b) => a.isNotEmpty ? a : (b ?? '');

      if (!mounted) return;
      setState(() {
        _kyc = kyc;
        if (kyc.loginId.isNotEmpty) _associateId = kyc.loginId;
        // KYC not submitted yet -> pre-fill from the registration profile
        _firstName.text = or(kyc.firstName, pr?.firstName);
        _lastName.text = or(kyc.lastName, pr?.lastName);
        _mobile.text = or(kyc.mobile, pr?.mobile);
        _email.text = or(kyc.email, pr?.email);
        _relation = kyc.relation.trim().isEmpty ? null : kyc.relation.trim();
        _fatherName.text = kyc.fatherName;
        _address.text = or(kyc.address, pr?.address);
        _accountNo.text = or(kyc.accountNumber, pr?.accountNumber);
        _bankName.text = or(kyc.bankName, pr?.bankName);
        _bankBranch.text = or(kyc.bankBranch, pr?.bankBranch);
        _ifsc.text = or(kyc.ifsc, pr?.ifsc);
        _aadhaarNo.text = kyc.aadhaarNo;
        _panNo.text = kyc.panNo.toUpperCase();
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _toast(String msg, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: error ? const Color(0xFFB4232C) : const Color(0xFF2F7D52),
    ));
  }

  Future<void> _pick(String key, String label) async {
    final source = await askPhotoSource(context, title: label, galleryLabel: 'Choose File');
    if (source == null || !mounted) return;
    try {
      final XFile? x = source == PhotoSource.camera
          ? await takeLivePhotoXFile(context, front: key == 'profilePic', hd: true, title: label, maxWidth: 1600, imageQuality: 85)
          : await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, maxHeight: 1600, imageQuality: 85);
      if (x == null) return;
      final name = x.name.toLowerCase();
      final okType = name.endsWith('.jpg') || name.endsWith('.jpeg') || name.endsWith('.png') || name.endsWith('.webp') ||
          (x.mimeType ?? '').contains('jpeg') || (x.mimeType ?? '').contains('png') || (x.mimeType ?? '').contains('webp');
      if (!okType) {
        _toast('Only JPG, PNG or WEBP images are allowed.', error: true);
        return;
      }
      final bytes = await x.readAsBytes();
      if (bytes.length > _maxBytes) {
        _toast('$label is larger than 5MB. Please choose a smaller image.', error: true);
        return;
      }
      if (!mounted) return;
      setState(() => _docs[key] = _PickedDoc(x, bytes));
    } catch (e) {
      _toast('Failed to pick image: $e', error: true);
    }
  }

  Future<void> _submitKyc() async {
    if (!_formKey.currentState!.validate()) {
      _toast('Please fill the required fields correctly.', error: true);
      return;
    }
    setState(() => _isSubmitting = true);

    final updated = _kyc.copyWith(
      loginId: _associateId,
      firstName: _firstName.text.trim(),
      lastName: _lastName.text.trim(),
      mobile: _mobile.text.trim(),
      email: _email.text.trim(),
      relation: _relation ?? '',
      fatherName: _fatherName.text.trim(),
      address: _address.text.trim(),
      accountNumber: _accountNo.text.trim(),
      bankName: _bankName.text.trim(),
      bankBranch: _bankBranch.text.trim(),
      ifsc: _ifsc.text.trim().toUpperCase(),
      aadhaarNo: _aadhaarNo.text.trim(),
      panNo: _panNo.text.trim().toUpperCase(),
    );

    final result = await AssociateKycService.submitKycDocuments(
      kyc: updated,
      documentFiles: {for (final e in _docs.entries) e.key: e.value?.file},
    );

    if (!mounted) return;
    final ok = result['success'] == true;
    if (ok) {
      final pending = _kyc.isVerified ? _kyc.kycOverallStatus : 'Verification Pending';
      final saved = updated.copyWith(kycOverallStatus: pending);
      AssociateKycService.current.value = saved; // dashboard banner hides right away
      setState(() {
        _kyc = saved;
        _docs.updateAll((_, __) => null);
      });
      // reload what the server saved (image URLs, status)
      AssociateKycService.fetchKycDetails().then((k) {
        if (mounted && k.isFilled) setState(() => _kyc = k);
        if (!k.isFilled) AssociateKycService.current.value = saved;
      }).catchError((_) {});
    }
    setState(() => _isSubmitting = false);
    _toast(result['message']?.toString() ?? (ok ? 'KYC details updated.' : 'KYC update failed.'), error: !ok);
  }

  // ───────────────────────── UI ─────────────────────────

  static const _border = Color(0xFFE3DAD3);
  static const _sectionBg = Color(0xFFF3EEEA);

  InputDecoration _dec(String hint) => InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: Color(0xFFA79C96), fontSize: 13),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: _border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.maroon, width: 1.6)),
      );

  Widget _label(String text, {bool required = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: text, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.text)),
          if (required) const TextSpan(text: ' *', style: TextStyle(color: Color(0xFFB4232C), fontWeight: FontWeight.w700)),
        ])),
      );

  Widget _field(
    String label,
    TextEditingController c, {
    String hint = '',
    bool required = false,
    int maxLines = 1,
    TextInputType? keyboard,
    List<TextInputFormatter>? formatters,
    TextCapitalization caps = TextCapitalization.none,
    String? Function(String)? validator,
  }) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _label(label, required: required),
      TextFormField(
        controller: c,
        maxLines: maxLines,
        keyboardType: keyboard,
        inputFormatters: formatters,
        textCapitalization: caps,
        style: const TextStyle(fontSize: 13.5),
        decoration: _dec(hint.isEmpty ? label : hint),
        validator: (v) {
          final t = (v ?? '').trim();
          if (required && t.isEmpty) return '$label is required';
          if (t.isEmpty) return null;
          return validator?.call(t);
        },
      ),
    ]);
  }

  Widget _relationField() {
    final items = [..._relations, if (_relation != null && !_relations.contains(_relation)) _relation!];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _label('Relation'),
      DropdownButtonFormField<String>(
        initialValue: _relation,
        isExpanded: true,
        hint: const Text('Select', style: TextStyle(fontSize: 13.5)),
        decoration: _dec('Select'),
        items: [for (final r in items) DropdownMenuItem(value: r, child: Text(r, style: const TextStyle(fontSize: 13.5)))],
        onChanged: (v) => setState(() => _relation = v),
      ),
    ]);
  }

  /// Responsive grid: 3 columns on wide screens, 2 on tablets, 1 on phones (same as web form).
  Widget _grid(List<Widget> children, {int maxCols = 3}) {
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      var cols = w >= 820 ? 3 : (w >= 520 ? 2 : 1);
      if (cols > maxCols) cols = maxCols;
      const gap = 14.0;
      final itemW = (w - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: 14,
        children: [for (final ch in children) SizedBox(width: itemW, child: ch)],
      );
    });
  }

  Widget _section(IconData icon, String title, Widget body) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(
          color: _sectionBg,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Icon(icon, size: 17, color: AppColors.text),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.text)),
          ]),
        ),
        Padding(padding: const EdgeInsets.all(14), child: body),
      ]),
    );
  }

  String? _networkUrl(String key) {
    final raw = switch (key) {
      'aadharFront' => _kyc.aadhaarFrontUrl,
      'aadharBack' => _kyc.aadhaarBackUrl,
      'panImage' => _kyc.panImageUrl,
      'profilePic' => _kyc.profilePictureUrl,
      _ => _kyc.signatureUrl,
    };
    final s = raw.trim().replaceAll('\\', '/');
    if (s.isEmpty) return null;
    if (s.startsWith('http') || s.startsWith('data:')) return s;
    return '$_serverRoot${s.startsWith('/') ? '' : '/'}$s';
  }

  Widget _uploadTile(String key, String label) {
    final picked = _docs[key];
    final url = _networkUrl(key);
    final fileText = picked != null ? picked.file.name : (url != null ? 'Already uploaded' : 'No file chosen');

    Widget preview;
    if (picked != null) {
      preview = Image.memory(picked.bytes, fit: BoxFit.cover, width: double.infinity, height: double.infinity);
    } else if (url != null) {
      preview = Image.network(url, fit: BoxFit.cover, width: double.infinity, height: double.infinity,
          errorBuilder: (_, __, ___) => const _NoFile(text: 'Uploaded'));
    } else {
      preview = const _NoFile(text: 'No file chosen');
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFBF8F6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text.rich(TextSpan(children: [
          TextSpan(text: label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.text)),
          const TextSpan(text: ' (Optional)', style: TextStyle(fontSize: 11, color: AppColors.muted)),
        ])),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(6), border: Border.all(color: _border)),
          child: Row(children: [
            InkWell(
              onTap: _isSubmitting ? null : () => _pick(key, label),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                decoration: const BoxDecoration(
                  color: Color(0xFFEFEAE6),
                  border: Border(right: BorderSide(color: _border)),
                ),
                child: const Text('Choose File', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(fileText, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
            if (picked != null)
              IconButton(
                tooltip: 'Remove',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close_rounded, size: 16, color: Color(0xFFB4232C)),
                onPressed: () => setState(() => _docs[key] = null),
              ),
          ]),
        ),
        const SizedBox(height: 6),
        Text('${picked == null ? 'No file chosen' : 'Selected'} (JPG, PNG, WEBP up to 5MB)',
            style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
        const SizedBox(height: 8),
        InkWell(
          onTap: _isSubmitting ? null : () => _pick(key, label),
          borderRadius: BorderRadius.circular(8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 110,
              width: double.infinity,
              decoration: BoxDecoration(color: Colors.white, border: Border.all(color: _border)),
              child: preview,
            ),
          ),
        ),
      ]),
    );
  }

  Widget _statusBadge(String label) {
    final l = label.toLowerCase();
    final (Color c, IconData i) = l.contains('verified')
        ? (const Color(0xFF2F7D52), Icons.verified_rounded)
        : l.contains('reject')
            ? (const Color(0xFFB4232C), Icons.cancel_outlined)
            : l.contains('pending')
                ? (const Color(0xFFB7832F), Icons.schedule_rounded)
                : (const Color(0xFF7D6E6A), Icons.error_outline_rounded);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), border: Border.all(color: c.withValues(alpha: 0.5))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(i, size: 15, color: c),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: c)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator(color: AppColors.maroon)),
      );
    }

    final digits = FilteringTextInputFormatter.digitsOnly;

    return Form(
      key: _formKey,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // Header (same as web: KYC Documents • Associate ID • status badge)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF3A2328), Color(0xFF5A2A33)]),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 10,
            spacing: 10,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.description_outlined, color: Color(0xFFF2C46D), size: 19),
                  SizedBox(width: 8),
                  Text('KYC Documents', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                ]),
                const SizedBox(height: 4),
                Text.rich(TextSpan(children: [
                  const TextSpan(text: 'Update KYC Details • Associate ID: ', style: TextStyle(color: Color(0xFFE8DCD8), fontSize: 12)),
                  TextSpan(text: _associateId.isEmpty ? '-' : _associateId.toUpperCase(),
                      style: const TextStyle(color: Color(0xFFF2C46D), fontSize: 12, fontWeight: FontWeight.w800)),
                ])),
              ]),
              _statusBadge(_kyc.statusLabel),
            ],
          ),
        ),
        if (_kyc.remarks.isNotEmpty && _kyc.isRejected) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFFFF2F2), borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFF0C8C8))),
            child: Text('Admin remarks: ${_kyc.remarks}', style: const TextStyle(color: Color(0xFFB4232C), fontSize: 12.5, fontWeight: FontWeight.w600)),
          ),
        ],
        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: _border)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 4,
              children: [
                Text('Update KYC Details', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.text)),
                Text('* Required Document Fields', style: TextStyle(fontSize: 12, color: Color(0xFFB4232C), fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 14),

            // 1. Personal Details
            _section(
              Icons.person_outline_rounded,
              'Personal Details',
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _grid([
                  _field('First Name', _firstName),
                  _field('Last Name', _lastName),
                  _field('Mobile No', _mobile,
                      keyboard: TextInputType.phone,
                      formatters: [digits, LengthLimitingTextInputFormatter(10)],
                      validator: (t) => t.length == 10 ? null : 'Enter a valid 10-digit mobile number'),
                  _field('Email', _email,
                      keyboard: TextInputType.emailAddress,
                      validator: (t) => RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(t) ? null : 'Enter a valid email'),
                  _relationField(),
                  _field("Father's Name", _fatherName),
                ]),
                const SizedBox(height: 14),
                _field('Address', _address, maxLines: 3),
              ]),
            ),
            const SizedBox(height: 14),

            // 2. Bank Details
            _section(
              Icons.account_balance_outlined,
              'Bank Details',
              _grid([
                _field('Account No', _accountNo, keyboard: TextInputType.number, formatters: [digits, LengthLimitingTextInputFormatter(20)]),
                _field('Bank Name', _bankName),
                _field('Bank Branch', _bankBranch),
                _field('IFSC', _ifsc,
                    caps: TextCapitalization.characters,
                    formatters: [LengthLimitingTextInputFormatter(11)],
                    validator: (t) => RegExp(r'^[A-Za-z]{4}0[A-Za-z0-9]{6}$').hasMatch(t) ? null : 'Enter a valid 11-character IFSC'),
              ], maxCols: 4),
            ),
            const SizedBox(height: 14),

            // 3. Document Details
            _section(
              Icons.badge_outlined,
              'Document Details',
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                _grid([
                  _field('Aadhar Number', _aadhaarNo,
                      required: true,
                      hint: 'Enter 12-digit Aadhar number',
                      keyboard: TextInputType.number,
                      formatters: [digits, LengthLimitingTextInputFormatter(12)],
                      validator: (t) => t.length == 12 ? null : 'Aadhar number must be 12 digits'),
                  _field('PAN Number', _panNo,
                      required: true,
                      hint: 'ENTER 10-CHARACTER PAN NUMBER',
                      caps: TextCapitalization.characters,
                      formatters: [FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')), LengthLimitingTextInputFormatter(10)],
                      validator: (t) => RegExp(r'^[A-Za-z]{5}[0-9]{4}[A-Za-z]$').hasMatch(t) ? null : 'Enter a valid PAN (e.g. ABCDE1234F)'),
                ], maxCols: 2),
                const SizedBox(height: 16),
                _grid([
                  _uploadTile('aadharFront', 'Aadhar Front'),
                  _uploadTile('aadharBack', 'Aadhar Back'),
                  _uploadTile('panImage', 'PAN Image'),
                  _uploadTile('profilePic', 'Profile Pic'),
                  _uploadTile('signature', 'Signature'),
                ]),
              ]),
            ),
            const SizedBox(height: 18),

            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.maroon,
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: _isSubmitting ? null : _submitKyc,
                icon: _isSubmitting
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.check_circle_outline_rounded, size: 20),
                label: Text(_isSubmitting ? 'Updating...' : 'Update KYC Details',
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 24),
      ]),
    );
  }
}

class _NoFile extends StatelessWidget {
  const _NoFile({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.file_upload_outlined, size: 20, color: AppColors.muted),
        const SizedBox(height: 4),
        Text(text, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
      ]),
    );
  }
}
