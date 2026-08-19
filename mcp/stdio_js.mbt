///|
/// JS target: run a command with the request piped to stdin (one-shot).
fn stdio_call(command : String, request : String, timeout_ms : Int) -> String {
  js_stdio_call(command, request, timeout_ms)
}

///|
extern "js" fn js_stdio_call(
  command : String,
  request : String,
  timeout_ms : Int,
) -> String =
  #|(command, request, timeoutMs) => {
  #|  try {
  #|    const { spawnSync } = require('child_process');
  #|    const result = spawnSync(command, {
  #|      shell: true,
  #|      input: request + '\n',
  #|      encoding: 'utf-8',
  #|      timeout: timeoutMs > 0 ? timeoutMs : undefined,
  #|      maxBuffer: 50 * 1024 * 1024,
  #|    });
  #|    if (result.error) { return 'Error: ' + (result.error.message || String(result.error)); }
  #|    if (result.status !== 0) { return 'Error: exit code ' + result.status + ': ' + (result.stderr || ''); }
  #|    return result.stdout || '';
  #|  } catch (e) {
  #|    return 'Error: ' + (e.message || String(e));
  #|  }
  #|}
