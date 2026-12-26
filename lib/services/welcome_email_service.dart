import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

class WelcomeEmailService {
  WelcomeEmailService._();

  static const String _smtpUsername = String.fromEnvironment('SMTP_USERNAME');
  static const String _smtpAppPassword = String.fromEnvironment('SMTP_APP_PASSWORD');

  static bool get isConfigured =>
      _smtpUsername.isNotEmpty && _smtpAppPassword.isNotEmpty;

  static Future<void> sendWelcomeEmail({
    required String recipientEmail,
    required String fullName,
  }) async {
    if (!isConfigured) {
      throw StateError('SMTP credentials are not configured in env.json.');
    }

    final smtpServer = gmail(_smtpUsername, _smtpAppPassword);
    final message = Message()
      ..from = Address(_smtpUsername, 'RePixel')
      ..recipients.add(recipientEmail.trim())
      ..subject = 'Welcome to RePixel — Pure clarity, pixel by pixel'
      ..text =
          'Hi $fullName,\n\n'
          'Welcome to RePixel! Please verify your email address in the app to '
          'unlock image denoising, DCAE experiments, and history tracking.\n\n'
          '— RePixel Team';

    await send(message, smtpServer);
  }
}