///|
/// Native target: subprocess stdin piping is not yet implemented.
fn stdio_call(
  _command : String,
  _request : String,
  _timeout_ms : Int,
) -> String {
  "Error: stdio transport is not supported on native target"
}
