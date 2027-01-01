import 'package:flutter/material.dart';
import '../../core/models/drive_file.dart';
import '../preview/file_preview_screen.dart';
import '../widgets/file_list_tile.dart';

class DriveSearchDelegate extends SearchDelegate<DriveFile?> {
  final List<DriveFile> files;

  DriveSearchDelegate({required this.files})
      : super(searchFieldLabel: 'Cari di Drive');

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () => query = '',
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) => _buildList(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildList(context);

  Widget _buildList(BuildContext context) {
    final q = query.trim().toLowerCase();
    final matches = q.isEmpty
        ? files
        : files
            .where((f) => f.displayName.toLowerCase().contains(q))
            .toList();

    if (matches.isEmpty) {
      return const Center(child: Text('Tidak ada file yang cocok'));
    }

    return ListView.builder(
      itemCount: matches.length,
      itemBuilder: (ctx, i) {
        final f = matches[i];
        return FileListTile(
          file: f,
          onTap: () {
            Navigator.of(ctx).push(
              MaterialPageRoute(builder: (_) => FilePreviewScreen(file: f)),
            );
          },
        );
      },
    );
  }
}
