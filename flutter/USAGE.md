# libsignal_client 使用指南

## 导入库

### 方式一：本地路径

在你的项目的 `pubspec.yaml` 中添加：

```yaml
dependencies:
  libsignal_client:
    path: /path/to/libsignal/flutter
```

### 方式二：Git 仓库

```yaml
dependencies:
  libsignal_client:
    git:
      url: https://github.com/your-username/libsignal.git
      path: flutter
      ref: flutter-support
```

然后运行：
```bash
flutter pub get
```

## 初始化

**libsignal_client 不需要显式初始化**。只需导入库即可使用：

```dart
import 'package:libsignal_client/libsignal_client.dart';
```

库会自动加载底层的 `libsignal_ffi` 动态库。确保已构建 native 库：

```bash
cd /path/to/libsignal/flutter
./build_ffi.sh  # iOS/Android/macOS
```

## 基础使用

### 1. 生成身份密钥（首次安装）

```dart
// 生成本地身份密钥对（只需生成一次，然后持久化存储）
final identityKeyPair = IdentityKeyPair.generate();

// 生成注册 ID（1-16380 之间的随机数）
final registrationId = 1 + Random().nextInt(16380);

// 持久化保存这些信息
await storage.saveIdentityKeyPair(identityKeyPair);
await storage.saveRegistrationId(registrationId);
```

### 2. 创建 Store（存储管理）

```dart
// 使用内存实现（仅用于测试）
final sessionStore = InMemorySessionStore();
final identityStore = InMemoryIdentityKeyStore(
  identityKeyPair: identityKeyPair,
  localRegistrationId: registrationId,
);
final preKeyStore = InMemoryPreKeyStore();
final signedPreKeyStore = InMemorySignedPreKeyStore();
final kyberPreKeyStore = InMemoryKyberPreKeyStore();

// 生产环境应实现持久化 Store（例如使用 SQLite）
```

### 3. 生成并上传 PreKey Bundle

```dart
// 生成 PreKeys（定期批量生成，如生成 100 个）
for (int i = 1; i <= 100; i++) {
  final preKey = PreKeyRecord.generate(i);
  preKeyStore.storePreKey(preKey, i);
}

// 生成 SignedPreKey（定期轮换，如每周）
final signedPreKey = SignedPreKeyRecord.generate(
  1,
  identityKeyPair.privateKey,
);
signedPreKeyStore.storeSignedPreKey(signedPreKey, 1);

// 生成 KyberPreKey（后量子加密，可选）
final kyberPreKey = KyberPreKeyRecord.generate(
  1,
  identityKeyPair.privateKey,
);
kyberPreKeyStore.storeKyberPreKey(kyberPreKey, 1);

// 构建 PreKeyBundle 并上传到服务器
final bundle = PreKeyBundle(
  registrationId: registrationId,
  deviceId: 1,
  preKeyId: 1,
  preKeyPublic: preKey.publicKey,
  signedPreKeyId: 1,
  signedPreKeyPublic: signedPreKey.publicKey,
  signedPreKeySignature: signedPreKey.signature,
  identityKey: identityKeyPair.publicKey,
  kyberPreKeyId: 1,
  kyberPreKeyPublic: kyberPreKey.publicKey,
  kyberPreKeySignature: kyberPreKey.signature,
);

await api.uploadPreKeyBundle(bundle);
```

### 4. 发送消息（建立会话）

```dart
// Alice 向 Bob 发送第一条消息

// 1. 从服务器获取 Bob 的 PreKeyBundle
final bobBundle = await api.getPreKeyBundle(bobPhoneNumber, bobDeviceId);
final bobAddress = ProtocolAddress(bobPhoneNumber, bobDeviceId);

// 2. 处理 PreKeyBundle（建立会话）
final sessionBuilder = SessionBuilder(
  remoteAddress: bobAddress,
  sessionStore: sessionStore,
  identityKeyStore: identityStore,
);
await sessionBuilder.processPreKeyBundle(bobBundle);

// 3. 创建加密器
final cipher = SessionCipher(
  remoteAddress: bobAddress,
  sessionStore: sessionStore,
  identityKeyStore: identityStore,
  preKeyStore: preKeyStore,
  signedPreKeyStore: signedPreKeyStore,
  kyberPreKeyStore: kyberPreKeyStore,
);

// 4. 加密并发送消息
final plaintext = Uint8List.fromList(utf8.encode('Hello, Bob!'));
final ciphertext = await cipher.encrypt(plaintext);

// ciphertext 是 PreKeySignalMessage 或 SignalMessage
if (ciphertext is PreKeySignalMessage) {
  // 序列化并发送
  final bytes = ciphertext.serialize();
  await api.sendMessage(bobAddress, bytes, type: 'prekey');
} else if (ciphertext is SignalMessage) {
  final bytes = ciphertext.serialize();
  await api.sendMessage(bobAddress, bytes, type: 'signal');
}
```

### 5. 接收消息（解密）

```dart
// Bob 接收 Alice 的消息

final aliceAddress = ProtocolAddress(alicePhoneNumber, aliceDeviceId);

final cipher = SessionCipher(
  remoteAddress: aliceAddress,
  sessionStore: sessionStore,
  identityKeyStore: identityStore,
  preKeyStore: preKeyStore,
  signedPreKeyStore: signedPreKeyStore,
  kyberPreKeyStore: kyberPreKeyStore,
);

// 根据消息类型解密
Uint8List plaintext;
if (messageType == 'prekey') {
  final message = PreKeySignalMessage.deserialize(messageBytes);
  plaintext = await cipher.decryptPreKey(message);
} else {
  final message = SignalMessage.deserialize(messageBytes);
  plaintext = await cipher.decrypt(message);
}

final text = utf8.decode(plaintext);
print('收到消息: $text');
```

### 6. 安全验证（指纹对比）

```dart
// 生成安全验证码（Safety Number）
final generator = NumericFingerprintGenerator(iterations: 5200);

final fingerprint = generator.create(
  version: 1,
  localIdentifier: utf8.encode(myPhoneNumber),
  localKey: myIdentityKeyPair.publicKey.publicKey,
  remoteIdentifier: utf8.encode(theirPhoneNumber),
  remoteKey: theirIdentityKey.publicKey,
);

// 显示给用户比对
print('安全码: ${fingerprint.displayable.formatted}');
// 输出: 068366124774251535584458691608090823184472451071027728680362

// 或生成 QR 码供扫描
final qrData = fingerprint.scannable.encoding;
// 生成 QR 码显示给用户

// 扫描对方的 QR 码后验证
final matches = fingerprint.scannable.compare(scannedData);
if (matches) {
  print('✅ 安全验证通过');
} else {
  print('❌ 安全验证失败 - 可能存在中间人攻击');
}
```

## 完整示例

```dart
import 'package:libsignal_client/libsignal_client.dart';
import 'dart:convert';
import 'dart:typed_data';

Future<void> signalProtocolDemo() async {
  // === Alice 端 ===
  final aliceIdentity = IdentityKeyPair.generate();
  final aliceAddress = ProtocolAddress('+14151111111', 1);
  
  final aliceSessionStore = InMemorySessionStore();
  final aliceIdentityStore = InMemoryIdentityKeyStore(
    identityKeyPair: aliceIdentity,
    localRegistrationId: 1,
  );
  final alicePreKeyStore = InMemoryPreKeyStore();
  final aliceSignedPreKeyStore = InMemorySignedPreKeyStore();
  final aliceKyberPreKeyStore = InMemoryKyberPreKeyStore();

  // === Bob 端 ===
  final bobIdentity = IdentityKeyPair.generate();
  final bobAddress = ProtocolAddress('+14152222222', 1);
  
  // Bob 生成 PreKey Bundle
  final bobPreKey = PreKeyRecord.generate(1);
  final bobSignedPreKey = SignedPreKeyRecord.generate(1, bobIdentity.privateKey);
  final bobKyberPreKey = KyberPreKeyRecord.generate(1, bobIdentity.privateKey);
  
  final bobBundle = PreKeyBundle(
    registrationId: 2,
    deviceId: 1,
    preKeyId: 1,
    preKeyPublic: bobPreKey.publicKey,
    signedPreKeyId: 1,
    signedPreKeyPublic: bobSignedPreKey.publicKey,
    signedPreKeySignature: bobSignedPreKey.signature,
    identityKey: bobIdentity.publicKey,
    kyberPreKeyId: 1,
    kyberPreKeyPublic: bobKyberPreKey.publicKey,
    kyberPreKeySignature: bobKyberPreKey.signature,
  );

  // === Alice 发送消息给 Bob ===
  
  // 1. 建立会话
  final sessionBuilder = SessionBuilder(
    remoteAddress: bobAddress,
    sessionStore: aliceSessionStore,
    identityKeyStore: aliceIdentityStore,
  );
  await sessionBuilder.processPreKeyBundle(bobBundle);

  // 2. 加密消息
  final aliceCipher = SessionCipher(
    remoteAddress: bobAddress,
    sessionStore: aliceSessionStore,
    identityKeyStore: aliceIdentityStore,
    preKeyStore: alicePreKeyStore,
    signedPreKeyStore: aliceSignedPreKeyStore,
    kyberPreKeyStore: aliceKyberPreKeyStore,
  );

  final message1 = Uint8List.fromList(utf8.encode('Hello, Bob!'));
  final ciphertext1 = await aliceCipher.encrypt(message1);
  
  print('Alice 发送: ${ciphertext1.runtimeType}'); // PreKeySignalMessage

  // === Bob 接收并解密 ===
  
  final bobSessionStore = InMemorySessionStore();
  final bobIdentityStore = InMemoryIdentityKeyStore(
    identityKeyPair: bobIdentity,
    localRegistrationId: 2,
  );
  final bobPreKeyStore = InMemoryPreKeyStore();
  bobPreKeyStore.storePreKey(bobPreKey, 1);
  final bobSignedPreKeyStore = InMemorySignedPreKeyStore();
  bobSignedPreKeyStore.storeSignedPreKey(bobSignedPreKey, 1);
  final bobKyberPreKeyStore = InMemoryKyberPreKeyStore();
  bobKyberPreKeyStore.storeKyberPreKey(bobKyberPreKey, 1);

  final bobCipher = SessionCipher(
    remoteAddress: aliceAddress,
    sessionStore: bobSessionStore,
    identityKeyStore: bobIdentityStore,
    preKeyStore: bobPreKeyStore,
    signedPreKeyStore: bobSignedPreKeyStore,
    kyberPreKeyStore: bobKyberPreKeyStore,
  );

  final decrypted1 = await bobCipher.decryptPreKey(ciphertext1 as PreKeySignalMessage);
  print('Bob 收到: ${utf8.decode(decrypted1)}'); // Hello, Bob!

  // === Bob 回复 ===
  
  final reply = Uint8List.fromList(utf8.encode('Hi, Alice!'));
  final ciphertext2 = await bobCipher.encrypt(reply);
  
  print('Bob 回复: ${ciphertext2.runtimeType}'); // SignalMessage

  // === Alice 接收回复 ===
  
  final decrypted2 = await aliceCipher.decrypt(ciphertext2 as SignalMessage);
  print('Alice 收到: ${utf8.decode(decrypted2)}'); // Hi, Alice!

  // === 安全验证 ===
  
  final generator = NumericFingerprintGenerator(iterations: 5200);
  
  // Alice 的视角
  final aliceFingerprint = generator.create(
    version: 1,
    localIdentifier: utf8.encode('+14151111111'),
    localKey: aliceIdentity.publicKey.publicKey,
    remoteIdentifier: utf8.encode('+14152222222'),
    remoteKey: bobIdentity.publicKey.publicKey,
  );
  
  // Bob 的视角
  final bobFingerprint = generator.create(
    version: 1,
    localIdentifier: utf8.encode('+14152222222'),
    localKey: bobIdentity.publicKey.publicKey,
    remoteIdentifier: utf8.encode('+14151111111'),
    remoteKey: aliceIdentity.publicKey.publicKey,
  );
  
  // 双方应该看到相同的安全码
  assert(aliceFingerprint.displayable.formatted == bobFingerprint.displayable.formatted);
  print('安全码: ${aliceFingerprint.displayable.formatted}');
}
```

## 最佳实践

### 1. 持久化 Store

生产环境必须实现持久化存储：

```dart
class DatabaseSessionStore implements SessionStore {
  final Database db;
  
  DatabaseSessionStore(this.db);
  
  @override
  SessionRecord? loadSession(ProtocolAddress address) {
    final row = db.query(
      'sessions',
      where: 'address = ? AND device_id = ?',
      whereArgs: [address.name, address.deviceId],
    ).firstOrNull;
    
    if (row == null) return null;
    return SessionRecord.deserialize(row['data']);
  }
  
  @override
  void storeSession(SessionRecord record, ProtocolAddress address) {
    db.insert('sessions', {
      'address': address.name,
      'device_id': address.deviceId,
      'data': record.serialize(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
```

### 2. 密钥轮换

- **PreKeys**: 批量生成 100 个，用完后补充
- **SignedPreKey**: 每周轮换一次
- **KyberPreKey**: 每周轮换一次

### 3. 安全验证

重要联系人应进行安全码验证，防止中间人攻击。

### 4. 错误处理

```dart
try {
  final plaintext = await cipher.decrypt(message);
  // 处理消息
} on SignalException catch (e) {
  if (e.code == 30) {
    // 解密失败 - 可能是密钥不匹配
    print('解密失败，请重新建立会话');
  } else {
    print('Signal 错误: ${e.message}');
  }
}
```

### 5. 会话管理

```dart
// 检查会话状态
final session = sessionStore.loadSession(remoteAddress);
if (session != null && session.hasUsableSenderChain(DateTime.now().millisecondsSinceEpoch)) {
  // 会话有效
} else {
  // 需要重新建立会话
  await sessionBuilder.processPreKeyBundle(newBundle);
}
```

## 常见问题

### Q: 如何处理多设备？

每个设备都有独立的 `deviceId`，需要为每个设备建立独立的会话。

```dart
final devices = [1, 2, 3]; // Bob 的三个设备
for (final deviceId in devices) {
  final address = ProtocolAddress(bobPhoneNumber, deviceId);
  final bundle = await api.getPreKeyBundle(bobPhoneNumber, deviceId);
  await sessionBuilder.processPreKeyBundle(bundle);
  
  final cipher = SessionCipher(/* ... */);
  await cipher.encrypt(message); // 发送给每个设备
}
```

### Q: 消息类型如何判断？

首条消息是 `PreKeySignalMessage`，后续是 `SignalMessage`：

```dart
final ciphertext = await cipher.encrypt(message);
if (ciphertext is PreKeySignalMessage) {
  // 首条消息
} else if (ciphertext is SignalMessage) {
  // 后续消息
}
```

### Q: 如何实现群组消息？

使用 Sender Key（群组密钥）：

```dart
final senderKeyStore = InMemorySenderKeyStore();
// 群组消息功能需要实现 groupEncrypt/groupDecrypt
// 详见 group_cipher.dart
```

## 性能优化

1. **批量操作**: 使用 `loadExistingSessions()` 批量加载会话
2. **缓存**: 缓存常用的身份密钥
3. **异步**: 加密/解密操作已是异步，不要阻塞 UI
4. **资源释放**: 及时调用 `dispose()` 释放 native 资源

## 调试

启用详细日志：

```dart
// 查看加密/解密过程
print('Encrypting message of ${plaintext.length} bytes');
final start = DateTime.now();
final ciphertext = await cipher.encrypt(plaintext);
print('Encrypted in ${DateTime.now().difference(start).inMilliseconds}ms');
```

## 相关资源

- [Signal Protocol 规范](https://signal.org/docs/)
- [Double Ratchet 算法](https://signal.org/docs/specifications/doubleratchet/)
- [libsignal GitHub](https://github.com/signalapp/libsignal)
