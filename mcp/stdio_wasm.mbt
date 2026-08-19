///|
/// Wasm target: subprocess is not supported.
fn stdio_call(
  _command : String,
  _request : String,
  _timeout_ms : Int,
) -> String {
  "Error: stdio transport is not supported on wasm target"
}
