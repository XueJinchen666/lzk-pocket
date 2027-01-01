// 备份文件读写：Android/iOS 可用，Web 预览用占位实现。
export 'backup_service_stub.dart'
    if (dart.library.io) 'backup_service_io.dart';
