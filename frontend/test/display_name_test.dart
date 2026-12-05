import 'package:devlink/services/display_name.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the display name is the nickname, or New member, never the email', () {
    expect(displayNameOf({'displayName': ' Lina ', 'email': 'lina@example.test'}), 'Lina');
    expect(displayNameOf({'displayName': null, 'email': 'lina@example.test'}), 'New member');
    expect(displayNameOf({'displayName': '   ', 'email': 'lina@example.test'}), 'New member');
    expect(displayNameOf({'email': 'lina@example.test'}), 'New member');
    expect(nameOrFallback(''), 'New member');
    expect(nameOrFallback('Yousef'), 'Yousef');
  });
}
