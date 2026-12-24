const day = new PreviewDay();
const byId = id => document.getElementById(id);
const dialog = document.querySelector('dialog');
const nav = document.querySelector('nav');
const pages = ['Home','Bible','Insights','Settings'];
let page = 'Home';
let fontSize = 22;
const paths = {
  Home:'M3 10 12 3l9 7v10H3ZM10 20v-6h4v6',
  Bible:'M12 6Q8 3 2 5v14q6-2 10 1 4-3 10-1V5q-6-2-10 1v14',
  Insights:'M3 3v18h18M8 16V9m5 7V4m5 12v-5',
  Settings:'M3 7h7m4 0h7M3 17h11m4 0h3M10 5h4v4h-4zM14 15h4v4h-4z',
  Moon:'M21 13A9 9 0 0 1 11 3a9 9 0 1 0 10 10Z',
  Sun:'M17 12a5 5 0 1 1-10 0 5 5 0 1 1 10 0M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1 1m12 12 1 1M5 19l1-1M18 6l1-1'
};
function icon(name) {
  return `<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linejoin="round" stroke-linecap="round" aria-hidden="true"><path d="${paths[name]}"/></svg>`;
}
function progress(reading) {
  const seconds = reading ? day.read : day.used;
  return `<div class="row"><strong>${reading?'Bible reading':'App time'}</strong><span class="stats">${seconds}s / 60s</span></div>
    <div class="track ${reading?'half':''}"><b style="width:${Math.min(100,seconds/60*100)}%"></b></div>`;
}
function status() {
  if (day.read === 60) return 'Goal reached. Your apps are available again.';
  if (day.released) return 'Your apps are available for the rest of today.';
  if (!day.due) return `${60-day.used}s until your reading prompt.`;
  if (day.eligible) return 'You can end your session now or keep reading.';
  return `Read for ${30-day.read}s more to use your selected apps again.`;
}
function actions() {
  if (!day.due) return '';
  return `<div class="row">
    <button data-end="normal" ${day.eligible?'':'disabled'}>End session</button>
    ${!day.eligible?'':'<button class="error" data-end="emergency">Emergency exit</button>'}
  </div>`;
}
function appRow(name) {
  const active = day.selected.has(name);
  const controls = day.due ? `<button data-app="${name}">Open ${name}</button>` :
    [25,35].map(seconds => `<button data-app="${name}" data-seconds="${seconds}" aria-label="Add ${seconds} seconds to ${name}">+${seconds}s</button>`).join('');
  return `<div class="app stack">
    <div class="row"><label><input type="checkbox" value="${name}" ${active?'checked':''} ${day.locked?'disabled':''}>${name}</label>
      <small>${day.usage.get(name)||0}s</small></div>
    ${active?'<div class="row">'+controls+'</div>':''}
  </div>`;
}
function appPanel() {
  return `<section class="card stack"><h2>Selected apps</h2>
    ${progress(false)}
    <p>${day.locked?'Start a new day to change the apps you track.':'Choose your apps, then add 25s to one and 35s to another to try the prompt.'}</p>
    ${apps.map(appRow).join('')}</section>`;
}
function home() {
  return `<div class="grid"><div class="stack">
    <section class="card stack feature">${byId('scene').innerHTML}
      <div class="eyebrow">Today’s reading</div>
      <h1>Psalm 23</h1><p>The LORD is my shepherd; I shall not want.</p>
      <button class="primary" data-page="Bible">${icon('Bible')}${day.read?'Continue reading':'Open Bible'}</button>
    </section>
    <section class="card stack">${progress(true)}<p role="status">${status()}</p>${actions()}</section>
    </div>${appPanel()}</div>`;
}
function bible() {
  return `<div class="narrow">
    <section class="card stack">
      <div class="row"><h2>Psalm 23 · KJV</h2><div class="row">
        <button data-size="-2" aria-label="Decrease text size" ${fontSize===16?'disabled':''}>A−</button>
        <button data-size="2" aria-label="Increase text size" ${fontSize===36?'disabled':''}>A+</button>
      </div></div>
      <p class="verse"><sup>1</sup>The LORD is my shepherd; I shall not want.</p>
      <p class="verse"><sup>2</sup>He maketh me to lie down in green pastures: he leadeth me beside the still waters.</p>
      <p class="verse"><sup>3</sup>He restoreth my soul: he leadeth me in the paths of righteousness for his name’s sake.</p>
    </section>
    <section class="card stack" id="session" aria-live="polite">
      ${progress(true)}<p>${status()}</p>
      ${day.read===60?'':`<small>Advance reading time</small><div class="row">
        ${[1,10,29,30].map(value=>`<button data-read="${value}">+${value}s</button>`).join('')}
      </div>`}
      ${actions()}
    </section>
  </div>`;
}
function insights() {
  return `<div class="narrow card stack"><h2>Today</h2>
    ${day.used+day.read===0?'<p>Your first reading session will appear here.</p>':
    progress(true)+progress(false)+apps.filter(name=>day.usage.has(name)).map(name=>`<div class="row">${name}<strong>${day.usage.get(name)}s</strong></div>`).join('')+
    `<p>${day.read===60?'Daily goal reached':'Daily goal in progress'}</p>`}</div>`;
}
function settings() {
  return `<div class="grid"><div class="stack">
    <section class="card stack"><h2>Appearance</h2><label><input type="checkbox" id="dark" ${document.body.classList.contains('dark')?'checked':''}>Dark mode</label></section>
    <section class="card stack"><h2>Simulation</h2><p>Time advances when you add seconds. This preview uses sample apps and keeps your progress until you reload the page.</p>
    <strong>60s app time · 60s reading goal</strong><p>End your session after 30 seconds of reading. A new day keeps your app choices.</p></section>
    </div>${appPanel()}</div>`;
}
function render() {
  const dark = document.body.classList.contains('dark');
  byId('theme').innerHTML = icon(dark?'Sun':'Moon');
  byId('theme').setAttribute('aria-pressed',dark);
  byId('day').textContent = 'Simulation · Day '+day.number;
  byId('heading').textContent = page==='Home'?'Today':page;
  nav.innerHTML = pages.map(name=>`<button data-page="${name}" ${name===page?'aria-current="page"':''}>${icon(name)}${name}</button>`).join('');
  byId('screen').innerHTML = {Home:home,Bible:bible,Insights:insights,Settings:settings}[page]();
  document.body.style.setProperty('--size',fontSize+'px');
}
function showPrompt() {
  dialog.innerHTML = `<div class="card stack">
    <h2 id="promptTitle">Time to read</h2>
    <p>${[...day.selected].join(' and ')} paused. ${status()}</p>
    ${progress(true)}
    <button class="primary" data-page="Bible">Open Bible</button>
    ${actions()}<button class="plain" data-page="Home">Back to Eden</button>
  </div>`;
  dialog.showModal();
}
document.addEventListener('change', event => {
  if (event.target.id==='dark') document.body.classList.toggle('dark');
  else day.toggle(event.target.value);
  render();
  if (event.target.id==='dark') byId('dark').focus();
  else document.querySelector('input[value="'+event.target.value+'"]')?.focus();
});
document.addEventListener('click', event => {
  const button = event.target.closest('button');
  if (!button) return;
  const data = button.dataset;
  let focus = '';
  if (button.id==='theme') document.body.classList.toggle('dark');
  if (button.id==='reset') {
    day.reset();
    page='Home';
  }
  if (data.page) page=data.page;
  if (data.read) {
    day.advance(Number(data.read));
    focus = '[data-read="'+data.read+'"]';
  }
  if (data.size) {
    fontSize += Number(data.size);
    focus = '[data-size="'+data.size+'"]';
  }
  if (data.app) {
    day.use(data.app,Number(data.seconds||0));
    focus = '[data-app="'+data.app+'"][data-seconds="'+data.seconds+'"]';
  }
  if (data.end) {
    day.end();
    page='Home';
  }
  if (dialog.open) dialog.close();
  render();
  if (data.app && day.due) showPrompt();
  else if (data.page || data.end || button.id==='reset') window.scrollTo(0,0);
  else if (focus) document.querySelector(focus)?.focus({preventScroll:true});
});
render();
