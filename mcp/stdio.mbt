///|
/// Concrete stdio transport for the MCP client.
///
/// `stdio_transport` spawns a subprocess per request, pipes the JSON-RPC
/// request to the subprocess stdin, and returns its stdout as the response.
/// This is a *one-shot* transport: the server process is spawned and torn down
/// per request, so it suits stateless servers or single-invocation wrappers.
/// A persistent session transport (keeping `initialize` state across
/// `tools/list` / `tools/call`) is a separate follow-up.

///|
/// Build a concrete stdio MCP client transport.
///
/// Returns a `(String) -> String` callback that runs `command` with the
/// JSON-RPC request written to its stdin and the stdout returned as the
/// response. `timeout_sec` bounds each invocation (0 means no timeout).
///
/// Only the JS target provides a working implementation; native and wasm-gc
/// return an error string because they lack subprocess stdin piping.
///
/// Example:
/// ```moonbit nocheck
/// let transport = stdio_transport("mcp-server --stdio", 30)
///
/// let client = MCPClient::new(transport)
/// ```
pub fn stdio_transport(
  command : String,
  timeout_sec : Int,
) -> (String) -> String {
  stdio_transport_with(command, timeout_sec, fn(c, r, t) { stdio_call(c, r, t) })
}

///|
/// Internal constructor: inject the subprocess backend for testability.
fn stdio_transport_with(
  command : String,
  timeout_sec : Int,
  call : (String, String, Int) -> String,
) -> (String) -> String {
  fn(request : String) -> String { call(command, request, timeout_sec * 1000) }
}
