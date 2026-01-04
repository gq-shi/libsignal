# SessionCipher Implementation Status

## Current State

The SessionCipher API is defined but not fully functional yet due to a fundamental limitation: **FFI does not support callbacks in the same way that JNI and Node-API do**.

## The Problem

The Signal Protocol's encrypt/decrypt operations are asynchronous and require Store callbacks:

```rust
// Rust signature
async fn message_encrypt(
    ptext: &[u8],
    protocol_address: &ProtocolAddress,
    session_store: &mut dyn SessionStore,  // ❌ Requires callbacks
    identity_key_store: &mut dyn IdentityKeyStore,  // ❌ Requires callbacks
    now: Timestamp,
    csprng: &mut dyn CryptoRng,
) -> Result<CiphertextMessage>
```

- **Java/Kotlin**: JNI supports passing object references and calling methods on them
- **Node.js**: Node-API supports JavaScript object callbacks
- **Dart/Flutter**: FFI only supports C function pointers, not complex object callbacks

## Implementation Options

### Option 1: FFI Callback Bridge ⭐ RECOMMENDED (1-2 weeks)

**Approach**: Implement a C callback bridge layer

**Architecture**:
```
Dart Store Implementation
    ↓
Dart-to-C callback registration
    ↓
C callback bridge
    ↓
Rust protocol functions
```

**Pros**:
- Complete protocol implementation
- Async Store operations
- Matches other platforms
- Production-ready

**Cons**:
- Complex FFI implementation
- Requires C bridge code
- 1-2 weeks development time

**Files to create**:
- `rust/bridge/ffi/src/store_callbacks.rs` - Rust callback handler
- `flutter/lib/src/native/store_bridge.dart` - Dart callback registration
- `flutter/lib/src/session_cipher_impl.dart` - Full implementation

### Option 2: Direct Session Manipulation (CURRENT - Partial)

**Approach**: Manually manage session state in Dart

**What works**:
```dart
// Load session
final session = await sessionStore.loadSession(address);

// Serialize/deserialize
final bytes = session.serialize();
final restored = SessionRecord.deserialize(bytes);

// Store back
await sessionStore.storeSession(address, session);
```

**What doesn't work**:
```dart
// ❌ This requires FFI callbacks
final cipher = SessionCipher(...);
await cipher.encrypt(message);  // UnimplementedError
```

**Pros**:
- Already implemented
- Good for testing session storage
- No FFI callback complexity

**Cons**:
- Cannot encrypt/decrypt messages
- Manual session management
- Not production-ready

### Option 3: Pure Dart Protocol (2-3 weeks)

**Approach**: Re-implement Double Ratchet in Dart

**Pros**:
- Full Dart control
- No FFI complexity
- Educational

**Cons**:
- 2-3 weeks development
- Protocol expertise required
- Large maintenance burden
- Security audit needed

## Next Steps

### For MVP (Recommended)

Implement **Option 1: FFI Callback Bridge**

1. **Week 1: C Bridge Layer**
   ```c
   // C callback vtable for Store operations
   typedef struct {
       void* context;  // Dart callback handle
       int (*load_session)(void* context, const char* name, uint32_t device_id, uint8_t** out);
       int (*store_session)(void* context, const char* name, uint32_t device_id, const uint8_t* data, size_t len);
       // ...
   } StoreCallbacks;
   
   // Register Dart callbacks
   void register_store_callbacks(StoreCallbacks* callbacks);
   ```

2. **Week 1-2: Rust Integration**
   ```rust
   // Implement Store traits using C callbacks
   struct FfiSessionStore {
       callbacks: &'static StoreCallbacks,
   }
   
   #[async_trait]
   impl SessionStore for FfiSessionStore {
       async fn load_session(&self, address: &ProtocolAddress) -> Result<Option<SessionRecord>> {
           // Call C callback which calls Dart
       }
   }
   ```

3. **Week 2: Dart Implementation**
   ```dart
   // Register Dart Store callbacks
   void _registerStoreCallbacks(SessionStore store) {
       final callbacks = StoreCallbacks(
           loadSession: Pointer.fromFunction(_loadSessionCallback),
           storeSession: Pointer.fromFunction(_storeSessionCallback),
       );
       Ffi.instance.bindings.registerStoreCallbacks(callbacks);
   }
   
   // Implement SessionCipher
   class SessionCipher {
       Future<CiphertextMessage> encrypt(Uint8List message) async {
           _registerStoreCallbacks(sessionStore);
           return await Ffi.instance.sessionCipherEncrypt(...);
       }
   }
   ```

### For Testing (Current)

Use **Option 2: Direct Session Manipulation**

```dart
// You can test Store implementations
test('Store can save and load sessions', () async {
    final store = InMemorySessionStore();
    final address = ProtocolAddress('alice', 1);
    
    // Create and store a session
    final session = SessionRecord.deserialize(sessionBytes);
    await store.storeSession(address, session);
    
    // Load it back
    final loaded = await store.loadSession(address);
    expect(loaded, isNotNull);
});
```

## Current Files

✅ **Completed**:
- `lib/src/stores.dart` - Store interfaces
- `lib/src/stores_impl.dart` - In-memory implementations
- `lib/src/session_cipher.dart` - API definition
- `lib/src/session_record.dart` - Session state management
- `lib/src/pre_key_record.dart` - PreKey management
- `lib/src/signed_pre_key_record.dart` - Signed PreKey management

❌ **Blocked (needs FFI callbacks)**:
- `SessionCipher.encrypt()` - Throws UnimplementedError
- `SessionCipher.decrypt()` - Throws UnimplementedError
- `SessionCipher.decryptPreKey()` - Throws UnimplementedError
- `SessionBuilder.processPreKeyBundle()` - Not yet implemented

⏳ **In Progress**:
- `lib/src/messages.dart` - Message types (placeholders only)

## Comparison with Other Platforms

### Java (works with JNI)
```java
public class SessionCipher {
    public CiphertextMessage encrypt(byte[] paddedMessage) {
        // JNI can call Java Store methods
        return Native.SessionCipher_EncryptMessage(
            paddedMessage,
            remoteAddress.nativeHandle(),
            sessionStore,  // ← Java object, JNI handles callbacks
            identityKeyStore,
            now.toEpochMilli()
        );
    }
}
```

### Node.js (works with Node-API)
```typescript
export async function signalEncrypt(
  message: Uint8Array,
  address: ProtocolAddress,
  sessionStore: SessionStore,  // ← JS object, NAPI handles callbacks
  identityStore: IdentityKeyStore,
  now: Date = new Date()
): Promise<CiphertextMessage> {
  return await Native.SessionCipher_EncryptMessage(
    message, address, sessionStore, identityStore, now.getTime()
  );
}
```

### Flutter (needs callback bridge)
```dart
// Current: UnimplementedError
Future<CiphertextMessage> encrypt(Uint8List message) async {
  throw UnimplementedError('Requires FFI callback bridge');
}

// After FFI bridge implementation:
Future<CiphertextMessage> encrypt(Uint8List message) async {
  _registerStoreCallbacks(sessionStore, identityKeyStore);
  return await Ffi.instance.sessionCipherEncrypt(
    message, remoteAddress, DateTime.now().millisecondsSinceEpoch
  );
}
```

## Testing Strategy

### Phase 1: Store Testing (Current) ✅
```dart
test('InMemorySessionStore works', () async {
  final store = InMemorySessionStore();
  final address = ProtocolAddress('alice', 1);
  
  // Test storage
  await store.storeSession(address, session);
  final loaded = await store.loadSession(address);
  expect(loaded, isNotNull);
});
```

### Phase 2: Protocol Testing (After FFI bridge)
```dart
test('SessionCipher encrypts and decrypts', () async {
  // Establish session
  final aliceCipher = SessionCipher(...);
  final bobCipher = SessionCipher(...);
  
  // Encrypt
  final ciphertext = await aliceCipher.encrypt(message);
  
  // Decrypt
  final plaintext = await bobCipher.decrypt(ciphertext);
  expect(plaintext, equals(message));
});
```

## Decision

**Recommendation**: Proceed with Option 1 (FFI Callback Bridge)

**Rationale**:
1. Only complete solution for production use
2. Matches architecture of Java/Node implementations
3. 1-2 weeks is acceptable for core functionality
4. Enables full Signal Protocol support

**Alternative**: If time is critical, document current limitations and ship with:
- Working Store implementations
- Manual session state management
- Clear documentation that encrypt/decrypt requires future work

## References

- Rust implementation: `rust/protocol/src/session_cipher.rs`
- Java implementation: `java/shared/java/org/signal/libsignal/protocol/SessionCipher.java`
- Node implementation: `node/ts/index.ts` (signalEncrypt function)
- FFI limitations: https://dart.dev/guides/libraries/c-interop
