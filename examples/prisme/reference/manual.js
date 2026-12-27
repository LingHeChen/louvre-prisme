{
const find = id => document.getElementById(id);
const one = css => document.querySelector(css);
const all = css => [...document.querySelectorAll(css)];
const source = find('book-data');
const book = JSON.parse(source.textContent);
source.remove();
const $ = (tag, cls, content) => {
  const n = document.createElement(tag);
  if (cls) n.className = cls;
  if (content !== undefined) n.textContent = content;
  return n;
};
const paths = ['outremer','grenat','malachite'];
const plates = [
  ['Outremer','群青','白色大理石头像与折射蓝光的棱镜'],
  ['Grenat','石榴红','红色光学玻璃映照雕像衣褶'],
  ['Malachite','孔雀绿','石翼与孔雀绿折光玻璃'],
];
const groups = ['全部',...book.groups];
const tokens = ['background','surface','text','muted','border','soft','accent','onAccent','hover','pressed','focus'];
const first = ['Button','Segmented','Slider','Stepper','Search','Switch','TabBar','ProgressRing','DatePicker','CommandPalette','TagInput','Facet'];
const ids = [...first,...book.entries.map(e=>e.key).filter(id=>!first.includes(id))];
const shelf = find('shelf');
const query = find('query');
const sheet = find('detail');
const entries = new Map(book.entries.map(e=>[e.key,e]));
const feedback = find('feedback');
const code = find('snippet');
let palette = 0;
let night = false;
let category = 0;
let expanded = false;
let live = false;
let current = null;
let results = [];
let focusOrigin;
let dismiss;

function say(message) {
  clearTimeout(dismiss);
  (document.querySelector('dialog[open] .drawer') || document.body).append(feedback);
  feedback.textContent = message;
  dismiss = setTimeout(()=>{feedback.textContent='';},2200);
}
function download(name, value, mime='text/plain') {
  const address = URL.createObjectURL(new Blob([value],{type:mime+';charset=utf-8'}));
  const link = $('a');
  link.href = address;
  link.download = name;
  document.body.append(link);
  link.click();
  link.remove();
  setTimeout(()=>URL.revokeObjectURL(address),10000);
}
async function copy(value) {
  try {
    await navigator.clipboard.writeText(value);
  } catch {
    // A file:// page may lack the Async Clipboard API. Copy only on an
    // explicit user gesture and keep the fallback inside the active dialog.
    const area = $('textarea','sr');
    area.value = value;
    const old = document.activeElement;
    (document.querySelector('dialog[open] .drawer') || document.body).append(area);
    area.select();
    let success = false;
    try { success = document.execCommand('copy'); } catch { /* show manual fallback */ }
    area.remove();
    old?.focus({preventScroll:true});
    if (!success) {
      window.prompt('请手动复制',value);
      return;
    }
  }
  say('已复制到剪贴板');
}
function icon(name) {
  const s = svg('svg');
  s.setAttribute('class','ic');
  s.setAttribute('aria-hidden','true');
  const use = svg('use');
  use.setAttribute('href','#i-'+name);
  s.append(use);
  return s;
}
function template(item) {
  const lead=book.prelude.replace('%s',paths[palette]).replace('%s',night?'dark':'light');
  return lead+item.code+book.epilogue;
}
function markdown() {
  const fence = String.fromCharCode(96).repeat(3);
  const head = [book.intro];
  for (const item of book.entries) {
    head.push('## '+item.key+' · '+item.name,item.description,'常用属性  '+item.props,
              fence+'luau\n'+template(item).trimEnd()+'\n'+fence);
  }
  return head.join('\n\n')+'\n';
}
function highlight(value) {
  code.replaceChildren();
  const pattern = /("(?:\\.|[^"\\])*")|\b(local|function|return|end|true|false|if|then|else|nil)\b/g;
  let offset = 0;
  for (const m of value.matchAll(pattern)) {
    code.append(value.slice(offset,m.index),$(m[1]?'i':'b','',m[0]));
    offset = m.index + m[0].length;
  }
  code.append(value.slice(offset));
}
function returnPreview() {
  if (!current) return;
  current.pocket.append(current.demo);
  current.pocket.style.minHeight='';
}
const componentHash = item => '#component/'+item.key;
function openEntry(item, origin=item.button) {
  returnPreview();
  current = item;
  find('component-title').replaceChildren(item.key+' ',$('span','',item.name));
  find('place').textContent=groups[item.group]+'  /  '+countLabel(book.entries.indexOf(item)+1);
  item.pocket.style.minHeight=item.pocket.offsetHeight+'px';
  find('description').textContent=item.description;
  find('props').textContent=item.props;
  find('stage').append(item.demo);
  highlight(template(item));
  if (!sheet.open) {
    focusOrigin = origin;
    if (location.hash!==componentHash(item)) history.pushState({detail:true},'',componentHash(item));
    sheet.showModal();
  } else history.replaceState(history.state,'',componentHash(item));
  one('#detail .drawer-body').scrollTop=0;
  const lone=results.length<2;
  find('next').disabled=lone;
  find('previous').disabled=lone;
}
function move(dir) {
  if (!current || !results.length) return;
  openEntry(results[(results.indexOf(current)+dir+results.length)%results.length]);
}
sheet.addEventListener('close',()=>{
  if (!current || sheet.open) return;
  const hash=componentHash(current);
  returnPreview();
  current=null;
  focusOrigin?.focus({preventScroll:true});
  if (location.hash===hash) {
    if (history.state?.detail) history.back();
    else history.replaceState(null,'',groupHash());
  }
});
all('[data-close]').forEach(btn=>btn.onclick=()=>btn.closest('dialog').close());
all('dialog').forEach(el=>el.addEventListener('click',e=>{
  if (e.target===el && e.clientX<el.getBoundingClientRect().left) el.close();
}));
find('next').onclick=()=>move(1);
find('previous').onclick=()=>move(-1);
find('share').onclick=()=>{
  // Never put a visitor's local file path or search history on the clipboard.
  const base = location.protocol==='file:'?'https://linghechen.github.io/louvre-prisme/':location.origin+location.pathname;
  copy(base+componentHash(current));
};
find('save').onclick=()=>download('main.luau',template(current));
find('copy').onclick=()=>copy(template(current));
find('starter').onclick=()=>download('main.luau',template(entries.get('Stepper')));
const commands = {
  github: find('install-commands').textContent,
  prebuilt: 'louvre new prisme-demo\ncd prisme-demo\n'+book.prebuilt,
  offline: 'louvre new prisme-demo\ncd prisme-demo\nlouvre add prisme --path ../'+book.filename,
};
const onlineHint=find('install-hint').innerHTML;
for (const source of Object.keys(commands)) {
  find(source).onclick=()=>{
    for (const key of Object.keys(commands)) find(key).setAttribute('aria-pressed',String(key===source));
    find('install-commands').textContent=commands[source];
    const hint=find('install-hint');
    if (source==='github') hint.innerHTML=onlineHint;
    else if (source==='prebuilt') hint.textContent='从 GitHub Release 直接下载纯 Luau 组件包，跳过展厅和图片。已有项目只需最后一行。将起始脚本放在项目的 src/main.luau。';
    else hint.textContent='下载下方的离线组件包 '+book.filename+'，在文件所在目录运行这三行命令。把起始脚本放在新项目的 src/main.luau。';
  };
}
find('install-copy').onclick=()=>copy(find('install-commands').textContent);
find('manual').onclick=()=>download('Prisme.md',markdown(),'text/markdown');
find('checksum').onclick=()=>copy(book.digest);
find('licenses').onclick=()=>find('legal').showModal();
find('license-text').textContent=book.licenses;
all('[data-package]').forEach(link=>{
  link.href=book.archive;
  link.download=book.filename;
  link.title=book.filename;
});

const groupSlugs = ['','actions','forms','content','status','layout','mobile','navigation','editing','data'];
const groupHash = () => '#collection'+(category?'/'+groupSlugs[category]:'');
const categories = find('categories');
const reset = find('reset-query');
const countLabel = value => String(value).padStart(2,'0');

function filter() {
  const q = query.value.trim().toLowerCase();
  const words = q ? q.split(/\s+/) : [];
  const counts = groups.map(()=>0);
  results = [];
  for (const id of ids) {
    const item = entries.get(id);
    const hit = words.every(word=>item.index.includes(word));
    if (hit) {
      counts[0]++;
      counts[item.group]++;
    }
    const match = hit && (!category || item.group===category);
    if (match) results.push(item);
    item.card.hidden = !match || (!category && !q && !expanded && results.length>first.length);
  }
  const total = results.length;
  find('total').textContent=countLabel(total);
  find('result-count').textContent=groups[category]+'，共 '+total+' 个组件';
  find('empty').hidden=!!total;
  find('clear').dataset.keepQuery=String(!!counts[0]);
  find('clear').textContent=counts[0]?'在全部分类中查看 '+counts[0]+' 个结果':'清除筛选';
  reset.hidden=!query.value;
  one('.filter kbd').hidden=!reset.hidden;
  find('expand').hidden=!!category || !!q || total<=first.length;
  find('expand').textContent=expanded?'收起图录':'显示全部 '+ids.length+' 个组件';
  find('expand').setAttribute('aria-expanded',String(expanded));
  Array.from(categories.children).forEach((btn,index)=>{
    btn.setAttribute('aria-pressed',String(index===category));
    btn.lastElementChild.textContent=countLabel(counts[index]);
    btn.title=groups[index]+' · '+counts[index];
  });
}

// A control behind a sticky bar is technically in the viewport. Browsers
// sometimes leave it covered on Shift+Tab even with scroll-margin set.
find('collection').addEventListener('focusin',e=>{
  if (!e.target.matches(':focus-visible')) return;
  const top = one('header').getBoundingClientRect().bottom;
  const edge = shelf.contains(e.target) ? Math.max(top,categories.getBoundingClientRect().bottom) : top;
  const offset = e.target.getBoundingClientRect().top - edge - 6;
  if (offset < 0) window.scrollBy({top:offset,behavior:'instant'});
});

function selectGroup(index) {
  const scrolled = find('collection').getBoundingClientRect().top < one('header').offsetHeight-2;
  category=index;
  expanded=false;
  filter();
  history.replaceState(null,'',groupHash());
  if (scrolled) find('collection').scrollIntoView({behavior:'instant'});
}

groups.forEach((label,index)=>{
  const tab=$('button');
  tab.setAttribute('aria-label',label);
  tab.setAttribute('aria-controls','shelf');
  tab.append($('span','full',label),$('span','short',['全部','操作','表单','内容','状态','布局','移动','导航','编辑','数据'][index]),$('span','count'));
  tab.onclick=()=>selectGroup(index);
  categories.append(tab);
});
categories.onkeydown=e=>{
  const buttons=Array.from(categories.children);
  const index=buttons.indexOf(e.target);
  const next={ArrowLeft:index-1,ArrowRight:index+1,Home:0,End:buttons.length-1}[e.key];
  if (index<0 || next===undefined || e.metaKey || e.altKey || e.ctrlKey) return;
  e.preventDefault();
  const target=buttons[(next+buttons.length)%buttons.length];
  target.focus({preventScroll:true});
  target.click();
};
for (const id of ids) {
  const item=entries.get(id);
  item.index=[id,item.name,item.props,groups[item.group]].join(' ').toLowerCase();
  item.card=$('article','tile');
  item.card.dataset.name=id;
  const heading=$('h3');
  item.button=$('button','tile-title',id);
  const action=$('span','tile-action');
  action.append($('span','','代码'),icon('code'));
  item.button.append($('span','tile-name',item.name),action);
  item.button.title='查看 '+id+' 的完整 Luau 代码';
  item.button.setAttribute('aria-label',id+' '+item.name+' · 查看代码');
  item.button.setAttribute('aria-haspopup','dialog');
  item.button.onclick=()=>openEntry(item);
  heading.append(item.button);
  item.pocket=$('div','example');
  item.demo=$('div','demo');
  item.pocket.append(item.demo);
  item.card.append(heading,item.pocket);
  shelf.append(item.card);
}
function clearQuery() {
  query.value='';
  filter();
  query.focus({preventScroll:true});
}
one('.filter').onclick=e=>{
  if (!e.target.closest('button') && e.target!==query) query.focus();
};
reset.onmousedown=e=>e.preventDefault();
reset.onclick=clearQuery;
query.oninput=e=>{ if (!e.isComposing) filter(); };
query.addEventListener('compositionend',filter);
query.onkeydown=e=>{
  if (e.isComposing || e.keyCode===229) return;
  if (e.key==='Enter' && results.length) {
    e.preventDefault();
    openEntry(results[0],query);
  } else if (e.key==='Escape') {
    e.preventDefault();
    if (query.value) clearQuery();
    else query.blur();
  }
};
find('clear').onclick=()=>{
  if (find('clear').dataset.keepQuery!=='true') query.value='';
  selectGroup(0);
  query.focus();
};
find('expand').onclick=()=>{
  expanded=!expanded;
  filter();
  if (!expanded) find('collection').scrollIntoView({block:'start'});
};
filter();

function pigments(theme) {
  document.documentElement.dataset.mode=theme.mode;
  for (const key of tokens) document.documentElement.style.setProperty('--'+key,theme[key]);
  const grid=find('pigments');
  for (const key of tokens) {
    let chip = grid.querySelector('[data-token="'+key+'"]');
    if (!chip) {
      chip=$('button','pigment');
      chip.dataset.token=key;
      chip.append($('i'),$('strong','',key),$('span'));
      grid.append(chip);
    }
    chip.firstChild.style.background=theme[key];
    chip.lastChild.textContent=theme[key];
    chip.title='复制 '+key+' 色值';
    chip.onclick=()=>copy(theme[key]);
  }
  let allButton=grid.querySelector('.palette-copy');
  if (!allButton) {
    allButton=$('button','minor palette-copy','复制主题');
    allButton.append(icon('copy'));
    allButton.onclick=()=>copy(book.prelude.replace('%s',paths[palette]).replace('%s',night?'dark':'light').trimEnd());
    grid.append(allButton);
  }
}

const photos = book.pictures.map((url,i)=>{
  const img=new Image();
  img.alt=plates[i][2];
  if (i===0 || !book.workerPath) img.src=url;
  img.width=1774;img.height=887;
  find('pictures').append(img);
  return img;
});
const swatches=all('.swatch');
function selectColor(index,send=true) {
  palette=(index+photos.length)%photos.length;
  const title=plates[palette];
  find('french').textContent=title[0];
  find('chinese').textContent=title[1];
  find('folio').textContent='0'+(palette+1);
  find('color-title').textContent=title[0];
  find('color-mode').textContent=title[1]+' · '+(night?'深色':'浅色');
  const active=photos[palette];
  const reveal=()=>{
    if (photos[palette]===active) photos.forEach(img=>img.classList.toggle('on',img===active));
  };
  if (!active.hasAttribute('src')) active.src=book.pictures[palette];
  if (active.complete && active.naturalWidth) reveal();
  else active.onload=reveal;
  photos.forEach((img,i)=>{
    img.setAttribute('aria-hidden',String(i!==palette));
    swatches[i].setAttribute('aria-pressed',String(i===palette));
  });
  find('theme').setAttribute('aria-label',night?'切换到浅色模式':'切换到深色模式');
  find('theme').replaceChildren(icon(night?'sun':'moon'));
  if (send) runtime.send('press',paths[palette]+'.'+(night?'dark':'light'));
}
swatches.forEach((swatch,i)=>swatch.onclick=()=>selectColor(i));
find('back').onclick=()=>selectColor(palette-1);
find('forward').onclick=()=>selectColor(palette+1);
find('theme').onclick=()=>{night=!night;selectColor(palette);};
selectColor(0,false);

function showFailure(message) {
  const error = find('load-error');
  error.textContent='预览未能启动。'+message+'。仍可下载组件包和完整脚本。';
  error.hidden=false;
  shelf.setAttribute('aria-busy','false');
}
let paletteKey='';
const lens=find('pocket-lens');
const room=find('pocket');
let lensWidth=340, lensHeight=500;
let automatic=true;
let stamps=0;
function resizeLens() {
  const fits = room.clientWidth>=632;
  const wide = fits && (automatic || room.dataset.device==='tablet');
  room.dataset.layout=wide?'tablet':'phone';
  find('phone').setAttribute('aria-pressed',String(!wide));
  find('tablet').setAttribute('aria-pressed',String(wide));
  find('tablet').disabled=!fits;
  const width=Math.max(248,Math.min(940,lens.clientWidth));
  const height=Math.max(182,Math.min(500,lens.clientHeight));
  find('measurement').textContent=width+' × '+height;
  if (width!==lensWidth && live) {
    lensWidth=width;
    runtime.send('value','lens.width',width);
  }
  if (height!==lensHeight && live) {
    lensHeight=height;
    runtime.send('value','lens.height',height);
  }
}
for (const device of ['phone','tablet']) find(device).onclick=()=>{
  automatic=false;
  room.dataset.device=device;
  resizeLens();
};
find('pocket-code').onclick=()=>download('main.luau',book.pocket.replace('P.theme()',
    'P.theme{scheme="'+paths[palette]+'",mode="'+(night?'dark':'light')+'"}'));
const geometryObserver=new ResizeObserver(()=>{
  cancelAnimationFrame(stamps);
  stamps=requestAnimationFrame(resizeLens);
});
geometryObserver.observe(room);
geometryObserver.observe(lens);
const runtime = previewView(showFailure, (frame,seq,paint)=>{
  const id=frame.theme.accent+frame.theme.mode;
  if (id!==paletteKey) {paletteKey=id;pigments(frame.theme);}
  let count=0;
  for (const root of frame.root) {
    if (!root.id.startsWith('demo.')) continue;
    if (root.id==='demo.Pocket') {
      paint(find('pocket-view'),children(root)[0],seq);
      continue;
    }
    const item=entries.get(root.id.slice(5));
    const example=children(root)[0];
    paint(item.demo,example,seq);
    if (item.key==='Facet') paint(find('facet-view'),example,seq);
    count++;
  }
  if (!live && count!==book.entries.length) throw Error('预览条目不完整');
  shelf.setAttribute('aria-busy','false');
  if (!live) {
    live=true;
    const error=find('load-error');
    error.hidden=true;
    error.textContent='';
    resizeLens();
  }
});
try { runtime.start(book.worker,book.workerPath); } catch (e) { showFailure(e.message); }
setTimeout(()=>{
  if (!live && find('load-error').hidden) showFailure('请检查网络和浏览器的 WebAssembly 支持');
},book.workerPath ? 45000 : 10000);
document.addEventListener('keydown',e=>{
  if (e.defaultPrevented||e.metaKey||e.ctrlKey||e.altKey||e.isComposing||e.target.matches('textarea,input,[contenteditable]')) return;
  if (sheet.open) {
    if (e.target.closest('.demo,pre')) return;
    if(e.key==='ArrowRight') move(1);
    if(e.key==='ArrowLeft') move(-1);
    return;
  }
  if (e.key==='/' && !one('dialog[open]')) {
    e.preventDefault();
    find('collection').scrollIntoView();
    query.focus({preventScroll:true});
    query.select();
  }
});
const links=all('nav a');
const markers=links.slice(1).map(a=>one(a.hash));
function updateLinks() {
  let active=0;
  markers.forEach((el,i)=>{if (el.getBoundingClientRect().top<150) active=i+1;});
  if (window.innerHeight+window.scrollY>=document.documentElement.scrollHeight-3) active=links.length-1;
  links.forEach((link,i)=>i===active?link.setAttribute('aria-current','location'):link.removeAttribute('aria-current'));
}
window.addEventListener('scroll',updateLinks,{passive:true});
window.addEventListener('resize',updateLinks);

// A component link works in both the offline book and on Pages. Back restores
// the existing gallery (including its query and all running Luau state).
function followLocation() {
  const key=location.hash.match(/^#component\/(\w+)$/)?.[1];
  const item=entries.get(key);
  if (item) {
    if (!results.includes(item) || item.card.hidden || !history.state?.detail) {
      query.value='';
      category=item.group;
      filter();
      item.card.scrollIntoView({block:'center',behavior:'instant'});
    }
    openEntry(item);
  } else if (sheet.open) sheet.close();
  else if (location.hash.startsWith('#collection/')) {
    const index=groupSlugs.indexOf(location.hash.slice(12));
    if (index>0 && category!==index) {
      category=index;
      query.value='';
      filter();
      find('collection').scrollIntoView({behavior:'instant'});
    }
  } else if (location.hash==='#collection' && category) {
    category=0;
    filter();
  }
  updateLinks();
}
window.addEventListener('hashchange',followLocation);
followLocation();
}
