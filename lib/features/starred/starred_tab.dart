import 'package:flutter/material.dart';
import '../../core/models/drive_file.dart';
import '../../core/theme/drive_theme.dart';
import '../preview/file_preview_screen.dart';
import '../widgets/file_actions_sheet.dart';
import '../widgets/file_list_tile.dart';

class StarredTab extends StatelessWidget {
  final List<DriveFile> files;
  final void Function(DriveFile file, FileAction action)? onFileAction;
  final void Function(DriveFile file)? onOpenFile;

  const StarredTab({
    super.key,
    required this.files,
    this.onFileAction,
    this.onOpenFile,
  });

  @override
  Widget build(BuildContext context) {
    if (files.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada file berbintang',
          style: TextStyle(color: DriveTheme.textSecondary),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 120),
      itemCount: files.length,
      itemBuilder: (ctx, i) {
        final f = files[i];
        return FileListTile(
          file: f,
          onTap: () => onOpenFile != null
              ? onOpenFile!(f)
              : Navigator.of(ctx).push(
                  MaterialPageRoute(builder: (_) => FilePreviewScreen(file: f)),
                ),
          onMoreTap: () async {
            final action = await FileActionsSheet.show(ctx, f);
            if (action != null) onFileAction?.call(f, action);
          },
          onDelete: () => onFileAction?.call(f, FileAction.delete),
        );
      },
    );
  }
}
