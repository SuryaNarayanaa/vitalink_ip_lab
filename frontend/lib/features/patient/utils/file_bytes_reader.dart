import 'dart:typed_data';

import 'file_bytes_reader_stub.dart'
    if (dart.library.io) 'file_bytes_reader_io.dart' as impl;

Future<Uint8List?> readFileBytesFromPath(String? path) =>
    impl.readFileBytesFromPath(path);
