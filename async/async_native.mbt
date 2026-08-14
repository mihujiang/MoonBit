///|
/// Synchronous fallback for concurrent LLM collection on native / wasm-gc.
///
/// MoonBit's official async runtime (`moonbitlang/async`) does not support
/// the wasm backend, and mizchi/llm's Promise bridge is JS-only. On non-JS
/// targets we therefore serialize the requests.

///|
/// Collect LLM responses for multiple independent message batches,
/// serially on non-JS targets. Results match the order of `batches`.
pub fn collect_many(
  provider : @openai.OpenAIProvider,
  batches : Array[Array[@llm.Message]],
) -> Array[String] {
  let results : Array[String] = []
  for batch in batches {
    results.push(@llm.collect_text(provider, batch))
  }
  results
}
