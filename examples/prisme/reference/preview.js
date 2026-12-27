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
    return seq;
  }
  // The native Search frame contains the editor, its glyph and optional clear
  // action. Keep one focus surface, including inside nested CommandPalettes.
  function attachSearch(frame, input) {
    frame.classList.add('search-frame');
    input.setAttribute('role','searchbox');
    input.enterKeyHint = 'search';
    frame.onclick = e => {
      if (!input.disabled && e.target !== input && !e.target.closest('button')) input.focus();
    };
    const clear = input.nextElementSibling;
    if (clear?.dataset.handle !== input.dataset.handle + '.clear') return;
    clear.classList.add('clear-search');
    clear.onmousedown = event => event.preventDefault();
    clear.onclick = () => {
      if (input.composing || input.disabled) return;
      // A late response to earlier typing must not put the old text back.
      inputs.set(input.dataset.handle, send('press',clear.dataset.handle));
      input.lastSent = input.value = '';
      input.focus({preventScroll:true});
    };
    input.clearSearch = () => {
      // Escape can precede the first worker reply that enables the button.
      if (clear.disabled) {
        input.value = '';
        input.oninput();
      } else clear.click();
    };
  }
  function focusChoice(event) {
    if (event.metaKey || event.ctrlKey || event.altKey) return;
    const target=event.currentTarget;
    const items=[...target.parentNode.querySelectorAll(':scope > [data-kind=Tab]:enabled')];
    if (items.length<2) return;
    const index=items.indexOf(target);
    const next={ArrowLeft:index-1,ArrowRight:index+1,ArrowUp:index-1,ArrowDown:index+1,
                Home:0,End:items.length-1}[event.key];
    if (next===undefined) return;
    event.preventDefault();
    items[(next+items.length)%items.length].focus();
  }
  function syncSelect(frame) {
    const trigger=frame.firstElementChild;
    const options=()=>frame.querySelectorAll('[data-kind=Tab]:enabled');
    const open=!!frame.querySelector('[data-kind=Tab]');
    trigger.setAttribute('aria-expanded',String(open));
    if (open && frame.focusOption) {
      const items=options();
      const selected=frame.querySelector('[aria-pressed=true]:enabled');
      (selected || items[frame.focusOption==='last'?items.length-1:0])?.focus();
    }
    frame.focusOption=null;
    frame.onkeydown=e=>{
      if (e.key==='Escape' && open) {
        e.preventDefault();
        trigger.click();
        trigger.focus();
      } else if (e.target===trigger && (e.key==='ArrowDown'||e.key==='ArrowUp')) {
        e.preventDefault();
        const last=e.key==='ArrowUp';
        if (open) {
          const items=options();
          items[last?items.length-1:0]?.focus();
        } else {
          frame.focusOption=last?'last':'first';
          trigger.click();
        }
      }
    };
    frame.onclick=e=>{
      if (e.target.dataset.kind==='Tab') trigger.focus({preventScroll:true});
    };
  }
  function updateTrack(node) {
    const span = Number(node.max) - Number(node.min);
    const ratio = span > 0 ? (node.valueAsNumber - Number(node.min)) / span : 0;
    node.style.setProperty('--track', 100 * ratio + '%');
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
      if (item.kind === 'Tab') node.onkeydown = focusChoice;
      if (item.kind === 'Checkbox') node.setAttribute('role', 'checkbox');
      if (item.kind === 'Toggle') node.setAttribute('role', 'switch');
      node.onclick = () => fire('press');
    }
    if (item.kind === 'Slider') {
      node.type = 'range';
      node.oninput = () => {
        updateTrack(node);
        fire('value', node.valueAsNumber);
      };
    }
    if (item.kind === 'Input') {
      node.autocomplete = 'off';
      node.addEventListener('compositionstart', () => { node.composing = true; });
      node.addEventListener('compositionend', () => {
        node.composing = false;
        node.oninput();
      });
      node.oninput = event => {
        if (node.composing || event?.isComposing || node.lastSent === node.value) return;
        node.lastSent = node.value;
        fire('text', node.value);
      };
      node.onkeydown = e => {
        if (node.composing || e.isComposing || e.keyCode === 229) return;
        if (e.key === 'Escape' && node.clearSearch && node.value) {
          e.preventDefault();
          node.clearSearch();
        } else if (e.key === 'Escape' && item.autofocus) {
          const cancel = node.parentElement.querySelector(':scope > button[data-handle$=".cancel"]:enabled');
          if (cancel) {
            e.preventDefault();
            cancel.click();
          }
        } else if (e.key === 'Enter' && !item.multiline) {
          e.preventDefault();
          fire('submit', node.value);
        }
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
      // Only a newly mounted editor may request focus. Repainting a theme or
      // a sibling must not interrupt the user editing a different preview.
      if (item.autofocus) queueMicrotask(()=>{
        if (fresh.isConnected && fresh.getClientRects().length) fresh.focus({preventScroll:true});
      });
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
      updateTrack(node);
    } else if (item.kind === 'Progress') {
      node.max = num(item.max, 100) - num(item.min);
      node.value = num(item.value) - num(item.min);
    } else {
      const list = children(item);
      list.forEach((child, i) => patch(node, i, child, seq));
      while (node.children.length > list.length) node.lastElementChild.remove();
      if (item.kind === 'Div' && item.id?.endsWith('.search-frame')) {
        const input = node.querySelector(':scope > input');
        if (input && !input.hasAttribute('role')) attachSearch(node,input);
      } else if (item.kind === 'Div' && item.id?.endsWith('.select-frame')) {
        syncSelect(node);
      }
    }
  }
  function paint(container, node, seq) {
    const identity = JSON.stringify(node);
    if (container.lastView !== identity) {
      const active=container.contains(document.activeElement) ? document.activeElement : null;
      patch(container, 0, node, seq);
      if (active && !active.isConnected) {
        // InlineEdit replaces the editor and its actions with one edit button.
        const actions=container.querySelectorAll('button:enabled,input:enabled,textarea:enabled');
        if (actions.length===1) actions[0].focus({preventScroll:true});
      }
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
