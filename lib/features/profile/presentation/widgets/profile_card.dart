import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/sanitizers/input_sanitizer.dart';
import '../../../../core/utils/app_failure.dart';
import '../../../../core/validators/auth_validators.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../books/presentation/providers/books_providers.dart';
import '../providers/profile_providers.dart';

class ProfileCard extends ConsumerStatefulWidget {
  const ProfileCard({super.key});

  @override
  ConsumerState<ProfileCard> createState() => _ProfileCardState();
}

class _ProfileCardState extends ConsumerState<ProfileCard> {
  final _nameController = TextEditingController();
  bool _initialized = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final validation = AuthValidators.name(_nameController.text);
    if (!validation.isValid) return;
    final messenger = ScaffoldMessenger.of(context);
    await ref.read(profileControllerProvider.notifier).updateProfile(
          fullName: InputSanitizer.sanitize(_nameController.text),
          avatarUrl: ref.read(profileControllerProvider).value?.avatarUrl,
        );
    final state = ref.read(profileControllerProvider);
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(state.hasError
            ? AppFailure.profile.message
            : 'Profile updated.'),
      ),
    );
  }

  Future<void> _pickAvatar() async {
    final messenger = ScaffoldMessenger.of(context);
    final image = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 768,
      imageQuality: 82,
    );
    if (image == null) return;
    final bytes = await image.readAsBytes();
    await ref.read(profileControllerProvider.notifier).uploadAndSetAvatar(
          bytes: bytes,
          fileName: image.name,
        );
    // Ensure latest profile is loaded so UI shows the updated avatar URL.
    await ref.read(profileControllerProvider.notifier).load();
    final state = ref.read(profileControllerProvider);
    if (!mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(state.hasError
            ? AppFailure.profile.message
            : 'Profile photo updated.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileControllerProvider);
    final booksAsync = ref.watch(booksControllerProvider);

    return profileState.when(
      loading: () => const Card(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (_, __) => Card(
        child: ListTile(
          leading: const Icon(Icons.error_outline_rounded),
          title: const Text('Profile unavailable'),
          subtitle: const Text('Something went wrong.'),
          trailing: IconButton(
            tooltip: 'Retry profile',
            onPressed: () => ref.read(profileControllerProvider.notifier).load(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ),
      ),
      data: (profile) {
        if (profile == null) return const SizedBox.shrink();
        if (!_initialized) {
          _nameController.text = profile.fullName;
          _initialized = true;
        }
        final nameValidation = AuthValidators.name(_nameController.text);
        
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundImage: profile.avatarUrl == null ||
                              profile.avatarUrl!.isEmpty
                          ? null
                          : NetworkImage(profile.avatarUrl!),
                      child: profile.avatarUrl == null ||
                              profile.avatarUrl!.isEmpty
                          ? const Icon(Icons.person_rounded)
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.email,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Private Supabase account',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Upload profile photo',
                      onPressed: _pickAvatar,
                      icon: const Icon(Icons.photo_camera_outlined),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _nameController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Full name',
                    prefixIcon: const Icon(Icons.badge_outlined),
                    errorText:
                        _nameController.text.isEmpty ? null : nameValidation.error,
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: nameValidation.isValid ? _save : null,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Save Profile'),
                ),
                const SizedBox(height: 16),
                
                // Reading stats section
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  'Reading Stats',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                booksAsync.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(8.0),
                      child: SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ),
                  error: (_, __) => Text(
                    'Stats unavailable',
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                  data: (booksState) {
                    return Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _StatItem(label: 'Total', value: booksState.totalBooks),
                        _StatItem(label: 'Reading', value: booksState.readingBooks),
                        _StatItem(label: 'Finished', value: booksState.finishedBooks),
                        _StatItem(label: 'Want to Read', value: booksState.wantToReadBooks),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.read(authControllerProvider.notifier).signOut(),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('Log Out'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          '$value',
          style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.primary,
              ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
        ),
      ],
    );
  }
}
