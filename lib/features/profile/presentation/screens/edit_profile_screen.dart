import 'package:cinelog/core/constants.dart';
import 'package:cinelog/core/errors/app_exception.dart';
import 'package:cinelog/core/utils/validators.dart';
import 'package:cinelog/core/widgets/error_view.dart';
import 'package:cinelog/core/widgets/loading_view.dart';
import 'package:cinelog/features/profile/presentation/providers/profile_providers.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Screen for editing the current user's profile.
class EditProfileScreen extends ConsumerStatefulWidget {
  /// Creates an [EditProfileScreen].
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _nameController = TextEditingController();
  final _bioController = TextEditingController();
  bool _initialized = false;
  String _initialName = '';
  String _initialBio = '';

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
    await ref
        .read(profileEditorProvider.notifier)
        .saveProfile(
          displayName: _nameController.text.trim(),
          bio: _bioController.text.trim(),
        );
    if (!mounted) return;
    final state = ref.read(profileEditorProvider);
    if (state.hasError) {
      final err = state.error;
      final msg = err is AppException ? err.message : 'Something went wrong.';
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      return;
    }
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profile updated')));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final saving = ref.watch(profileEditorProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: profileAsync.when(
        loading: () => const LoadingView(),
        error: (e, _) => ErrorView(
          message: 'Could not load profile.',
          onRetry: () => ref.invalidate(profileProvider),
        ),
        data: (profile) {
          _init(profile?.displayName ?? '', profile?.bio ?? '');
          final nameError = validateDisplayName(_nameController.text);
          final bioError = validateBio(_bioController.text);
          final canSave = _changed && _valid && !saving;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _nameController,
                maxLength: Constants.displayNameMaxLength,
                decoration: InputDecoration(
                  labelText: 'Display name',
                  errorText: _nameController.text.isEmpty ? null : nameError,
                ),
                onChanged: (_) => setState(() {}),
                enabled: !saving,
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
                enabled: !saving,
              ),
              const SizedBox(height: 24),
              if (saving) ...[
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
