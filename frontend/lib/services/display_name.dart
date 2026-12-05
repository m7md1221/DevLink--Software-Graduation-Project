import '../l10n/language.dart';

/// A person's name as shown in the app: their profile nickname, or "New member". Never their email.
String nameOrFallback(String? nickname) {
  final name = nickname?.trim() ?? '';
  return name.isEmpty ? tr('New member') : name;
}

/// The display name from a sign-in or /me response (`displayName`, null until a profile exists).
String displayNameOf(Map<String, dynamic> data) => nameOrFallback(data['displayName'] as String?);
