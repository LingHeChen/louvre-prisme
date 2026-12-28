// Executed by the simulator test host in an isolated WebKit process.
// Drive the real Luau worker, waiting for state changes between gestures.
const wait = ms => new Promise(resolve=>setTimeout(resolve,ms));
const one = selector => document.querySelector(selector);
const id = name => one('[data-control="'+name+'"]');
const assert = (value,message) => { if (!value) throw Error(message); };
const until = async (fn,reason)=>{
  for (let n=0;n<200;n++) {
    if (fn()) return;
    await wait(50);
  }
  throw Error(reason+' '+(one('#louvre-error')?.textContent||''));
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
  const inset=edge=>parseFloat(getComputedStyle(document.documentElement).getPropertyValue('--lv-inset-'+edge))||0;
  const preview=()=>one(standalone?'main':'#lv-lens');
  const wide=standalone ? Math.min(940,innerWidth)-inset('left')-inset('right')>=600 : id('mobile.plate').clientWidth>=636;
  if (!standalone) {
    await until(()=>id(wide?'device.tablet':'device.phone').getAttribute('aria-pressed')==='true','Layout did not follow its container');
  }
  const tabs=wide?'pocket.rail.':'pocket.tab.';
  await until(()=>id(tabs+'rooms'),'Navigation missing');
  if (phase==='portrait') {
    if (!standalone) {
      await until(()=>id('artwork')?.naturalWidth>0,'WebP artwork did not load');
      assert(document.querySelectorAll('article [data-control^="demo."] > [data-kind]').length===60,'Missing demos');
      assert(id('install.commands').textContent.includes('--github LingHeChen/louvre-prisme@v'),'Missing Git command');
      id('source.prebuilt').click();
      await until(()=>id('install.commands').textContent.endsWith('--prebuilt'),'Missing release command');
      id('source.offline').click();
      await until(()=>id('install.commands').textContent.includes('--path ../prisme-'),'Missing offline command');
      id('source.github').click();
      const search=id('query');
      const frame=id('query.search-frame');
      frame.scrollIntoView({block:'center',behavior:'instant'});
      await until(()=>document.activeElement===search && getComputedStyle(frame).boxShadow!=='none',
        'Group focus '+[document.activeElement?.dataset.control,document.activeElement?.tagName,frame.className,document.hasFocus()].join('/'));
      assert(getComputedStyle(search).outlineStyle==='none' && parseFloat(getComputedStyle(search).borderWidth)===0,
        'Double search outline');
      search.value='雕塑';
      search.dispatchEvent(new Event('input',{bubbles:true}));
      await until(()=>!id('query.clear').disabled,'No clear action');
      id('query.clear').click();
      await until(()=>!search.value && id('query.clear').disabled && document.activeElement===search,'Clear lost focus');
      search.blur();
    }
    await tap('pocket.room.2');
    await until(()=>id('pocket.save') && preview().textContent.includes('石与风'),'Opening room');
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
      if (!standalone) id('book.theme').click();
    }
    await until(()=>preview().textContent.includes('10:45') &&
      (standalone || document.documentElement.dataset.mode==='dark'),'Lost settings');
  }
  const scroll=preview().querySelector('[data-control^="pocket.scroll."]');
  if (scroll) scroll.scrollTop=0;
  let headerBottom=0;
  if (standalone) {
    await until(()=>{
      const nav=id('pocket.nav').getBoundingClientRect();
      const end=(wide?scroll:id('pocket.tab.rooms')).getBoundingClientRect();
      return Math.abs(nav.top-inset('top'))<=1 && nav.left>=inset('left')-1 && nav.right<=innerWidth-inset('right')+1
        && end.bottom<=innerHeight-inset('bottom')+1 && end.bottom>innerHeight-inset('bottom')-35;
    },'Standalone navigation overlaps the safe area or does not fill the viewport');
  } else {
    // Wait for a stable, unobscured preview. Prefer native centering on tall
    // screens, where pending WebKit scroll offsets can lag layout changes.
    let stable=0, lastTop=-1;
    await until(()=>{
      const lens=preview();
      const box=lens.getBoundingClientRect();
      const header=one('header').getBoundingClientRect();
      // The sticky layer's rect can reflect the previous scroll offset for a
      // few frames. Wait for compositing before deriving the next scroll.
      if (Math.abs(header.top)>1) {
        stable=0;
        return false;
      }
      const bar=header.bottom;
      if (box.top<bar || box.bottom>innerHeight || box.height<1) {
        stable=0;
        if ((innerHeight-box.height)/2>=bar+4) {
          lens.scrollIntoView({block:'center',inline:'nearest',behavior:'instant'});
        } else {
          window.scrollTo({top:window.scrollY+box.top-bar-5,behavior:'instant'});
        }
        return false;
      }
      if (Math.abs(box.top-lastTop)>1) stable=0;
      lastTop=box.top;
      return ++stable>=4;
    },'Preview did not settle below the sticky header');
    const header=one('header').getBoundingClientRect();
    for (const button of one("header").querySelectorAll("button,a")) {
      const point=button.getBoundingClientRect();
      assert(point.left>=inset('left')-1 && point.right<=innerWidth-inset('right')+1 && point.top>=inset('top')-1,
        'Navigation overlaps the safe area '+button.dataset.control);
    }
    headerBottom=header.bottom;
  }
  const lens=preview();
  const rect=lens.getBoundingClientRect();
  assert(rect.top>=headerBottom-2 && rect.bottom<=innerHeight+1,'Vertical clipping '+JSON.stringify(rect));
  const hits=[...lens.querySelectorAll('button')].map(el=>el.getBoundingClientRect());
  const bad=hits.filter(r=>r.width<43.99 || r.height<43.99 || r.x<rect.left-1 || r.right>rect.right+1);
  assert(!bad.length,'Undersized or clipped touch targets: '+JSON.stringify(bad));
  assert(document.documentElement.scrollWidth<=innerWidth+1,'Horizontal page overflow');
  assert(rect.width>=248,'No usable preview width');
  return JSON.stringify({width:innerWidth,height:innerHeight,body:document.documentElement.scrollWidth,
    preview:rect.width,layout:wide?'tablet':'phone',targets:hits.length,
    previewHeight:rect.height,top:headerBottom,safe:[inset("top"),inset("right"),inset("bottom"),inset("left")],theme:document.documentElement.dataset.mode});
} catch(error) {
  return String(error)+' '+JSON.stringify({y:scrollY,h:innerHeight,bar:one('header')?.getBoundingClientRect(),
    preview:one('#lv-lens')?.getBoundingClientRect()});
}
