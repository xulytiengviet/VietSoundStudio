// Copyright 2026 Long Ngo | MIT
'use strict';
const $ = selector => document.querySelector(selector);
const svg = (name, attributes) => {
  const el = document.createElementNS('http://www.w3.org/2000/svg', name);
  for (const [key, value] of Object.entries(attributes)) el.setAttribute(key, value);
  return el;
};

// The decorative ribbons are separate from the sample's waveform.
for (let i = 0; i < 51; i++) {
  const t = i / 50;
  const d = `M -80 ${352 + 157*t}
    C 180 ${410 - 510*t}, 240 ${60 + 820*t}, 535 ${330 + 125*t}
    S 810 ${-140 + t*370}, 1120 ${165 + t*360}`;
  $('#lines').append(svg('path', {d, opacity:0.19 + .30 * Math.sin(t * Math.PI)}));
}
for (let i=0; i<29; i++) {
  const t = i/28;
  $('#lines').append(svg('path', {
    d:`M -40 ${325 - t*135} C 140 ${340+t*280}, 200 ${210 - t*250}, 495 ${210 + t*130}
        S 815 ${735 - t*30}, 1070 ${260 - t*205}`, opacity:.16, 'stroke-width':1
  }));
}

const nav = $('#nav'), menu = $('.menu'), choose = $('#choose'), options = $('#versions');
function menuVisible(open) {
  menu.setAttribute('aria-expanded', open);
  menu.setAttribute('aria-label', open ? 'Đóng trình đơn' : 'Mở trình đơn');
  menu.querySelector('use').setAttribute('href', open ? '#close' : '#bars');
  nav.classList.toggle('open', open);
}
function optionsVisible(open) {
  choose.setAttribute('aria-expanded', open);
  options.hidden = !open;
}
menu.onclick = () => {
  const open = !nav.classList.contains('open');
  menuVisible(open);
  if (open) nav.querySelector('a').focus({preventScroll:true});
};
choose.onclick = () => optionsVisible(options.hidden);
document.addEventListener('click', e => {
  if (!menu.contains(e.target)) menuVisible(false);
  if (!choose.contains(e.target)) optionsVisible(false);
});
document.addEventListener('keydown', e => {
  if (e.key !== 'Escape') return;
  if (nav.classList.contains('open')) { menuVisible(false); menu.focus(); }
  if (!options.hidden) { optionsVisible(false); choose.focus(); }
});
document.addEventListener('focusin', e => {
  if (!e.target.closest('.split')) optionsVisible(false);
  if (!e.target.closest('header')) menuVisible(false);
});
const links = [...nav.querySelectorAll('a')];
function showSection() {
  const atEnd = innerHeight + scrollY >= document.documentElement.scrollHeight - 2;
  const active = atEnd ? links.at(-1) : links.filter(a => $(a.hash).getBoundingClientRect().top <= 120).pop() || links[0];
  for (const a of links) {
    if (a === active) a.setAttribute('aria-current','location');
    else a.removeAttribute('aria-current');
  }
}
window.addEventListener('scroll', showSection, {passive:true});
window.addEventListener('resize', showSection);
showSection();
function openCheck() {
  const box = $('#kiem-tra');
  box.open = true;
  requestAnimationFrame(() => box.scrollIntoView({block:'start'}));
}
document.querySelectorAll('a[href="#kiem-tra"]').forEach(a => a.addEventListener('click', openCheck));
if (location.hash === '#kiem-tra') openCheck();

// Bar heights are normalized RMS values from 80 windows of desktop/tests/vi.wav.
const heights = [29, 63, 66, 48, 25, 38, 47, 46, 39, 24, 46, 73, 21, 23, 40, 46, 48, 44, 43, 30, 8, 5, 5, 5, 5, 5, 13, 39, 66, 63, 35, 47, 54, 43, 22, 12, 44, 34, 15, 20, 36, 45, 23, 11, 8, 31, 49, 44, 33, 25, 11, 40, 52, 66, 23, 13, 27, 38, 44, 39, 42, 48, 48, 39, 24, 10, 30, 46, 44, 43, 31, 14, 34, 53, 27, 39, 43, 39, 27, 12];
heights.forEach((height, i) => $('#signal').append(svg('rect',
  {x:5*i+1, y:(78-height)/2, width:3.35, height, rx:1.67})));
const audio = $('#sample'), play = $('.play'), seek = $('#seek'), mute = $('#mute');
const duration = () => Number.isFinite(audio.duration) && audio.duration > 0 ? audio.duration : 69548/22050;
const clock = n => '0:' + String(Math.floor(n)).padStart(2, '0');
function updatePosition() {
  const f = Math.min(1, audio.currentTime / duration());
  $('#time').textContent = clock(audio.currentTime);
  $('#duration').textContent = clock(duration());
  seek.value = Math.round(f*1000);
  seek.setAttribute('aria-valuetext', audio.currentTime.toFixed(1) + ' giây');
  $('.seek').classList.toggle('active', f > 0);
  $('.needle').style.left = (f * 100) + '%';
  $('#played rect').setAttribute('width', f * 400);
}
let raf;
function refresh() {
  updatePosition();
  if (!audio.paused) raf = requestAnimationFrame(refresh);
}
function playState() {
  play.setAttribute('aria-label', audio.paused ? 'Phát giọng đọc mẫu' : 'Tạm dừng');
  play.querySelector('use').setAttribute('href', audio.paused ? '#play' : '#pause');
  cancelAnimationFrame(raf);
  refresh();
}
audio.addEventListener('play', playState);
audio.addEventListener('pause', playState);
audio.addEventListener('loadedmetadata', updatePosition);
audio.addEventListener('ended', () => { audio.currentTime=0; playState(); });
play.onclick = async () => {
  $('#audio-status').textContent = '';
  if (!audio.paused) return audio.pause();
  try { await audio.play(); }
  catch (error) {
    if (error.name !== 'AbortError') $('#audio-status').textContent = 'Không phát được âm thanh. Hãy tải mẫu WAV để nghe trên máy.';
  }
};
seek.oninput = () => { audio.currentTime=duration() * (+seek.value/1000); updatePosition(); };
$('#speed').onchange = e => { audio.playbackRate = Number(e.target.value); };
mute.onclick = () => {
  audio.muted = !audio.muted;
  mute.setAttribute('aria-pressed', audio.muted);
  mute.setAttribute('aria-label', audio.muted ? 'Bật âm thanh' : 'Tắt âm thanh');
};
audio.controls = false;
$('#controls').hidden = false;
updatePosition();

// Match the two published files locally. Never send or execute a selected file.
const installers = {
  19543488: ['x64','aa767a2acfbf2081d5eac332a47e25215e3fd5c450edaa80ba0223329252572b'],
  18957892: ['x86','94e54c41fe7150923184a90a53dfa98c8eb024115385ea6ee15074122712fe30']
};
const result = $('#result');
$('#file-input').onchange = async e => {
  const input = e.target, file = input.files[0];
  if (!file) return;
  delete result.dataset.ok;
  result.textContent = 'Đang kiểm tra…';
  input.disabled = true;
  try {
    const match = installers[file.size];
    let valid = false;
    if (match) {
      const bytes = await crypto.subtle.digest('SHA-256', await file.arrayBuffer());
      valid = Array.from(new Uint8Array(bytes), b => b.toString(16).padStart(2,'0')).join('') === match[1];
    }
    result.dataset.ok = String(valid);
    result.textContent = valid ? 'Khớp SHA-256 của bộ cài Windows ' + match[0] + ' Beta 1.' : 'Tệp không khớp với hai bộ cài Beta 1. Không mở tệp này.';
  } catch {
    result.textContent = 'Trình duyệt không thể kiểm tra tệp. Hãy đối chiếu thủ công với SHA256SUMS.txt.';
  } finally { input.disabled = false; input.value = ''; }
};

// Use the image URL as the fallback on browsers without native dialogs.
const viewer = $('#viewer'), viewport = $('#full-preview'), zoom = $('#scale-image');
if (typeof viewer.showModal === 'function') {
  const screenshot = viewport.querySelector('img');
  function setScale(enlarged, x=.5, y=.5) {
    viewport.classList.toggle('enlarged', enlarged);
    zoom.textContent = enlarged ? 'Vừa màn hình' : 'Phóng to';
    viewport.scrollLeft = screenshot.clientWidth * x - viewport.clientWidth/2;
    viewport.scrollTop = screenshot.clientHeight * y - viewport.clientHeight/2;
  }
  for (const link of [$('#preview-link'), $('#expand-link')]) {
    link.addEventListener('click', e => {
      if (e.ctrlKey || e.metaKey || e.shiftKey || e.altKey) return;
      e.preventDefault();
      screenshot.src = link.href;
      viewer.showModal();
      setScale(innerWidth < 740, 0, 0);
    });
  }
  zoom.onclick = () => setScale(!viewport.classList.contains('enlarged'));
  screenshot.onclick = e => setScale(!viewport.classList.contains('enlarged'),
    e.offsetX / screenshot.clientWidth, e.offsetY / screenshot.clientHeight);
  $('.close-viewer').onclick = () => viewer.close();
  viewer.addEventListener('click', e => { if (e.target === viewer) viewer.close(); });
}
