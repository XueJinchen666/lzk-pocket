import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../app_scope.dart';
import '../core/theme.dart';
import 'widgets/user_avatar.dart';

/// 个人资料编辑：名字和头像只保存在本机。
class ProfileEditPage extends StatefulWidget {
  ProfileEditPage({super.key});

  @override
  State<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends State<ProfileEditPage> {
  late final TextEditingController _name;
  late final TextEditingController _signature;
  String _avatar = '';
  bool _picking = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController();
    _signature = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final settings = AppScope.of(context).settings;
    _name.text = settings.displayName;
    _signature.text = settings.signature;
    _avatar = settings.avatarBase64;
  }

  @override
  void dispose() {
    _name.dispose();
    _signature.dispose();
    super.dispose();
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickAvatar() async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 82,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 1200 * 1024) {
        _toast('图片有点大，请换一张小一些的头像');
        return;
      }
      if (!mounted) return;
      setState(() => _avatar = base64Encode(bytes));
    } catch (_) {
      _toast('没有选到图片，请再试一次');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    final store = AppScope.of(context);
    await store.updateSettings(
      store.settings.copyWith(
        displayName: _name.text.trim(),
        avatarBase64: _avatar,
        signature: _signature.text.trim(),
      ),
    );
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: Text('个人资料')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20,
          24,
          20,
          30 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Center(
            child: GestureDetector(
              onTap: _pickAvatar,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  UserAvatar(avatarBase64: _avatar, size: 96),
                  Positioned(
                    right: -2,
                    bottom: -2,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: AppColors.ink,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.bg, width: 2),
                      ),
                      child: Icon(
                        Icons.camera_alt_outlined,
                        size: 16,
                        color: AppColors.bg,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: _picking ? null : _pickAvatar,
              icon: Icon(Icons.photo_library_outlined, size: 18),
              label: Text('从相册选择头像'),
            ),
          ),
          if (_avatar.isNotEmpty)
            Center(
              child: TextButton(
                onPressed: () => setState(() => _avatar = ''),
                child: Text('移除头像'),
              ),
            ),
          SizedBox(height: 18),
          Text(
            '名字',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          SizedBox(height: 8),
          TextField(
            controller: _name,
            maxLength: 20,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: '输入你的名字',
              prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
            ),
          ),
          SizedBox(height: 18),
          Text(
            '个人签名',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          SizedBox(height: 8),
          TextField(
            controller: _signature,
            maxLength: 30,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: '写一句话，会显示在分享卡片上',
              prefixIcon: Icon(Icons.draw_outlined, size: 20),
            ),
          ),
          SizedBox(height: 12),
          Text(
            '名字、头像和签名只保存在这台手机上，不会上传到任何地方。',
            style: TextStyle(fontSize: 12, color: AppColors.hint, height: 1.5),
          ),
          SizedBox(height: 28),
          FilledButton(onPressed: _save, child: Text('保存')),
        ],
      ),
    );
  }
}
