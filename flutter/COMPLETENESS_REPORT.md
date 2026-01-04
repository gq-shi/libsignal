# Flutter Bridge 完整性检查报告

## 当前状态

### ✅ 已实现的核心功能

1. **基础密钥类型** (identity_key.dart)
   - ✅ PublicKey: 序列化、反序列化、验证签名
   - ✅ PrivateKey: 生成、序列化、签名、ECDH密钥协商
   - ✅ IdentityKey: PublicKey包装器
   - ✅ IdentityKeyPair: 密钥对生成和序列化

2. **地址类型** (protocol_address.dart)
   - ✅ ProtocolAddress: 名称 + 设备ID

3. **FFI 基础设施**
   - ✅ FFI 绑定 (25+ 函数)
   - ✅ 错误处理
   - ✅ 内存管理
   - ✅ 库加载

4. **测试**
   - ✅ 26个测试全部通过

### 🚧 参考 Swift 发现的缺失部分

根据 Swift 实现对比，Flutter 实现缺少以下核心 Signal Protocol 组件：

## 1. 消息类型 (messages/)

### ✅ 新创建：messages.dart
- ✅ SignalMessage: Whisper 消息
- ✅ PreKeySignalMessage: PreKey 消息
- ✅ CiphertextMessage: 消息类型封装
- ⬜ SenderKeyMessage: 群组消息 (未实现)
- ⬜ SenderKeyDistributionMessage: 群组密钥分发 (未实现)
- ⬜ PlaintextContent: 明文内容 (未实现)

## 2. 会话状态 (state/)

### ⬜ SessionRecord
Swift 实现:
```swift
class SessionRecord {
  func serialize() -> Data
  func hasCurrentState(now: Date) -> Bool
  func archiveCurrentState()
  func remoteRegistrationId() -> UInt32
  func currentRatchetKeyMatches(_ key: PublicKey) -> Bool
}
```

需要添加的 C 函数:
- signal_session_record_deserialize
- signal_session_record_serialize
- signal_session_record_has_usable_sender_chain
- signal_session_record_archive_current_state
- signal_session_record_get_remote_registration_id
- signal_session_record_current_ratchet_key_matches
- signal_session_record_destroy

### ⬜ PreKeyRecord
Swift 实现:
```swift
class PreKeyRecord {
  init(id: UInt32, publicKey: PublicKey, privateKey: PrivateKey)
  func serialize() -> Data
  var id: UInt32
  func publicKey() -> PublicKey
  func privateKey() -> PrivateKey
}
```

需要添加的 C 函数:
- signal_pre_key_record_new
- signal_pre_key_record_deserialize
- signal_pre_key_record_serialize
- signal_pre_key_record_get_id
- signal_pre_key_record_get_public_key
- signal_pre_key_record_get_private_key
- signal_pre_key_record_destroy

### ⬜ SignedPreKeyRecord
Swift 实现:
```swift
class SignedPreKeyRecord {
  init(id: UInt32, timestamp: UInt64, privateKey: PrivateKey, signature: [UInt8])
  func serialize() -> Data
  var id: UInt32
  var timestamp: UInt64
  func publicKey() -> PublicKey
  func privateKey() -> PrivateKey
  func signature() -> [UInt8]
}
```

需要添加的 C 函数:
- signal_signed_pre_key_record_new
- signal_signed_pre_key_record_deserialize
- signal_signed_pre_key_record_serialize
- signal_signed_pre_key_record_get_id
- signal_signed_pre_key_record_get_timestamp
- signal_signed_pre_key_record_get_public_key
- signal_signed_pre_key_record_get_private_key
- signal_signed_pre_key_record_get_signature
- signal_signed_pre_key_record_destroy

### ⬜ KyberPreKeyRecord
Swift 实现:
```swift
class KyberPreKeyRecord {
  init(id: UInt32, timestamp: UInt64, keyPair: KEMKeyPair, signature: [UInt8])
  func serialize() -> Data
  var id: UInt32
  var timestamp: UInt64
  func publicKey() -> KEMPublicKey
  func secretKey() -> KEMSecretKey
  func signature() -> [UInt8]
}
```

需要添加的 C 函数:
- signal_kyber_pre_key_record_new
- signal_kyber_pre_key_record_deserialize
- signal_kyber_pre_key_record_serialize
- signal_kyber_pre_key_record_get_id
- signal_kyber_pre_key_record_get_timestamp
- signal_kyber_pre_key_record_get_public_key
- signal_kyber_pre_key_record_get_secret_key
- signal_kyber_pre_key_record_get_signature
- signal_kyber_pre_key_record_destroy

### ⬜ PreKeyBundle
Swift 实现:
```swift
class PreKeyBundle {
  init(registrationId: UInt32,
       deviceId: UInt32,
       prekeyId: UInt32?,
       prekey: PublicKey?,
       signedPrekeyId: UInt32,
       signedPrekey: PublicKey,
       signedPrekeySignature: [UInt8],
       identityKey: IdentityKey,
       kyberPrekeyId: UInt32?,
       kyberPrekey: KEMPublicKey?,
       kyberPrekeySignature: [UInt8]?)
  var registrationId: UInt32
  var deviceId: UInt32
  // ... other properties
}
```

需要添加的 C 函数:
- signal_pre_key_bundle_new
- signal_pre_key_bundle_get_registration_id
- signal_pre_key_bundle_get_device_id
- signal_pre_key_bundle_get_pre_key_id
- signal_pre_key_bundle_get_pre_key_public
- signal_pre_key_bundle_get_signed_pre_key_id
- signal_pre_key_bundle_get_signed_pre_key_public
- signal_pre_key_bundle_get_signed_pre_key_signature
- signal_pre_key_bundle_get_identity_key
- signal_pre_key_bundle_destroy

## 3. 协议函数 (Protocol.swift)

### ⬜ 加密/解密
Swift 实现:
```swift
func signalEncrypt(
    message: Bytes,
    for address: ProtocolAddress,
    sessionStore: SessionStore,
    identityStore: IdentityKeyStore,
    now: Date,
    context: StoreContext
) throws -> CiphertextMessage

func signalDecrypt(
    message: SignalMessage,
    from address: ProtocolAddress,
    sessionStore: SessionStore,
    identityStore: IdentityKeyStore,
    context: StoreContext
) throws -> Data

func signalDecryptPreKey(
    message: PreKeySignalMessage,
    from address: ProtocolAddress,
    sessionStore: SessionStore,
    identityStore: IdentityKeyStore,
    preKeyStore: PreKeyStore,
    signedPreKeyStore: SignedPreKeyStore,
    kyberPreKeyStore: KyberPreKeyStore,
    context: StoreContext
) throws -> Data
```

需要添加的 C 函数:
- signal_encrypt_message
- signal_decrypt_message
- signal_decrypt_pre_key_message

### ⬜ PreKeyBundle 处理
Swift 实现:
```swift
func processPreKeyBundle(
    _ bundle: PreKeyBundle,
    for address: ProtocolAddress,
    sessionStore: SessionStore,
    identityStore: IdentityKeyStore,
    now: Date,
    context: StoreContext
) throws
```

需要添加的 C 函数:
- signal_process_prekey_bundle

## 4. 存储接口

### ⬜ SessionStore
```dart
abstract class SessionStore {
  Future<SessionRecord?> loadSession(ProtocolAddress address);
  Future<void> storeSession(ProtocolAddress address, SessionRecord record);
}
```

### ⬜ IdentityKeyStore
```dart
abstract class IdentityKeyStore {
  Future<IdentityKeyPair> getIdentityKeyPair();
  Future<int> getLocalRegistrationId();
  Future<bool> saveIdentity(ProtocolAddress address, IdentityKey identity);
  Future<bool> isTrustedIdentity(ProtocolAddress address, IdentityKey identity);
  Future<IdentityKey?> getIdentity(ProtocolAddress address);
}
```

### ⬜ PreKeyStore
```dart
abstract class PreKeyStore {
  Future<PreKeyRecord> loadPreKey(int preKeyId);
  Future<void> storePreKey(int preKeyId, PreKeyRecord record);
  Future<void> removePreKey(int preKeyId);
}
```

### ⬜ SignedPreKeyStore
```dart
abstract class SignedPreKeyStore {
  Future<SignedPreKeyRecord> loadSignedPreKey(int signedPreKeyId);
  Future<void> storeSignedPreKey(int signedPreKeyId, SignedPreKeyRecord record);
}
```

### ⬜ KyberPreKeyStore
```dart
abstract class KyberPreKeyStore {
  Future<KyberPreKeyRecord> loadKyberPreKey(int kyberPreKeyId);
  Future<void> storeKyberPreKey(int kyberPreKeyId, KyberPreKeyRecord record);
  Future<void> markKyberPreKeyUsed(int kyberPreKeyId);
}
```

## 5. KEM (Key Encapsulation Mechanism)

### ⬜ KEMPublicKey, KEMSecretKey, KEMKeyPair
用于 Kyber 后量子密钥交换。

需要添加的 C 函数:
- signal_kem_key_pair_generate
- signal_kem_public_key_deserialize
- signal_kem_public_key_serialize
- signal_kem_secret_key_deserialize
- signal_kem_secret_key_serialize
- signal_kem_public_key_destroy
- signal_kem_secret_key_destroy

## 6. 高级功能 (可选)

### ⬜ Sealed Sender
- SenderCertificate
- ServerCertificate
- UnidentifiedSenderMessageContent
- sealedSenderEncrypt
- sealedSenderDecrypt

### ⬜ Sender Key (群组消息)
- SenderKeyRecord
- SenderKeyMessage
- SenderKeyDistributionMessage
- groupEncrypt
- groupDecrypt

### ⬜ Fingerprint
- Fingerprint
- NumericFingerprintGenerator
- ScannableFingerprint

## FFI 绑定更新需求

需要在 `libsignal_ffi_bindings.dart` 中添加约 100+ 个函数绑定：

### 消息相关 (~20 functions)
- signal_message_* (10)
- signal_pre_key_signal_message_* (10)

### 会话状态相关 (~40 functions)
- signal_session_record_* (6)
- signal_pre_key_record_* (7)
- signal_signed_pre_key_record_* (8)
- signal_kyber_pre_key_record_* (9)
- signal_pre_key_bundle_* (10)

### 协议函数 (~10 functions)
- signal_encrypt_message
- signal_decrypt_message
- signal_decrypt_pre_key_message
- signal_process_prekey_bundle
- signal_session_builder_*

### KEM 相关 (~10 functions)
- signal_kem_*

### Store 回调接口
需要实现 FFI 回调以支持异步存储接口

## 优先级建议

### P0 (必须): 基础 Signal Protocol
1. ✅ messages.dart (已创建)
2. ⬜ SessionRecord
3. ⬜ PreKeyRecord
4. ⬜ SignedPreKeyRecord
5. ⬜ PreKeyBundle
6. ⬜ 存储接口定义
7. ⬜ signalEncrypt / signalDecrypt / signalDecryptPreKey
8. ⬜ processPreKeyBundle

### P1 (重要): Kyber 后量子支持
1. ⬜ KyberPreKeyRecord
2. ⬜ KEMKeyPair / KEMPublicKey / KEMSecretKey

### P2 (可选): 高级功能
1. ⬜ Sealed Sender
2. ⬜ Sender Key (群组)
3. ⬜ Fingerprint

## 工作量估算

- **P0 功能**: 约 2-3 天
  - FFI 绑定: ~60 函数 × 5 分钟 = 5 小时
  - Dart 类实现: ~8 个类 × 2 小时 = 16 小时
  - 测试: ~4 小时
  
- **P1 功能**: 约 1 天
  - FFI 绑定: ~10 函数 × 5 分钟 = 1 小时
  - Dart 类实现: ~3 个类 × 2 小时 = 6 小时
  - 测试: ~1 小时

- **P2 功能**: 约 2-3 天
  - 根据需要可以分阶段实现

## 下一步行动

1. **立即**: 添加 SessionRecord + PreKeyRecord + SignedPreKeyRecord
2. **然后**: 实现 PreKeyBundle 和 processPreKeyBundle
3. **最后**: 实现 signalEncrypt / signalDecrypt 函数
4. **测试**: 编写端到端加密/解密测试

## 参考文件

- Swift: `swift/Sources/LibSignalClient/Protocol.swift`
- Swift: `swift/Sources/LibSignalClient/state/*.swift`
- Swift: `swift/Sources/LibSignalClient/messages/*.swift`
- Node: `node/ts/index.ts`
- Java: `java/shared/java/org/signal/libsignal/protocol/`
- C Header: `flutter/signal_ffi.h`

---

**结论**: 当前 Flutter 实现只完成了约 20% 的核心 Signal Protocol 功能。需要继续添加会话管理、消息处理和加密/解密功能才能达到与 Swift/Node/Java 相当的水平。
