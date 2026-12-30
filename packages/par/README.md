# `par`

Structured data parallelism for Pion: an ordered parallel map, a fallible map with a deterministic error, and a bounded "many producers, one consumer" pipeline. Pure Pion on `scope` / `spawn` / `Channel`: no C code, no global thread pool, and every thread ends with the caller's `scope`.

```sh
pionc add par --registry https://github.com/AFK-surf/pion-packages.git
```

## Why the caller writes `spawn`

A function type is not `Send` in Pion, so a library cannot start threads that run a callback it was given. `par` hands out a job value that is `Send` instead, and the caller spawns the closures that work on it. The compiler then checks everything the callback captures: pushing to a plain `Array` from a worker is `E_NOT_SEND`, not a data race.

## Ordered map

```pion
import "par"

fn line_lengths(w : World, lines : ImmArray[String]) -> ImmArray[Int] {
  let job : par::MapJob[String, Int] = par::MapJob::new(w, lines)
  let work = fn() -> Unit { job.run(w, fn(_w : World, _i : Int, s : String) -> Int { s.length() }) }
  scope(w, fn(s : Scope) -> Unit {
    for _ in 0..job.helpers() {
      spawn(s, work)
    }
    work()
  })
  job.finish()
}
```

The calling thread works too, so `helpers()` is one less than the number of workers. It is 0, and no thread starts, when one chunk holds every item or there is only one worker.

`TryMapJob[T, U, E]` is used the same way with a callback that returns `Result[U, E]`; `finish()` gives `Result[ImmArray[U], E]`. Each item is checked against the lowest failed index just before its callback, so after a failure the items above it are skipped, except those that had already passed the check. Items below it in chunks already claimed still run. As long as the result of each item does not depend on timing, the error returned is therefore that of the lowest failing index on any schedule.

## Pipeline

Worker threads run `produce`; the calling thread runs `consume`, which may therefore use state that is not `Send` (a database handle, an open file, a plain `Array`) without a lock.

```pion
fn total_length(w : World, names : ImmArray[String]) -> Result[Int, String] {
  let load = fn(_w : World, _i : Int, name : String) -> Result[Int, String] {
    if name == "" { Err("empty name") } else { Ok(name.length()) }
  }
  let mut total = 0
  let add = fn(_i : Int, n : Int) -> Result[Unit, String] {
    total = total + n
    Ok(())
  }
  let pipe : par::Pipe[String, Int, String] = par::Pipe::new(w, names, queue_cap=16)
  let mut result : Result[Unit, String] = Ok(())
  if pipe.is_serial() {
    result = pipe.run_serial(w, load, add)
  } else {
    let work = fn() -> Unit { pipe.produce(w, load) }
    scope(w, fn(s : Scope) -> Unit {
      for _ in 0..pipe.producers() {
        spawn(s, work)
      }
      result = pipe.drain(add)
    })
  }
  result?
  Ok(total)
}
```

- **Order**: `drain` consumes values as they arrive; the index says which item each belongs to. `run_serial` goes in input order.
- **Back pressure**: at most `queue_cap` values wait in the queue (default: two per producer), and each producer holds at most one more.
- **Errors**: an error of `consume` is returned at once; the queue closes, which frees every producer waiting to send. Once `drain` has received an error of `produce` it consumes nothing more, and returns the error of the lowest failing index when the producers have stopped; producers already past the check may still finish an item. That index is the same on any schedule when the result of each item does not depend on timing and no `consume` failed earlier. If both can fail, the one `drain` meets first wins. Which other items were consumed before an error depends on the schedule.
- **`is_serial()` is optional**: with items, `producers()` is at least 1, so skipping that branch costs one thread and nothing else. `drain` on a pipe that has items but no producer waits forever, so do spawn them.

A job or pipe is used once. `finish()` panics when it is called a second time or before `run` has covered every item.

## `Config`

| Field | Default | Meaning |
| --- | ---: | --- |
| `workers` | 0 | Threads to use, the calling one included in a map; `<= 0` takes `CPUs - reserve_cores` |
| `reserve_cores` | 1 | CPUs left free in the automatic mode; a batch program sets 0 |
| `max_workers` | 8 | Upper bound in both modes; `<= 0` for none |
| `chunk_size` | 1 | Consecutive items claimed at once; values below 1 mean 1 |

Set them with `Config::default().with_workers(4).with_chunk_size(64)` and pass `cfg=...` to a constructor. `resolve_workers(cpu_count, cfg)` is the pure rule (never below 1); `effective_workers(w, cfg)` applies it to this machine. In a pipeline the consuming thread comes on top of the producers.

Claiming a chunk costs one atomic addition, so raise `chunk_size` when an item takes well under a microsecond. Every value of a pipeline crosses the queue on its own (about 15 us in the worst case below), so give it items that take longer than that.

## wasm32

wasm32 has one thread. The CPU count is 1, so the defaults are serial. With a larger explicit `workers`, `spawn` runs each closure inline and a full channel does not block: results and errors are the same, but there is no parallelism, and the queue grows past `queue_cap` before `drain` starts.

## Tests

21 tests, none of which waits on time: worker-count and queue-size tables with extreme integers, order for several chunk sizes, stopping after a failure, the lowest failing index when a higher one fails first, two producers proven to run at once, the queue bound, and leaving through either error with a full queue. `thread_smoke/` runs 8 threads that each run their own jobs; `wasm_smoke/` prints the same bytes in Native and Wasm32, debug and release.

```sh
sh scripts/verify.sh packages/par
pionc run --release packages/par/thread_smoke
sh packages/par/bench/run_bench.sh
```

Results against a Go goroutine pool are in [`BENCHMARKS.md`](../../BENCHMARKS.md#par).
