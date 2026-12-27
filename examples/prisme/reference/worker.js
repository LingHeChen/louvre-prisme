// Executed after the embedded luau-web module. All commands operate on the
// same fixed gallery. A visitor cannot replace its entry point or modules.
const startAt = performance.now();
let vm;
let frame;
let queue = Promise.resolve();

async function dispatch(message) {
  const { op, id, value, seq } = message;
  if (op === 'init') {
    vm?.destroy();
    vm = await LuauState.createAsync();
    const bootstrap = vm.loadstring(hostChunk, '@louvre.luau', true);
    const entry = vm.loadstring(samplesChunk, '@prisme.luau', true);
    [frame] = await bootstrap(entry);
  }
  const [serialized] = await frame(performance.now() - startAt, op, id, value);
  postMessage({ seq, result: JSON.parse(serialized) });
}

self.onmessage = ({data}) => {
  queue = queue.then(() => dispatch(data)).catch(error => {
    postMessage({ error: String(error?.message ?? error).slice(0, 500) });
  });
};
