const { test } = require('node:test');
const assert = require('node:assert/strict');
function chunksResponse(text) {
  const bytes = new TextEncoder().encode(text);
  return new Response(new ReadableStream({ start(controller) { for (const byte of bytes) controller.enqueue(Uint8Array.of(byte)); controller.close(); } }));
}
test('SSE parser handles one-byte UTF-8 chunks, CRLF, and multiple frames', async () => {
  const { readCompletion } = await import('../ui/stream.mjs');
  let text = '';
  await readCompletion(chunksResponse(': keepalive\r\n\r\ndata: {"choices":[{"delta":{"content":"café 🍋"}}]}\r\n\r\ndata: [DONE]\r\n\r\n'), value => text += value);
  assert.equal(text, 'café 🍋');
});
test('SSE errors and interrupted streams cannot look successful', async () => {
  const { readCompletion } = await import('../ui/stream.mjs');
  await assert.rejects(readCompletion(chunksResponse('event: error\ndata: {"error":"Model disconnected"}\n\n'), () => {}), /Model disconnected/);
  await assert.rejects(readCompletion(chunksResponse('data: {"choices":[]}\n\n'), () => {}), /interrupted/);
  await assert.rejects(readCompletion(chunksResponse('data: not-json\n\n'), () => {}), /malformed/);
});
