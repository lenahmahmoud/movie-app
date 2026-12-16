// Edit profile screen: change display name and bio.

import 'package:cinelog/constants.dart';
import 'package:cinelog/errors.dart';
import 'package:cinelog/models/user_profile.dart';
import 'package:cinelog/services/profile_service.dart';
import 'package:cinelog/validators.dart';
import 'package:cinelog/widgets/error_view.dart';
import 'package:cinelog/widgets/loading_view.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final ProfileService _profileService = ProfileService();
  final _nameController = TextEditingController();
  final _bioController = TextEditingController();

  bool _initialized = false;
  String _initialName = '';
  String _initialBio = '';
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _init(String name, String bio) {
    if (_initialized) return;
    _initialized = true;
    _initialName = name;
    _initialBio = bio;
    _nameController.text = name;
    _bioController.text = bio;
  }

  bool get _changed =>
      _nameController.text.trim() != _initialName.trim() ||
      _bioController.text.trim() != _initialBio.trim();

  bool get _valid =>
      validateDisplayName(_nameController.text) == null &&
      validateBio(_bioController.text) == null;

  Future<void> _save() async {
    final nameError = validateDisplayName(_nameController.text);
    final bioError = validateBio(_bioController.text);
    if (nameError != null || bioError != null) {
      setState(() {});
      return;
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() => _saving = true);
    try {
      await _profileService.updateProfile(
        uid,
        _nameController.text.trim(),
        _bioController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Profile updated')));
      Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(friendlyErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: uid == null
          ? const ErrorView(message: 'Please sign in.')
          : StreamBuilder<UserProfile?>(
              stream: _profileService.watchProfile(uid),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !_initialized) {
                  return const LoadingView();
                }
                if (snapshot.hasError && !_initialized) {
                  return ErrorView(
                    message: 'Could not load profile.',
                    onRetry: () => setState(() {}),
                  );
                }

                final profile = snapshot.data;
                _init(profile?.displayName ?? '', profile?.bio ?? '');
                final nameError = validateDisplayName(_nameController.text);
                final bioError = validateBio(_bioController.text);
                final canSave = _changed && _valid && !_saving;

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    TextField(
                      controller: _nameController,
                      maxLength: Constants.displayNameMaxLength,
                      decoration: InputDecoration(
                        labelText: 'Display name',
                        errorText: _nameController.text.isEmpty
                            ? null
                            : nameError,
                      ),
                      onChanged: (_) => setState(() {}),
                      enabled: !_saving,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _bioController,
                      maxLength: Constants.bioMaxLength,
                      minLines: 3,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: 'Bio',
                        alignLabelWithHint: true,
                        errorText: bioError,
                      ),
                      onChanged: (_) => setState(() {}),
                      enabled: !_saving,
                    ),
                    const SizedBox(height: 24),
                    if (_saving) ...[
                      const LinearProgressIndicator(),
                      const SizedBox(height: 12),
                      Text(
                        'Saving profile and updating your reviews...',
                        style: Theme.of(context).textTheme.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                    ],
                    FilledButton(
                      onPressed: canSave ? _save : null,
                      child: const Text('Save'),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
