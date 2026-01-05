# libsignal_client API 参考文档

本文档详细介绍 libsignal_client 库中所有核心类的作用和使用方法。

## 目录

- [核心概念](#核心概念)
- [身份管理](#身份管理)
- [密钥管理](#密钥管理)
- [会话管理](#会话管理)
- [消息类型](#消息类型)
- [存储接口](#存储接口)
- [加密器](#加密器)
- [安全验证](#安全验证)
- [群组消息](#群组消息)
- [异常处理](#异常处理)

---

## 核心概念

### Signal Protocol 架构

```
┌─────────────────────────────────────────────────────────┐
│                    Signal Protocol                       │
├─────────────────────────────────────────────────────────┤
│                                                          │
│  身份层 (Identity)                                       │
│  ├─ IdentityKeyPair: 长期身份密钥                       │
│  └─ ProtocolAddress: 设备地址 (号码 + 设备ID)           │
│                                                          │
│  密钥层 (Keys)                                           │
│  ├─ PreKey: 一次性预密钥                                 │
│  ├─ SignedPreKey: 签名预密钥                             │
│  └─ KyberPreKey: 后量子密钥                              │
│                                                          │
│  会话层 (Session)                                        │
│  ├─ SessionBuilder: 建立会话                             │
│  ├─ SessionRecord: 会话状态                              │
│  └─ SessionCipher: 加密/解密                             │
│                                                          │
│  消息层 (Messages)                                       │
│  ├─ PreKeySignalMessage: 首次消息                        │
│  └─ SignalMessage: 后续消息                              │
│                                                          │
│  存储层 (Stores)                                         │
│  ├─ SessionStore: 会话持久化                             │
│  ├─ IdentityKeyStore: 身份密钥持久化                    │
│  ├─ PreKeyStore: 预密钥持久化                            │
│  ├─ SignedPreKeyStore: 签名预密钥持久化                 │
│  └─ KyberPreKeyStore: Kyber 密钥持久化                  │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

---

## 身份管理

### `IdentityKey`

**作用**: 表示一个公开的身份密钥，用于验证对方身份。

**关键方法**:
```dart
class IdentityKey {
  // 从 PublicKey 创建
  IdentityKey(PublicKey publicKey);
  
  // 反序列化
  factory IdentityKey.deserialize(Uint8List bytes);
  
  // 序列化为字节
  Uint8List serialize();
  
  // 获取底层公钥
  PublicKey get publicKey;
  
  // 验证签名
  bool verify(Uint8List message, Uint8List signature);
}
```

**使用场景**:
- 验证对方的身份
- 存储和比对联系人的长期公钥
- 安全验证（指纹生成）

**示例**:
```dart
// 从对方获取的公钥创建身份
final theirIdentity = IdentityKey(theirPublicKey);

// 验证签名
final isValid = theirIdentity.verify(message, signature);
```

---

### `IdentityKeyPair`

**作用**: 表示本地设备的身份密钥对（公钥 + 私钥），是设备的长期身份。

**关键方法**:
```dart
class IdentityKeyPair {
  final IdentityKey publicKey;
  final PrivateKey privateKey;
  
  // 生成新的密钥对（首次安装时使用）
  factory IdentityKeyPair.generate();
  
  // 序列化/反序列化（用于持久化存储）
  Uint8List serialize();
  factory IdentityKeyPair.deserialize(Uint8List bytes);
}
```

**使用场景**:
- 首次安装时生成
- 持久化保存（整个应用生命周期使用同一个）
- 用于签名和验证
- 生成 PreKey Bundle

**示例**:
```dart
// 首次安装
final identity = IdentityKeyPair.generate();
await storage.save('identity_key', identity.serialize());

// 后续启动
final bytes = await storage.load('identity_key');
final identity = IdentityKeyPair.deserialize(bytes);
```

**重要**: 这是设备的根身份，丢失后无法恢复历史会话！

---

### `PublicKey`

**作用**: 椭圆曲线公钥，用于加密和验证。

**关键方法**:
```dart
class PublicKey {
  // 反序列化
  factory PublicKey.deserialize(Uint8List bytes);
  
  // 序列化
  Uint8List serialize();
  
  // 验证签名
  bool verify(Uint8List message, Uint8List signature);
  
  // 获取 native 指针（内部使用）
  Pointer<SignalPublicKey> get nativeHandle;
}
```

**使用场景**:
- PreKey Bundle 中的公钥部分
- Diffie-Hellman 密钥交换
- 签名验证

---

### `PrivateKey`

**作用**: 椭圆曲线私钥，用于解密和签名。

**关键方法**:
```dart
class PrivateKey {
  // 生成新私钥
  factory PrivateKey.generate();
  
  // 反序列化
  factory PrivateKey.deserialize(Uint8List bytes);
  
  // 序列化（注意安全存储！）
  Uint8List serialize();
  
  // 获取对应的公钥
  PublicKey get publicKey;
  
  // 签名
  Uint8List sign(Uint8List message);
  
  // ECDH 密钥协商
  Uint8List agree(PublicKey publicKey);
}
```

**使用场景**:
- IdentityKeyPair 的一部分
- 签名 PreKey
- 密钥协商

**安全提示**: 私钥必须安全存储，不能泄露！

---

### `ProtocolAddress`

**作用**: 标识一个设备的地址（用户标识 + 设备ID）。

**结构**:
```dart
class ProtocolAddress {
  final String name;      // 用户标识（电话号码、UUID等）
  final int deviceId;     // 设备ID（1-N）
  
  ProtocolAddress(this.name, this.deviceId);
  
  // 获取 native 指针（内部使用）
  Pointer<SignalProtocolAddress> get nativeHandle;
}
```

**使用场景**:
- 索引会话（每个设备一个会话）
- 标识消息的发送者/接收者
- 存储中的键

**示例**:
```dart
// Alice 的主设备
final aliceMain = ProtocolAddress('+14151111111', 1);

// Alice 的平板设备
final aliceTablet = ProtocolAddress('+14151111111', 2);

// Bob 的主设备
final bobMain = ProtocolAddress('+14152222222', 1);
```

**多设备**: 同一用户的不同设备有不同的 `deviceId`，需要分别建立会话。

---

## 密钥管理

### `PreKeyRecord`

**作用**: 一次性预密钥记录，用于建立初始会话。

**关键方法**:
```dart
class PreKeyRecord {
  final int id;
  final PublicKey publicKey;
  
  // 生成新的 PreKey
  factory PreKeyRecord.generate(int id);
  
  // 序列化/反序列化
  Uint8List serialize();
  factory PreKeyRecord.deserialize(Uint8List bytes);
}
```

**使用场景**:
- 批量生成（如 100 个）并上传到服务器
- 对方使用一个 PreKey 建立会话
- 用后即删（一次性）

**生命周期**:
```dart
// 生成批量 PreKey
for (int i = 1; i <= 100; i++) {
  final preKey = PreKeyRecord.generate(i);
  preKeyStore.storePreKey(preKey, i);
  await api.uploadPreKey(i, preKey.publicKey);
}

// 使用后删除（在 decryptPreKey 时自动调用）
preKeyStore.removePreKey(usedId);
```

**重要**: PreKey 用完后要补充新的！

---

### `SignedPreKeyRecord`

**作用**: 带签名的预密钥，提供前向安全性。

**关键方法**:
```dart
class SignedPreKeyRecord {
  final int id;
  final PublicKey publicKey;
  final Uint8List signature;  // 用 IdentityKey 签名
  final DateTime timestamp;
  
  // 生成新的 SignedPreKey
  factory SignedPreKeyRecord.generate(
    int id,
    PrivateKey identityPrivateKey,
  );
  
  // 序列化/反序列化
  Uint8List serialize();
  factory SignedPreKeyRecord.deserialize(Uint8List bytes);
}
```

**使用场景**:
- 长期有效的预密钥（不像 PreKey 用后即删）
- 提供身份验证（有签名）
- 定期轮换（如每周）

**生命周期**:
```dart
// 生成并上传
final signedPreKey = SignedPreKeyRecord.generate(1, identityPrivateKey);
signedPreKeyStore.storeSignedPreKey(signedPreKey, 1);
await api.uploadSignedPreKey(signedPreKey);

// 每周轮换
Timer.periodic(Duration(days: 7), (_) async {
  final newId = currentId + 1;
  final newKey = SignedPreKeyRecord.generate(newId, identityPrivateKey);
  await api.uploadSignedPreKey(newKey);
  
  // 保留旧密钥一段时间（如 30 天）再删除
});
```

---

### `KyberPreKeyRecord`

**作用**: Kyber 后量子加密预密钥，抵抗量子计算机攻击。

**关键方法**:
```dart
class KyberPreKeyRecord {
  final int id;
  final PublicKey publicKey;
  final Uint8List signature;
  final DateTime timestamp;
  
  // 生成新的 KyberPreKey
  factory KyberPreKeyRecord.generate(
    int id,
    PrivateKey identityPrivateKey,
  );
  
  // 序列化/反序列化
  Uint8List serialize();
  factory KyberPreKeyRecord.deserialize(Uint8List bytes);
}
```

**使用场景**:
- 提供后量子安全性
- 与 SignedPreKey 配合使用
- 定期轮换

**示例**:
```dart
final kyberPreKey = KyberPreKeyRecord.generate(1, identityPrivateKey);
kyberPreKeyStore.storeKyberPreKey(kyberPreKey, 1);
```

**可选**: 如果不需要后量子安全，可以不使用 Kyber 密钥。

---

### `PreKeyBundle`

**作用**: 包含建立会话所需的所有公钥信息，由接收方生成并发布。

**结构**:
```dart
class PreKeyBundle {
  final int registrationId;
  final int deviceId;
  final int preKeyId;
  final PublicKey preKeyPublic;
  final int signedPreKeyId;
  final PublicKey signedPreKeyPublic;
  final Uint8List signedPreKeySignature;
  final IdentityKey identityKey;
  final int? kyberPreKeyId;
  final PublicKey? kyberPreKeyPublic;
  final Uint8List? kyberPreKeySignature;
  
  PreKeyBundle({/* ... */});
}
```

**使用场景**:
- 接收方生成并上传到服务器
- 发送方从服务器获取
- 用于建立初始会话

**流程**:
```dart
// Bob 生成 Bundle
final bobBundle = PreKeyBundle(
  registrationId: 2,
  deviceId: 1,
  preKeyId: 42,
  preKeyPublic: preKey42.publicKey,
  signedPreKeyId: 1,
  signedPreKeyPublic: signedPreKey.publicKey,
  signedPreKeySignature: signedPreKey.signature,
  identityKey: bobIdentity.publicKey,
  // Kyber 可选
  kyberPreKeyId: 1,
  kyberPreKeyPublic: kyberPreKey.publicKey,
  kyberPreKeySignature: kyberPreKey.signature,
);

// 上传到服务器
await api.uploadBundle(bobBundle);

// Alice 从服务器获取
final bundle = await api.getBundle('+14152222222', deviceId: 1);

// Alice 使用 Bundle 建立会话
await sessionBuilder.processPreKeyBundle(bundle);
```

---

## 会话管理

### `SessionBuilder`

**作用**: 建立端到端加密会话。

**关键方法**:
```dart
class SessionBuilder {
  SessionBuilder({
    required ProtocolAddress remoteAddress,
    required SessionStore sessionStore,
    required IdentityKeyStore identityKeyStore,
  });
  
  // 处理 PreKey Bundle，建立会话
  Future<void> processPreKeyBundle(PreKeyBundle bundle);
}
```

**使用场景**:
- 首次与对方通信前
- 会话丢失后重建
- 更新会话密钥

**示例**:
```dart
final sessionBuilder = SessionBuilder(
  remoteAddress: ProtocolAddress('+14152222222', 1),
  sessionStore: mySessionStore,
  identityKeyStore: myIdentityStore,
);

// 获取对方的 PreKey Bundle
final bundle = await api.getPreKeyBundle('+14152222222', 1);

// 建立会话
await sessionBuilder.processPreKeyBundle(bundle);

// 现在可以加密消息了
final cipher = SessionCipher(/* ... */);
final ciphertext = await cipher.encrypt(message);
```

**内部原理**:
1. 验证 Bundle 签名
2. 执行 X3DH 密钥协商
3. 初始化 Double Ratchet
4. 保存会话状态到 SessionStore

---

### `SessionRecord`

**作用**: 存储会话的状态，包括 Double Ratchet 密钥链。

**关键方法**:
```dart
class SessionRecord {
  // 反序列化
  factory SessionRecord.deserialize(Uint8List bytes);
  
  // 序列化
  Uint8List serialize();
  
  // 检查会话是否可用
  bool hasUsableSenderChain(int now);
  
  // 归档当前状态（切换到备用会话）
  void archiveCurrentState();
  
  // 获取远程注册 ID
  int getRemoteRegistrationId();
  
  // 检查当前 ratchet 密钥
  bool currentRatchetKeyMatches(PublicKey key);
}
```

**使用场景**:
- 由 SessionStore 管理
- 加密/解密时自动更新
- 检查会话健康状态

**示例**:
```dart
// 加载会话
final session = sessionStore.loadSession(remoteAddress);

if (session == null) {
  // 没有会话，需要建立
  await sessionBuilder.processPreKeyBundle(bundle);
} else if (!session.hasUsableSenderChain(DateTime.now().millisecondsSinceEpoch)) {
  // 会话过期，需要重建
  await sessionBuilder.processPreKeyBundle(newBundle);
} else {
  // 会话正常，可以使用
}
```

**内部结构**:
- 当前会话状态
- 归档的旧会话（用于解密延迟到达的消息）
- Ratchet 密钥链
- 消息计数器

---

### `SessionCipher`

**作用**: 使用已建立的会话加密和解密消息。

**关键方法**:
```dart
class SessionCipher {
  SessionCipher({
    required ProtocolAddress remoteAddress,
    required SessionStore sessionStore,
    required IdentityKeyStore identityKeyStore,
    required PreKeyStore preKeyStore,
    required SignedPreKeyStore signedPreKeyStore,
    KyberPreKeyStore? kyberPreKeyStore,
  });
  
  // 加密消息
  Future<dynamic> encrypt(
    Uint8List message,
    {DateTime? timestamp}
  );
  
  // 解密 SignalMessage
  Future<Uint8List> decrypt(SignalMessage message);
  
  // 解密 PreKeySignalMessage（首次消息）
  Future<Uint8List> decryptPreKey(PreKeySignalMessage message);
  
  // 获取远程注册 ID
  int? getRemoteRegistrationId();
  
  // 获取会话版本
  int? getSessionVersion();
}
```

**使用场景**:
- 发送方：加密消息
- 接收方：解密消息

**加密流程**:
```dart
final cipher = SessionCipher(
  remoteAddress: bobAddress,
  sessionStore: sessionStore,
  identityKeyStore: identityStore,
  preKeyStore: preKeyStore,
  signedPreKeyStore: signedPreKeyStore,
  kyberPreKeyStore: kyberPreKeyStore,
);

// 加密
final plaintext = Uint8List.fromList(utf8.encode('Hello!'));
final ciphertext = await cipher.encrypt(plaintext);

// 判断消息类型
if (ciphertext is PreKeySignalMessage) {
  // 首次消息或会话重建
  await api.sendMessage(type: 3, data: ciphertext.serialize());
} else if (ciphertext is SignalMessage) {
  // 正常消息
  await api.sendMessage(type: 2, data: ciphertext.serialize());
}
```

**解密流程**:
```dart
// 接收消息
final message = await api.receiveMessage();

Uint8List plaintext;
if (message.type == 3) {
  // PreKeySignalMessage
  final msg = PreKeySignalMessage.deserialize(message.data);
  plaintext = await cipher.decryptPreKey(msg);
} else if (message.type == 2) {
  // SignalMessage
  final msg = SignalMessage.deserialize(message.data);
  plaintext = await cipher.decrypt(msg);
}

final text = utf8.decode(plaintext);
```

**自动管理**:
- 更新 Ratchet 密钥
- 保存会话状态
- 删除使用过的 PreKey

---

## 消息类型

### `SignalMessage`

**作用**: 标准的端到端加密消息（会话建立后使用）。

**关键方法**:
```dart
class SignalMessage {
  // 反序列化
  factory SignalMessage.deserialize(Uint8List bytes);
  
  // 从 CiphertextMessage 创建（内部使用）
  factory SignalMessage.fromCiphertext(
    Pointer<NativeSignalCiphertextMessage> ciphertextPtr
  );
  
  // 获取 native 指针（内部使用）
  Pointer<NativeSignalMessage> get pointer;
}
```

**使用场景**:
- 会话建立后的所有消息
- 比 PreKeySignalMessage 更小更快

**消息结构**（内部）:
- 版本号
- Ratchet 公钥
- 消息计数器
- 加密的消息体
- MAC（消息认证码）

---

### `PreKeySignalMessage`

**作用**: 包含 PreKey 信息的首次消息，用于建立会话。

**关键方法**:
```dart
class PreKeySignalMessage {
  // 反序列化
  factory PreKeySignalMessage.deserialize(Uint8List bytes);
  
  // 从 CiphertextMessage 创建（内部使用）
  factory PreKeySignalMessage.fromCiphertext(
    Pointer<NativeSignalCiphertextMessage> ciphertextPtr
  );
  
  // 序列化（发送时）
  Uint8List serialize();
  
  // 获取 native 指针（内部使用）
  Pointer<NativePreKeySignalMessage> get pointer;
}
```

**使用场景**:
- 首次发送消息给对方
- 会话丢失后重建
- 长时间未通信后的首条消息

**消息结构**（内部）:
- 版本号
- 注册 ID
- PreKey ID（可选）
- SignedPreKey ID
- Base Key（用于密钥协商）
- Identity Key
- 嵌入的 SignalMessage

**大小**: 比 SignalMessage 大，因为包含额外的密钥信息。

---

### `CiphertextMessageType`

**作用**: 枚举消息类型。

```dart
enum CiphertextMessageType {
  whisper(2),      // SignalMessage
  preKey(3),       // PreKeySignalMessage
  senderKey(7),    // SenderKeyMessage（群组）
  plaintext(8);    // PlaintextContent
}
```

**使用场景**:
- 判断收到的消息类型
- 网络传输时的类型标识

**示例**:
```dart
// 发送时
if (ciphertext is PreKeySignalMessage) {
  await api.send(type: CiphertextMessageType.preKey.value, data: ...);
} else if (ciphertext is SignalMessage) {
  await api.send(type: CiphertextMessageType.whisper.value, data: ...);
}

// 接收时
switch (receivedType) {
  case 2: // whisper
    final msg = SignalMessage.deserialize(data);
    plaintext = await cipher.decrypt(msg);
    break;
  case 3: // preKey
    final msg = PreKeySignalMessage.deserialize(data);
    plaintext = await cipher.decryptPreKey(msg);
    break;
}
```

---

## 存储接口

所有 Store 接口都需要实现以提供持久化存储。库提供了 `InMemory*` 实现用于测试，生产环境必须使用数据库实现。

### `SessionStore`

**作用**: 存储和管理会话记录。

```dart
abstract class SessionStore {
  // 加载会话
  SessionRecord? loadSession(ProtocolAddress address);
  
  // 批量加载会话
  List<SessionRecord> loadExistingSessions(
    List<ProtocolAddress> addresses
  );
  
  // 保存会话
  void storeSession(SessionRecord record, ProtocolAddress address);
}
```

**实现要点**:
- 按 `(name, deviceId)` 索引
- 每次加密/解密后都会调用 `storeSession`
- 需要支持并发访问

**SQLite 实现示例**:
```dart
class DatabaseSessionStore implements SessionStore {
  final Database db;
  
  @override
  SessionRecord? loadSession(ProtocolAddress address) {
    final rows = db.query(
      'sessions',
      where: 'name = ? AND device_id = ?',
      whereArgs: [address.name, address.deviceId],
    );
    
    if (rows.isEmpty) return null;
    return SessionRecord.deserialize(rows.first['data']);
  }
  
  @override
  void storeSession(SessionRecord record, ProtocolAddress address) {
    db.insert(
      'sessions',
      {
        'name': address.name,
        'device_id': address.deviceId,
        'data': record.serialize(),
        'updated_at': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
```

---

### `IdentityKeyStore`

**作用**: 存储本地身份密钥和远程身份密钥。

```dart
abstract class IdentityKeyStore {
  // 获取本地身份密钥对
  IdentityKeyPair getIdentityKeyPair();
  
  // 获取本地注册 ID
  int getLocalRegistrationId();
  
  // 保存远程身份密钥
  IdentityChange saveIdentity(
    ProtocolAddress address,
    IdentityKey identityKey
  );
  
  // 检查身份密钥是否可信
  bool isTrustedIdentity(
    IdentityKey identityKey,
    ProtocolAddress address,
    Direction direction,
  );
  
  // 获取远程身份密钥
  IdentityKey? getIdentity(ProtocolAddress address);
}
```

**重要概念**:

**Direction**:
```dart
enum Direction {
  sending,    // 发送消息时
  receiving,  // 接收消息时
}
```

**IdentityChange**:
```dart
enum IdentityChange {
  newOrUnchanged,      // 新身份或未变化
  replacedExisting,    // 替换了已有身份（警告！）
}
```

**实现要点**:
- `getIdentityKeyPair()` 返回固定的本地身份
- `saveIdentity()` 检测身份密钥变化
- `isTrustedIdentity()` 实现信任策略

**信任策略示例**:
```dart
@override
bool isTrustedIdentity(
  IdentityKey identityKey,
  ProtocolAddress address,
  Direction direction,
) {
  final existing = getIdentity(address);
  
  if (existing == null) {
    // 首次见到，总是信任（TOFU: Trust On First Use）
    return true;
  }
  
  if (existing == identityKey) {
    // 密钥未变化
    return true;
  }
  
  if (direction == Direction.receiving) {
    // 接收消息时总是接受（存储新密钥，但可能提示用户）
    return true;
  }
  
  // 发送消息时，密钥变化需要用户确认
  return userHasApprovedKeyChange(address);
}
```

---

### `PreKeyStore`

**作用**: 存储一次性预密钥。

```dart
abstract class PreKeyStore {
  // 加载 PreKey
  PreKeyRecord loadPreKey(int preKeyId);
  
  // 存储 PreKey
  void storePreKey(PreKeyRecord record, int preKeyId);
  
  // 删除 PreKey（使用后）
  void removePreKey(int preKeyId);
}
```

**生命周期**:
```dart
// 生成时
for (int i = 1; i <= 100; i++) {
  final preKey = PreKeyRecord.generate(i);
  preKeyStore.storePreKey(preKey, i);
}

// 使用时（自动调用）
await cipher.decryptPreKey(message); // 内部会调用 removePreKey

// 补充时（检测剩余数量）
final remaining = preKeyStore.countPreKeys();
if (remaining < 20) {
  generateAndUploadMorePreKeys();
}
```

---

### `SignedPreKeyStore`

**作用**: 存储签名预密钥。

```dart
abstract class SignedPreKeyStore {
  // 加载 SignedPreKey
  SignedPreKeyRecord loadSignedPreKey(int signedPreKeyId);
  
  // 存储 SignedPreKey
  void storeSignedPreKey(
    SignedPreKeyRecord record,
    int signedPreKeyId
  );
}
```

**注意**: SignedPreKey 不会自动删除，需要手动管理轮换。

---

### `KyberPreKeyStore`

**作用**: 存储 Kyber 后量子密钥。

```dart
abstract class KyberPreKeyStore {
  // 加载 KyberPreKey
  KyberPreKeyRecord loadKyberPreKey(int kyberPreKeyId);
  
  // 存储 KyberPreKey
  void storeKyberPreKey(
    KyberPreKeyRecord record,
    int kyberPreKeyId
  );
  
  // 标记为已使用
  void markKyberPreKeyUsed(
    int kyberPreKeyId,
    int signedPreKeyId,
    PublicKey baseKey,
  );
}
```

---

## 安全验证

### `NumericFingerprintGenerator`

**作用**: 生成安全验证码（Safety Number）。

```dart
class NumericFingerprintGenerator {
  final int iterations;  // 推荐 5200
  
  NumericFingerprintGenerator({required this.iterations});
  
  // 创建指纹
  Fingerprint create({
    required int version,
    required Uint8List localIdentifier,
    required PublicKey localKey,
    required Uint8List remoteIdentifier,
    required PublicKey remoteKey,
  });
}
```

**使用场景**:
- 验证没有中间人攻击
- 显示给用户比对
- QR 码扫描验证

**示例**:
```dart
final generator = NumericFingerprintGenerator(iterations: 5200);

final fingerprint = generator.create(
  version: 1,
  localIdentifier: utf8.encode('+14151111111'),
  localKey: myIdentity.publicKey.publicKey,
  remoteIdentifier: utf8.encode('+14152222222'),
  remoteKey: theirIdentity.publicKey,
);

// 显示给用户
showDialog(
  title: '安全码',
  content: Text(fingerprint.displayable.formatted),
  // 068366124774251535584458691608090823184472451071027728680362
);
```

---

### `Fingerprint`

**作用**: 包含可显示和可扫描的指纹。

```dart
class Fingerprint {
  final DisplayableFingerprint displayable;
  final ScannableFingerprint scannable;
}
```

---

### `DisplayableFingerprint`

**作用**: 60位数字指纹，供用户目视比对。

```dart
class DisplayableFingerprint {
  final String formatted;  // 60位数字
  
  @override
  String toString() => formatted;
}
```

**格式**: 12 组，每组 5 位数字，总共 60 位。

**示例**: `06836 61247 74251 53558 44586 91608 09082 31844 72451 07102 77286 80362`

---

### `ScannableFingerprint`

**作用**: 二进制指纹，用于 QR 码扫描。

```dart
class ScannableFingerprint {
  final Uint8List encoding;
  
  // 比对扫描的指纹
  bool compare(Uint8List other);
}
```

**使用场景**:
```dart
// 生成 QR 码
final qrImage = QrImage(
  data: base64.encode(fingerprint.scannable.encoding),
);

// 扫描后验证
final scannedData = await scanQRCode();
final matches = fingerprint.scannable.compare(scannedData);

if (matches) {
  print('✅ 安全验证通过');
} else {
  print('❌ 警告：可能存在中间人攻击！');
}
```

---

## 群组消息

### `SenderKeyRecord`

**作用**: 存储群组发送者的密钥状态。

```dart
class SenderKeyRecord {
  // 反序列化
  factory SenderKeyRecord.deserialize(Uint8List bytes);
  
  // 序列化
  Uint8List serialize();
}
```

---

### `SenderKeyDistributionMessage`

**作用**: 群组密钥分发消息。

```dart
class SenderKeyDistributionMessage {
  // 反序列化
  factory SenderKeyDistributionMessage.deserialize(Uint8List bytes);
  
  // 序列化
  Uint8List serialize();
  
  // 获取签名密钥
  PublicKey get signatureKey;
  
  // 获取链 ID
  int get chainId;
  
  // 获取迭代次数
  int get iteration;
}
```

**使用场景**:
- 新成员加入群组
- 密钥轮换
- 成员离开后更新密钥

---

### `SenderKeyStore`

**作用**: 存储群组密钥。

```dart
abstract class SenderKeyStore {
  // 存储发送者密钥
  void storeSenderKey(
    ProtocolAddress sender,
    String distributionId,
    SenderKeyRecord record,
  );
  
  // 加载发送者密钥
  SenderKeyRecord? loadSenderKey(
    ProtocolAddress sender,
    String distributionId,
  );
}
```

**索引**: `(sender, distributionId)` 对，其中 `distributionId` 是群组的 UUID。

---

## 异常处理

### `SignalException`

**作用**: 所有 Signal Protocol 相关的异常。

```dart
class SignalException implements Exception {
  final int code;
  final String message;
  
  SignalException(this.code, this.message);
  
  @override
  String toString() => 'SignalException($code): $message';
}
```

**常见错误码**:
- `30`: 解密失败（密钥不匹配、消息损坏）
- `31`: 无效消息格式
- `32`: 重复消息
- `33`: 消息顺序错误
- `34`: 无效签名
- `35`: 无效密钥
- `36`: 无效密钥 ID
- `37`: 不可信身份
- `38`: 未验证身份

**错误处理示例**:
```dart
try {
  final plaintext = await cipher.decrypt(message);
  // 处理消息
} on SignalException catch (e) {
  switch (e.code) {
    case 30:
      // 解密失败 - 可能需要重建会话
      print('解密失败，尝试重建会话');
      await sessionBuilder.processPreKeyBundle(newBundle);
      break;
      
    case 32:
      // 重复消息 - 忽略
      print('重复消息，已忽略');
      break;
      
    case 37:
      // 不可信身份 - 需要用户确认
      final approved = await showSecurityAlert(e.message);
      if (approved) {
        // 用户批准后重试
      }
      break;
      
    default:
      print('Signal 错误: ${e.message}');
      rethrow;
  }
}
```

---

### 其他异常

```dart
// 没有会话
class NoSessionException implements Exception {
  final String message;
}

// 重复消息
class DuplicateMessageException implements Exception {
  final String message;
}

// 旧版本消息
class LegacyMessageException implements Exception {
  final String message;
}

// 无效密钥 ID
class InvalidKeyIdException implements Exception {
  final String message;
}

// 无效消息
class InvalidMessageException implements Exception {
  final String message;
}
```

---

## 最佳实践

### 1. 初始化流程

```dart
// 应用启动时
class SignalService {
  late IdentityKeyPair identity;
  late int registrationId;
  late SessionStore sessionStore;
  // ... 其他 stores
  
  Future<void> initialize() async {
    // 加载或生成身份
    final identityData = await storage.load('identity');
    if (identityData == null) {
      // 首次安装
      identity = IdentityKeyPair.generate();
      registrationId = 1 + Random().nextInt(16380);
      await storage.save('identity', identity.serialize());
      await storage.save('registration_id', registrationId);
      
      // 生成初始密钥
      await generatePreKeys();
    } else {
      // 已有身份
      identity = IdentityKeyPair.deserialize(identityData);
      registrationId = await storage.loadInt('registration_id');
    }
    
    // 初始化 stores
    sessionStore = DatabaseSessionStore(db);
    // ...
  }
}
```

### 2. 发送消息流程

```dart
Future<void> sendMessage(String recipient, String text) async {
  final address = ProtocolAddress(recipient, 1);
  
  // 检查会话
  var session = sessionStore.loadSession(address);
  if (session == null) {
    // 首次通信，获取 PreKey Bundle
    final bundle = await api.getPreKeyBundle(recipient);
    await sessionBuilder.processPreKeyBundle(bundle);
  }
  
  // 加密
  final plaintext = Uint8List.fromList(utf8.encode(text));
  final cipher = SessionCipher(/* ... */);
  final ciphertext = await cipher.encrypt(plaintext);
  
  // 发送
  if (ciphertext is PreKeySignalMessage) {
    await api.sendMessage(recipient, ciphertext.serialize(), type: 3);
  } else {
    await api.sendMessage(recipient, ciphertext.serialize(), type: 2);
  }
}
```

### 3. 接收消息流程

```dart
Future<void> handleIncomingMessage(Message msg) async {
  final address = ProtocolAddress(msg.sender, msg.deviceId);
  final cipher = SessionCipher(/* ... */);
  
  try {
    Uint8List plaintext;
    if (msg.type == 3) {
      final message = PreKeySignalMessage.deserialize(msg.data);
      plaintext = await cipher.decryptPreKey(message);
    } else {
      final message = SignalMessage.deserialize(msg.data);
      plaintext = await cipher.decrypt(message);
    }
    
    final text = utf8.decode(plaintext);
    await displayMessage(msg.sender, text);
    
  } on SignalException catch (e) {
    if (e.code == 30) {
      // 解密失败，请求新的 PreKey Bundle
      await requestKeyReset(msg.sender);
    } else {
      print('无法解密消息: ${e.message}');
    }
  }
}
```

### 4. 密钥管理

```dart
class KeyManager {
  // 定期检查并补充 PreKeys
  Future<void> maintainPreKeys() async {
    final count = await preKeyStore.count();
    if (count < 20) {
      await generateAndUploadPreKeys(100);
    }
  }
  
  // 每周轮换 SignedPreKey
  Future<void> rotateSignedPreKey() async {
    final newId = await getNextSignedPreKeyId();
    final newKey = SignedPreKeyRecord.generate(newId, identity.privateKey);
    await signedPreKeyStore.storeSignedPreKey(newKey, newId);
    await api.uploadSignedPreKey(newKey);
    
    // 保留旧密钥 30 天
    await scheduleOldKeyDeletion(currentSignedPreKeyId, days: 30);
  }
}
```

---

## 总结

### 核心类关系图

```
用户层:
├─ 消息收发
│  ├─ SessionCipher.encrypt()
│  └─ SessionCipher.decrypt()
│
├─ 会话建立
│  └─ SessionBuilder.processPreKeyBundle()
│
└─ 安全验证
   └─ NumericFingerprintGenerator.create()

存储层:
├─ SessionStore (会话状态)
├─ IdentityKeyStore (身份密钥)
├─ PreKeyStore (一次性密钥)
├─ SignedPreKeyStore (签名密钥)
└─ KyberPreKeyStore (后量子密钥)

数据层:
├─ IdentityKeyPair (本地身份)
├─ PreKeyBundle (对方公钥包)
├─ SessionRecord (会话状态)
├─ SignalMessage (加密消息)
└─ PreKeySignalMessage (首次消息)
```

### 使用建议

1. **测试阶段**: 使用 `InMemory*` Store
2. **生产环境**: 实现 SQLite/SharedPreferences Store
3. **安全关键**: 定期进行安全码验证
4. **性能优化**: 缓存常用的会话和身份密钥
5. **错误处理**: 捕获 `SignalException` 并妥善处理

更多详细示例，请参考 [USAGE.md](USAGE.md) 和测试用例。
