// lib/services/file_download_service.dart
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';

class FileDownloadService {
  static final Dio _dio = Dio();

  // Get the local directory path to save files
  static Future<String> get _localPath async {
    final directory = await getApplicationDocumentsDirectory();
    return directory.path;
  }

  // Check if a file already exists locally
  static Future<File?> getLocalFile(String fileName) async {
    final path = await _localPath;
    final file = File('$path/$fileName');
    if (await file.exists()) {
      return file;
    }
    return null;
  }

  // Download a file from a URL and save it locally
  static Future<File?> downloadFile(String url, String fileName) async {
    try {
      final path = await _localPath;
      final file = File('$path/$fileName');
      
      print('Downloading from $url to ${file.path}');
      
      await _dio.download(
        url,
        file.path,
      );
      
      print('Download complete');
      return file;
    } catch (e) {
      print('Error downloading file: $e');
      return null;
    }
  }

  // Open a local file using the device's default application
  static Future<void> openFile(File file) async {
    try {
      final result = await OpenFilex.open(file.path);
      print('OpenFile result: ${result.message}');
    } catch (e) {
      print('Error opening file: $e');
    }
  }
}