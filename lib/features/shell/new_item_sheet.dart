import 'package:flutter/material.dart';

enum NewItemOption { createFolder, uploadFile, uploadMedia }

class NewItemSheet extends StatelessWidget {
  final void Function(NewItemOption option) onSelected;

  const NewItemSheet({super.key, required this.onSelected});

  static Future<NewItemOption?> show(BuildContext context) {
    return showModalBottomSheet<NewItemOption>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => NewItemSheet(
        onSelected: (opt) => Navigator.of(ctx).pop(opt),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Buat baru',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _OptionButton(
                  icon: Icons.create_new_folder_outlined,
                  label: 'Folder',
                  onTap: () => onSelected(NewItemOption.createFolder),
                ),
                _OptionButton(
                  icon: Icons.upload_file_outlined,
                  label: 'Upload File',
                  onTap: () => onSelected(NewItemOption.uploadFile),
                ),
                _OptionButton(
                  icon: Icons.photo_library_outlined,
                  label: 'Foto/Video',
                  onTap: () => onSelected(NewItemOption.uploadMedia),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _OptionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _OptionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: const Color(0xFFEFF3F8),
              child: Icon(icon, color: const Color(0xFF1F1F1F)),
            ),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }
}
