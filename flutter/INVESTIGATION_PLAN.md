# Flutter Signal Protocol 双向通信问题调查计划

## 当前状态 (2026-01-04)

### ✅ 已完成
- **37/43 测试通过 (86%)**
- 所有 store callbacks 实现完成：
  - SessionStore: `loadSession`, `storeSession`
  - IdentityKeyStore: `getIdentityKeyPair`, `getLocalRegistrationId`, `saveIdentity`, `getIdentity`, `isTrustedIdentity`
  - PreKeyStore: `loadPreKey`, `storePreKey`, `removePreKey`
  - SignedPreKeyStore: `loadSignedPreKey`, `storeSignedPreKey`
  - KyberPreKeyStore: `loadKyberPreKey`, `storeKyberPreKey`, `markKyberPreKeyUsed`
- Kyber 后量子加密完整支持
- 单向通信完全正常

### ❌ 失败的测试 (6个)
1. `session_cipher_integration_test.dart`: "Bidirectional messaging works after session establishment"
2. `session_cipher_integration_test.dart`: "Multiple messages in sequence maintain security"
3. `session_cipher_integration_test.dart`: "Session persists across cipher instances"
4. `bidirectional_test.dart`: "Debug bidirectional"
5. `session_state_test.dart`: "Session state after first message"
6. `debug_session_test.dart`: "Debug two messages"

**共同问题**: Alice 无法解密 Bob 的回复
- 错误: `SignalException(30): invalid Whisper message: decryption failed`
- Alice 发送 PreKey 消息 → Bob 解密 ✅
- Bob 加密回复 (SignalMessage 类型) ✅
- Alice 解密 Bob 的回复 ❌

## 问题分析

### 工作正常的场景
```
Alice → PreKeySignalMessage → Bob ✅
Bob decrypts ✅
Bob → SignalMessage (发送链工作) ✅
```

### 失败的场景
```
Alice decrypts Bob's SignalMessage ❌
错误发生在: session_cipher.dart:222 (decrypt 方法)
FFI 调用: signal_decrypt_message()
```

### 关键发现
1. **Session 被正确保存**: Alice 的 session 从 2078 字节增长到 5776 字节
2. **Identity 正确存储**: Bob 知道 Alice 的 identity，Alice 知道 Bob 的 identity
3. **Bob 的 session 创建**: Bob decrypt 后有 629 字节的 session
4. **消息类型正确**: Bob 的回复是 SignalMessage 不是 PreKey
5. **Store callbacks 未被调用**: `_storePreKeyCallback` 在 decrypt 时没有被调用（预期行为）

### Session 状态差异
- Alice session after encrypt: 5776 bytes (包含发送链)
- Bob session after decrypt: 629 bytes (较小，可能只有接收链)
- **问题**: Alice 的 session 可能缺少接收链，无法解密 Bob 的 SignalMessage

## 调查计划

### 阶段 1: 验证 Session State 结构

**目标**: 确认 Alice 的 session 是否包含接收链

**步骤**:
1. 添加 session 序列化输出，对比 Alice 和 Bob 的 session 内容
2. 检查 Rust 代码中 session 结构定义:
   - `rust/protocol/src/session.rs`
   - 查找 `SessionState` 结构
   - 确认接收链相关字段
3. 在 Rust 测试中添加类似的 session dump
4. 对比 Flutter 和 Rust 的 session 序列化数据

**相关文件**:
- `lib/src/session_cipher.dart` (encrypt/decrypt 方法)
- `lib/src/session_record.dart` (serialize 方法)
- `rust/protocol/src/session.rs`
- `rust/protocol/tests/session.rs` (参考测试)

### 阶段 2: 检查 ProcessPreKeyBundle 行为

**目标**: 确认 processPreKeyBundle 是否正确设置双向通信

**步骤**:
1. 查看 `signal_process_prekey_bundle` FFI 实现
2. 检查 Rust 代码中 `process_prekey_bundle` 函数:
   - 是否设置接收链？
   - 是否初始化 ratchet 状态？
3. 对比 Flutter 和其他客户端的 processPreKeyBundle 调用
4. 确认是否需要额外的初始化步骤

**相关文件**:
- `lib/src/session_builder.dart` (processPreKeyBundle)
- `rust/protocol/src/session_builder.rs`
- `rust/bridge/ffi/src/lib.rs` (FFI 绑定)

### 阶段 3: 检查 Decrypt PreKey 的副作用

**目标**: 确认 Bob decrypt PreKey 时是否正确设置发送链

**步骤**:
1. 检查 `signal_decrypt_pre_key_message` FFI 实现
2. 确认 Bob 的 session 是否包含正确的发送链状态
3. 验证 Bob encrypt 时使用的 session 状态
4. 检查是否需要在 decrypt 后手动触发某些初始化

**相关文件**:
- `lib/src/session_cipher.dart` (decryptPreKey)
- `rust/protocol/src/session_cipher.rs` (message_decrypt)

### 阶段 4: 对比其他语言实现

**目标**: 查看 Node.js/Swift/Java 实现是否有额外步骤

**步骤**:
1. 检查 `node/ts/` 中的双向通信测试
2. 查看 Swift 实现 `swift/Tests/`
3. 查看 Java 实现 `java/client/src/`
4. 寻找任何 Flutter 遗漏的初始化或配置

**相关文件**:
- `node/ts/test/SessionCipherTest.ts`
- `swift/Tests/LibSignalClientTests/SessionTests.swift`
- `java/client/src/test/java/org/signal/libsignal/protocol/SessionCipherTest.java`

### 阶段 5: 深入 FFI 边界调试

**目标**: 在 C/Rust 边界添加详细日志

**步骤**:
1. 在 store callbacks 中添加详细日志
2. 记录每次 session load/store 的内容
3. 在 decrypt 时记录传入的 session 状态
4. 使用 Rust 的 `log` crate 输出调试信息
5. 编译带调试符号的 libsignal

**工具**:
```bash
# 编译 debug 版本
cd rust/bridge/ffi
cargo build --features debug-logging

# 在 Flutter 中启用 verbose 日志
export RUST_LOG=libsignal_ffi=trace
```

### 阶段 6: 尝试 Workaround

**目标**: 如果问题复杂，先实现临时解决方案

**可能的方案**:
1. 强制 Bob 发送 PreKeyMessage 作为回复（而不是 SignalMessage）
2. 在 Alice 收到第一条消息前强制重建 session
3. 实现双向 PreKeyBundle 交换（Alice 和 Bob 互相处理对方的 bundle）
4. 添加显式的 "session ready" 检查

## 调试工具和技巧

### 1. 添加 Session 状态检查方法
```dart
// 在 SessionRecord 中添加
String debugDump() {
  // 调用 FFI 获取详细状态
  // 返回可读的 session 结构
}
```

### 2. 创建最小复现测试
```dart
test('Minimal bidirectional', () async {
  // 最简单的双向通信
  // 添加每一步的详细日志
  // 对比 Rust 测试的输出
});
```

### 3. 使用 Rust 测试作为参考
```bash
cd rust/protocol
cargo test --test session -- --nocapture
# 查看详细输出，对比 session 状态
```

### 4. 启用 FFI 边界日志
在 `lib/src/native/store_bridge.dart` 中每个 callback 添加日志：
```dart
print('[CALLBACK] loadSession for ${address.name}');
print('[SESSION] Size: ${session?.serialize().length ?? 0} bytes');
```

## 可能的根本原因假设

### 假设 1: Missing Ratchet Initialization
Alice 的 session 在 encrypt PreKey 后没有初始化接收链的 ratchet 状态。

**验证方法**: 查看 session 序列化数据中是否包含接收链密钥。

### 假设 2: Session Not Persisted Correctly
虽然 session 被保存，但某些关键状态（如接收链）没有被正确序列化/反序列化。

**验证方法**: 对比保存前后的 session 内容。

### 假设 3: Protocol Version Mismatch
Alice 和 Bob 使用不同版本的 Signal Protocol（虽然都应该是 v3）。

**验证方法**: 检查 session version 字段。

### 假设 4: Missing Store Callback
虽然所有定义的 callbacks 都实现了，但可能有未文档化的 callback 或初始化步骤。

**验证方法**: 查看 FFI bindings 中所有 store-related 函数。

### 假设 5: Kyber-Specific Issue
Kyber 后量子加密引入了额外的状态管理，Flutter 实现可能遗漏了某些步骤。

**验证方法**: 尝试不使用 Kyber 的 PreKeyBundle（如果 FFI 支持）。

## 优先级建议

**高优先级** (必须先做):
1. ✅ 验证 session state dump（阶段 1）
2. ✅ 对比 Rust 测试输出（阶段 1）
3. ✅ 检查其他语言实现（阶段 4）

**中优先级** (如果以上无果):
4. ⬜ 深入 processPreKeyBundle 实现（阶段 2）
5. ⬜ 检查 decryptPreKey 副作用（阶段 3）

**低优先级** (最后手段):
6. ⬜ FFI 边界详细调试（阶段 5）
7. ⬜ 实现 workaround（阶段 6）

## 参考资源

### Signal Protocol 规范
- [Signal Protocol v3 Specification](https://signal.org/docs/)
- Double Ratchet Algorithm: https://signal.org/docs/specifications/doubleratchet/

### libsignal 代码
- Rust Protocol: `rust/protocol/src/`
- FFI Bridge: `rust/bridge/ffi/src/`
- 测试: `rust/protocol/tests/session.rs`

### 类似问题
搜索 libsignal issues:
- "bidirectional"
- "decrypt failed" 
- "invalid Whisper message"

## 下一步行动

**立即执行** (开启新会话时):
```bash
# 1. 运行失败测试并保存输出
cd /Volumes/ZHITAI_TiPlus7100_1TB/Code/Signal/libsignal/flutter
flutter test test/session_cipher_integration_test.dart --reporter expanded > test_output.txt 2>&1

# 2. 运行 Rust 参考测试
cd /Volumes/ZHITAI_TiPlus7100_1TB/Code/Signal/libsignal/rust/protocol
cargo test basic_prekey_v3 -- --nocapture > rust_test_output.txt 2>&1

# 3. 对比输出
diff test_output.txt rust_test_output.txt
```

**创建调试测试**:
在 `test/investigate_decrypt.dart` 中创建带详细日志的最小测试，输出：
- 每一步的 session 大小
- 序列化的 session 十六进制
- 所有 store callback 调用
- FFI 调用参数和返回值

**查看关键代码**:
1. `rust/protocol/src/session.rs` - SessionState 结构
2. `rust/protocol/src/session_cipher.rs` - encrypt/decrypt 实现
3. `rust/protocol/src/ratchet/` - Ratchet 算法实现

## 成功标准

解决方案应使所有 43 个测试通过，特别是：
- Alice 能成功解密 Bob 的 SignalMessage
- 双向通信在多轮消息中保持稳定
- Session 状态在多个 cipher 实例间正确共享

## 时间估计

- 阶段 1-3: 2-4 小时
- 阶段 4: 1-2 小时  
- 阶段 5-6: 4-8 小时（如果需要）

**总计**: 7-14 小时（取决于问题复杂度）
