// Executed by the simulator test host in an isolated WebKit process.
// Drive the real Luau worker, waiting for state changes between gestures.
const wait = ms => new Promise(resolve=>setTimeout(resolve,ms));
const one = selector => document.querySelector(selector);
const id = name => one('[data-handle="'+name+'"]');
const assert = (value,message) => { if (!value) throw Error(message); };
const until = async (fn,reason)=>{
  for (let n=0;n<200;n++) {
    if (fn()) return;
    await wait(50);
  }
  throw Error(reason+' '+(one('#load-error')?.textContent||''));
};
const tap = async name=>{
  const node=id(name);
  assert(node && !node.disabled,'Unavailable: '+name);
  node.scrollIntoView({block:'center',inline:'nearest',behavior:'instant'});
  await until(()=>{
    const rect=node.getBoundingClientRect();
    return rect.width>=43.99 && rect.height>=43.99 &&
      node.contains(document.elementFromPoint(rect.left+rect.width/2,rect.top+rect.height/2));
  },'Clipped or undersized target: '+name);
  node.click();
};
try {
  document.documentElement.style.scrollBehavior='auto';
  await until(()=>id('pocket.nav'),'Could not load Pocket');
  await until(()=>phase==='landscape'?innerWidth>innerHeight:innerWidth<innerHeight,'Orientation unchanged');
  if (phase==='column') await until(()=>innerWidth===390,'Narrow column not applied');
  if (phase==='restored' && screen.width>=700) await until(()=>innerWidth>390,'Width not restored');
  const wide=one('#pocket').clientWidth>=632;
  await until(()=>one('#pocket').dataset.layout===(wide?'tablet':'phone'),'Layout did not follow its container');
  const tabs=wide?'pocket.rail.':'pocket.tab.';
  await until(()=>id(tabs+'rooms'),'Navigation missing');
  if (phase==='portrait') {
    assert(document.querySelectorAll('.tile .demo > [data-kind]').length===60,'Missing demos');
    assert(one('#install-commands').textContent.includes('--github LingHeChen/louvre-prisme@v'),'Missing Git command');
    one('#prebuilt').click();
    assert(one('#install-commands').textContent.endsWith('--prebuilt'),'Missing release command');
    one('#offline').click();
    assert(one('#install-commands').textContent.includes('--path ../prisme-'),'Missing offline command');
    one('#github').click();
    const search=id('query');
    const frame=id('query.search-frame');
    frame.scrollIntoView({block:'center',behavior:'instant'});
    await until(()=>document.activeElement===search && getComputedStyle(frame).boxShadow!=='none',
      'Group focus '+[document.activeElement?.dataset.handle,document.activeElement?.tagName,frame.className,document.hasFocus()].join('/'));
    assert(getComputedStyle(search).outlineStyle==='none' && parseFloat(getComputedStyle(search).borderWidth)===0,
      'Double search outline');
    search.value='雕塑';
    search.dispatchEvent(new Event('input',{bubbles:true}));
    await until(()=>!id('query.clear').disabled,'No clear action');
    id('query.clear').click();
    await until(()=>!search.value && id('query.clear').disabled && document.activeElement===search,'Clear lost focus');
    search.blur();
    await tap('pocket.room.2');
    await until(()=>id('pocket.save') && one('#pocket-view').textContent.includes('石与风'),'Opening room');
    await tap('pocket.save');
    await until(()=>id('pocket.save')?.textContent.includes('取消收藏'),'Saving room');
    if (!wide) {
      await tap('pocket.nav.back');
      await until(()=>id('pocket.room.2'),'Going back');
    }
    await tap(tabs+'saved');
    await until(()=>id('pocket.room.2') && !id('pocket.room.1'),'Saved item');
    await tap(tabs+'rooms');
    await until(()=>id('pocket.room.1'),'Home');
  } else {
    await tap(tabs+'saved');
    await until(()=>id('pocket.room.2') && !id('pocket.room.1'),'Lost selection on rotation');
    await tap(tabs+'visit');
    await until(()=>id('pocket.edit'),'Itinerary');
    if (phase!=='restored') {
      await tap('pocket.edit');
      await until(()=>id('pocket.slot.minute.plus'),'Editor');
      await tap('pocket.slot.minute.plus');
      await until(()=>id('pocket.slot.minute.value')?.textContent.includes('45'),'Changing time');
      await tap('pocket.done');
      one('#theme').click();
    }
    await until(()=>one('#pocket-view').textContent.includes('10:45') &&
      document.documentElement.dataset.mode==='dark','Lost settings');
  }
  const lens=one('#pocket-lens');
  const scroll=one('#pocket-view [data-kind=Scroll]');
  if (scroll) scroll.scrollTop=0;
  // On a cold simulator WebKit may deliver a pending scrollIntoView after a
  // later relative scroll. Wait for the intended framing across several ticks.
  let stable=0;
  await until(()=>{
    const header=one('header').getBoundingClientRect();
    const box=lens.getBoundingClientRect();
    const top=header.bottom+Math.max(5,(innerHeight-header.bottom-box.height)*0.43);
    if (Math.abs(box.top-top)>2) {
      stable=0;
      window.scrollTo({top:window.scrollY+box.top-top,behavior:'instant'});
      return false;
    }
    return ++stable>=4;
  },'Preview did not settle below the sticky header');
  const header=one('header').getBoundingClientRect();
  const rect=lens.getBoundingClientRect();
  assert(rect.top>=header.bottom-2 && rect.bottom<=innerHeight+1,'Vertical clipping '+JSON.stringify(rect));
  const hits=[...lens.querySelectorAll('button')].map(el=>el.getBoundingClientRect());
  const bad=hits.filter(r=>r.width<43.99 || r.height<43.99 || r.x<rect.left-1 || r.right>rect.right+1);
  assert(!bad.length,'Undersized or clipped touch targets: '+JSON.stringify(bad));
  assert(document.documentElement.scrollWidth<=innerWidth+1,'Horizontal page overflow');
  assert(rect.width>=248,'No usable preview width');
  return JSON.stringify({width:innerWidth,height:innerHeight,body:document.documentElement.scrollWidth,
    preview:rect.width,layout:one('#pocket').dataset.layout,targets:hits.length,
    previewHeight:rect.height,top:header.height,theme:document.documentElement.dataset.mode});
} catch(error) { return String(error); }
