import 'package:flutter_test/flutter_test.dart';
import 'package:libsignal_client/libsignal_client.dart';

void main() {
  test('Identity key store basic test', () {
    final identity = IdentityKeyPair.generate();
    print('Generated identity: ${identity.publicKey.publicKey.serialize().length} bytes');
    
    final store = InMemoryIdentityKeyStore(
      identityKeyPair: identity,
      localRegistrationId: 12345,
    );
    
    print('Getting identity key pair...');
    final retrieved = store.getIdentityKeyPair();
    print('Retrieved identity: ${retrieved.publicKey.publicKey.serialize().length} bytes');
    
    expect(retrieved.publicKey.publicKey.serialize(), equals(identity.publicKey.publicKey.serialize()));
    expect(store.getLocalRegistrationId(), equals(12345));
  });
}
