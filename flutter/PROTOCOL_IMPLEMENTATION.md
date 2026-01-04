# Protocol Functions Implementation Notes

## Current Status

The Protocol core functions (`signalEncrypt`, `signalDecrypt`, `signalDecryptPreKey`, `processPreKeyBundle`) require **FFI callback bridges** to work properly. These functions need to pass Dart Store implementations to C/Rust code, which requires a bidirectional FFI bridge.

## Why This Is Complex

1. **FFI Callbacks**: Dart → C → Rust → back to Dart
   - Rust bridge expects Store trait implementations
   - Need to create C callback structures (`FfiSessionStoreStruct`, etc.)
   - Dart callbacks must be wrapped and passed through FFI

2. **Async/Await**: The Rust functions are async
   - Need to handle Dart futures properly
   - Requires tokio runtime integration

3. **Memory Safety**: Crossing FFI boundaries
   - Careful lifetime management
   - Proper error propagation
   - Resource cleanup

## Implementation Approach

### Option 1: Full FFI Bridge (Recommended for Production)
**Time Estimate**: 1-2 weeks

Implement complete FFI callback bridge similar to Java JNI implementation:

1. Create C callback structures:
   ```c
   typedef struct {
       void* dart_obj;
       // Function pointers for each Store method
       void (*load_session)(void* obj, ...);
       void (*store_session)(void* obj, ...);
       // ... etc
   } FfiSessionStoreStruct;
   ```

2. Implement Dart callback wrappers
3. Handle async/await properly
4. Add comprehensive error handling
5. Write extensive tests

**Files to Create**:
- `lib/src/native/store_bridge.dart` - Dart side of bridge
- Native code changes in libsignal C bridge
- Extensive callback tests

### Option 2: SessionCipher Wrapper Class (Quick P0 Solution)
**Time Estimate**: 2-3 days

Create a `SessionCipher` class that manages store interactions:

```dart
class SessionCipher {
  final ProtocolAddress remoteAddress;
  final SessionStore sessionStore;
  final IdentityKeyStore identityKeyStore;
  // ... other stores
  
  Future<CiphertextMessage> encrypt(Uint8List message);
  Future<Uint8List> decrypt(SignalMessage message);
  Future<Uint8List> decryptPreKey(PreKeySignalMessage message);
}
```

This approach:
- Uses Dart-side logic for Store access
- Calls lower-level FFI functions that don't need callbacks
- Manages session state explicitly
- Similar to how some other languages implement it

### Option 3: In-Memory Store Implementation (Testing Only)
**Time Estimate**: 1 day

Create simple in-memory Store implementations for testing:

```dart
class InMemorySessionStore implements SessionStore {
  final Map<String, SessionRecord> _sessions = {};
  // ... implement all methods
}
```

This allows:
- Testing the Store interfaces
- Validating the API design
- Integration testing without full FFI bridge
- NOT suitable for production

## Recommended Path Forward

For **P0 (Minimum Viable Product)**:
1. ✅ Define Store interfaces (DONE)
2. ⏳ Create SessionCipher wrapper class (Option 2)
3. ⏳ Implement in-memory stores for testing (Option 3)
4. ⏳ Write integration tests
5. 📋 Document FFI bridge requirements

For **Production Release**:
1. Implement full FFI callback bridge (Option 1)
2. Performance optimization
3. Production testing

## Files Affected

- `lib/src/protocol.dart` - Protocol functions (needs FFI bridge)
- `lib/src/session_cipher.dart` - Wrapper class (Option 2)
- `lib/src/stores_impl.dart` - In-memory implementations (Option 3)
- `lib/src/native/store_callbacks.dart` - FFI callback bridge (Option 1)

## References

- Swift implementation: `swift/Sources/LibSignalClient/Protocol.swift`
- Java implementation: `java/.../protocol/SessionCipher.java`
- Rust bridge: `rust/bridge/shared/src/protocol.rs`
- C callbacks: `rust/bridge/ffi/src/storage.rs`

## Decision Required

Which option should we pursue for the current iteration?
- Option 1: Full production-ready but time-consuming
- Option 2: Quick P0 solution, practical for MVP
- Option 3: Testing only, not user-facing

**Recommendation**: Start with Option 2 + Option 3 for P0, plan Option 1 for next milestone.
