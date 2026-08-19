///|
/// White-box tests for the stdio transport wrapper.

///|
test "stdio_transport forwards command request and timeout" {
  let seen_command : Array[String] = [""]
  let seen_request : Array[String] = [""]
  let seen_timeout : Array[Int] = [0]
  let transport = stdio_transport_with("mcp-server --stdio", 30, fn(
    command,
    request,
    timeout_ms,
  ) {
    seen_command[0] = command
    seen_request[0] = request
    seen_timeout[0] = timeout_ms
    "{\"result\":\"ok\"}"
  })
  let out = transport("{\"jsonrpc\":\"2.0\"}")
  inspect(out, content="{\"result\":\"ok\"}")
  inspect(seen_command[0], content="mcp-server --stdio")
  inspect(seen_request[0], content="{\"jsonrpc\":\"2.0\"}")
  inspect(seen_timeout[0], content="30000")
}
