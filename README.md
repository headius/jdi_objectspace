# jdi_objectspace

## Ruby's ObjectSpace#each_object using the Java Debug Interface

This library provides example code to implement the heap-walking `ObjectSpace#each_object` feature from Ruby on top of JRuby using the [Java Debug Interface](https://docs.oracle.com/en/java/javase/21/docs/api/jdk.jdi/module-summary.html) APIs. The goal of this code is to remove all construction-time callbacks from JRuby's core classes and lean on existing JVM debugging features instead.

### Implementation

The implementation here uses a few tricks to implement `each_object` on top of JDI. The main complication is that both the `each_object` call and the block it provides must run within the runtime being inspected. JDI provides no way to pass objects from the JDI client to the target VM, so we have to get clever.

The process works like this:

1. A snapshot of all `org.jruby.RubyObject` instances is acquired. Live object walking is not supported by JDI, and would require a native JVMTI hook.
2. A breakpoint is inserted into the specially-crafted method `ObjectYieldHook.yieldOnce`. This method is invoked for each object reference in the snapshot.
3. Each time `yieldOnce` suspends, its local "obj" variable is rewritten by JDI to point to the next object reference.
4. Execution proceeds, passing the rewritten object reference to the user's block.
5. This process continues until the list of object references has been exhausted.

The key trick here is that we repeatedly modify the JVM call stack of the calling thread so that it eventually walks all objects in the system.

### Results

The implementation works, but it's much slower than tracking all live references ahead of time in JRuby's ObjectSpace (via JRuby's `-X+O` flag). It does accomplish the goal of walking all heap objects without tracking them at runtime.

JRuby must be started with the Java remote debug agent activated and listening on a local port. This might be possible to improve using the IPC connector, or by triggering the debug agent to activate using remote management APIs.

object_walker:
```text
$ jruby -J-agentlib:jdwp=transport=dt_socket,server=y,address=12345,suspend=n object_walker_bench.rb
Listening for transport dt_socket at address: 12345
"[com.sun.jdi.ProcessAttach (defaults: pid=, timeout=), com.sun.jdi.SocketAttach (defaults: timeout=, hostname=localhost, port=)]"
found object: I am Foo #6
found object: I am Foo #3
found object: I am Foo #8
found object: I am Foo #1
found object: I am Foo #4
found object: I am Foo #9
found object: I am Foo #0
found object: I am Foo #7
found object: I am Foo #2
found object: I am Foo #5
walk_objects: 2.372354
```

```text
$ jruby -X+O each_object_bench.rb                                                                   
found object: I am Foo #0
found object: I am Foo #1
found object: I am Foo #2
found object: I am Foo #3
found object: I am Foo #4
found object: I am Foo #5
found object: I am Foo #6
found object: I am Foo #7
found object: I am Foo #8
found object: I am Foo #9
each_object: 0.00976
```
