///|
/// White-box tests for the async package.
///
/// Concurrent LLM collection requires a live network + API key, so unit
/// tests focus on boundary behavior that does not trigger a request:
/// empty batches, and the shared `collect_many` contract.

///|
/// `collect_many` on an empty batch list returns an empty array without
/// issuing any request. Exercised on both the JS async path (Promise.all)
/// and the native/wasm serial fallback path.
test "collect_many empty batches returns empty array" {
  let provider = @openai.OpenAIProvider::new("test-key")
  let result = collect_many(provider, [])
  inspect(result.length(), content="0")
}
