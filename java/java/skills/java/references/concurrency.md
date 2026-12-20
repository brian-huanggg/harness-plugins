Upstream: Effective Java, 3rd ed. (cited by item number); JDK documentation and JEPs (retrieved 2026-12-20); Google Java Style Guide (no published revision; text retrieved 2026-12-20)

# Concurrency

Google's guide has no concurrency rules, so Effective Java and the JDK docs fill the gap. No linter checks these rules; the hooks cannot catch them.

- [judgment] Do not create or manage `Thread` objects directly. Submit tasks to an `ExecutorService`. ([Effective Java Item 80](https://www.informit.com/store/effective-java-9780134685991))
  - Executors separate the task from how it runs and give you shutdown, queuing and error handling.
- [judgment] Close an `ExecutorService` with try-with-resources (min Java 21, where `ExecutorService` is `AutoCloseable`). On older versions call `shutdown()` in `finally`. ([JDK 21 API](https://docs.oracle.com/en/java/javase/21/docs/api/java.base/java/util/concurrent/ExecutorService.html))
  - Close waits for submitted tasks, so the task lifetime stays inside one block.
- [judgment] For blocking I/O work on Java 21 or newer, use virtual threads: `Executors.newVirtualThreadPerTaskExecutor()` (min Java 21). Do not pool them, and do not use them for CPU-bound work. ([JEP 444](https://openjdk.org/jeps/444))
  - Virtual threads are cheap, so one per task replaces tuning a pool size.
- [judgment] On Java 21 to 23, do not hold a `synchronized` block across a blocking call in code that runs on virtual threads. Use `ReentrantLock`. Java 24 removed this pinning. ([JEP 491](https://openjdk.org/jeps/491))
  - A pinned virtual thread blocks its carrier thread, which defeats the point.
- [judgment] Treat `StructuredTaskScope` as a preview API unless your toolchain says it is final (check the JEP for your JDK). Use it only where the repo already enables preview features. Otherwise keep task lifetimes inside one executor block. ([JEP 453](https://openjdk.org/jeps/453))
  - Preview APIs can change between releases, which breaks builds.
- [judgment] With `CompletableFuture`, pass an explicit executor to `*Async` methods, handle failures with `exceptionally` or `handle`, and bound waits with `orTimeout` (min Java 9). Do not call `join()` or `get()` inside another async stage. ([JDK API](https://docs.oracle.com/en/java/javase/17/docs/api/java.base/java/util/concurrent/CompletableFuture.html))
  - The default common pool is shared, and a blocking wait inside it can deadlock.
- [judgment] Never swallow `InterruptedException`. Rethrow it, or restore the flag with `Thread.currentThread().interrupt()` and stop. ([JDK API](https://docs.oracle.com/en/java/javase/17/docs/api/java.base/java/lang/Thread.html))
  - Interruption is how cancellation reaches your code.
- [judgment] Prefer immutable data, then `java.util.concurrent` classes (`ConcurrentHashMap`, `AtomicLong`, `BlockingQueue`), then locks. Do not use `wait` and `notify` in new code. ([Effective Java Item 81](https://www.informit.com/store/effective-java-9780134685991))
  - Library classes are tested and fast; hand-written monitors are rarely correct.
- [judgment] Synchronize on a private final lock object, never on `this`, a public field, a `String` or a boxed value. Guard every access to the shared state with the same lock. ([Effective Java Item 78](https://www.informit.com/store/effective-java-9780134685991))
  - Anyone else can lock a public object and cause contention or deadlock.
- [judgment] Do not call unknown or overridable methods while holding a lock. ([Effective Java Item 79](https://www.informit.com/store/effective-java-9780134685991))
  - Foreign code can block or reenter and cause deadlock.
- [judgment] Document the thread-safety level of every shared class: immutable, thread-safe, conditionally thread-safe, or not thread-safe. ([Effective Java Item 82](https://www.informit.com/store/effective-java-9780134685991))
  - Callers cannot discover the guarantee from the code alone.
- [judgment] Do not rely on thread priorities, `Thread.yield` or sleeps for correctness. ([Effective Java Item 84](https://www.informit.com/store/effective-java-9780134685991))
  - Scheduler behavior differs across platforms and loads.
- [judgment] Avoid `ThreadLocal` for passing request data. Pass it as a parameter. ([JEP 444](https://openjdk.org/jeps/444))
  - With one virtual thread per task, thread locals become per-task copies and are hard to clear.

```java min=21
import java.util.List;
import java.util.concurrent.Callable;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

final class Fetcher {
  List<String> fetchAll(List<Callable<String>> calls)
      throws InterruptedException, ExecutionException {
    try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
      List<Future<String>> futures = calls.stream().map(executor::submit).toList();
      return futures.stream().map(Fetcher::await).toList();
    }
  }

  private static String await(Future<String> future) {
    try {
      return future.get();
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
      throw new IllegalStateException("interrupted", e);
    } catch (ExecutionException e) {
      throw new IllegalStateException(e.getCause());
    }
  }
}
```
