///|
/// Concrete MCP client transports.
///
/// `MCPClient` accepts an injectable `(String) -> String` transport callback.
/// This module supplies ready-to-use concrete transports so callers don't have
/// to hand-roll the I/O glue themselves.
///
/// - `sse_transport` — streamable-HTTP (formerly SSE) transport over HTTP POST.
///
/// The stdio transport (persistent subprocess stdin/stdout) requires
/// bidirectional process I/O and is added separately.

///|
/// Build a concrete streamable-HTTP (SSE) MCP client transport.
///
/// Each JSON-RPC request is POSTed to `url` with a `Content-Type:
/// application/json` header. The response body is returned verbatim; the
/// caller (typically `MCPClient::send_request`) is responsible for parsing it
/// with `parse_response`.
///
/// Example:
/// ```moonbit nocheck
/// let transport = sse_transport("https://mcp.example.com/mcp", 30)
///
/// let client = MCPClient::new(transport)
///
/// let tools = client.list_tools()
/// ```
pub fn sse_transport(url : String, timeout_sec : Int) -> (String) -> String {
  sse_transport_with(url, timeout_sec, fn(u, m, h, b, t, ok, err) {
    @ffi.fetch(u, m, h, b, t, ok, err)
  })
}

///|
/// Internal constructor: inject the HTTP POST backend for testability.
fn sse_transport_with(
  url : String,
  timeout_sec : Int,
  http : (
    String,
    String,
    String,
    String,
    Int,
    (String) -> Unit,
    (String) -> Unit,
  ) -> Unit,
) -> (String) -> String {
  fn(request : String) -> String {
    let result : Array[String] = [""]
    let headers = "{\"Content-Type\": \"application/json\"}"
    http(
      url,
      "POST",
      headers,
      request,
      timeout_sec,
      fn(body : String) -> Unit { result[0] = body },
      fn(err : String) -> Unit { result[0] = "Error: " + err },
    )
    result[0]
  }
}
