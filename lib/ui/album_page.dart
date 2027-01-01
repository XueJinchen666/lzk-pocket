import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_scope.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../data/models.dart';
import '../services/photo_picker.dart';
import 'widgets/dialogs.dart';
import 'widgets/soft_card.dart';

/// App 自己的相册：只展示存进本 App Hive 的图片，不读取系统相册。
class AlbumPage extends StatelessWidget {
  const AlbumPage({super.key});

  Future<void> _addPhoto(BuildContext context) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('拍照'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('从相册选择'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null || !context.mounted) return;
    final store = AppScope.of(context);
    final picked = await pickPhoto(source);
    if (picked == null || !context.mounted) return;
    final controller = TextEditingController(
      text: picked.name.replaceAll(RegExp(r'\.[A-Za-z0-9]+$'), ''),
    );
    final name = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('给图片起个名字'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 24,
          decoration: const InputDecoration(hintText: '比如：购物小票'),
          onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('保存到 App 相册'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null) return;
    await store.addPhoto(name: name, base64: picked.base64);
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final photos = store.photos;
    return Scaffold(
      appBar: AppBar(
        title: const Text('App 相册'),
        actions: [
          IconButton(
            tooltip: '添加图片',
            onPressed: () => _addPhoto(context),
            icon: const Icon(Icons.add_photo_alternate_outlined),
          ),
        ],
      ),
      body: photos.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.photo_library_outlined,
                      size: 44,
                      color: AppColors.hint,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '还没有保存图片',
                      style: TextStyle(fontSize: 16, color: AppColors.ink),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '这里只会显示你主动存进小金库的图片，不会读取手机里其他照片。',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.hint,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => _addPhoto(context),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('添加第一张图片'),
                    ),
                  ],
                ),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.82,
              ),
              itemCount: photos.length,
              itemBuilder: (context, i) => _PhotoCard(photo: photos[i]),
            ),
    );
  }
}

class _PhotoCard extends StatelessWidget {
  const _PhotoCard({required this.photo});

  final PhotoItem photo;

  @override
  Widget build(BuildContext context) {
    final bytes = base64Decode(photo.base64);
    return SoftCard(
      padding: EdgeInsets.zero,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => PhotoViewPage(photo: photo)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              child: Image.memory(
                bytes,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
            child: Text(
              photo.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class PhotoViewPage extends StatelessWidget {
  const PhotoViewPage({super.key, required this.photo});

  final PhotoItem photo;

  Future<void> _rename(BuildContext context) async {
    final controller = TextEditingController(text: photo.name);
    final next = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('重命名'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 24,
          decoration: const InputDecoration(hintText: '图片名称'),
          onSubmitted: (v) => Navigator.of(dialogContext).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(controller.text),
            child: const Text('保存'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (next == null || !context.mounted) return;
    await AppScope.of(context).renamePhoto(photo.id, next);
  }

  Future<void> _delete(BuildContext context) async {
    final ok = await showConfirmDialog(
      context,
      title: '删除这张图片？',
      message: '删除后无法恢复，图片也会从 App 相册里移除。',
      confirmLabel: '删除',
      danger: true,
    );
    if (ok != true || !context.mounted) return;
    await AppScope.of(context).deletePhoto(photo.id);
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final photo =
        store.photos.where((p) => p.id == this.photo.id).firstOrNull ??
        this.photo;
    final bytes = Uint8List.fromList(base64Decode(photo.base64));
    return Scaffold(
      appBar: AppBar(title: Text(photo.name)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.memory(bytes, fit: BoxFit.contain),
          ),
          const SizedBox(height: 12),
          Text(
            '${photo.name} · ${dateTimeLabel(photo.createdAt)}',
            style: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => sharePhotoBase64(photo.base64, photo.name),
                  icon: const Icon(Icons.ios_share_rounded),
                  label: const Text('分享'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _rename(context),
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('重命名'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: () => _delete(context),
            style: TextButton.styleFrom(foregroundColor: AppColors.red),
            icon: const Icon(Icons.delete_outline_rounded),
            label: const Text('从 App 相册删除'),
          ),
          const SizedBox(height: 8),
          const Text(
            '图片只保存在这台手机上，分享时才会交给系统分享面板。',
            style: TextStyle(fontSize: 12, color: AppColors.hint),
          ),
        ],
      ),
    );
  }
}
