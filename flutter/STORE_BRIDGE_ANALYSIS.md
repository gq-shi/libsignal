# Store Bridge Implementation Challenges

## 问题分析

在尝试实现 Dart Store 桥接层时，我们遇到了一个关键挑战：

### 核心问题：异步/同步不匹配

1. **Dart Store 接口是异步的**：
   ```dart
   abstract class SessionStore {
     Future<SessionRecord?> loadSession(ProtocolAddress address);
     Future<void> storeSession(ProtocolAddress address, SessionRecord record);
   }
   ```

2. **C 回调必须是同步的**：
   ```c
   typedef int (*SignalLoadSession)(
     void *store_ctx,
     SignalMutPointerSessionRecord *recordp,
     SignalConstPointerProtocolAddress address
   );
   ```

3. **Dart FFI callbacks 不支持异步**：
   - `Pointer.fromFunction()` 只接受同步函数
   - 无法在 C 回调中使用 `await`

## 现有平台的解决方案

### Java/Kotlin (JNI)
```java
// JNI 支持从 C 回调 Java 对象方法
// Rust 调用 JNI，JNI 调用 Java Store.loadSession()
// Java 可以阻塞等待异步操作完成
```

### Node.js (Node-API)
```typescript
// Node-API 支持异步回调
// 使用 Promise 和 async/await
export async function signalEncrypt(
  sessionStore: SessionStore,  // 可以是异步的
  ...
): Promise<CiphertextMessage>
```

### Swift (iOS)
```swift
// Swift 使用 async/await 和 actors
// 但最终也是通过同步调用完成的
```

## 可能的解决方案

### ❌ 方案 1：在 FFI 回调中等待异步操作

**代码**：
```dart
static int _loadSessionCallback(...) {
  final store = _StoreHolder.get<SessionStore>(storeCtx);
  
  // ❌ 这不能工作！
  SessionRecord? record;
  runZonedGuarded(() async {
    record = await store.loadSession(address);
  }, ...);
  
  while (!completed) {} // ❌ 死锁！Dart 事件循环被阻塞
  
  return 0;
}
```

**问题**：
- Dart 的事件循环被 FFI 回调阻塞
- 无法处理异步操作
- 会导致死锁

### ✅ 方案 2：同步 Store 接口

**实现**：创建同步版本的 Store 接口

```dart
/// 同步 Store 接口，用于 FFI 回调
abstract class SyncSessionStore {
  SessionRecord? loadSessionSync(ProtocolAddress address);
  void storeSessionSync(ProtocolAddress address, SessionRecord record);
}

/// 从异步 Store 创建同步包装器
class SyncStoreAdapter implements SyncSessionStore {
  final SessionStore _asyncStore;
  final Map<String, SessionRecord> _cache = {};
  
  SyncStoreAdapter(this._asyncStore);
  
  /// 预加载所有数据到缓存
  Future<void> preload() async {
    // 加载所有会话到内存
  }
  
  @override
  SessionRecord? loadSessionSync(ProtocolAddress address) {
    // 从缓存读取（同步）
    return _cache['${address.name}.${address.deviceId}'];
  }
  
  @override
  void storeSessionSync(ProtocolAddress address, SessionRecord record) {
    // 写入缓存（同步），稍后异步持久化
    _cache['${address.name}.${address.deviceId}'] = record;
  }
}
```

**优点**：
- ✅ 与 FFI 回调兼容
- ✅ 可以实现
- ✅ 性能好（内存操作）

**缺点**：
- ⚠️ 需要预加载数据
- ⚠️ 内存使用增加
- ⚠️ 需要额外的同步层

### ✅ 方案 3：纯内存 Store（最简单）

**实现**：只使用内存 Store，不支持持久化

```dart
// 已经实现！
final sessionStore = InMemorySessionStore();
final identityStore = InMemoryIdentityKeyStore(...);

// 这些都是同步的内存操作
```

**优点**：
- ✅ 已经实现
- ✅ 完全同步
- ✅ 与 FFI 完美配合
- ✅ 适合大多数用例

**缺点**：
- ⚠️ 数据不持久化（应用重启后丢失）
- ℹ️ 对于客户端应用，这通常可以接受（会话可以重新建立）

### ⭐ 方案 4：混合方案（推荐）

**实现**：
1. 使用同步内存 Store 进行协议操作
2. 异步持久化到磁盘（后台）

```dart
class HybridSessionStore implements SessionStore {
  final InMemorySessionStore _memoryStore;
  final DatabaseSessionStore? _diskStore;
  
  HybridSessionStore(this._diskStore) 
    : _memoryStore = InMemorySessionStore();
  
  @override
  Future<SessionRecord?> loadSession(ProtocolAddress address) async {
    // 先从内存查找
    var session = await _memoryStore.loadSession(address);
    if (session != null) return session;
    
    // 从磁盘加载并缓存
    if (_diskStore != null) {
      session = await _diskStore.loadSession(address);
      if (session != null) {
        await _memoryStore.storeSession(address, session);
      }
    }
    return session;
  }
  
  @override
  Future<void> storeSession(ProtocolAddress address, SessionRecord record) async {
    // 立即写入内存
    await _memoryStore.storeSession(address, record);
    
    // 异步持久化（不阻塞）
    if (_diskStore != null) {
      unawaited(_diskStore.storeSession(address, record));
    }
  }
  
  /// 获取同步访问器（用于 FFI 回调）
  SyncSessionStore getSyncStore() {
    return _memoryStore; // 内存 Store 本质上是同步的
  }
}
```

## 推荐实现路径

### 阶段 1：MVP（当前）✅
使用纯内存 Store：
- ✅ InMemorySessionStore
- ✅ InMemoryIdentityKeyStore  
- ✅ InMemoryPreKeyStore
- ✅ InMemorySignedPreKeyStore

这些已经实现并且可以直接工作！

### 阶段 2：FFI 集成（本次）
1. 修改 Store 接口，添加同步方法
2. 为内存 Store 实现同步接口
3. 创建 Store 桥接层
4. 实现 SessionCipher

### 阶段 3：持久化（未来）
1. 添加 SQLite/Hive 持久化 Store
2. 使用混合方案
3. 后台同步

## 下一步行动

**立即行动**：
1. 修改 Store 接口，添加同步方法变体
2. 为 InMemoryStore 实现同步接口
3. 完成 store_bridge.dart 实现
4. 实现 SessionCipher.encrypt/decrypt

**预计时间**：2-3 小时

## 代码修改清单

1. **stores.dart** - 添加同步方法：
   ```dart
   abstract class SessionStore {
     // 现有异步方法
     Future<SessionRecord?> loadSession(ProtocolAddress address);
     
     // 新增同步方法（用于 FFI）
     SessionRecord? loadSessionSync(ProtocolAddress address);
   }
   ```

2. **stores_impl.dart** - 实现同步方法：
   ```dart
   class InMemorySessionStore implements SessionStore {
     @override
     SessionRecord? loadSessionSync(ProtocolAddress address) {
       // 内存操作本来就是同步的
       return _sessions['${address.name}.${address.deviceId}'];
     }
   }
   ```

3. **store_bridge.dart** - 使用同步方法：
   ```dart
   static int _loadSessionCallback(...) {
     final store = _StoreHolder.get<SessionStore>(storeCtx);
     final record = store.loadSessionSync(address); // ✅ 同步调用
     // ...
   }
   ```

4. **session_cipher.dart** - 实现加密/解密：
   ```dart
   Future<CiphertextMessage> encrypt(Uint8List message) async {
     final sessionStorePtr = StoreBridge.createSessionStore(sessionStore);
     final identityStorePtr = StoreBridge.createIdentityKeyStore(identityKeyStore);
     
     try {
       // 调用 FFI 函数
       final result = Ffi.instance.bindings.signal_encrypt_message(...);
       // ...
     } finally {
       StoreBridge.freeSessionStore(sessionStorePtr);
       StoreBridge.freeIdentityKeyStore(identityStorePtr);
     }
   }
   ```

## 结论

最实用的方案是：
1. ✅ 使用已实现的内存 Store（同步操作）
2. ✅ 添加同步接口方法
3. ✅ 完成 FFI 桥接
4. ✅ 实现 SessionCipher

这样可以在几小时内完成基本功能，未来可以扩展持久化支持。
