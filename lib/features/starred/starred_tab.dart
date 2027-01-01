import 'package:flutter/material.dart';
import '../../core/models/drive_file.dart';
import '../../core/theme/drive_theme.dart';
import '../preview/file_preview_screen.dart';
import '../widgets/file_actions_sheet.dart';
import '../widgets/file_list_tile.dart';

class StarredTab extends StatefulWidget {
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
  State<StarredTab> createState() => _StarredTabState();
}

class _StarredTabState extends State<StarredTab> {
  final Set<String> _dismissedKeys = {};

  @override
  Widget build(BuildContext context) {
    final visibleFiles = widget.files
        .where((f) => !_dismissedKeys.contains('${f.chatId}_${f.messageId}'))
        .toList();
    if (visibleFiles.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada file berbintang',
          style: TextStyle(color: DriveTheme.textSecondary),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 120),
      itemCount: visibleFiles.length,
      itemBuilder: (ctx, i) {
        final f = visibleFiles[i];
        return FileListTile(
          file: f,
          onTap: () => widget.onOpenFile != null
              ? widget.onOpenFile!(f)
              : Navigator.of(ctx).push(
                  MaterialPageRoute(builder: (_) => FilePreviewScreen(file: f)),
                ),
          onMoreTap: () async {
            final action = await FileActionsSheet.show(ctx, f);
            if (action != null) widget.onFileAction?.call(f, action);
          },
          onDelete: () {
            setState(() => _dismissedKeys.add('${f.chatId}_${f.messageId}'));
            widget.onFileAction?.call(f, FileAction.delete);
          },
        );
      },
    );
  }
}
