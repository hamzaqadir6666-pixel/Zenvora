// Incremental SSE decoder. No assumption that a network chunk is a complete line or UTF-8 character.
export async function readCompletion(response, onDelta) {
  if (!response.body) throw new Error('The local engine returned an empty stream.');
  const reader = response.body.getReader();
  const decoder = new TextDecoder();
  let buffer = '', done = false;
  function consume(frame) {
    if (!frame.trim()) return;
    const lines = frame.split('\n');
    const event = lines.find(line => line.startsWith('event:'))?.slice(6).trim();
    const data = lines.filter(line => line.startsWith('data:')).map(line => line.slice(5).trimStart()).join('\n');
    if (!data) return;
    if (data === '[DONE]') { done = true; return; }
    let value;
    try { value = JSON.parse(data); } catch { throw new Error('The local engine returned a malformed response.'); }
    if (event === 'error' || value.error) throw new Error(typeof value.error === 'string' ? value.error : value.error?.message || 'The local model encountered an error.');
    const text = value.choices?.[0]?.delta?.content;
    if (typeof text === 'string') onDelta(text);
  }
  try {
    while (!done) {
      const chunk = await reader.read();
      buffer += decoder.decode(chunk.value || new Uint8Array(), { stream: !chunk.done });
      // Normalize CRLF after appending, so CR and LF can straddle chunks.
      buffer = buffer.replace(/\r\n/g, '\n');
      let end;
      while ((end = buffer.indexOf('\n\n')) !== -1) {
        consume(buffer.slice(0, end));
        buffer = buffer.slice(end + 2);
        if (done) break;
      }
      if (chunk.done) {
        if (buffer.trim()) consume(buffer);
        break;
      }
    }
    if (!done) throw new Error('The response was interrupted. Any text above is a partial result.');
  } finally {
    await reader.cancel().catch(() => {});
    reader.releaseLock();
  }
}
