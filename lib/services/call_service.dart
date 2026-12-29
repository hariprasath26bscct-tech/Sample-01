import 'package:url_launcher/url_launcher.dart';

class CallService {
  static Uri dialerUri(String phoneNumber) {
    final normalized = phoneNumber.replaceAll(RegExp(r'[^+0-9]'), '');
    return Uri(scheme: 'tel', path: normalized);
  }

  static Future<bool> call(String phoneNumber) =>
      launchUrl(dialerUri(phoneNumber));
}
