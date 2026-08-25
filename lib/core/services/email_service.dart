import 'dart:io';

class EmailService {
  static Future<bool> sendReportEmail({
    required String recipientEmail,
    required String subject,
    required String bodyText,
    File? attachmentFile,
  }) async {
    await Future.delayed(const Duration(milliseconds: 800));
    return true;
  }
}
