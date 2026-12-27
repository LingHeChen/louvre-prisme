// The interactive book reuses the documentation renderer's styleElement,
// children and draw helpers. Prisme also puts glyphs inside native buttons.
function previewView(report, packet) {
  let sequence = 0;
  let engine = null;
  let workerURL;
  const inputs = new Map();
  const actions = new Set(['Button', 'Tab', 'Checkbox', 'Toggle']);
  const types = {
    Div:'div', Text:'span', Button:'button', Tab:'button', Checkbox:'button',
    Toggle:'button', Slider:'input', Progress:'progress', Input:'input', Canvas:'svg',
  };
  function send(op, id, value) {
    const seq = ++sequence;
    if (op === 'text' || op === 'value') inputs.set(id, seq);
    engine.postMessage({op,id,value,seq});
  }
  function buildNode(item, key) {
    const tag = item.multiline ? 'textarea' : types[item.kind];
    if (!tag) throw Error('未支持的组件 ' + item.kind);
    const node = tag === 'svg' ? svg(tag) : el(tag);
    node.setAttribute('data-kind', item.kind);
    node.dataset.key = key;
    const fire = (op, value) => send(op, item.id, value);
    if (actions.has(item.kind)) {
      node.type = 'button';
      if (item.kind === 'Checkbox') node.setAttribute('role', 'checkbox');
      if (item.kind === 'Toggle') node.setAttribute('role', 'switch');
      node.onclick = () => fire('press');
    }
    if (item.kind === 'Slider') {
      node.type = 'range';
      node.oninput = () => fire('value', node.valueAsNumber);
    }
    if (item.kind === 'Input') {
      node.autocomplete = 'off';
      node.oncompositionstart = () => { node.composing = true; };
      node.oncompositionend = () => {
        node.composing = false;
        node.oninput();
      };
      node.oninput = () => {
        if (node.composing || node.lastSent === node.value) return;
        node.lastSent = node.value;
        fire('text', node.value);
      };
      node.onkeydown = e => {
        if (node.composing || e.isComposing || e.key !== 'Enter' || item.multiline) return;
        e.preventDefault();
        fire('submit', node.value);
      };
    }
    return node;
  }
  function patch(parent, index, item, seq) {
    let node = parent.children[index];
    const key = item.kind + ':' + (item.id || '') + ':' + !!item.multiline;
    if (!node || node.dataset.key !== key) {
      const fresh = buildNode(item, key);
      if (node) node.replaceWith(fresh);
      else parent.append(fresh);
      node = fresh;
    }
    if (item.id) node.setAttribute('data-handle', item.id);
    if (typeof item.label === 'string') node.setAttribute('aria-label', item.label);
    if (actions.has(item.kind) || item.kind === 'Slider' || item.kind === 'Input') {
      node.disabled = !!item.disabled;
    }
    if (item.kind === 'Tab') node.setAttribute('aria-pressed', String(!!item.checked));
    if (item.kind === 'Toggle' || item.kind === 'Checkbox') {
      node.setAttribute('aria-checked', String(!!item.checked));
    }
    styleElement(node, item);
    const s = item.style || {};
    if (s.auto_width === false && !s.width && !s.grow) node.style.width = '100%';
    if (item.kind === 'Text') {
      if (node.textContent !== text(item.text)) node.textContent = text(item.text);
    } else if (item.kind === 'Canvas') {
      const identity = JSON.stringify(item);
      if (node.lastFrame !== identity) {
        node.lastFrame = identity;
        if (item.label) node.setAttribute('role', 'img');
        else node.setAttribute('aria-hidden', 'true');
        node.setAttribute('viewBox', '0 0 ' + s.width + ' ' + s.height);
        node.replaceChildren();
        children(item).forEach(shape => draw(node, shape));
      }
    } else if (item.kind === 'Input') {
      node.placeholder = text(item.placeholder);
      if (!node.composing && (inputs.get(item.id) || 0) <= seq) {
        if (node.value !== text(item.value)) node.value = text(item.value);
        node.lastSent = node.value;
      }
    } else if (item.kind === 'Slider') {
      node.min = num(item.min);
      node.max = num(item.max, 100);
      if ((inputs.get(item.id) || 0) <= seq) node.value = num(item.value);
      const fraction = (node.valueAsNumber - Number(node.min)) / (Number(node.max) - Number(node.min));
      node.style.setProperty('--track', 100 * fraction + '%');
    } else if (item.kind === 'Progress') {
      node.max = num(item.max, 100) - num(item.min);
      node.value = num(item.value) - num(item.min);
    } else {
      const list = children(item);
      list.forEach((child, i) => patch(node, i, child, seq));
      while (node.children.length > list.length) node.lastElementChild.remove();
    }
  }
  function paint(container, node, seq) {
    const identity = JSON.stringify(node);
    if (container.lastView !== identity) {
      patch(container, 0, node, seq);
      container.lastView = identity;
    }
  }
  function start(code, path) {
    engine?.terminate();
    if (workerURL) URL.revokeObjectURL(workerURL);
    workerURL = path ? null : URL.createObjectURL(new Blob([code], { type:'text/javascript' }));
    engine = new Worker(path || workerURL);
    engine.onmessage = e => {
      const {error, result, seq} = e.data;
      if (error) return report(error);
      try { packet(result, seq, paint); }
      catch (e) { report(e.message); }
    };
    engine.onerror = e => report(e.message || '此浏览器未能载入离线运行时');
    send('init');
  }
  return {start, send};
}
