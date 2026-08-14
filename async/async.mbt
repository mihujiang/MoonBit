///|
/// JS-only async LLM collection for moon-agent.
///
/// Provides concurrent multi-request collection on top of mizchi/llm's
/// `OpenAIProvider::collect_text_async` (which uses native `fetch`), so
/// independent LLM calls can be fanned out and awaited together via
/// `Promise.all` instead of serializing on the synchronous curl path.
///
/// Compiled only for the "js" target. native / wasm-gc fall back to the
/// synchronous `collect_many` in `async_native.mbt`.

///|
/// Bridge an array of MoonBit Promises to JS `Promise.all`.
extern "js" fn promise_all_strings(
  promises : Array[@ffi.Promise[String]],
) -> @ffi.Promise[Array[String]] =
  #| (promises) => Promise.all(promises)

///|
/// Concurrently collect LLM responses for multiple independent message
/// batches. Each batch is sent as a non-streaming request; all requests
/// are awaited together via `Promise.all`.
///
/// Returns a `Promise` that resolves to an array of assistant texts in
/// the same order as `batches`. Errors resolve to `""` per batch (matching
/// `collect_text_async` semantics).
pub fn collect_many_async(
  provider : @openai.OpenAIProvider,
  batches : Array[Array[@llm.Message]],
) -> @ffi.Promise[Array[String]] {
  let promises : Array[@ffi.Promise[String]] = []
  for batch in batches {
    promises.push(provider.collect_text_async(batch))
  }
  promise_all_strings(promises)
}

///|
/// Concurrently collect LLM responses and synchronously wait for all to
/// complete. Returns the results in the same order as `batches`.
pub fn collect_many(
  provider : @openai.OpenAIProvider,
  batches : Array[Array[@llm.Message]],
) -> Array[String] {
  let result : Array[String] = []
  @ffi.run_async(async fn() -> Unit noraise {
    let all = collect_many_async(provider, batches)
    let resolved = all.wait() catch { _ => [] }
    for s in resolved {
      result.push(s)
    }
  })
  result
}
