import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../models/user_model.dart';
import '../providers/auth_provider.dart';
import '../utils/app_colors.dart';
import '../utils/app_typography.dart';
import '../utils/profile_validation.dart';
import 'avatar_picker.dart';

class EditProfileSheet extends ConsumerStatefulWidget {
  final UserModel user;

  const EditProfileSheet({super.key, required this.user});

  static Future<void> show(BuildContext context, {required UserModel user}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: EditProfileSheet(user: user),
      ),
    );
  }

  @override
  ConsumerState<EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends ConsumerState<EditProfileSheet> {
  late final TextEditingController _fullNameController;
  late final TextEditingController _bioController;
  late final TextEditingController _usernameController;
  XFile? _avatar;
  bool _saving = false;
  final Map<String, String> _errors = {};

  @override
  void initState() {
    super.initState();
    _fullNameController = TextEditingController(
      text: widget.user.fullName ?? '',
    );
    _bioController = TextEditingController(text: widget.user.bio ?? '');
    _usernameController = TextEditingController(text: widget.user.username);
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _bioController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  bool _validate() {
    _errors.clear();
    final fullNameError = ProfileValidation.validateFullName(
      _fullNameController.text,
    );
    final bioError = ProfileValidation.validateBio(_bioController.text);
    final usernameError = ProfileValidation.validateUsername(
      _usernameController.text,
    );
    if (fullNameError != null) _errors['full_name'] = fullNameError;
    if (bioError != null) _errors['bio'] = bioError;
    if (usernameError != null) _errors['username'] = usernameError;
    return _errors.isEmpty;
  }

  Future<void> _submit() async {
    if (!_validate()) {
      setState(() {});
      return;
    }

    setState(() => _saving = true);
    final notifier = ref.read(authProvider.notifier);
    final success = await notifier.updateProfile(
      fullName: _fullNameController.text,
      bio: _bioController.text,
      username: _usernameController.text,
    );
    if (success && _avatar != null) {
      await notifier.updateAvatar(_avatar!);
    }
    if (!mounted) return;
    setState(() => _saving = false);

    final state = ref.read(authProvider);
    if (!success) {
      final message = state.errorMessage ?? 'Gagal menyimpan profil.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profil berhasil disimpan.')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sunting Profil', style: AppTypography.heading),
            const SizedBox(height: 4),
            Text(
              'Perbarui identitas dan foto profil kreator Anda.',
              style: AppTypography.caption.copyWith(
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: AvatarPicker(
                avatarUrl: widget.user.profilePictureUrl,
                onPicked: (file) => setState(() => _avatar = file),
              ),
            ),
            if (_avatar != null) ...[
              const SizedBox(height: 6),
              Center(
                child: Text(
                  'Foto baru siap diunggah setelah disimpan.',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            TextField(
              controller: _fullNameController,
              enabled: !_saving,
              maxLength: 100,
              decoration: InputDecoration(
                labelText: 'Nama lengkap',
                border: const OutlineInputBorder(),
                errorText: _errors['full_name'],
              ),
              style: AppTypography.bodyRegular,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _usernameController,
              enabled: !_saving,
              maxLength: 30,
              decoration: InputDecoration(
                labelText: 'Username',
                border: const OutlineInputBorder(),
                errorText: _errors['username'],
              ),
              style: AppTypography.bodyRegular,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _bioController,
              enabled: !_saving,
              maxLength: 500,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Bio',
                border: const OutlineInputBorder(),
                errorText: _errors['bio'],
              ),
              style: AppTypography.bodyRegular,
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _saving ? null : _submit,
                icon: _saving
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined, size: 18),
                label: Text(_saving ? 'Menyimpan...' : 'Simpan Perubahan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
