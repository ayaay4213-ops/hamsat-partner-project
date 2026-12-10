import { createIcons, icons } from 'https://cdn.jsdelivr.net/npm/lucide@latest/+esm';
import { api } from './api.js?v=20261210-video-entrance-v1';
import { createVoiceRoom } from './voice-room.js?v=20261122-room-controls-v5';

const $ = (s, r = document) => r.querySelector(s);
const screen = $('#screen');
const tabbar = $('#tabbar');

const state = { isAdmin: false, account: null, profile: null, wallet: null, gifts: null, roomChannel: null, roomEventChannel: null, roomSeatInviteChannel: null, roomBombTimer: null, roomSeatTimer: null, roomPresenceTimer: null, hostSessionId: null, hostSessionTimer: null, activeRoomId: null, voiceRoom: null, roomMinimized: false, minimizedRoom: null };
// Temporary visual catalogue for Preview only. Sending stays disabled until the approved
// gift catalogue is installed in Supabase; this keeps UI prices from differing from server prices.
const HAMSAT_PREVIEW_GIFT_CATALOG = [{"id":"fixed_01","name":"ثابتة 01","price":50000,"icon":"🎁","category":"app","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D8%A7%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9%20Picsart_26-12-09_10-20-55-870.png","previewOnly":true},{"id":"fixed_02","name":"ثابتة 02","price":75000,"icon":"🎁","category":"app","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9%20Picsart_26-12-08_16-55-41-462.png","previewOnly":true},{"id":"fixed_03","name":"ثابتة 03","price":100000,"icon":"🎁","category":"app","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9%20Picsart_26-12-09_10-37-53-392.png","previewOnly":true},{"id":"fixed_04","name":"ثابتة 04","price":150000,"icon":"🎁","category":"app","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9%20Picsart_26-12-09_10-58-22-173.png","previewOnly":true},{"id":"fixed_05","name":"ثابتة 05","price":200000,"icon":"🎁","category":"app","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9Picsart_26-12-08_16-52-41-821.png","previewOnly":true},{"id":"fixed_06","name":"ثابتة 06","price":300000,"icon":"🎁","category":"app","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9Picsart_26-12-08_16-54-56-730.png","previewOnly":true},{"id":"fixed_07","name":"ثابتة 07","price":450000,"icon":"🎁","category":"app","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9Picsart_26-12-09_10-39-22-579.png","previewOnly":true},{"id":"fixed_08","name":"ثابتة 08","price":600000,"icon":"🎁","category":"app","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9Picsart_26-12-09_11-01-31-407.png","previewOnly":true},{"id":"fixed_09","name":"ثابتة 09","price":800000,"icon":"🎁","category":"app","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9%20Picsart_26-12-09_11-03-03-027.png","previewOnly":true},{"id":"fixed_10","name":"ثابتة 10","price":1200000,"icon":"🎁","category":"app","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9%20Picsart_26-12-08_16-52-02-369.png","previewOnly":true},{"id":"fixed_11","name":"ثابتة 11","price":2000000,"icon":"🎁","category":"app","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9Picsart_26-12-09_10-18-01-315.png","previewOnly":true},{"id":"fixed_12","name":"ثابتة 12","price":3000000,"icon":"🎁","category":"app","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D9%8A%D8%A9%20%D8%AB%D8%A7%D8%A8%D8%AA%D8%A9Picsart_26-12-09_10-11-31-721.png","previewOnly":true},{"id":"lucky_01","name":"هدية الحظ 01","price":10,"icon":"🎁","category":"lucky","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-08_16-53-24-649.png","previewOnly":true},{"id":"lucky_02","name":"هدية الحظ 02","price":20,"icon":"🎁","category":"lucky","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-08_17-13-19-658.png","previewOnly":true},{"id":"lucky_03","name":"هدية الحظ 03","price":40,"icon":"🎁","category":"lucky","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-08_17-24-07-849.png","previewOnly":true},{"id":"lucky_04","name":"هدية الحظ 04","price":60,"icon":"🎁","category":"lucky","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-08_17-30-00-203.png","previewOnly":true},{"id":"lucky_05","name":"هدية الحظ 05","price":80,"icon":"🎁","category":"lucky","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-08_17-41-51-518.png","previewOnly":true},{"id":"lucky_06","name":"هدية الحظ 06","price":100,"icon":"🎁","category":"lucky","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_02-39-42-619.png","previewOnly":true},{"id":"lucky_07","name":"هدية الحظ 07","price":150,"icon":"🎁","category":"lucky","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-08-01-375.png","previewOnly":true},{"id":"lucky_08","name":"هدية الحظ 08","price":200,"icon":"🎁","category":"lucky","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-09-41-999.png","previewOnly":true},{"id":"lucky_09","name":"هدية الحظ 09","price":300,"icon":"🎁","category":"lucky","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-13-12-862.png","previewOnly":true},{"id":"lucky_10","name":"هدية الحظ 10","price":400,"icon":"🎁","category":"lucky","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-20-24-634.png","previewOnly":true},{"id":"lucky_11","name":"هدية الحظ 11","price":600,"icon":"🎁","category":"lucky","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D8%A7%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-35-49-680.png","previewOnly":true},{"id":"lucky_12","name":"هدية الحظ 12","price":800,"icon":"🎁","category":"lucky","image_url":"https://raw.githubusercontent.com/ayaay4213-ops/hamsat-partner-project/hamsat-official/HAMSAT_ICON_UPLOAD/gifts/%D9%87%D8%AF%D9%8A%D8%A7%20%D8%A7%D9%84%D8%AD%D8%B8%20Picsart_26-12-09_10-27-26-489.png","previewOnly":true}];
function giftCatalogForDisplay(gifts){
  const rows=Array.isArray(gifts)?gifts:[];
  const isPreviewGift=g=>/^fixed_\d{2}$/.test(String(g.id||''))||/^lucky_\d{2}$/.test(String(g.id||''))||/^luxury_(spirit|queen|palace|cannon_gift)$/.test(String(g.id||''));
  const dbRows=rows.filter(isPreviewGift).map(g=>({...g,previewOnly:true}));
  const known=new Set(dbRows.map(g=>String(g.id)));
  // Keep the visual fixed/lucky catalogue visible even when Supabase currently
  // contains only the premium video gifts. These entries never call a paid RPC.
  return [...dbRows,...HAMSAT_PREVIEW_GIFT_CATALOG.filter(g=>!known.has(String(g.id)))];
}


// A recovery callback must own the screen until the new password is saved.
let passwordRecoveryActive = new URLSearchParams(location.hash.replace(/^#/, '')).get('type') === 'recovery'
  || new URLSearchParams(location.search).get('type') === 'recovery';

const COLORS = ['#8A642E', '#6B4B2E', '#0F766E', '#A65D35', '#1D4D55', '#7A3F38', '#9A7B4F', '#047857'];
const TOPICS = ['عام', 'دردشة', 'شعر وأدب', 'موسيقى', 'تقنية', 'رياضة', 'تعارف', 'ألعاب'];

/* ---------- helpers ---------- */
function esc(s) { return String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c])); }
function icons_() { createIcons({ icons }); }

function wirePasswordTools(root = document) {
  root.querySelectorAll('[data-password-tools]').forEach(group => {
    const input = group.querySelector('input');
    const toggle = group.querySelector('[data-password-toggle]');
    const copy = group.querySelector('[data-password-copy]');
    if (!input || group.dataset.passwordToolsReady) return;
    group.dataset.passwordToolsReady = '1';
    toggle?.addEventListener('click', () => {
      const reveal = input.type === 'password';
      input.type = reveal ? 'text' : 'password';
      toggle.innerHTML = reveal ? '<i data-lucide="eye-off"></i>' : '<i data-lucide="eye"></i>';
      toggle.setAttribute('aria-label', reveal ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور');
      toggle.setAttribute('title', reveal ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور');
      icons_();
    });
    copy?.addEventListener('click', async () => {
      if (!input.value) { toast('اكتبي كلمة المرور أولًا لنسخها.', 'error'); input.focus(); return; }
      try {
        await navigator.clipboard.writeText(input.value);
        toast('تم نسخ كلمة المرور.');
      } catch {
        input.focus(); input.select();
        const copied = document.execCommand('copy');
        toast(copied ? 'تم نسخ كلمة المرور.' : 'تعذّر النسخ؛ حددي كلمة المرور وانسخيها يدويًا.', copied ? '' : 'error');
      }
    });
  });
}

function initial(name) { return esc((name || '؟').trim().charAt(0)); }
function avatar(p, size = 44) {
  const profileHandle = p?.handle ? ` data-profile-handle="${esc(p.handle)}"` : '';
  const style = `width:${size}px;height:${size}px;background:${esc(p?.color || '#6B4B2E')};font-size:${Math.round(size * 0.42)}px`;
  const equippedFrame = String(p?.equippedProfileFrameId || p?.equippedFrameId || '').toLowerCase();
  const frameStyle = /diamond|empress|crystal|ice/.test(equippedFrame) ? 'diamond' : /neon|gamer/.test(equippedFrame) ? 'neon' : /moon|celestial/.test(equippedFrame) ? 'moon' : /cat|kawaii/.test(equippedFrame) ? 'cat' : /rose|heart|butterfly/.test(equippedFrame) ? 'rose' : /gold|royal|crown|midnight/.test(equippedFrame) ? 'royal' : '';
  const managerFrame = /manager_vip_frame/.test(equippedFrame);
  const frameClass = (frameStyle ? ' frame-' + frameStyle : '') + (managerFrame ? ' frame-manager-vip' : '');
  const frameOverlay = p?.equippedProfileFrameUrl ? `<img class="avatar-frame-overlay" src="${esc(p.equippedProfileFrameUrl)}" alt="" aria-hidden="true" loading="lazy">` : '';
  return p?.avatarUrl
    ? `<div class="avatar avatar-photo${frameClass}"${profileHandle} style="${style}"><img src="${esc(p.avatarUrl)}" alt="${esc(p.displayName || 'الصورة الشخصية')}" loading="lazy">${frameOverlay}</div>`
    : `<div class="avatar${frameClass}"${profileHandle} style="${style}">${initial(p?.displayName)}${frameOverlay}</div>`;
}
document.addEventListener('click', event => {
  const target = event.target.closest('.avatar[data-profile-handle]');
  if (!target) return;
  if (target.closest('.hs-gift-recipient') || target.closest('.hs-room-seat')) return;
  const handle = target.dataset.profileHandle;
  if (!handle) return;
  event.preventDefault();
  event.stopPropagation();
  location.hash = '#/u/' + encodeURIComponent(handle);
}, true);

function num(n) { return Number(n || 0).toLocaleString('ar-EG'); }
function dateAr(ts) { return new Date(ts).toLocaleDateString('ar-EG', { year: 'numeric', month: 'long', day: 'numeric' }); }
function timeAgo(ts) {
  const s = Math.floor((Date.now() - ts) / 1000);
  if (s < 60) return 'الآن';
  const m = Math.floor(s / 60); if (m < 60) return `منذ ${num(m)} د`;
  const h = Math.floor(m / 60); if (h < 24) return `منذ ${num(h)} س`;
  return `منذ ${num(Math.floor(h / 24))} يوم`;
}
let toastTimer;
function toast(msg, type = '') {
  const t = $('#toast');
  t.textContent = msg; t.className = 'toast show ' + type;
  clearTimeout(toastTimer); toastTimer = setTimeout(() => t.className = 'toast', 2800);
}
function loading() {
  return `<div class="flex-1 flex items-center justify-center py-24"><div class="spinner"></div></div>`;
}
async function openSideMenu() {
  const root = $('#side-drawer-root'); if (!root) return;
  // Show the Super Admin entry only after the database confirms the fixed owner identity.
  const showAdmin = state.account ? await api.isAdmin().catch(() => false) : false;
  root.innerHTML = `<button class="side-drawer-backdrop" aria-label="إغلاق القائمة"></button><aside class="side-drawer" dir="rtl">
    <div class="side-drawer-brand"><span>H A M S A T</span><strong>HAMSAT ✦</strong><small>مساحتك للتواصل واللقاء</small></div>
    <nav class="side-drawer-links"><a href="#/home"><i data-lucide="house"></i>الرئيسية</a><a href="#/recent-rooms"><i data-lucide="history"></i>غرفي الأخيرة</a><a href="#/inbox"><i data-lucide="message-circle"></i>الرسائل الخاصة</a><a href="#/friends"><i data-lucide="users"></i>الأصدقاء والمتابعة</a><a href="#/notifications"><i data-lucide="bell"></i>الإشعارات</a><a href="#/gifts"><i data-lucide="gift"></i>الهدايا</a><a href="#/games"><i data-lucide="gamepad-2"></i>الألعاب</a><a href="#/shop"><i data-lucide="gem"></i>المتجر والمقتنيات</a><a href="#/wallet"><i data-lucide="wallet"></i>المحفظة</a><a href="#/me"><i data-lucide="user-round"></i>حسابي</a>${showAdmin ? '<a href="admin.html"><i data-lucide="shield"></i>لوحة الإدارة</a>' : ''}</nav>
    <p class="side-drawer-note">همسات · تواصل بأمان واحترام</p></aside>`;
  root.querySelector('.side-drawer-backdrop').onclick = closeSideMenu;
  root.querySelectorAll('a').forEach(a => a.onclick = closeSideMenu); icons_();
}
function closeSideMenu() { const root=$('#side-drawer-root'); if(root) root.innerHTML=''; }
function menuButton() { return state.isAdmin ? `<button type="button" class="menu-button" aria-label="القائمة" onclick="window.hamsatOpenMenu()"><i data-lucide="menu"></i></button>` : ''; }
window.hamsatOpenMenu = openSideMenu;
function header(title, right = '') {
  return `<header class="sticky top-0 z-20 bg-ink-900/95 backdrop-blur border-b border-ink-700 px-5 h-14 flex items-center justify-between">
    <div class="flex items-center gap-3">${menuButton()}<h1 class="text-lg font-bold">${title}</h1></div><div class="flex items-center gap-2">${right}</div></header>`;
}
function coin(size = 18) {
  return `<span class="inline-flex items-center justify-center rounded-full bg-gold-500 text-ink-800" style="width:${size}px;height:${size}px"><i data-lucide="sparkle" style="width:${size * 0.6}px;height:${size * 0.6}px"></i></span>`;
}

function openSheet(html, onMount) {
  const root = $('#sheet-root');
  root.innerHTML = `<div class="sheet-backdrop"></div><div class="sheet"><div class="w-10 h-1 rounded-full bg-ink-500 mx-auto mb-4"></div>${html}</div>`;
  root.querySelector('.sheet-backdrop').onclick = closeSheet;
  root.querySelectorAll('[data-close]').forEach(b => b.onclick = closeSheet);
  icons_();
  onMount && onMount(root.querySelector('.sheet'));
}
function closeSheet(force = false) { if (state.roomGameTimer) { clearInterval(state.roomGameTimer); state.roomGameTimer = null; } if (state.roomMinimized && !force) { if (state.roomSeatTimer) { clearInterval(state.roomSeatTimer); state.roomSeatTimer = null; } $('#sheet-root').innerHTML = ''; return; } if (state.roomPresenceTimer) { clearInterval(state.roomPresenceTimer); state.roomPresenceTimer = null; } if (force) { state.roomMinimized = false; state.minimizedRoom = null; $('#room-mini-root').innerHTML = ''; } if (state.voiceRoom) { const voice=state.voiceRoom; state.voiceRoom=null; voice.leave().catch(e=>console.warn('Could not stop room audio',e)); } if (state.roomSeatInviteChannel) { api.unsubscribeRoomChannel(state.roomSeatInviteChannel); state.roomSeatInviteChannel = null; } if (state.roomChannel) { api.unsubscribeRoomChannel(state.roomChannel); state.roomChannel = null; } if (state.roomEventChannel) { api.unsubscribeRoomChannel(state.roomEventChannel); state.roomEventChannel = null; } if (state.roomBombTimer) { clearInterval(state.roomBombTimer); state.roomBombTimer = null; } if (state.roomSeatTimer) { clearInterval(state.roomSeatTimer); state.roomSeatTimer = null; } if (state.hostSessionTimer) { clearInterval(state.hostSessionTimer); state.hostSessionTimer = null; } if (state.hostSessionId) { const sessionId=state.hostSessionId; state.hostSessionId=null; api.hostEndSession(sessionId).catch(e=>console.warn('Could not close host session',e)); } if (state.activeRoomId) { const id=state.activeRoomId; state.activeRoomId=null; api.leaveRoom(id).catch(e=>console.warn('Could not leave room',e)); } $('#sheet-root').innerHTML = ''; }

function renderRoomMiniBubble() {
  const root = $('#room-mini-root');
  if (!root) return;
  const room = state.minimizedRoom;
  if (!state.roomMinimized || !room) { root.innerHTML = ''; return; }
  root.innerHTML = `<div class="hs-room-mini-bubble" role="region" aria-label="الغرفة الصوتية المصغرة">
    <button type="button" id="room-mini-resume" class="hs-room-mini-resume" aria-label="العودة إلى الغرفة">
      <span class="hs-room-mini-icon"><i data-lucide="audio-lines"></i><em></em></span>
      <span class="sr-only">${esc(room.title || 'غرفة همسات')} — الصوت مستمر</span>
    </button>
    <button type="button" id="room-mini-exit" class="hs-room-mini-exit" aria-label="مغادرة الغرفة" title="مغادرة الغرفة"><i data-lucide="log-out"></i></button>
  </div>`;
  $('#room-mini-resume').onclick = async () => {
    const current = state.minimizedRoom;
    state.roomMinimized = false;
    state.minimizedRoom = null;
    if (state.roomPresenceTimer) { clearInterval(state.roomPresenceTimer); state.roomPresenceTimer = null; }
    if (state.roomSeatTimer) { clearInterval(state.roomSeatTimer); state.roomSeatTimer = null; }
    root.innerHTML = '';
    if (state.roomSeatInviteChannel) { await api.unsubscribeRoomChannel(state.roomSeatInviteChannel); state.roomSeatInviteChannel = null; } if (state.roomChannel) { await api.unsubscribeRoomChannel(state.roomChannel); state.roomChannel = null; }
    if (state.roomEventChannel) { await api.unsubscribeRoomChannel(state.roomEventChannel); state.roomEventChannel = null; }
    if (state.roomBombTimer) { clearInterval(state.roomBombTimer); state.roomBombTimer = null; }
    await openRoom(current);
  };
  $('#room-mini-exit').onclick = async () => {
    const current = state.minimizedRoom;
    if (!current || !confirm('هل تريدين مغادرة الغرفة وإيقاف الاتصال الصوتي؟')) return;
    state.roomMinimized = false;
    state.minimizedRoom = null;
    root.innerHTML = '';
    closeSheet(true);
    toast('غادرتِ الغرفة الصوتية.');
  };
  icons_();
}

/* ---------- auth ---------- */
async function signOut() {
  closeSheet(true);
  try { await api.signOut(); } catch (e) { toast(e.message, 'error'); return; }
  state.account = state.profile = state.wallet = null;
  state.isAdmin = false;
  location.hash = '#/home';
  await render();
}

async function loadMe() {
  const data = await api.me();
  state.account = data.account;
  state.profile = data.profile;
  state.wallet = data.wallet;
  state.isAdmin = await api.isAdmin().catch(() => false);
}

/* ---------- screens ---------- */
function resetPasswordScreen() {
  tabbar.classList.add('hidden');
  screen.className = 'flex-1 flex flex-col';
  screen.innerHTML = `
    <div class="auth-page flex-1 flex flex-col justify-center px-5 py-10 fade-in">
      <div class="auth-panel p-5 rounded-3xl max-w-md w-full mx-auto">
        <div class="text-center mb-5"><p class="text-gold-400 text-xs tracking-[.3em]">H A M S A T</p><h1 class="text-2xl font-extrabold text-gold-300 mt-2">إعادة تعيين كلمة المرور</h1><p class="text-sm text-[#b7b2a5] mt-2">اختاري كلمة مرور جديدة لحسابك</p></div>
        <form id="password-reset-form" class="space-y-3">
          <label class="label" for="reset-new-password">كلمة المرور الجديدة</label>
          <div class="password-tools" data-password-tools><input id="reset-new-password" class="field" type="password" minlength="8" autocomplete="new-password" required placeholder="8 أحرف على الأقل"><button type="button" data-password-toggle aria-label="إظهار كلمة المرور" title="إظهار كلمة المرور"><i data-lucide="eye"></i></button><button type="button" data-password-copy aria-label="نسخ كلمة المرور" title="نسخ كلمة المرور"><i data-lucide="copy"></i></button></div>
          <label class="label" for="reset-confirm-password">تأكيد كلمة المرور</label>
          <div class="password-tools" data-password-tools><input id="reset-confirm-password" class="field" type="password" minlength="8" autocomplete="new-password" required placeholder="أعيدي كتابة كلمة المرور"><button type="button" data-password-toggle aria-label="إظهار كلمة المرور" title="إظهار كلمة المرور"><i data-lucide="eye"></i></button><button type="button" data-password-copy aria-label="نسخ كلمة المرور" title="نسخ كلمة المرور"><i data-lucide="copy"></i></button></div>
          <p id="reset-feedback" class="hidden text-xs leading-6 rounded-xl p-3" role="status" aria-live="polite"></p>
          <button type="submit" class="btn-gold w-full">حفظ كلمة المرور الجديدة</button>
        </form>
      </div>
    </div>`;
  const form = $('#password-reset-form');
  const feedback = $('#reset-feedback');
  wirePasswordTools(screen);
  form.onsubmit = async (e) => {
    e.preventDefault();
    const password = $('#reset-new-password').value;
    const confirm = $('#reset-confirm-password').value;
    if (password.length < 8) {
      feedback.textContent = 'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل.';
      feedback.className = 'text-xs leading-6 rounded-xl p-3 border border-red-500/30 bg-red-950/30 text-red-200';
      return;
    }
    if (password !== confirm) {
      feedback.textContent = 'كلمتا المرور غير متطابقتين.';
      feedback.className = 'text-xs leading-6 rounded-xl p-3 border border-red-500/30 bg-red-950/30 text-red-200';
      return;
    }
    const button = form.querySelector('[type="submit"]');
    button.disabled = true;
    try {
      await api.updatePassword(password);
      passwordRecoveryActive = false;
      history.replaceState(null, '', location.pathname + location.search);
      toast('تم تغيير كلمة المرور بنجاح. سجّلي الدخول بكلمتك الجديدة.');
      await api.signOut();
      state.account = state.profile = state.wallet = null;
      welcomeScreen();
    } catch (err) {
      feedback.textContent = err.message || 'تعذّر تغيير كلمة المرور. افتحي رابط الاستعادة الأحدث من بريدك.';
      feedback.className = 'text-xs leading-6 rounded-xl p-3 border border-red-500/30 bg-red-950/30 text-red-200';
    } finally { button.disabled = false; }
  };
}

function welcomeScreen() {
  tabbar.classList.add('hidden');
  screen.className = 'flex-1 flex flex-col';
  screen.innerHTML = `
  <div class="hs-welcome fade-in">
    <div class="hs-welcome-glow"></div>
    <header class="hs-welcome-head"><span class="hs-welcome-mark">✦</span><span>H A M S A T</span><span class="hs-welcome-mark">✦</span></header>
    <section class="hs-welcome-visual">
      <img src="https://cdn.pika.art/v2/creation/uploads/977d3915-12e7-4356-bf67-68b351020f52/27e2ac02b32f42f4ba7ff67c344d31ff.webp" alt="همسات">
      <div class="hs-welcome-title"><span>مساحة من الألفة والجمال</span><h1>HAMSAT</h1><small>حيث تلتقي الأرواح بالصوت</small></div>
    </section>
    <div class="hs-welcome-intro"><span class="hs-welcome-line"></span><p>أصدقاء جدد، غرف صوتية، ولحظات تبقى في القلب</p><span class="hs-welcome-line"></span></div>
    <div class="auth-panel hs-welcome-panel">
      <div class="hs-welcome-panel-head"><span>✧</span><div><h2>مرحبًا بعودتكِ</h2><p>سجّلي الدخول وعودي إلى مجتمع همسات</p></div><span>✧</span></div>
      <div class="grid grid-cols-2 gap-2 mb-4" id="auth-methods">
        <button type="button" data-method="phone" class="auth-method active">رقم الهاتف</button>
        <button type="button" data-method="email" class="auth-method">البريد الإلكتروني</button>
      </div>
      <form id="auth-preview-form" class="space-y-3">
        <label class="label" id="auth-id-label">البريد الإلكتروني</label>
        <input id="auth-identity" class="field" type="email" autocomplete="email" dir="ltr" placeholder="name@example.com" required>
        <div id="auth-password-fields" class="space-y-3"><label class="label" id="auth-password-label">كلمة المرور</label>
        <div class="password-tools" data-password-tools><input id="auth-password" class="field" type="password" autocomplete="current-password" placeholder="أدخلي كلمة المرور" required><button type="button" data-password-toggle aria-label="إظهار كلمة المرور" title="إظهار كلمة المرور"><i data-lucide="eye"></i></button><button type="button" data-password-copy aria-label="نسخ كلمة المرور" title="نسخ كلمة المرور"><i data-lucide="copy"></i></button></div>
        <div id="auth-password-rules" class="hidden rounded-xl border border-gold-600/30 bg-ink-800/70 p-3 text-xs leading-6 text-[#cbb9a6]">لإنشاء حساب، يجب أن تحتوي كلمة المرور على 8 أحرف على الأقل، وحرف إنجليزي صغير وحرف كبير ورقم ورمز خاص مثل @ أو # أو !</div></div>
        <div id="auth-otp-field" class="hidden"><label class="label" for="auth-otp-code">رمز التحقق المرسل برسالة SMS</label><input id="auth-otp-code" class="field" type="text" inputmode="numeric" autocomplete="one-time-code" maxlength="6" pattern="[0-9]{6}" dir="ltr" placeholder="000000"></div>
        <button type="submit" class="btn-gold w-full mt-2"><i data-lucide="log-in" class="w-5 h-5"></i>دخول إلى HAMSAT</button>
      </form>
      <button id="auth-forgot" type="button" class="text-sm text-gold-300 underline underline-offset-4 mt-3 w-full text-center">نسيت كلمة المرور؟</button>
      <p id="auth-feedback" class="hidden text-xs leading-6 mt-3 rounded-xl p-3" role="status" aria-live="polite"></p>
      <button id="auth-create" class="btn-ghost w-full mt-3">إنشاء حساب جديد</button>
      <p class="text-[11px] text-center text-[#9c9686] leading-5 mt-4">بيانات حسابك محمية، ويمكنك العودة إلى همسات في أي وقت.</p>
    </div>
    <footer class="hs-welcome-footer">صُنعت بحبّ لتجمعنا <span>✦</span></footer>
  </div>`;
  let authMode = 'signin';
  const form = $('#auth-preview-form');
  const submit = form.querySelector('[type="submit"]');
  const create = $('#auth-create');
  const identity = $('#auth-identity');
  const passwordInput = $('#auth-password');
  const rules = $('#auth-password-rules');
  const feedback = $('#auth-feedback');
  const passwordFields = $('#auth-password-fields');
  const identityLabel = $('#auth-id-label');
  const otpField = $('#auth-otp-field');
  let authMethod = 'phone', pendingPhone = null;
  wirePasswordTools(screen);
  const forgot = $('#auth-forgot');
  const showFeedback = (message, isError = false) => {
    feedback.textContent = message;
    feedback.className = 'text-xs leading-6 mt-3 rounded-xl p-3 ' + (isError
      ? 'border border-red-500/30 bg-red-950/30 text-red-200'
      : 'border border-gold-600/30 bg-ink-800/70 text-[#e7d8a8]');
    feedback.classList.remove('hidden');
  };
  const clearFeedback = () => { feedback.textContent = ''; feedback.classList.add('hidden'); };
  const syncAuthMode = () => {
    const phoneMode = authMethod === 'phone';
    const signingUp = authMode === 'signup' && !phoneMode;
    submit.innerHTML = phoneMode ? (pendingPhone ? '<i data-lucide="shield-check" class="w-5 h-5"></i>تحقق من الرمز' : '<i data-lucide="message-square" class="w-5 h-5"></i>إرسال رمز SMS') : (signingUp ? '<i data-lucide="user-plus" class="w-5 h-5"></i>إنشاء الحساب' : '<i data-lucide="log-in" class="w-5 h-5"></i>تسجيل الدخول');
    create.textContent = signingUp ? 'لديك حساب؟ تسجيل الدخول' : 'إنشاء حساب جديد';
    create.classList.toggle('hidden', phoneMode);
    forgot.classList.toggle('hidden', signingUp || phoneMode);
    passwordFields.classList.toggle('hidden', phoneMode || !!pendingPhone);
    otpField.classList.toggle('hidden', !phoneMode || !pendingPhone);
    identityLabel.classList.toggle('hidden', phoneMode && !!pendingPhone);
    identity.classList.toggle('hidden', phoneMode && !!pendingPhone);
    identity.type = phoneMode ? 'tel' : 'email';
    identity.autocomplete = phoneMode ? 'tel' : 'email';
    identity.placeholder = phoneMode ? '+213XXXXXXXXX' : 'name@example.com';
    identity.dir = phoneMode ? 'ltr' : 'ltr';
    identity.required = !(phoneMode && !!pendingPhone);
    passwordInput.required = !phoneMode;
    passwordInput.autocomplete = signingUp ? 'new-password' : 'current-password';
    passwordInput.setAttribute('aria-describedby', signingUp ? 'auth-password-rules' : '');
    rules.classList.toggle('hidden', !signingUp);
    clearFeedback();
    icons_();
  };
  screen.querySelectorAll('[data-method]').forEach(button => button.onclick = () => {
    authMethod = button.dataset.method;
    authMode = 'signin'; pendingPhone = null;
    identity.value = ''; identity.readOnly = false;
    const code = $('#auth-otp-code'); if(code) code.value = '';
    screen.querySelectorAll('[data-method]').forEach(x=>x.classList.toggle('active',x===button));
    syncAuthMode();
  });
  create.onclick = () => {
    authMode = authMode === 'signin' ? 'signup' : 'signin';
    syncAuthMode();
  };
  forgot.onclick = async () => {
    const email = identity.value.trim();
    if (!email) {
      showFeedback('اكتبي بريدك الإلكتروني أولًا، ثم اضغطي «نسيت كلمة المرور؟».', true);
      identity.focus();
      return;
    }
    forgot.disabled = true;
    try {
      await api.sendPasswordReset(email);
      showFeedback('إذا كان البريد مسجلًا، فسيصلك رابط استعادة كلمة المرور. افحصي الوارد والرسائل غير المرغوب فيها.');
    } catch (err) {
      showFeedback(err.message || 'تعذّر إرسال رابط الاستعادة. حاولي لاحقًا.', true);
    } finally { forgot.disabled = false; }
  };
  passwordInput.addEventListener('input', clearFeedback);
  identity.addEventListener('input', clearFeedback);
  form.onsubmit = async (e) => {
    e.preventDefault();
    if (authMethod === 'phone') {
      submit.disabled = true; clearFeedback();
      try {
        if (!pendingPhone) {
          let phone = identity.value.trim().replace(/[\s().-]/g, '');
          if (/^0\d{9}$/.test(phone)) phone = '+213' + phone.slice(1);
          else if (/^213\d{9}$/.test(phone)) phone = '+' + phone;
          if (!/^\+[1-9]\d{7,14}$/.test(phone)) throw new Error('اكتبي الرقم بالصيغة الدولية، مثال الجزائر +213XXXXXXXXX.');
          await api.sendPhoneOtp(phone); pendingPhone = phone; identity.readOnly = true; syncAuthMode();
          showFeedback('أرسلنا رمز التحقق إلى الرقم المدخل. أدخلي الرمز المكوّن من 6 أرقام.');
        } else {
          await api.verifyPhoneOtp(pendingPhone, $('#auth-otp-code').value);
          toast('تم التحقق من الهاتف وتسجيل الدخول.'); await boot();
        }
      } catch(err) { showFeedback(err.message || 'تعذر إكمال التحقق. حاولي مجدداً.', true); }
      finally { submit.disabled = false; }
      return;
    }
    const email = identity.value.trim();
    const password = passwordInput.value;
    if (authMode === 'signup') {
      const checks = [
        password.length >= 8,
        /[a-z]/.test(password),
        /[A-Z]/.test(password),
        /[0-9]/.test(password),
        Array.from("!@#$%^&*()_+-=[]{};':\"\\\\|<>?,./`~").some((ch) => password.includes(ch))
      ];
      if (!checks.every(Boolean)) {
        showFeedback('كلمة المرور غير مطابقة للشروط: 8 أحرف على الأقل، حرف صغير، حرف كبير، رقم، ورمز خاص مثل @ أو # أو !.', true);
        passwordInput.focus();
        return;
      }
    }
    submit.disabled = true;
    clearFeedback();
    try {
      if (authMode === 'signin') {
        await api.signInWithEmail(email, password);
        await boot();
      } else {
        const result = await api.signUpWithEmail(email, password);
        if (result.session) {
          toast('تم إنشاء الحساب بنجاح');
          await boot();
        } else {
          authMode = 'signin';
          syncAuthMode();
          showFeedback('تم إنشاء الحساب. تحققي من بريدك الإلكتروني وافتحي رابط التأكيد المرسل إليكِ، ثم عودي لتسجيل الدخول. افحصي الرسائل غير المرغوب فيها إذا لم تجدي الرسالة.', false);
        }
      }
    } catch (err) {
      const message = String(err?.message || '');
      if (/password.*(weak|contain|character)|weak password/i.test(message)) {
        showFeedback('كلمة المرور لا تحقق شروط الأمان. استخدمي 8 أحرف على الأقل مع حرف صغير وكبير ورقم ورمز خاص.', true);
      } else if (/email not confirmed/i.test(message)) {
        showFeedback('لم يتم تأكيد البريد الإلكتروني بعد. افتحي رسالة التأكيد المرسلة إليكِ، ثم أعيدي تسجيل الدخول.', true);
      } else if (/invalid login credentials/i.test(message)) {
        showFeedback('البريد أو كلمة المرور غير صحيحة. تأكدي من كتابتهما كما عند إنشاء الحساب.', true);
      } else {
        showFeedback(message || 'تعذّر إكمال العملية. حاولي مرة أخرى.', true);
      }
    } finally { submit.disabled = false; }
  };
  syncAuthMode();
}

function profileForm(p = {}, isNew = true) {
  const color = p.color || COLORS[0];
  return `
  <form id="profile-form" class="space-y-4">
    <div class="flex flex-col items-center gap-3 pb-2">
      <div id="pf-avatar">${avatar({ displayName: p.displayName || 'ه', color, avatarUrl: p.avatarUrl }, 76)}</div>
      <label class="photo-picker"><i data-lucide="camera"></i><span>اختيار صورة من الهاتف</span><input type="file" name="avatarFile" accept="image/*" hidden></label>
      <input type="hidden" name="avatarUrl" value="${esc(p.avatarUrl || '')}">
      <div class="profile-media-fields card p-3 space-y-3">
        <div><label class="label">غلاف الملف الشخصي</label><label class="photo-picker"><i data-lucide="image"></i><span>اختيار صورة غلاف</span><input type="file" name="coverFile" accept="image/*" hidden></label><input type="hidden" name="coverUrl" value="${esc(p.coverUrl || '')}"></div>
        <div><label class="label">خلفية ملفي الشخصي</label><label class="photo-picker"><i data-lucide="palette"></i><span>اختيار خلفية من الهاتف</span><input type="file" name="backgroundFile" accept="image/*" hidden></label><input type="hidden" name="backgroundUrl" value="${esc(p.backgroundUrl || '')}"></div>
      </div>
      <div class="flex gap-2" id="pf-colors">
        ${COLORS.map(c => `<button type="button" data-color="${c}" class="w-7 h-7 rounded-full border-2 ${c === color ? 'border-gold-400' : 'border-transparent'}" style="background:${c}" aria-label="لون"></button>`).join('')}
      </div>
      <input type="hidden" name="color" value="${esc(color)}">
    </div>
    <div><label class="label">الاسم الظاهر</label><input name="displayName" class="field" maxlength="40" required placeholder="مثال: نور الهدى" value="${esc(p.displayName || '')}"></div>
    <div><label class="label">اسم المستخدم</label>
      <div class="relative"><input name="handle" class="field ltr text-left pl-8" dir="ltr" maxlength="20" required placeholder="username" value="${esc(p.handle || state.account?.username?.toLowerCase().replace(/[^a-z0-9_]/g, '').slice(0, 20) || '')}"><span class="absolute left-3 top-1/2 -translate-y-1/2 text-[#6e5a8c]">@</span></div>
      <p class="text-[11px] text-[#8a76a8] mt-1">أحرف إنجليزية صغيرة وأرقام و _ فقط</p></div>
    <div><label class="label">العمر</label><input name="age" class="field" type="number" min="13" max="120" placeholder="اختياري" value="${esc(p.age || '')}"></div>
    <div><label class="label">الجنس</label><select name="gender" class="field"><option value="">غير محدد</option><option value="female" ${p.gender==='female'?'selected':''}>أنثى</option><option value="male" ${p.gender==='male'?'selected':''}>ذكر</option><option value="other" ${p.gender==='other'?'selected':''}>آخر</option></select></div>
    <div><label class="label">نبذة عنك</label><textarea name="bio" class="field resize-none" rows="3" maxlength="160" placeholder="اكتب شيئًا عن نفسك...">${esc(p.bio || '')}</textarea></div>
    <div><label class="label">الدولة</label><input name="country" class="field" maxlength="30" placeholder="اختياري" value="${esc(p.country || '')}"></div>
    <button type="submit" class="btn-gold w-full">${isNew ? '<i data-lucide="check" class="w-5 h-5"></i>إنشاء الملف الشخصي' : '<i data-lucide="save" class="w-5 h-5"></i>حفظ التغييرات'}</button>
  </form>`;
}

function bindProfileForm(root, onSaved) {
  const form = root.querySelector('#profile-form');
  const colorInput = form.querySelector('[name=color]');
  const nameInput = form.querySelector('[name=displayName]');
  const saveButton = form.querySelector('button[type=submit]');
  const pendingUploads = new Set();
  const field = name => form.querySelector('[name="' + name + '"]');
  const refreshAvatar = () => {
    form.querySelector('#pf-avatar').innerHTML = avatar({ displayName: nameInput.value || 'ه', color: colorInput.value, avatarUrl: field('avatarUrl').value }, 76);
  };
  form.querySelectorAll('[data-color]').forEach(b => b.onclick = () => {
    colorInput.value = b.dataset.color;
    form.querySelectorAll('[data-color]').forEach(x => x.classList.replace('border-gold-400', 'border-transparent'));
    b.classList.replace('border-transparent', 'border-gold-400');
    refreshAvatar();
  });
  nameInput.oninput = refreshAvatar;
  const bindMediaUpload = (fileName, folder, labelText) => {
    const input = field(fileName);
    input.onchange = () => {
      const file = input.files && input.files[0];
      if (!file) return;
      const label = input.closest('label').querySelector('span');
      if (!['image/jpeg','image/png','image/webp'].includes(file.type) || file.size > 5 * 1024 * 1024) {
        toast('اختاري صورة JPG أو PNG أو WEBP بحجم أقل من 5 ميغابايت', 'error');
        input.value = '';
        return;
      }
      label.textContent = 'جارٍ رفع الصورة...';
      saveButton.disabled = true;
      const task = (async () => {
        const uploaded = await api.uploadMedia(file, folder);
        const urlField = field(fileName.replace('File', 'Url'));
        if (!uploaded?.url) throw new Error('تم رفع الملف لكن لم يصل رابط الصورة من التخزين');
        urlField.value = uploaded.url;
        label.textContent = 'تم رفع الصورة ✓';
        if (fileName === 'avatarFile') refreshAvatar();
        return uploaded.url;
      })().catch(err => {
        label.textContent = labelText;
        toast('لم تُحفظ الصورة: ' + err.message, 'error');
        throw err;
      }).finally(() => {
        pendingUploads.delete(task);
        saveButton.disabled = pendingUploads.size > 0;
      });
      pendingUploads.add(task);
    };
  };
  bindMediaUpload('avatarFile','avatars','اختيار صورة من الهاتف');
  bindMediaUpload('coverFile','profile-covers','اختيار صورة غلاف');
  bindMediaUpload('backgroundFile','profile-backgrounds','اختيار خلفية من الهاتف');
  form.onsubmit = async (e) => {
    e.preventDefault();
    if (pendingUploads.size) {
      try { await Promise.all([...pendingUploads]); }
      catch (_) { return; }
    }
    const values = Object.fromEntries(new FormData(form));
    const payload = {
      handle: values.handle, displayName: values.displayName, bio: values.bio, age: values.age, gender: values.gender,
      country: values.country, color: values.color,
      avatarUrl: values.avatarUrl, coverUrl: values.coverUrl, backgroundUrl: values.backgroundUrl
    };
    saveButton.disabled = true;
    saveButton.textContent = 'جارٍ حفظ الملف...';
    try {
      const res = await api.saveProfile(payload);
      if (!res.profile) throw new Error('لم يرجع الخادم بيانات الملف بعد الحفظ');
      state.profile = res.profile;
      state.wallet = res.wallet;
      onSaved(res);
    } catch (err) {
      toast('تعذّر حفظ الملف: ' + err.message, 'error');
      saveButton.disabled = false;
      saveButton.innerHTML = 'إعادة المحاولة';
    }
  };
}

function onboardingScreen() {
  tabbar.classList.add('hidden');
  screen.className = 'flex-1 flex flex-col';
  screen.innerHTML = `
    <div class="px-6 pt-10 pb-8 fade-in">
      <p class="text-gold-400 text-sm font-medium mb-1">خطوة أخيرة</p>
      <h1 class="text-2xl font-extrabold mb-2">أنشئ ملفك الشخصي</h1>
      <p class="text-sm text-[#bba9d6] mb-6">أكملي بياناتك ليظهر ملفك الشخصي للأعضاء الآخرين.</p>
      ${profileForm({}, true)}
      <button id="ob-out" class="w-full text-sm text-[#8a76a8] mt-5 py-2">تسجيل الخروج</button>
    </div>`;
  icons_();
  bindProfileForm(screen, () => { toast('تم حفظ ملفك الشخصي بنجاح'); location.hash = '#/home'; render(); });
  $('#ob-out').onclick = signOut;
}

function partyCountryMeta(value='') {
  const raw=String(value||'').trim();
  const key=raw.toLowerCase();
  const known={
    'algeria':['🇩🇿','الجزائر'],'dz':['🇩🇿','الجزائر'],'الجزائر':['🇩🇿','الجزائر'],
    'tunisia':['🇹🇳','تونس'],'tn':['🇹🇳','تونس'],'تونس':['🇹🇳','تونس'],
    'morocco':['🇲🇦','المغرب'],'ma':['🇲🇦','المغرب'],'المغرب':['🇲🇦','المغرب'],
    'egypt':['🇪🇬','مصر'],'eg':['🇪🇬','مصر'],'مصر':['🇪🇬','مصر'],
    'saudi arabia':['🇸🇦','السعودية'],'sa':['🇸🇦','السعودية'],'السعودية':['🇸🇦','السعودية'],
    'iraq':['🇮🇶','العراق'],'iq':['🇮🇶','العراق'],'العراق':['🇮🇶','العراق'],
    'jordan':['🇯🇴','الأردن'],'jo':['🇯🇴','الأردن'],'الأردن':['🇯🇴','الأردن'],
    'united arab emirates':['🇦🇪','الإمارات'],'ae':['🇦🇪','الإمارات'],'الإمارات':['🇦🇪','الإمارات'],
    'libya':['🇱🇾','ليبيا'],'ly':['🇱🇾','ليبيا'],'ليبيا':['🇱🇾','ليبيا'],
    'syria':['🇸🇾','سوريا'],'sy':['🇸🇾','سوريا'],'سوريا':['🇸🇾','سوريا'],
    'lebanon':['🇱🇧','لبنان'],'lb':['🇱🇧','لبنان'],'لبنان':['🇱🇧','لبنان'],
    'kuwait':['🇰🇼','الكويت'],'kw':['🇰🇼','الكويت'],'الكويت':['🇰🇼','الكويت'],
    'qatar':['🇶🇦','قطر'],'qa':['🇶🇦','قطر'],'قطر':['🇶🇦','قطر'],
    'bahrain':['🇧🇭','البحرين'],'bh':['🇧🇭','البحرين'],'البحرين':['🇧🇭','البحرين'],
    'oman':['🇴🇲','عُمان'],'om':['🇴🇲','عُمان'],'عمان':['🇴🇲','عُمان'],
    'yemen':['🇾🇪','اليمن'],'ye':['🇾🇪','اليمن'],'اليمن':['🇾🇪','اليمن'],
    'france':['🇫🇷','فرنسا'],'fr':['🇫🇷','فرنسا'],'united states':['🇺🇸','أمريكا'],'us':['🇺🇸','أمريكا'],
    'turkey':['🇹🇷','تركيا'],'tr':['🇹🇷','تركيا']
  };
  if(known[key])return {flag:known[key][0],name:known[key][1]};
  if(/^[a-z]{2}$/i.test(raw)){const code=raw.toUpperCase().split('').map(c=>String.fromCodePoint(127397+c.charCodeAt(0))).join('');return {flag:code,name:raw.toUpperCase()};}
  return {flag:'🌐',name:raw||'غير محدد'};
}
function partyAvatarMarkup(profile,size=24) {
  if(!profile)return '<span class="hs-party-avatar-fallback">✦</span>';
  const src=profile.avatarUrl||profile.avatar_url;
  return src?'<img src="'+esc(src)+'" alt="" loading="lazy" style="width:'+size+'px;height:'+size+'px" />':'<span class="hs-party-avatar-fallback" style="width:'+size+'px;height:'+size+'px">'+esc((profile.displayName||profile.display_name||'ع').slice(0,1))+'</span>';
}
async function homeScreen(params = new URLSearchParams()) {
  screen.innerHTML = `
    <main class="hs-party-home fade-in" dir="rtl">
      <header class="hs-party-header">
        <div class="hs-party-actions">
          <button type="button" id="new-room" class="hs-party-action" aria-label="غرفتي" title="غرفتي"><i data-lucide="door-open"></i></button>
          <button type="button" id="party-search" class="hs-party-action" aria-label="البحث عن غرفة أو عضو" title="بحث"><i data-lucide="search"></i></button>
        </div>
        <nav class="hs-party-top-tabs" aria-label="التنقل الرئيسي">
          <a href="#/home" class="active" aria-current="page">الرئيسية</a><a href="#/activities">الأنشطة</a><button type="button" id="party-country-tab">🌐 دولة</button>
        </nav>
        <span class="hs-party-header-mark">✦</span>
      </header>
      <section class="hs-party-content">
        <div class="hs-party-carousel" id="hs-party-carousel" aria-label="فعاليات همسات">
          <div class="hs-party-slides">
            <a href="#/activities" class="hs-party-slide hs-party-slide-weekly"><span class="hs-party-slide-kicker">HAMSAT · WEEKLY STAR</span><b>نجوم همسات الأسبوعية</b><small>فعاليات وتحديات وغرف مميزة بانتظارك</small><em>اكتشفي الفعالية <i data-lucide="arrow-left"></i></em><span class="hs-party-slide-art" aria-hidden="true">✦</span></a>
            <a href="#/activities" class="hs-party-slide hs-party-slide-events"><span class="hs-party-slide-kicker">HAMSAT · ACTIVITIES</span><b>مساحتك تبدأ بلحظة</b><small>انضمي إلى الأنشطة واكتشفي مجتمع همسات</small><em>عرض الأنشطة <i data-lucide="arrow-left"></i></em><span class="hs-party-slide-art" aria-hidden="true">♛</span></a>
            <a href="#/family" class="hs-party-slide hs-party-slide-family"><span class="hs-party-slide-kicker">HAMSAT · COMMUNITY</span><b>عائلتك وأصدقاؤك</b><small>اكتشفي الروابط والمساحات المشتركة</small><em>اكتشفي المزيد <i data-lucide="arrow-left"></i></em><span class="hs-party-slide-art" aria-hidden="true">❖</span></a>
          </div>
          <div class="hs-party-dots" role="tablist" aria-label="شرائح الفعاليات"><button class="active" type="button" data-slide="0" aria-label="الشريحة الأولى"></button><button type="button" data-slide="1" aria-label="الشريحة الثانية"></button><button type="button" data-slide="2" aria-label="الشريحة الثالثة"></button></div>
        </div>
        <section class="hs-party-leaderboards" aria-label="قوائم المجتمع">
          <a href="#/charisma" class="hs-party-rank-card hs-rank-charisma" id="party-charisma-card"><span class="hs-party-rank-title">الكاريزما</span><span class="hs-party-rank-symbol">✧</span><span class="hs-party-rank-avatars"><i>…</i></span><small>جارٍ تحميل المتصدرين</small></a>
          <a href="#/cp" class="hs-party-rank-card hs-rank-cp" id="party-cp-card"><span class="hs-party-rank-title">قائمة CP</span><span class="hs-party-rank-symbol">♡</span><span class="hs-party-rank-avatars"><i>♡</i></span><small>مساحات CP النشطة</small></a>
          <a href="#/family" class="hs-party-rank-card hs-rank-family" id="party-family-card"><span class="hs-party-rank-title">عائلة</span><span class="hs-party-rank-symbol">♛</span><span class="hs-party-rank-avatars"><i>—</i></span><small>نظام العائلات غير مفعّل</small></a>
        </section>
        <div class="hs-party-room-heading"><span id="rooms-real-count">—</span></div>
        <div id="filters" class="hs-party-sort-filters" role="group" aria-label="تصفية وترتيب الغرف"><button type="button" class="active" data-country-filter="all">الكل</button><button type="button" data-room-filter="popular">الأكثر نشاطاً</button><button type="button" data-room-filter="new">الأحدث</button></div><div id="country-filters" class="hs-party-filters hs-party-country-filters" role="group" aria-label="البلدان"></div>
        <div id="rooms-list" class="hs-party-rooms-grid"><div class="skeleton h-40"></div><div class="skeleton h-40"></div></div>
      </section>
      <button type="button" class="hs-party-spin" id="party-spin" aria-label="عجلة الحظ"><span>✦</span><b>SPIN</b><small>قريباً</small></button>
    </main>`;
  icons_();
  let rooms=[],activeFilter='popular',countryFilter='all',slideIndex=0;
  const carousel=$('#hs-party-carousel'),slideTrack=carousel?.querySelector('.hs-party-slides'),dots=[...(carousel?.querySelectorAll('[data-slide]')||[])];
  const setSlide=index=>{slideIndex=(index+3)%3;if(slideTrack)slideTrack.style.transform=`translateX(-${slideIndex*100}%)`;dots.forEach((dot,i)=>dot.classList.toggle('active',i===slideIndex));};
  dots.forEach(dot=>dot.onclick=()=>setSlide(Number(dot.dataset.slide)));
  const carouselTimer=window.setInterval(()=>{if(carousel?.isConnected)setSlide(slideIndex+1);},5000);
  let presenceTimer=null;
  const cleanup=()=>{window.clearInterval(carouselTimer);if(presenceTimer)window.clearInterval(presenceTimer);};
  window.addEventListener('hashchange',cleanup,{once:true});
  const roomAction=$('#new-room');
  roomAction.onclick=()=>{const ownRoom=rooms.find(room=>String(room.ownerUuid||'').toLowerCase()===String(state.profile?.uuid||state.account?.id||'').toLowerCase());if(ownRoom)openRoom(ownRoom);else newRoomSheet();};
  $('#party-search').onclick=()=>openSheet(`
    <section class="hs-party-search-sheet" dir="rtl"><h2>البحث في همسات</h2><p>ابحثي برقم الغرفة أو UID أو اسم العضو</p>
      <form id="party-search-form"><input id="party-search-input" class="field" placeholder="ROOM-000001 أو HAMSAT-000001 أو الاسم" autocomplete="off" required><button class="btn-gold w-full" type="submit"><i data-lucide="search"></i> بحث</button></form><div id="party-search-results" aria-live="polite"></div>
    </section>`,root=>{
      const form=root.querySelector('#party-search-form'),input=root.querySelector('#party-search-input'),result=root.querySelector('#party-search-results');
      form.onsubmit=async event=>{event.preventDefault();const q=input.value.trim();if(!q)return;result.innerHTML='<div class="py-4 text-center"><span class="spinner"></span></div>';
        try{
          if(/^ROOM-/i.test(q)){const found=await api.roomById(q);closeSheet();await openRoom(found.room);return;}
          const found=await api.searchUsers(q);
          if(!found.users?.length){result.innerHTML='<p class="text-sm text-center py-4 text-[#b7b2a5]">لم نعثر على عضو بهذا الاسم أو الرقم.</p>';return;}
          result.innerHTML=found.users.map(user=>`<button type="button" class="hs-party-search-user" data-user-handle="${esc(user.handle)}"><span>${avatar(user,38)}</span><b>${esc(user.displayName||user.handle)}</b><small>@${esc(user.handle)}</small></button>`).join('');
          result.querySelectorAll('[data-user-handle]').forEach(button=>button.onclick=()=>{closeSheet();location.hash='#/u/'+encodeURIComponent(button.dataset.userHandle);});
        }catch(error){result.innerHTML='<p class="text-sm text-center py-4 text-red-300">'+esc(error.message||'تعذّر البحث')+'</p>';}
      };icons_();input.focus();
    });
  const drawCountrySheet=()=>{
    const options=[...new Map(rooms.filter(r=>r.ownerCountry).map(r=>{const m=partyCountryMeta(r.ownerCountry);return [m.name,m];})).values()].sort((a,b)=>a.name.localeCompare(b.name,'ar'));
    openSheet(`<section class="hs-party-country-sheet" dir="rtl"><h2>اختاري الدولة</h2><button type="button" class="hs-party-country-option" data-country="all">🌐 كل الدول</button>${options.map(x=>`<button type="button" class="hs-party-country-option" data-country="${esc(x.name)}">${x.flag} ${esc(x.name)}</button>`).join('')}</section>`,root=>{
      root.querySelectorAll('[data-country]').forEach(button=>button.onclick=()=>{countryFilter=button.dataset.country;closeSheet();draw();});
    });
  };
  $('#party-country-tab').onclick=drawCountrySheet;
  $('#party-spin').onclick=()=>toast('عجلة الحظ غير مفعّلة في الخادم بعد؛ لن نعرض مؤقتاً أو جوائز غير معتمدة.');
  const renderLeaderboards=data=>{
    const charisma=$('#party-charisma-card'),cp=$('#party-cp-card');
    if(charisma){const people=data.charisma||[];charisma.querySelector('.hs-party-rank-avatars').innerHTML=people.length?people.map(p=>partyAvatarMarkup(p,23)).join(''):'<i>—</i>';charisma.querySelector('small').textContent=people.length?'أفضل 3 حسب مستوى الكاريزما':'لا توجد بيانات ترتيب بعد';}
    if(cp){const pairs=data.couples||[];cp.querySelector('.hs-party-rank-avatars').innerHTML=pairs.length?pairs.map(pair=>'<span class="hs-party-couple-mini">'+partyAvatarMarkup(pair.owner,19)+partyAvatarMarkup(pair.partner,19)+'</span>').join(''):'<i>♡</i>';cp.querySelector('small').textContent=pairs.length?num(pairs.length)+' مساحات CP نشطة':'لا توجد مساحات CP نشطة';}
  };
  const draw=()=>{
    const countries=[...new Map(rooms.filter(room=>room.ownerCountry).map(room=>{const meta=partyCountryMeta(room.ownerCountry);return [meta.name,meta];})).values()].sort((a,b)=>a.name.localeCompare(b.name,'ar'));
    const countryBar=$('#country-filters');
    $('#filters [data-country-filter="all"]')?.classList.toggle('active',countryFilter==='all');
    if(countryBar){
      countryBar.innerHTML=countries.map(meta=>'<button type="button" class="'+(countryFilter===meta.name?'active':'')+'" data-country-filter="'+esc(meta.name)+'">'+esc(meta.name)+'</button>').join('');
      countryBar.querySelectorAll('[data-country-filter]').forEach(button=>button.onclick=()=>{countryFilter=button.dataset.countryFilter;draw();});
    }
    let list=rooms.filter(room=>countryFilter==='all'||partyCountryMeta(room.ownerCountry).name===countryFilter);
    list=activeFilter==='new'?[...list].sort((a,b)=>(b.createdAt||0)-(a.createdAt||0)):[...list].sort((a,b)=>(b.memberCount||0)-(a.memberCount||0)||(b.createdAt||0)-(a.createdAt||0));
    const el=$('#rooms-list');if(!el)return;
    el.innerHTML=list.length?list.map((room,index)=>roomCard(room,index+1)).join(''):emptyBox('mic-off','لا توجد غرف في هذا الاختيار','جرّبي دولة أخرى أو اختاري الكل.');
    bindRoomCards(el,list);
    const badge=$('#rooms-real-count');if(badge)badge.textContent=num(list.length)+' غرفة'+(countryFilter!=='all'?' · '+countryFilter:'');
    icons_();
  };
  $('#filters').querySelectorAll('[data-country-filter="all"]').forEach(button=>button.onclick=()=>{countryFilter='all';draw();});
  $('#filters').querySelectorAll('[data-room-filter]').forEach(button=>button.onclick=()=>{activeFilter=button.dataset.roomFilter;$('#filters').querySelectorAll('[data-room-filter]').forEach(chip=>chip.classList.toggle('active',chip===button));draw();});
  if(params.get('new')){history.replaceState(null,'','#/home');newRoomSheet();}
  try{
    rooms=(await api.rooms()).rooms||[];
    const ownRoom=rooms.find(room=>String(room.ownerUuid||'').toLowerCase()===String(state.profile?.uuid||state.account?.id||'').toLowerCase());
    if(ownRoom)roomAction.classList.add('has-own-room');
    draw();
    try{renderLeaderboards(await api.partyLeaderboardData());}catch(error){console.warn('Party leaderboard unavailable',error);}
    presenceTimer=window.setInterval(async()=>{if(!carousel?.isConnected)return;try{const {counts}=await api.roomPresenceCounts();rooms=rooms.map(room=>({...room,memberCount:counts[room.id]||0}));draw();}catch(error){console.warn('Room presence refresh failed',error);}},15000);
    const inviteId=params.get('invite');if(inviteId){const {room}=await api.roomById(inviteId);history.replaceState(null,'',location.pathname+location.search+'#/home');openRoom(room);}
  }catch(error){const el=$('#rooms-list');if(el)el.innerHTML=emptyBox('wifi-off','تعذّر تحميل الغرف',error.message||'حاولي مرة أخرى');icons_();}
}

function roomCard(r,rank=0) {
  const cover=r.coverUrl?`background-image:linear-gradient(180deg,rgba(0,0,0,.08),rgba(0,0,0,.08)),url('${esc(r.coverUrl)}');background-size:cover;background-position:center`:'';
  const count=Number(r.memberCount||0);
  const topic=String(r.topic||'').trim();
  const roomType=/دردشة|chat/i.test(topic)?'دردشة':/حفلة|party/i.test(topic)?'حفلة':(topic||'غرفة');
  const ownerAvatar=r.ownerAvatarUrl?'<img class="hs-party-room-speaker" src="'+esc(r.ownerAvatarUrl)+'" alt="" loading="lazy">':'<span class="hs-party-room-speaker hs-party-room-speaker-fallback">'+esc((r.ownerName||'ع').slice(0,1))+'</span>';
  return `<button data-room="${esc(r.id)}" class="hs-party-room-card" type="button" aria-label="دخول غرفة ${esc(r.title)}">
    <div class="hs-party-room-cover" style="${cover}" aria-hidden="true">
      <span class="hs-party-room-type">${roomType}</span>
      ${rank<=3?'<span class="hs-party-room-rank" aria-label="الترتيب '+rank+'">♛ '+rank+'</span>':''}
      <div class="hs-party-room-overlay">
        <div class="hs-party-room-info"><b>${esc(r.title||'غرفة همسات')}</b><small><i data-lucide="users"></i> ${num(count)} متواجد</small></div>
        <div class="hs-party-room-speakers" aria-label="صورة صاحب الغرفة">${ownerAvatar}</div>
      </div>
    </div>
  </button>`;
}
function bindRoomCards(root, rooms) {
  root.querySelectorAll('[data-room]').forEach(b => b.onclick = () => openRoom(rooms.find(r => r.id === b.dataset.room)));
}

async function openRoom(r) {
  if (!r) return;

  // A minimized room must be fully released before joining a different room.
  // Otherwise its LiveKit controller could be mistaken for the new room's audio.
  if (state.activeRoomId && state.activeRoomId !== r.id) {
    const previousRoomId = state.activeRoomId;
    if (state.voiceRoom) {
      const previousVoice = state.voiceRoom;
      state.voiceRoom = null;
      await previousVoice.leave().catch(error => console.warn('Could not release previous room audio:', error));
    }
    for (const key of ['roomGameTimer','roomPresenceTimer','roomSeatTimer','roomBombTimer','hostSessionTimer']) {
      if (state[key]) { clearInterval(state[key]); state[key] = null; }
    }
    if (state.hostSessionId) {
      const previousSession = state.hostSessionId;
      state.hostSessionId = null;
      await api.hostEndSession(previousSession).catch(error => console.warn('Could not close previous host session:', error));
    }
    if (state.roomChannel) {
      await api.unsubscribeRoomChannel(state.roomChannel);
      state.roomChannel = null;
    }
    if (state.roomEventChannel) {
      await api.unsubscribeRoomChannel(state.roomEventChannel);
      state.roomEventChannel = null;
    }
    state.activeRoomId = null;
    await api.leaveRoom(previousRoomId).catch(error => console.warn('Could not leave previous room presence:', error));
    state.roomMinimized = false;
    state.minimizedRoom = null;
    renderRoomMiniBubble();
  }

  const isRoomOwner = String(r.ownerUuid || '').toLowerCase() === String(state.profile?.uuid || state.account?.id || '').toLowerCase();
  let roomSeatLayout = ['grid','one-top','two-top','row'].includes(r.seatLayout) ? r.seatLayout : 'grid';
  r.seatLimit = Math.min(15, Math.max(1, Number(r.seatLimit) || 10));
  openSheet(`
    <main class="hs-room-premium">
      <header class="hs-v2-topbar hs-room-clean-header">
        <div class="hs-v2-room-identity"><div class="hs-v2-avatar hs-room-cover-tile"><div class="hs-room-cover-fallback" ${r.coverUrl?"hidden":""}>${avatar({displayName:r.ownerName,color:r.ownerColor},44)}</div><img id="room-header-cover" class="hs-room-header-cover" src="${esc(r.coverUrl||"")}" alt="غلاف الغرفة" ${r.coverUrl?"":"hidden"}></div><div class="hs-v2-title"><h2 id="room-header-title">${esc(r.title||'غرفة همسات')}</h2><p><span class="hs-room-owner-id" dir="ltr">${esc(r.publicId||"ROOM")}</span><span class="hs-room-header-count"> · <b id="room-member-count">—</b> متصل</span></p><small>${esc(r.ownerName||'عضو')} · ${esc(r.topic||'عام')}</small></div><span class="hs-v2-live"><i></i> مباشر</span></div>
        <div class="hs-v2-actions"><button type="button" id="room-exit" aria-label="مغادرة"><i data-lucide="x"></i></button></div>
      </header>
      <button type="button" id="room-bomb-floating" class="hs-room-bomb-floating" aria-label="قنبلة الغرفة"><span class="hs-bomb-art" aria-hidden="true"><span class="hs-bomb-single">💣</span><span class="hs-bomb-fuse-spark"></span></span><b id="room-bomb-level">LV.1</b><small id="room-bomb-percent">0%</small><i class="hs-room-bomb-progress"><em id="room-bomb-bar"></em></i></button>
    ${isRoomOwner ? `
      <div id="room-owner-menu" class="hs-room-owner-menu hidden" role="dialog" aria-label="أدوات المضيفة">
        <div class="hs-owner-menu-grabber"></div><div class="hs-owner-menu-title">أدوات الغرفة</div>
        <div class="hs-owner-menu-grid">
          <button type="button" data-owner-action="gift"><i data-lucide="gift"></i><span>الهدايا</span></button>
          <button type="button" data-owner-action="games"><i data-lucide="gamepad-2"></i><span>غرفة اللعب</span></button>
          <button type="button" data-owner-action="invite"><i data-lucide="users"></i><span>دعوة الأصدقاء</span></button>
          <button type="button" data-owner-action="share"><i data-lucide="share-2"></i><span>مشاركة الغرفة</span></button>
          <button type="button" data-owner-action="settings" class="hs-owner-settings-tile"><i data-lucide="settings"></i><span>إعدادات الغرفة</span></button>
        </div>
      </div>
      <section id="room-settings-panel" class="hs-room-settings hidden" aria-label="إعدادات الغرفة">
        <header class="hs-room-settings-header"><button type="button" id="room-settings-close" aria-label="رجوع"><i data-lucide="arrow-right"></i></button><h3>إعدادات الغرفة</h3><span></span></header>
        <div class="hs-room-settings-group hs-room-cover-settings"><h4><i data-lucide="image"></i> الغلاف</h4><label class="photo-picker room-cover-picker" for="room-background-file"><i data-lucide="image-plus"></i><span>اختيار صورة</span><input id="room-background-file" type="file" accept="image/*" hidden></label><div id="room-cover-preview" class="hs-room-cover-preview">${r.coverUrl?`<img src="${esc(r.coverUrl)}" alt="غلاف الغرفة">`:"<span>لا توجد صورة</span>"}</div><button type="button" id="room-cover-save" class="btn-gold w-full mt-2"><i data-lucide="save"></i></button></div>
        <div class="hs-room-settings-group hs-room-info-settings"><h4><i data-lucide="settings-2"></i> المعلومات</h4>
          <div class="hs-room-settings-fields"></div>
          <div class="hs-room-setting-row"><label><i data-lucide="smile"></i> الرمز</label><div id="room-emoji-pick" class="hs-room-emoji-pick">${['🎙️','👑','🌙','💎','🌹','🦋','✨','🎶','💕','🔥','☕','🎧','🪄','🥂','🩷','💜','⭐','🌸','🦄','🎤'].map(e=>`<button type="button" data-room-emoji="${e}" class="${(r.roomEmoji||'🎙️')===e?'active':''}">${e}</button>`).join('')}</div></div></div>
        <div class="hs-room-settings-group hs-room-announcement-settings"><h4><i data-lucide="megaphone"></i> الإعلان</h4><textarea id="room-announcement-input" class="field" rows="2" maxlength="160" placeholder="إعلان قصير..."></textarea><button type="button" id="room-announcement-publish" class="btn-gold w-full mt-2" aria-label="نشر"><i data-lucide="send"></i></button></div>
        <div class="hs-room-settings-group hs-room-seat-layout-settings">
          <h4><i data-lucide="mic"></i> المقاعد</h4>
          <div class="hs-room-settings-fields">
            <label class="hs-room-setting-field"><span><i data-lucide="mic-2"></i> العدد</span><select id="room-seat-limit" class="field">
              ${[9,10,15,...([9,10,15].includes(Number(r.seatLimit))?[]:[Number(r.seatLimit)])].map(n=>'<option value="'+n+'" '+(Number(r.seatLimit)===n?'selected':'')+'>'+(n===1?'مقعد واحد':n===2?'مقعدان':n+' مقاعد')+'</option>').join('')}
            </select></label>
            <div class="hs-seat-layout-picker" role="group" aria-label="اختيار عدد المقاعد">
              ${[9,10,15].map(n=>'<button type="button" data-room-seat-choice="'+n+'" class="hs-seat-layout-option '+(Number(r.seatLimit)===n?'active':'')+'"><span class="hs-seat-layout-preview" aria-hidden="true">'+Array.from({length:n},(_,i)=>'<i class="'+(i===0?'host-dot':'')+'"></i>').join('')+'</span><b>'+n+' مقاعد</b><small>المضيف ضمن العدد</small></button>').join('')}
            </div>
            <label class="hs-room-setting-field"><span><i data-lucide="layout-grid"></i> الترتيب</span><select id="room-seat-layout" class="field">
              <option value="grid" ${roomSeatLayout==='grid'?'selected':''}>شبكة متساوية</option>
              <option value="one-top" ${roomSeatLayout==='one-top'?'selected':''}>مقعد واحد بالأعلى</option>
              <option value="two-top" ${roomSeatLayout==='two-top'?'selected':''}>مقعدان بالأعلى</option>
              <option value="row" ${roomSeatLayout==='row'?'selected':''}>صف واحد متجاور</option>
            </select></label>
          </div>
          
        </div>
        <div class="hs-room-settings-group hs-room-background-settings"><div class="hs-room-background-heading"><span class="hs-room-background-icon"><i data-lucide="image"></i></span><div><h4>الخلفية</h4><small class="hs-room-background-scope">خلفية تظهر خلف المايكات فقط، ولا تغيّر غلاف الغرفة أو محتواها.</small></div></div>
          <input id="room-background-gallery-file" class="hs-room-file-input" type="file" accept="image/jpeg,image/png,image/webp,.jpg,.jpeg,.png,.webp" aria-label="اختيار صورة خلفية من معرض الهاتف">
          <button type="button" id="room-background-gallery-trigger" class="hs-room-gallery-action" aria-label="المعرض"><span class="hs-room-gallery-action-icon"><i data-lucide="images"></i></span><span><b>المعرض</b></span><i data-lucide="chevron-left" class="hs-room-gallery-chevron"></i></button>
          <div id="room-background-preview" class="hs-room-background-preview" aria-live="polite"><div class="hs-room-background-empty"><i data-lucide="image-plus"></i><b>لم تختاري خلفية بعد</b><small>ستظهر معاينة الصورة هنا قبل الحفظ</small></div></div>
          <div id="room-background-catalog" class="hs-room-background-catalog mt-3"></div>
          <div class="hs-room-background-actions"><button type="button" id="room-background-reset" class="btn-ghost" aria-label="إزالة"><i data-lucide="trash-2"></i></button><button type="button" id="room-background-save" class="btn-gold" aria-label="حفظ"><i data-lucide="save"></i></button></div>
        </div>
        
        <button type="button" id="room-settings-save" class="btn-gold w-full mt-4" aria-label="حفظ"><i data-lucide="save"></i></button>
      </section>` : ''}
    <div id="room-invite-panel" class="card p-3 mb-3 hidden"><div class="flex items-center justify-between mb-2"><b class="text-gold-300">اختاري صديقًا لدعوته</b><button type="button" id="room-invite-close" class="text-sm">إغلاق</button></div><div id="room-invite-friends" class="space-y-2"></div></div>
    <div id="room-seat-invite-modal" class="hs-room-seat-invite-modal hidden" role="dialog" aria-modal="true" aria-labelledby="room-seat-invite-title">
      <div class="hs-room-seat-invite-card">
        <span class="hs-room-seat-invite-icon"><i data-lucide="mic-2"></i></span>
        <small>H A M S A T · MIC INVITATION</small>
        <h3 id="room-seat-invite-title">دعوة للصعود إلى المايك</h3>
        <p id="room-seat-invite-message">المضيفة تدعوك للصعود إلى المايك.</p>
        <div class="hs-room-seat-invite-actions">
          <button type="button" id="room-seat-invite-accept" class="btn-gold">قبول والصعود</button>
          <button type="button" id="room-seat-invite-decline" class="btn-ghost">رفض</button>
        </div>
        <small class="hs-room-seat-invite-expiry">الدعوة صالحة لمدة 30 ثانية</small>
      </div>
    </div>
    <button type="button" id="room-gift-backdrop" class="hs-room-panel-backdrop hidden" aria-label="إغلاق الهدايا"></button><div id="room-gift-panel" class="hs-gift-picker hidden"><div class="hs-gift-picker-head"><span class="hs-gift-picker-mark" aria-hidden="true">✦</span><button type="button" id="room-gift-sound-toggle" class="hs-gift-sound-toggle" aria-label="كتم مؤثرات الهدايا" title="كتم مؤثرات الهدايا"><i data-lucide="volume-2"></i></button><button type="button" id="room-gift-close" aria-label="إغلاق">×</button></div><form id="room-gift-form" class="space-y-3"><section class="hs-gift-step hs-gift-recipient-step"><div class="hs-gift-receivers-row"><button type="button" id="room-gift-select-all" class="hs-gift-select-all" aria-pressed="false">All</button><div id="room-gift-recipient-grid" class="hs-gift-recipient-grid" aria-label="صور الجالسين على المايكات"></div></div><input type="hidden" name="recipient" value=""><input type="hidden" name="gift" value=""></section><section class="hs-gift-step"><div id="room-gift-categories" class="hs-room-gift-categories"><button type="button" data-gift-category="app" class="active">هدايا ثابتة</button><button type="button" data-gift-category="lucky">هدايا الحظ</button><button type="button" data-gift-category="custom">هدايا مخصصة</button><button type="button" data-gift-category="premium">هدايا فخمة</button></div><div id="room-gift-grid" class="hs-gift-grid"></div></section><section class="hs-gift-step hs-gift-send-row"><div class="hs-gift-wallet-footer"><span class="hs-gift-wallet-coins"><img src="assets/me-page/الكوينزات Picsart_26-12-10_10-07-15-879.png" alt="Coins"><b id="room-gift-balance">—</b></span><a class="hs-gift-wallet-charge" href="#/wallet" aria-label="الشحن" title="الشحن">إعادة الشحن</a></div><select name="quantity" class="field hs-gift-quantity" aria-label="كمية الهدية"><option value="1">1</option><option value="5">5</option><option value="9">9</option><option value="99">99</option><option value="999">999</option><option value="9999">9999</option></select><button type="submit" id="room-gift-submit" class="hs-gift-submit hs-gift-send-button" aria-label="إرسال الهدية" title="إرسال الهدية" disabled><span>إرسال</span></button></section></form></div>
    <button type="button" id="room-game-backdrop" class="hs-room-panel-backdrop hidden" aria-label="إغلاق مركز الألعاب"></button><div id="room-game-center" class="hs-room-game-center hidden" role="dialog" aria-label="مركز الألعاب"><div class="hs-room-panel-handle"></div><div class="hs-room-game-head"><div><span>H A M S A T</span><h3>🎮 GAME CENTER</h3></div><div class="hs-room-game-head-actions"><button type="button" id="room-game-page-link" aria-label="فتح صفحة الألعاب" title="فتح صفحة الألعاب">كل الألعاب <i data-lucide="arrow-up-left"></i></button><button type="button" id="room-game-close" aria-label="إغلاق">×</button></div></div><div class="hs-room-game-balance"><span>رصيدك <b id="room-game-balance">—</b> عملة</span><button type="button" id="room-game-balance-refresh" aria-label="تحديث الرصيد">↻</button></div><div class="hs-room-game-banners"><div class="hs-room-game-banner"><b>🏆 قاعة الشهرة</b><small>أبرز نجوم همسات</small></div><div class="hs-room-game-banner"><b>🤝 شريك الغرفة</b><small>العبوا معاً</small></div></div><div id="room-games-grid" class="hs-room-games-grid"><p class="text-xs opacity-70">جارٍ تحميل الألعاب...</p></div><div id="room-game-stage" class="hs-room-game-stage hidden"></div></div>
    <button type="button" id="room-bomb-backdrop" class="hs-room-panel-backdrop hidden" aria-label="إغلاق قنبلة الغرفة"></button><div id="room-bomb-panel" class="hs-room-bomb-panel hidden" role="dialog" aria-label="قنبلة الغرفة"><div class="hs-room-panel-handle"></div><div class="hs-room-bomb-head"><div><span>HAMSAT ROOM EVENT</span><h3>💣 قنبلة الغرفة</h3></div><button type="button" id="room-bomb-close" aria-label="إغلاق">×</button></div><p class="hs-room-bomb-description">كل هدية تُرسل داخل الغرفة تزيد تقدم القنبلة. عند اكتمال المستوى تُوزّع العملات تلقائياً على الموجودين، مع مكافآت إضافية لأعلى المساهمين.</p><div class="hs-room-bomb-status"><div><b id="room-bomb-panel-level">LV.1</b><span id="room-bomb-countdown">بانتظار أول هدية</span></div><strong id="room-bomb-panel-percent">0%</strong></div><div class="hs-room-bomb-track"><i id="room-bomb-panel-bar"></i></div><div id="room-bomb-levels" class="hs-room-bomb-levels"></div><div class="hs-room-bomb-top"><h4>🏆 أعلى المساهمين</h4><div id="room-bomb-top3"><p>لا توجد مساهمات بعد.</p></div></div></div>
    <section class="hs-v2-stage"><div class="hs-v2-stage-head"><div><span class="hs-v2-kicker">HAMSAT VOICE ROOM</span><h3>منصة المتحدثين</h3></div><span id="room-seat-count" class="hs-room-seat-count" aria-label="عدد المقاعد">${num(r.seatLimit)} مقعد</span></div><div class="hs-seat-live-timer"><span class="sr-only">وقت المايك</span><strong id="room-bomb-sit-time" data-started-at="">00:00</strong></div><div id="room-seats" class="hs-room-seats hs-v2-seats"></div></section>
    <section class="hs-v2-listeners"><div class="hs-v2-section-head"><h3><i data-lucide="users"></i> الحاضرون</h3><span class="hs-room-people-live"><i></i></span></div><div id="room-members" class="hs-room-members"><span class="text-xs">جارٍ تحميل الأعضاء...</span></div></section>
    <section class="hs-v2-chat"><div class="hs-v2-section-head"><h3><i data-lucide="messages-square"></i> المحادثة</h3><span class="hs-room-people-live"><i></i></span></div><div id="room-chat-tabs" class="hs-room-chat-tabs"><button type="button" data-chat-filter="all" class="active" aria-label="الكل"><i data-lucide="layers"></i></button><button type="button" data-chat-filter="chat" aria-label="الدردشة"><i data-lucide="message-square"></i></button><button type="button" data-chat-filter="gifts" aria-label="الهدايا"><i data-lucide="gift"></i></button><button type="button" data-chat-filter="games" aria-label="الألعاب"><i data-lucide="gamepad-2"></i></button></div><div id="room-chat" class="hs-room-chat"><p class="text-xs text-center">جارٍ تحميل الرسائل...</p></div></section>
    <footer class="hs-v2-control-dock hs-room-clean-dock"><form id="room-chat-form" class="hs-room-compose"><button type="button" id="room-emoji-toggle" aria-label="إيموجي"><i data-lucide="smile"></i></button><input name="message" maxlength="1000" placeholder="اكتبي رسالة..." autocomplete="off" required><button type="submit" aria-label="إرسال"><i data-lucide="send"></i></button></form><div class="hs-room-tools-row"><button type="button" id="room-send-gift" class="hs-room-gift-launch" aria-label="فتح الهدايا وإرسال هدية" title="الهدايا"><i data-lucide="gift"></i><span class="hs-room-gift-launch-label">الهدايا</span></button><button type="button" id="room-game-center-toggle" aria-label="الألعاب"><i data-lucide="gamepad-2"></i></button><button type="button" id="voice-mute" aria-label="تشغيل الميكروفون" disabled><i data-lucide="mic"></i></button><button type="button" id="room-audio-mute" aria-label="كتم صوت الغرفة" disabled><i data-lucide="volume-2"></i></button>${isRoomOwner?'<button type="button" id="room-settings-toggle" aria-label="المزيد" aria-expanded="false"><i data-lucide="grid-2x2"></i></button>':''}<button type="button" id="room-minimize" aria-label="تصغير الغرفة"><i data-lucide="minimize-2"></i></button><button type="button" id="voice-start" aria-label="تشغيل المايك"><i data-lucide="mic"></i></button></div><button type="button" id="room-settings-shortcut" class="sr-only" tabindex="-1" aria-hidden="true"></button><p id="voice-status" class="sr-only" role="status">الصوت غير متصل</p><div class="sr-only"><button type="button" id="voice-leave" hidden>إيقاف الصوت</button><button type="button" id="voice-audio-enable" disabled>سماع المشاركين</button><div id="voice-audio" aria-hidden="true"></div></div></footer>
      <div id="hs-room-video-gift-overlay" class="hs-room-video-gift-overlay" aria-hidden="true">
        <video id="hs-room-video-gift-player" playsinline webkit-playsinline preload="auto"></video>
        <div class="hs-room-video-gift-banner" id="hs-room-video-gift-banner"></div>
        <button type="button" id="hs-room-video-gift-audio" class="hs-room-video-gift-audio" hidden>تشغيل الصوت الأصلي</button>
      </div>
    </main>
    <button type="button" id="room-emoji-backdrop" class="hs-room-panel-backdrop hidden" aria-label="إغلاق التفاعلات"></button><div id="room-emoji-panel" class="hs-room-emoji-panel hidden" role="dialog" aria-label="اختيار تفاعل"><div class="hs-room-panel-handle"></div><div class="hs-room-emoji-head"><b>التفاعلات</b><button type="button" id="room-emoji-close" aria-label="إغلاق">×</button></div><div class="hs-room-emoji-categories"><button type="button" class="active" data-emoji-category="default">Default</button></div><div id="room-emoji-grid" class="hs-room-emoji-grid"></div><div id="room-emoji-pagination" class="hs-room-emoji-pagination"></div></div>
    ${isRoomOwner ? `<button id="del-room" class="btn-danger w-full mt-3"><i data-lucide="trash-2" class="w-5 h-5"></i> حذف الغرفة</button>` : ''}
  `, async (sheet) => {
    sheet.classList.add('room-sheet');
    const roomDeleteButton=sheet.querySelector('#del-room');
    const roomSettingsPanel=sheet.querySelector('#room-settings-panel');
    if(roomDeleteButton&&roomSettingsPanel)roomSettingsPanel.appendChild(roomDeleteButton);
    const applyRoomBackground=(url)=>{
      const roomRoot=sheet.querySelector('.hs-room-premium');
      const stage=sheet.querySelector('.hs-v2-stage');
      const seats=sheet.querySelector('#room-seats');
      if(!roomRoot||!stage)return;
      if(url){
        const safeUrl=JSON.stringify(String(url));
        roomRoot.style.setProperty('background-image','linear-gradient(rgba(4,9,7,.10),rgba(4,9,7,.16)),url('+safeUrl+')','important');
        roomRoot.style.setProperty('background-size','cover','important');
        roomRoot.style.setProperty('background-position','center center','important');
        roomRoot.style.setProperty('background-repeat','no-repeat','important');
      }else{
        roomRoot.style.removeProperty('background-image');
        roomRoot.style.removeProperty('background-size');
        roomRoot.style.removeProperty('background-position');
        roomRoot.style.removeProperty('background-repeat');
      }
      stage.style.setProperty('background-image','none','important');
      stage.style.setProperty('background-color','rgba(7,17,11,.22)','important');
      if(seats){
        seats.style.setProperty('background-image','none','important');
        seats.style.setProperty('background-color','rgba(5,15,9,.08)','important');
      }
    };
    applyRoomBackground(r.backgroundUrl||null);
    api.roomBackground(r.id).then(({imageUrl})=>{r.backgroundUrl=imageUrl;applyRoomBackground(imageUrl);}).catch(error=>console.warn('تعذر تحميل خلفية الغرفة المشتركة:',error));
    if(!r.backgroundUrl&&r.backgroundItemId&&!/^https?:\/\//i.test(r.backgroundItemId)){api.shopItems().then(({items})=>applyRoomBackground(items.find(item=>item.id===r.backgroundItemId)?.image_url||null)).catch(()=>{});}
    const copyRoomId=sheet.querySelector('#room-copy-id');
    if(copyRoomId)copyRoomId.onclick=async()=>{try{await navigator.clipboard.writeText(r.publicId||r.id);toast('تم نسخ ID الغرفة');}catch(e){toast(r.publicId||r.id);}};
    const copyRoomLink=sheet.querySelector('#room-copy-link');
    if(copyRoomLink)copyRoomLink.onclick=async()=>{const url=location.origin+location.pathname+'#/rooms?invite='+encodeURIComponent(r.id);try{await navigator.clipboard.writeText(url);toast('تم نسخ رابط الغرفة');}catch(e){toast(url);}};
    const shareRoomButton=sheet.querySelector('#room-share');
    if(shareRoomButton){
      const invitePanel=sheet.querySelector('#room-invite-panel'), inviteList=sheet.querySelector('#room-invite-friends');
      shareRoomButton.onclick=async()=>{
        invitePanel.classList.toggle('hidden');
        if(invitePanel.dataset.loaded)return;
        try{
          const {friends}=await api.friends();
          inviteList.innerHTML=friends.length?friends.map(u=>`<button type="button" data-invite-user="${esc(u.uuid)}" class="card w-full p-3 flex items-center gap-3 text-right">${avatar(u,38)}<span class="flex-1 min-w-0"><b class="block">${esc(u.displayName)}</b><small class="opacity-70">@${esc(u.handle)} · ${esc(u.publicId || "")}</small></span><i data-lucide="send" class="text-gold-300"></i></button>`).join(''):'<p class="text-sm opacity-70">لا توجد أسماء في قائمة أصدقائك بعد. أضيفي أصدقاء من قسم حسابي.</p>';
          invitePanel.dataset.loaded='1';icons_();
          inviteList.querySelectorAll('[data-invite-user]').forEach(b=>b.onclick=async()=>{
            b.disabled=true;
            try{
              const friend=friends.find(x=>x.uuid===b.dataset.inviteUser);
              const result=await api.startConversation(friend.uuid);
              const inviteUrl=location.origin+location.pathname+'#/rooms?invite='+encodeURIComponent(r.id);
              await api.sendDirectMessage(result.conversationId,'🎙️ أدعوك للانضمام إلى غرفتي في همسات: '+inviteUrl);
              toast('تم إرسال دعوة الغرفة إلى '+friend.displayName);
              b.innerHTML='✓ تم إرسال الدعوة';
            }catch(e){toast(e.message,'error');b.disabled=false;}
          });
        }catch(e){inviteList.innerHTML='<p class="text-sm text-red-300">'+esc(e.message)+'</p>';}
      };
      sheet.querySelector('#room-invite-close').onclick=()=>invitePanel.classList.add('hidden');
    }
    const reportRoomButton=sheet.querySelector('#room-report');
     if(reportRoomButton)reportRoomButton.onclick=()=>openSheet(`<h2 class="text-lg font-bold mb-3">الإبلاغ عن الغرفة</h2><form id="room-report-form" class="space-y-3"><label class="label">سبب البلاغ<select class="field" name="reason"><option>إساءة أو مضايقة</option><option>محتوى غير مناسب</option><option>انتحال أو احتيال</option><option>مخالفة قواعد المجتمع</option><option>سبب آخر</option></select></label><label class="label">تفاصيل إضافية<textarea class="field" name="details" rows="3" maxlength="2000" placeholder="اكتبي تفاصيل تساعد الإدارة على مراجعة البلاغ"></textarea></label><div class="grid grid-cols-2 gap-2"><button type="button" data-close class="btn-ghost">إلغاء</button><button type="submit" class="btn-gold">إرسال البلاغ</button></div></form>`,reportSheet=>{reportSheet.querySelector('#room-report-form').onsubmit=async e=>{e.preventDefault();const form=e.currentTarget,button=form.querySelector('[type="submit"]');button.disabled=true;try{await api.reportRoom(r.id,form.elements.reason.value,form.elements.details.value);closeSheet();toast('تم إرسال بلاغ الغرفة إلى الإدارة');}catch(error){toast(error.message,'error');button.disabled=false;}};});
     const settingsToggle=sheet.querySelector('#room-settings-toggle');
    if(settingsToggle){
      const panel=sheet.querySelector('#room-settings-panel'),ownerMenu=sheet.querySelector('#room-owner-menu');let chosenEmoji=r.roomEmoji||'🎙️',chosenCover=r.coverUrl||null,chosenBackgroundId=r.backgroundItemId||null,chosenBackgroundUrl=r.backgroundUrl||null,chosenCoverFile=null,coverPreviewUrl=null,chosenBackgroundFile=null,backgroundPreviewUrl=null;
      settingsToggle.setAttribute('aria-expanded','false');
      settingsToggle.onclick=()=>{const opening=ownerMenu.classList.contains('hidden');ownerMenu.classList.toggle('hidden',!opening);ownerMenu.hidden=!opening;ownerMenu.setAttribute('aria-hidden',String(!opening));settingsToggle.setAttribute('aria-expanded',String(opening));};
      const settingsClose=sheet.querySelector('#room-settings-close');
      const closeRoomSettings=()=>{panel.classList.add('hidden');panel.hidden=true;panel.setAttribute('aria-hidden','true');ownerMenu.classList.add('hidden');ownerMenu.hidden=true;ownerMenu.setAttribute('aria-hidden','true');settingsToggle.setAttribute('aria-expanded','false');};
      if(settingsClose)settingsClose.onclick=closeRoomSettings;
      panel.setAttribute('aria-hidden','true');
      ownerMenu.querySelectorAll('[data-owner-action]').forEach(button=>button.onclick=async()=>{
        const action=button.dataset.ownerAction;ownerMenu.classList.add('hidden');
        if(action==='settings'){panel.hidden=false;panel.classList.remove('hidden');panel.setAttribute('aria-hidden','false');panel.scrollTop=0;await loadRoomSettings();}
        if(action==='gift')sheet.querySelector('#room-send-gift')?.click();
        if(action==='games')sheet.querySelector('#room-game-center-toggle')?.click();
        if(action==='invite')sheet.querySelector('#room-share')?.click();
        if(action==='share')sheet.querySelector('#room-share')?.click();
      });
      const loadRoomSettings=async()=>{
        const seatLimitSelect=sheet.querySelector('#room-seat-limit');
        sheet.querySelectorAll('[data-room-seat-choice]').forEach(card=>{card.onclick=()=>{seatLimitSelect.value=card.dataset.roomSeatChoice;sheet.querySelectorAll('[data-room-seat-choice]').forEach(option=>option.classList.toggle('active',option===card));};});
        const opening=true;
        if(opening){
          const catalog=sheet.querySelector('#room-background-catalog');
          catalog.innerHTML='<p class="text-xs opacity-60">جارٍ تحميل الخلفيات...</p>';
          try{
            const [catalogResult,inventoryResult]=await Promise.all([api.shopItems(),api.inventory()]);
            const backgrounds=catalogResult.items.filter(item=>item.item_type==='room_background');chosenBackgroundUrl=r.backgroundUrl||(/^https?:\/\//i.test(chosenBackgroundId||'')?chosenBackgroundId:(backgrounds.find(item=>item.id===chosenBackgroundId)?.image_url||null));applyRoomBackground(chosenBackgroundUrl);sheet.querySelector('#room-background-preview').innerHTML=chosenBackgroundUrl?'<img src="'+esc(chosenBackgroundUrl)+'" alt="معاينة خلفية الغرفة" class="w-full h-36 object-cover"><p class="px-3 py-2 text-xs text-center text-gold-300">الخلفية المحفوظة</p>':'<div class="hs-room-background-empty"><i data-lucide="image-plus"></i><b>لا توجد خلفية محفوظة</b><small>يمكنك اختيار صورة من معرض الهاتف</small></div>';
            const ownedIds=new Set(inventoryResult.items.filter(item=>item.item_type==='room_background'&&(!item.expiresAt||new Date(item.expiresAt).getTime()>Date.now())).map(item=>item.id));
            catalog.innerHTML=backgrounds.length?'<div class="grid grid-cols-2 gap-2">'+backgrounds.map(item=>{const owned=ownedIds.has(item.id);return '<article class="rounded-xl border border-gold-600/30 p-2 text-center"><div class="h-20 rounded-lg overflow-hidden bg-black/30">'+(item.image_url?'<img src="'+esc(item.image_url)+'" alt="'+esc(item.name)+'" class="w-full h-full object-cover">':'<div class="h-full grid place-items-center">🌌</div>')+'</div><b class="block text-xs mt-2">'+esc(item.name)+'</b><small class="text-[10px] text-gold-300">'+(!item.active?'قيد المراجعة':owned?'مملوكة':Number(item.price)===0?'مجانية ودائمة':num(item.price)+' كوينز · '+(Number(item.duration_days)||0)+' أيام')+'</small><button type="button" data-room-bg-item="'+esc(item.id)+'" data-owned="'+owned+'" '+(!item.active?'disabled':'')+' class="btn-ghost w-full mt-2 text-xs">'+(!item.active?'قريباً':owned?'اختيار':Number(item.price)===0?'إضافة مجانية':'شراء')+'</button></article>';}).join('')+'</div>':'<div class="rounded-xl border border-gold-600/20 bg-black/20 p-3 text-center"><i data-lucide="image-off" class="mx-auto mb-2 text-gold-300"></i><p class="text-xs text-gold-100">مكتبة الخلفيات قيد التجهيز.</p><p class="text-[10px] opacity-60 mt-1">ستظهر الخلفيات المجانية والمميزة بعد إضافة صورها واعتمادها.</p></div>';
            catalog.querySelectorAll('[data-room-bg-item]').forEach(button=>button.onclick=async()=>{button.disabled=true;try{const item=backgrounds.find(x=>x.id===button.dataset.roomBgItem);if(!item||!item.active)return;if(button.dataset.owned!=='true'){await api.purchaseShopItem(item.id);toast('تم شراء الخلفية وإضافتها إلى مقتنياتك لمدة '+(Number(item.duration_days)||0)+' أيام');button.dataset.owned='true';button.textContent='اختيار';button.closest('article').querySelector('small').textContent='مملوكة · '+(Number(item.duration_days)||0)+' أيام';}chosenBackgroundFile=null;const galleryInput=sheet.querySelector('#room-background-gallery-file');if(galleryInput)galleryInput.value='';if(backgroundPreviewUrl){URL.revokeObjectURL(backgroundPreviewUrl);backgroundPreviewUrl=null;}chosenBackgroundId=item.id;chosenBackgroundUrl=item.image_url||null;sheet.querySelector('#room-background-preview').innerHTML=item.image_url?'<img src="'+esc(item.image_url)+'" alt="معاينة خلفية المتجر" class="w-full h-36 object-cover"><p class="px-3 py-2 text-xs text-center text-gold-300">معاينة — ستُطبّق بعد حفظ الإعدادات</p>':'<div class="h-20 grid place-items-center text-xs">الخلفية المختارة</div>';toast('تم اختيار الخلفية');}catch(error){toast(error.message,'error');}finally{button.disabled=false;}});
          }catch(error){catalog.innerHTML='<p class="text-xs text-red-300">تعذّر تحميل خلفيات المتجر: '+esc(error.message)+'</p>';}
        }
        if(!panel.querySelector('#room-edit-title')){
          const editor=document.createElement('div');
          editor.className='hs-room-settings-fields';
          editor.innerHTML='<label class="label" for="room-edit-title">اسم الغرفة</label><input id="room-edit-title" class="field" maxlength="50" value="'+esc(r.title)+'" placeholder="اسم الغرفة"><label class="label mt-3" for="room-edit-topic">التصنيف</label><select id="room-edit-topic" class="field">'+TOPICS.map(t=>'<option value="'+esc(t)+'" '+(r.topic===t?'selected':'')+'>'+esc(t)+'</option>').join('')+'</select><label class="label mt-3" for="room-edit-description">وصف الغرفة</label><textarea id="room-edit-description" class="field" rows="3" maxlength="160" placeholder="اكتبي نبذة عن غرفتك">'+esc(r.description||'')+'</textarea>';
          panel.insertBefore(editor,panel.querySelector('#room-emoji-pick').parentElement);
        }
      };
      sheet.querySelector('#room-settings-close').onclick=closeRoomSettings;
      sheet.querySelector('#room-announcement-publish').onclick=async()=>{const button=sheet.querySelector('#room-announcement-publish'),input=sheet.querySelector('#room-announcement-input'),message=input.value.trim();if(!message){toast('اكتبي نص الإعلان أولاً','error');return;}button.disabled=true;try{await api.postRoomAnnouncement(r.id,message);input.value='';await drawMessages();toast('تم نشر إعلان الغرفة لجميع الأعضاء');}catch(error){toast(error.message,'error');}finally{button.disabled=false;}};
      sheet.querySelectorAll('[data-room-emoji]').forEach(b=>b.onclick=()=>{chosenEmoji=b.dataset.roomEmoji;sheet.querySelectorAll('[data-room-emoji]').forEach(x=>x.classList.toggle('active',x===b));});
      sheet.querySelector('#room-background-gallery-trigger').onclick=()=>sheet.querySelector('#room-background-gallery-file')?.click();
      sheet.querySelector('#room-background-reset').onclick=()=>{chosenBackgroundId=null;chosenBackgroundUrl=null;chosenBackgroundFile=null;const picker=sheet.querySelector('#room-background-gallery-file');if(picker)picker.value='';if(backgroundPreviewUrl){URL.revokeObjectURL(backgroundPreviewUrl);backgroundPreviewUrl=null;}applyRoomBackground(null);sheet.querySelector('#room-background-preview').innerHTML='<div class="hs-room-background-empty"><i data-lucide="image-off"></i><b>تمت إزالة الخلفية من المعاينة</b><small>اضغطي حفظ وتطبيق الخلفية لتأكيد الإزالة</small></div>';};
      sheet.querySelector('#room-background-gallery-file').onchange=()=>{const input=sheet.querySelector('#room-background-gallery-file'),file=input.files?.[0];if(!file)return;const ext=(file.name.split('.').pop()||'').toLowerCase(),mime=(file.type||'').toLowerCase();const allowed=['jpg','jpeg','png','webp'].includes(ext)||['image/jpeg','image/jpg','image/pjpeg','image/png','image/webp'].includes(mime);if(!allowed){toast('الصيغ المدعومة: JPG وPNG وWEBP. إذا كانت الصورة بصيغة HEIC حوّليها إلى JPG أولاً.','error');input.value='';return;}if(file.size>5*1024*1024){toast('حجم الصورة يجب ألا يتجاوز 5 ميغابايت','error');input.value='';return;}if(backgroundPreviewUrl)URL.revokeObjectURL(backgroundPreviewUrl);chosenBackgroundFile=file;backgroundPreviewUrl=URL.createObjectURL(file);chosenBackgroundId=null;chosenBackgroundUrl=backgroundPreviewUrl;applyRoomBackground(chosenBackgroundUrl);sheet.querySelector('#room-background-preview').innerHTML='<img src="'+esc(backgroundPreviewUrl)+'" alt="معاينة خلفية المايكات" class="hs-room-background-preview-image"><div class="hs-room-background-preview-caption">معاينة من معرض الهاتف — اضغطي حفظ وتطبيق الخلفية</div>';};
      sheet.querySelector('#room-cover-save').onclick=async()=>{const btn=sheet.querySelector('#room-cover-save');btn.disabled=true;try{if(chosenCoverFile){btn.textContent='جارٍ رفع الغلاف...';const uploaded=await api.uploadMedia(chosenCoverFile,'room-covers');chosenCover=uploaded.url;chosenCoverFile=null;if(coverPreviewUrl){URL.revokeObjectURL(coverPreviewUrl);coverPreviewUrl=null;}}const saved=await api.updateRoomSettings(r.id,{title:r.title,topic:r.topic,description:r.description,coverUrl:chosenCover,backgroundItemId:r.backgroundItemId,roomEmoji:r.roomEmoji,seatLimit:r.seatLimit,seatLayout:r.seatLayout||roomSeatLayout});r.coverUrl=saved.coverUrl??chosenCover;const headerCover=sheet.querySelector('#room-header-cover');const coverFallback=sheet.querySelector('.hs-room-cover-fallback');if(headerCover){if(r.coverUrl){headerCover.src=r.coverUrl;headerCover.hidden=false;if(coverFallback)coverFallback.hidden=true;}else{headerCover.removeAttribute('src');headerCover.hidden=true;if(coverFallback)coverFallback.hidden=false;}}const thumb=sheet.querySelector('.hs-room-cover-thumb');if(thumb){thumb.style.backgroundImage=r.coverUrl?'url('+JSON.stringify(r.coverUrl)+')':'none';thumb.innerHTML=r.coverUrl?'':'<i data-lucide="image"></i>';icons_();}sheet.querySelector('#room-cover-preview').innerHTML=r.coverUrl?'<img src="'+esc(r.coverUrl)+'" alt="غلاف الغرفة المحفوظ">':'<span>لم يتم اختيار غلاف بعد</span>';sheet.querySelector('.room-cover-picker span').textContent='تم حفظ غلاف الغرفة ✓';toast('تم حفظ غلاف الغرفة بشكل مستقل');closeRoomSettings();}catch(e){toast(e.message,'error');}finally{btn.disabled=false;btn.textContent='حفظ غلاف الغرفة';}};
      sheet.querySelector('#room-background-save').onclick=async()=>{const btn=sheet.querySelector('#room-background-save');btn.disabled=true;try{if(chosenBackgroundFile){btn.textContent='جارٍ رفع الخلفية...';const uploaded=await api.uploadMedia(chosenBackgroundFile,'room-backgrounds');chosenBackgroundId=null;chosenBackgroundUrl=uploaded.url;chosenBackgroundFile=null;if(backgroundPreviewUrl){URL.revokeObjectURL(backgroundPreviewUrl);backgroundPreviewUrl=null;}}await api.saveRoomBackground(r.id,chosenBackgroundUrl,chosenBackgroundId);r.backgroundUrl=chosenBackgroundUrl;r.backgroundItemId=chosenBackgroundId;applyRoomBackground(chosenBackgroundUrl);sheet.querySelector('#room-background-preview').innerHTML=chosenBackgroundUrl?'<img src="'+esc(chosenBackgroundUrl)+'" alt="خلفية المايكات المحفوظة" class="hs-room-background-preview-image"><div class="hs-room-background-preview-caption">✓ تم حفظ الخلفية وتطبيقها</div>':'<div class="h-20 grid place-items-center text-xs">لا توجد خلفية محفوظة للمايكات</div>';toast('تم حفظ خلفية المايكات وتطبيقها على جميع الأعضاء');closeRoomSettings();}catch(e){toast(e.message,'error');}finally{btn.disabled=false;btn.textContent='حفظ وتطبيق الخلفية';}};
      sheet.querySelector('#room-background-file').onchange=()=>{const input=sheet.querySelector('#room-background-file'),file=input.files?.[0];if(!file)return;const label=sheet.querySelector('.room-cover-picker span');if(!['image/png','image/jpeg','image/webp'].includes(file.type)){toast('اختاري صورة بصيغة PNG أو JPG أو WEBP','error');input.value='';return;}if(file.size>5*1024*1024){toast('حجم الصورة يجب ألا يتجاوز 5 ميغابايت','error');input.value='';return;}if(coverPreviewUrl)URL.revokeObjectURL(coverPreviewUrl);chosenCoverFile=file;coverPreviewUrl=URL.createObjectURL(file);label.textContent='معاينة جاهزة — ستُرفع عند الحفظ';sheet.querySelector('#room-cover-preview').innerHTML='<img src="'+esc(coverPreviewUrl)+'" alt="معاينة غلاف الغرفة">';const headerCover=sheet.querySelector('#room-header-cover');if(headerCover){headerCover.src=coverPreviewUrl;headerCover.hidden=false;}};
      sheet.querySelector('#room-settings-save').onclick=async()=>{const btn=sheet.querySelector('#room-settings-save');btn.disabled=true;try{if(chosenCoverFile){btn.textContent='جارٍ رفع غلاف الغرفة...';const uploaded=await api.uploadMedia(chosenCoverFile,'room-covers');chosenCover=uploaded.url;chosenCoverFile=null;if(coverPreviewUrl){URL.revokeObjectURL(coverPreviewUrl);coverPreviewUrl=null;}sheet.querySelector('#room-cover-preview').innerHTML='<img src="'+esc(chosenCover)+'" alt="معاينة غلاف الغرفة">';}if(chosenBackgroundFile){btn.textContent='جارٍ رفع الخلفية...';const bgUpload=await api.uploadMedia(chosenBackgroundFile,'room-backgrounds');chosenBackgroundId=null;chosenBackgroundUrl=bgUpload.url;chosenBackgroundFile=null;if(backgroundPreviewUrl){URL.revokeObjectURL(backgroundPreviewUrl);backgroundPreviewUrl=null;}}btn.textContent='جارٍ حفظ الإعدادات...';const requestedSeatLimit=Number(sheet.querySelector('#room-seat-limit')?.value||r.seatLimit||12);const requestedSeatLayout=sheet.querySelector('#room-seat-layout')?.value||r.seatLayout||'grid';const saved=await api.updateRoomSettings(r.id,{title:sheet.querySelector('#room-edit-title')?.value||r.title,topic:sheet.querySelector('#room-edit-topic')?.value||r.topic,description:sheet.querySelector('#room-edit-description')?.value??r.description,coverUrl:chosenCover,backgroundItemId:chosenBackgroundId,roomEmoji:chosenEmoji,seatLimit:requestedSeatLimit,seatLayout:requestedSeatLayout});r.title=saved.title;r.topic=saved.topic;r.description=saved.description;r.coverUrl=saved.coverUrl;r.backgroundItemId=saved.backgroundItemId;r.roomEmoji=saved.roomEmoji;r.seatLimit=saved.seatLimit;r.seatLayout=saved.seatLayout||roomSeatLayout;roomSeatLayout=r.seatLayout;await api.saveRoomBackground(r.id,chosenBackgroundUrl,chosenBackgroundId);r.backgroundUrl=chosenBackgroundUrl;const coverThumb=sheet.querySelector('.hs-room-cover-thumb');if(coverThumb){coverThumb.style.backgroundImage=chosenCover?'url('+JSON.stringify(chosenCover)+')':'none';coverThumb.innerHTML=chosenCover?'':'<i data-lucide="image"></i>';icons_();}sheet.querySelector('.hs-room-title-emoji').textContent=chosenEmoji;sheet.querySelector('.hs-room-title-row h2').lastChild.textContent=' '+r.title;sheet.querySelector('.hs-room-title-row p').textContent=r.topic+' · بواسطة '+(r.ownerName||'عضو');applyRoomBackground(chosenBackgroundUrl);sheet.querySelector('.hs-room-seat-count').textContent=r.seatLimit+' مقاعد إجمالاً';await drawMembers();if(chosenCover){sheet.querySelector('.room-cover-picker span').textContent='تم حفظ غلاف الغرفة ✓';sheet.querySelector('#room-cover-preview').innerHTML='<img src="'+esc(chosenCover)+'" alt="غلاف الغرفة المحفوظ">';}else{sheet.querySelector('.room-cover-picker span').textContent='اختيار صورة غلاف الغرفة من الهاتف';sheet.querySelector('#room-cover-preview').innerHTML='<span>لم يتم اختيار غلاف بعد</span>';}toast('تم حفظ إعدادات الغرفة لجميع أعضائها');closeRoomSettings();}catch(e){toast(e.message,'error');}finally{btn.disabled=false;btn.textContent='حفظ الإعدادات';}};
    }
    const chat=sheet.querySelector('#room-chat'), membersEl=sheet.querySelector('#room-members'), seatsEl=sheet.querySelector('#room-seats'), countEl=sheet.querySelector('#room-member-count'), form=sheet.querySelector('#room-chat-form');
    const chatTabs=sheet.querySelector('#room-chat-tabs'),bottomBar=sheet.querySelector('.hs-room-bottom-bar'),composeWrap=sheet.querySelector('.hs-room-compose-wrap');
    // Keep chat filters in the chat panel; the bottom bar stays one compact row.
    const voiceStatus=sheet.querySelector('#voice-status'), voiceStart=sheet.querySelector('#voice-start'), voiceAudioEnable=sheet.querySelector('#voice-audio-enable'), voiceMute=sheet.querySelector('#voice-mute'), roomAudioMute=sheet.querySelector('#room-audio-mute'), voiceLeave=sheet.querySelector('#voice-leave');
    const stopHostSessionTracking=async()=>{
      if(state.hostSessionTimer){clearInterval(state.hostSessionTimer);state.hostSessionTimer=null;}
      if(state.hostSessionId){const sessionId=state.hostSessionId;state.hostSessionId=null;await api.hostEndSession(sessionId).catch(err=>console.warn('Could not close host session',err));}
    };
    const ensureHostSessionTracking=async()=>{
      if(!isRoomOwner||!state.voiceRoom||state.hostSessionId)return;
      const sessionId=await api.hostStartSession(r.id);
      if(!sessionId)return;
      state.hostSessionId=sessionId;
      state.hostSessionTimer=window.setInterval(async()=>{
        try{
          const active=await api.hostHeartbeatSession(sessionId);
          if(active===false&&state.hostSessionId===sessionId){
            clearInterval(state.hostSessionTimer);state.hostSessionTimer=null;state.hostSessionId=null;
            await api.hostEndSession(sessionId).catch(err=>console.warn('Could not close inactive host session',err));
          }
        }catch(err){console.warn('Host session heartbeat failed',err);}
      },30000);
    };
    const syncRoomVoiceUi=s=>{
      const controller=state.voiceRoom;
      if(!controller||state.activeRoomId!==r.id)return;
      if(voiceStatus.isConnected)voiceStatus.textContent=s.message;
      if(Array.isArray(s.activeSpeakers)){
        const active=new Set(s.activeSpeakers);
        sheet.querySelectorAll('#room-seats .hs-room-seat[data-user-id]').forEach(seat=>seat.classList.toggle('is-speaking',active.has(seat.dataset.userId)));
      }
      if(voiceMute.isConnected){
        voiceMute.disabled=!controller.canPublish;
        voiceMute.innerHTML='<i data-lucide="'+(s.muted?'mic-off':'mic')+'"></i>';
        voiceMute.setAttribute('aria-label',s.muted?'تشغيل الميكروفون':'كتم الميكروفون');
        voiceMute.title=s.muted?'تشغيل الميكروفون':'كتم الميكروفون';
        voiceMute.setAttribute('aria-pressed',String(Boolean(s.muted)));
      }
      if(roomAudioMute?.isConnected){
        roomAudioMute.disabled=!s.connected;
        roomAudioMute.innerHTML='<i data-lucide="'+(s.roomAudioMuted?'volume-x':'volume-2')+'"></i>';
        roomAudioMute.setAttribute('aria-label',s.roomAudioMuted?'تشغيل صوت الغرفة':'كتم صوت الغرفة');
        roomAudioMute.title=s.roomAudioMuted?'تشغيل صوت الغرفة':'كتم صوت الغرفة';
        roomAudioMute.setAttribute('aria-pressed',String(Boolean(s.roomAudioMuted)));
      }
      if(voiceStart.isConnected&&s.connected){
        const label=controller.canPublish?'الميكروفون متصل':'متصلة كمستمعة';
        voiceStart.innerHTML='<i data-lucide="'+(controller.canPublish?'mic':'headphones')+'"></i>';
        voiceStart.setAttribute('aria-label',label);
        voiceStart.title=label;
        voiceStart.disabled=true;
      }
      icons_();
    };
    voiceStart.onclick=async()=>{
      if(state.voiceRoom&&state.activeRoomId===r.id){
        state.voiceRoom.setStateHandler?.(syncRoomVoiceUi);
        syncRoomVoiceUi({message:'الغرفة الصوتية مستمرة.',connected:true,muted:state.voiceRoom.muted,roomAudioMuted:state.voiceRoom.roomAudioMuted,activeSpeakers:[]});
        return;
      }
      voiceStart.disabled=true;
      voiceStatus.textContent='جارٍ الاتصال بالغرفة الصوتية...';
      try{
        const controller=createVoiceRoom({roomId:r.id,userId:state.profile.uuid,onState:syncRoomVoiceUi});
        state.voiceRoom=controller;
        await controller.join();
        // The room-entry tap is the user's gesture: unlock remote playback here
        // so listeners hear the room without needing to press mute/unmute first.
        try{await controller.enableAudio();}catch(audioError){console.warn('Automatic room audio unlock was blocked by the browser:',audioError.message);voiceStatus.textContent='اتصلتِ بالغرفة؛ إذا لم تسمعي المشاركين اضغطي زر سماع الصوت مرة واحدة.';}
        try{await ensureHostSessionTracking();}catch(err){console.warn('Host session tracking unavailable',err.message);}
        voiceMute.disabled=!controller.canPublish;
        roomAudioMute.disabled=false;
        roomAudioMute.innerHTML='<i data-lucide="'+(controller.roomAudioMuted?'volume-x':'volume-2')+'"></i>';
        voiceAudioEnable.disabled=false;
        voiceLeave.hidden=false;
        syncRoomVoiceUi({message:controller.canPublish?'أنتِ متصلة ويمكنك التحدث.':'أنتِ متصلة وتسمعين الغرفة. احجزي مقعداً للتحدث.',connected:true,muted:controller.muted,roomAudioMuted:controller.roomAudioMuted,activeSpeakers:[]});
      }catch(e){
        if(state.voiceRoom){const failed=state.voiceRoom;state.voiceRoom=null;failed.leave().catch(()=>{});}
        voiceStatus.textContent='تعذّر تشغيل الصوت: '+e.message;
        voiceStart.disabled=false;
      }
    };
    voiceAudioEnable.onclick=async()=>{if(!state.voiceRoom)return;voiceAudioEnable.disabled=true;try{await state.voiceRoom.enableAudio();voiceStatus.textContent='تم تفعيل سماع أصوات المشاركين';voiceAudioEnable.setAttribute('aria-label','الصوت مفعّل');voiceAudioEnable.title='الصوت مفعّل';}catch(e){voiceStatus.textContent='تعذّر تشغيل صوت الآخرين: '+e.message;voiceAudioEnable.disabled=false;}};
    voiceMute.onclick=async()=>{const controller=state.voiceRoom;if(!controller){toast('ابدئي الاتصال الصوتي أولاً.','error');return;}if(!controller.canPublish){toast('احجزي مقعداً على المايك أولاً.','error');return;}voiceMute.disabled=true;try{const muted=await controller.setMuted(!controller.muted);voiceMute.innerHTML='<i data-lucide="'+(muted?'mic-off':'mic')+'"></i>';voiceMute.setAttribute('aria-label',muted?'تشغيل الميكروفون':'كتم الميكروفون');voiceMute.title=muted?'تشغيل الميكروفون':'كتم الميكروفون';voiceMute.setAttribute('aria-pressed',String(muted));icons_();voiceStatus.textContent=muted?'الميكروفون مكتوم':'الميكروفون يعمل';}catch(error){toast(error.message,'error');voiceStatus.textContent='تعذّر تغيير حالة الميكروفون: '+error.message;}finally{voiceMute.disabled=!state.voiceRoom?.canPublish;}};
     roomAudioMute.onclick=()=>{const controller=state.voiceRoom;if(!controller){toast('ابدئي الاتصال بالغرفة أولاً.','error');return;}try{const muted=controller.toggleRoomAudioMute();roomAudioMute.innerHTML='<i data-lucide="'+(muted?'volume-x':'volume-2')+'"></i>';roomAudioMute.setAttribute('aria-label',muted?'تشغيل صوت الغرفة':'كتم صوت الغرفة');roomAudioMute.title=muted?'تشغيل صوت الغرفة':'كتم صوت الغرفة';roomAudioMute.setAttribute('aria-pressed',String(muted));icons_();voiceStatus.textContent=muted?'صوت المشاركين مكتوم على جهازك':'صوت المشاركين يعمل على جهازك';toast(muted?'تم كتم صوت الغرفة على جهازك':'تم تشغيل صوت الغرفة');}catch(error){toast('تعذّر تغيير صوت الغرفة: '+error.message,'error');}};
    voiceLeave.onclick=async()=>{const controller=state.voiceRoom;state.voiceRoom=null;if(controller)await controller.leave();await stopHostSessionTracking();voiceMute.disabled=true;roomAudioMute.disabled=true;voiceAudioEnable.disabled=true;voiceAudioEnable.setAttribute('aria-label','سماع المشاركين');voiceAudioEnable.title='سماع المشاركين';voiceLeave.hidden=true;voiceStart.disabled=false;voiceStart.innerHTML='<i data-lucide="mic"></i>';voiceStart.setAttribute('aria-label','تشغيل الميكروفون');voiceStart.title='تشغيل الميكروفون';icons_();voiceStatus.textContent='تم إيقاف الصوت';};
    if(state.voiceRoom){voiceMute.disabled=!state.voiceRoom.canPublish;roomAudioMute.disabled=false;roomAudioMute.innerHTML='<i data-lucide="'+(state.voiceRoom.roomAudioMuted?'volume-x':'volume-2')+'"></i>';voiceAudioEnable.disabled=false;voiceLeave.hidden=false;voiceStart.disabled=true;voiceStart.innerHTML='<i data-lucide="'+(state.voiceRoom.canPublish?'mic':'headphones')+'"></i>';voiceStart.setAttribute('aria-label',state.voiceRoom.canPublish?'الميكروفون متصل':'متصلة كمستمعة');voiceStart.title=state.voiceRoom.canPublish?'الميكروفون متصل':'متصلة كمستمعة';icons_();voiceStatus.textContent='الغرفة الصوتية مستمرة في الخلفية.';}
    let roomChatFilter='all', roomEventsLoaded=false;
    const seenRoomEventIds=new Set();
    const premiumVideoQueue=[];
    let premiumVideoActive=false;
    let premiumVideoDisposed=false;
    const premiumVideoOverlay=sheet.querySelector('#hs-room-video-gift-overlay');
    const premiumVideoPlayer=sheet.querySelector('#hs-room-video-gift-player');
    const premiumVideoBanner=sheet.querySelector('#hs-room-video-gift-banner');
    const premiumVideoAudio=sheet.querySelector('#hs-room-video-gift-audio');
    const premiumVideoGiftIds=new Set(['luxury_spirit','luxury_queen','luxury_palace','luxury_cannon_gift']);
    const clearPremiumVideoHandlers=()=>{
      if(!premiumVideoPlayer)return;
      premiumVideoPlayer.onended=null;
      premiumVideoPlayer.onerror=null;
      premiumVideoPlayer.oncanplay=null;
    };
    const finishPremiumVideoGift=()=>{
      if(!premiumVideoActive||premiumVideoDisposed)return;
      clearPremiumVideoHandlers();
      premiumVideoOverlay?.classList.remove('is-playing');
      premiumVideoOverlay?.classList.add('is-shrinking');
      window.setTimeout(()=>{
        if(premiumVideoDisposed)return;
        premiumVideoActive=false;
        premiumVideoPlayer?.pause();
        if(premiumVideoPlayer){premiumVideoPlayer.removeAttribute('src');premiumVideoPlayer.load();}
        premiumVideoOverlay?.classList.remove('is-shrinking');
        premiumVideoOverlay?.setAttribute('aria-hidden','true');
        if(premiumVideoAudio){premiumVideoAudio.hidden=true;premiumVideoAudio.onclick=null;}
        playNextPremiumVideoGift();
      },520);
    };
    const playNextPremiumVideoGift=()=>{
      if(premiumVideoDisposed||premiumVideoActive||!premiumVideoQueue.length)return;
      const next=premiumVideoQueue.shift();
      if(!next||!premiumVideoPlayer||!premiumVideoOverlay)return;
      premiumVideoActive=true;
      premiumVideoBanner.innerHTML=next.kind==='entrance'
        ? '<span class="hs-room-video-gift-welcome"><img src="'+esc(next.avatarUrl||'')+'" alt="" onerror="this.style.display=\'none\'"><b>✨ انضم '+esc(next.userName||'عضو')+' إلى الغرفة</b></span>'
        : '<span class="hs-room-video-gift-welcome"><b>🎁 '+esc(next.sender)+' أرسل هدية إلى '+esc(next.recipient)+'</b></span>';
      premiumVideoOverlay.setAttribute('aria-hidden','false');
      premiumVideoOverlay.classList.remove('is-shrinking');
      premiumVideoPlayer.muted=false;
      premiumVideoPlayer.volume=1;
      premiumVideoPlayer.src=next.url;
      premiumVideoPlayer.load();
      clearPremiumVideoHandlers();
      premiumVideoPlayer.onended=finishPremiumVideoGift;
      premiumVideoPlayer.onerror=()=>{
        console.warn('Premium room gift video failed to load:',next.url);
        finishPremiumVideoGift();
      };
      premiumVideoPlayer.oncanplay=()=>{
        premiumVideoPlayer.oncanplay=null;
        premiumVideoOverlay.classList.add('is-playing');
        const attempt=premiumVideoPlayer.play();
        if(attempt&&typeof attempt.catch==='function'){
          attempt.catch(()=>{
            // Mobile browsers may block unmuted autoplay. Keep the video visible
            // and let the viewer explicitly enable its original audio.
            premiumVideoPlayer.muted=true;
            const fallback=premiumVideoPlayer.play();
            if(fallback&&typeof fallback.catch==='function')fallback.catch(()=>finishPremiumVideoGift());
            if(premiumVideoAudio){
              premiumVideoAudio.hidden=false;
              premiumVideoAudio.onclick=()=>{
                premiumVideoPlayer.muted=false;
                premiumVideoPlayer.volume=1;
                const resumed=premiumVideoPlayer.play();
                if(resumed&&typeof resumed.catch==='function')resumed.catch(()=>{});
                premiumVideoAudio.hidden=true;
              };
            }
          });
        }
      };
    };
    const enqueuePremiumVideoGift=(gift,meta={})=>{
      const url=safeGiftAssetUrl(gift?.animation_url||gift?.animationUrl);
      if(!url||!/\.(mp4|webm|mov)(?:[?#]|$)/i.test(url))return false;
      premiumVideoQueue.push({
        url,kind:'gift',
        sender:String(meta.sender||'عضو'),
        recipient:String(meta.recipient||'عضو')
      });
      playNextPremiumVideoGift();
      return true;
    };
    const enqueueUserVideoEntrance=(data={})=>{
      const url=safeGiftAssetUrl(data.video_url||data.animation_url);
      if(!url||!/\.(mp4|webm|mov)(?:[?#]|$)/i.test(url))return false;
      premiumVideoQueue.push({
        url,kind:'entrance',
        userName:String(data.user_name||'عضو').slice(0,60),
        avatarUrl:safeGiftAssetUrl(data.user_avatar||data.avatar_url)||''
      });
      playNextPremiumVideoGift();
      return true;
    };
    const cleanupPremiumVideoGifts=()=>{
      premiumVideoDisposed=true;
      premiumVideoQueue.length=0;
      clearPremiumVideoHandlers();
      premiumVideoPlayer?.pause();
      if(premiumVideoPlayer){premiumVideoPlayer.removeAttribute('src');premiumVideoPlayer.load();}
      premiumVideoOverlay?.classList.remove('is-playing','is-shrinking');
      premiumVideoOverlay?.setAttribute('aria-hidden','true');
    };
    const animateBombExplosion=(level=1)=>{
      const stage=sheet.querySelector('.hs-room-stage');if(!stage)return;
      const burst=document.createElement('div');burst.className='hs-bomb-explosion lv-'+Math.max(1,Math.min(5,Number(level)||1));burst.setAttribute('aria-hidden','true');
      burst.innerHTML='<span class="hs-burst-flash"></span>'+[1,2,3,4,5].map(n=>'<i class="hs-burst-bomb lv-'+n+'">💣</i>').join('')+'<b>BOOM!</b>';
      stage.appendChild(burst);window.setTimeout(()=>burst.remove(),2100);
    };
    const ROOM_EMOJI_ASSETS=[{"id":"hs01","file":"Picsart_26-12-08_16-37-10-808.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-37-10-808.png"},{"id":"hs02","file":"Picsart_26-12-08_16-37-58-716.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-37-58-716.png"},{"id":"hs03","file":"Picsart_26-12-08_16-38-38-611.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-38-38-611.png"},{"id":"hs04","file":"Picsart_26-12-08_16-39-15-707.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-39-15-707.png"},{"id":"hs05","file":"Picsart_26-12-08_16-40-20-219.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-40-20-219.png"},{"id":"hs06","file":"Picsart_26-12-08_16-41-18-163.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-41-18-163.png"},{"id":"hs07","file":"Picsart_26-12-08_16-42-05-295.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-42-05-295.png"},{"id":"hs08","file":"Picsart_26-12-08_16-42-23-721.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-42-23-721.png"},{"id":"hs09","file":"Picsart_26-12-08_16-42-43-448.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-42-43-448.png"},{"id":"hs10","file":"Picsart_26-12-08_16-43-04-484.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-43-04-484.png"},{"id":"hs11","file":"Picsart_26-12-08_16-43-20-435.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-43-20-435.png"},{"id":"hs12","file":"Picsart_26-12-08_16-44-04-111.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-44-04-111.png"},{"id":"hs13","file":"Picsart_26-12-08_16-44-50-343.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-44-50-343.png"},{"id":"hs14","file":"Picsart_26-12-08_16-45-24-486.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-45-24-486.png"},{"id":"hs15","file":"Picsart_26-12-08_16-48-10-336.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-48-10-336.png"},{"id":"hs16","file":"Picsart_26-12-08_16-49-08-835.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-49-08-835.png"},{"id":"hs17","file":"Picsart_26-12-08_16-49-48-655.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-49-48-655.png"},{"id":"hs18","file":"Picsart_26-12-08_16-50-33-877.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-50-33-877.png"},{"id":"hs19","file":"Picsart_26-12-08_16-51-26-853.png","url":"/HAMSAT_ICON_UPLOAD/emojis/Picsart_26-12-08_16-51-26-853.png"}];
    const roomEmojiAsset=(id)=>ROOM_EMOJI_ASSETS.find(item=>item.id===String(id||''))||null;
    const roomEmojiMarkup=(id,extraClass='')=>{const item=roomEmojiAsset(id);return item?'<img class="hs-room-emoji-image '+extraClass+'" src="'+item.url+'" alt="تفاعل" loading="lazy">':esc(id||'');};
    const recentRoomGiftEffects=new Map();
    const roomLuckyWinTotals=new Map();
    const showLuckyWinEffect=(event)=>{
      const multiplier=Number(event.payload?.win_multiplier||0);
      const winAmount=Number(event.payload?.win_amount||0);
      if(!event.payload?.is_lucky||multiplier<=0||winAmount<=0)return;
      const senderId=String(event.actor_id||'guest');
      const previous=roomLuckyWinTotals.get(senderId)||{amount:0,count:0};
      const total={amount:previous.amount+winAmount,count:previous.count+1};
      roomLuckyWinTotals.set(senderId,total);
      if(roomLuckyWinTotals.size>30)roomLuckyWinTotals.clear();
      const root=document.createElement('div');
      root.className='hs-lucky-win-overlay '+(multiplier>=20?'is-jackpot':'is-medium');
      root.setAttribute('role','status');
      root.innerHTML='<div class="hs-lucky-win-card"><span class="hs-lucky-win-kicker">HAMSAT · LUCKY GIFT</span><strong class="hs-lucky-win-title"></strong><b class="hs-lucky-win-amount"></b><small class="hs-lucky-win-total"></small><div class="hs-lucky-coin-rain" aria-hidden="true">'+Array.from({length:14},(_,index)=>'<i style="left:'+(3+index*7.1)+'%">●</i>').join('')+'</div></div>';
      root.querySelector('.hs-lucky-win-title').textContent='حظ سعيد! ×'+multiplier;
      root.querySelector('.hs-lucky-win-amount').textContent='+'+num(winAmount)+' COINS';
      root.querySelector('.hs-lucky-win-total').textContent='مجموع أرباح سلسلة '+(event.actor?.displayName||'العضو')+': '+num(total.amount)+' Coins · '+total.count+' فوز';
      document.body.appendChild(root);
      if(multiplier>=20){
        document.body.classList.remove('hs-lucky-screen-shake');
        void document.body.offsetWidth;
        document.body.classList.add('hs-lucky-screen-shake');
        window.setTimeout(()=>document.body.classList.remove('hs-lucky-screen-shake'),650);
      }
      window.setTimeout(()=>root.remove(),5000);
      window.setTimeout(()=>roomLuckyWinTotals.delete(senderId),10000);
    };
    const animateRoomEvent=async(event)=>{
      if(event.event_type==='emoji'){
        const seat=[...sheet.querySelectorAll('#room-seats .hs-room-seat[data-user-id]')].find(el=>el.dataset.userId===event.actor_id);
        if(seat){const asset=roomEmojiAsset(event.payload?.emoji);if(asset){const effect=document.createElement('img');effect.className='hs-seat-emoji-effect';effect.src=asset.url;effect.alt='تفاعل';seat.appendChild(effect);window.setTimeout(()=>effect.remove(),3600);}}
      } else if(event.event_type==='gift'){
        if(event.payload?.all_recipients){
          const groupKey=[event.actor_id,event.payload?.gift_id,event.payload?.quantity].join(':');
          const eventAt=Date.parse(event.created_at)||Date.now();
          const previous=recentRoomGiftEffects.get(groupKey);
          if(previous&&eventAt-previous<2200)return;
          recentRoomGiftEffects.set(groupKey,eventAt);
          if(recentRoomGiftEffects.size>40)recentRoomGiftEffects.clear();
        }
        const gift=await getRoomGift(event.payload?.gift_id).catch(error=>{console.warn('Room gift asset lookup failed:',error);return null;});
        const giftMeta={
          sender:event.actor?.displayName||'عضو',
          recipient:event.payload?.all_recipients?'كل الجالسين على المايك':event.target?.displayName||'عضو',
          allRecipients:Boolean(event.payload?.all_recipients),
          createdAt:event.created_at
        };
        const isPremiumVideo=premiumVideoGiftIds.has(String(gift?.id||event.payload?.gift_id||''))
          && enqueuePremiumVideoGift(gift, giftMeta);
        if(!isPremiumVideo){
          showGiftCelebration(gift||{id:event.payload?.gift_id,name:event.payload?.gift_name||'هدية',icon:'gift'},Number(event.payload?.quantity||1),giftMeta);
        }
        showLuckyWinEffect(event);
      }else if(event.event_type==='user_video_entrance'){
        enqueueUserVideoEntrance(event.payload||{});
      }else if(event.event_type==='bomb'){
        const completed=Number(event.payload?.level_completed||1);
        animateBombExplosion(completed);
        toast('💥 اكتمل انفجار المستوى '+completed+' وتم توزيع الجوائز!');
      }
    };
    let roomJoinedAt=Date.now();
    const drawMessages=async()=>{
      const [messageData,eventData]=await Promise.all([api.roomMessages(r.id,roomJoinedAt),api.roomEvents(r.id,roomJoinedAt).catch(()=>({events:[]}))]);
      if(!chat.isConnected)return;
      const messages=messageData.messages||[],events=eventData.events||[];
      const ticker=sheet.querySelector('#room-announcement-ticker');
      if(ticker){
        const latest=[...events].reverse().find(event=>['system','gift','game','bomb','user_video_entrance'].includes(event.event_type));
        let tickerText='مرحباً بك في غرفة همسات';
        if(latest?.event_type==='system')tickerText=String(latest.payload?.message||'إعلان من إدارة الغرفة');
        else if(latest?.event_type==='gift')tickerText=(latest.actor?.displayName||'عضو')+' أرسل '+(latest.payload?.gift_name||'هدية')+' إلى '+(latest.target?.displayName||'عضو')+(Number(latest.payload?.win_multiplier)>0?' · فوز ×'+Number(latest.payload.win_multiplier)+' +'+num(latest.payload.win_amount)+' Coins':'');
        else if(latest?.event_type==='game')tickerText=String(latest.payload?.message||'بدأ نشاط جديد في الغرفة');
        else if(latest?.event_type==='bomb')tickerText='💣 انفجرت قنبلة الغرفة وتم توزيع الجوائز';
        else if(latest?.event_type==='user_video_entrance')tickerText='✨ انضم '+String(latest.payload?.user_name||latest.actor?.displayName||'عضو')+' إلى الغرفة';
        ticker.querySelector('span').textContent=tickerText;
        ticker.classList.toggle('is-live',Boolean(latest));
      }
      if(roomEventsLoaded){events.forEach(event=>{if(!seenRoomEventIds.has(event.id)){seenRoomEventIds.add(event.id);void animateRoomEvent(event);}});}
      else{events.forEach(event=>seenRoomEventIds.add(event.id));roomEventsLoaded=true;}
      const items=[];
      if(roomChatFilter==='all'||roomChatFilter==='chat'){messages.forEach(m=>items.push({at:m.createdAt,html:'<div class="hs-room-message '+(m.userId===state.profile?.uuid?'mine':'')+'">'+avatar({displayName:m.displayName,color:m.color,avatarUrl:m.avatarUrl,handle:m.handle,equippedProfileFrameId:m.equippedProfileFrameId,equippedProfileFrameUrl:m.equippedProfileFrameUrl},30)+'<div><b>'+esc(m.displayName)+'</b><p>'+roomEmojiMarkup(m.body,'hs-room-emoji-chat-image')+'</p><small>'+timeAgo(m.createdAt)+'</small></div></div>'}));}
      const wanted=roomChatFilter==='gifts'?'gift':roomChatFilter==='games'?'game':null;
      if(roomChatFilter!=='chat'){events.filter(e=>!wanted||e.event_type===wanted).forEach(e=>{
        if(e.event_type==='gift'){items.push({at:new Date(e.created_at).getTime(),html:'<div class="hs-room-activity gift"><span class="hs-room-activity-icon">🎁</span><span><b>'+esc(e.actor?.displayName||'عضو')+'</b> أرسل هدية إلى <b>'+esc(e.target?.displayName||'عضو')+'</b> · '+esc(e.payload?.gift_name||'هدية')+' <small>×'+num(e.payload?.quantity||1)+'</small></span></div>'});}
        else if(e.event_type==='emoji'&&roomChatFilter==='all'){items.push({at:new Date(e.created_at).getTime(),html:'<div class="hs-room-activity"><span class="hs-room-activity-icon">'+roomEmojiMarkup(e.payload?.emoji,'hs-room-emoji-chat-image')+'</span><span><b>'+esc(e.actor?.displayName||'عضو')+'</b> أرسل تفاعلاً</span></div>'});}
        else if(e.event_type==='game'){items.push({at:new Date(e.created_at).getTime(),html:'<div class="hs-room-activity"><span class="hs-room-activity-icon">🎮</span><span>'+esc(e.payload?.message||'نشاط لعبة في الغرفة')+'</span></div>'});}else if(e.event_type==='bomb'){items.push({at:new Date(e.created_at).getTime(),html:'<div class="hs-room-activity gift"><span class="hs-room-activity-icon">💣</span><span>انفجرت قنبلة الغرفة · تم توزيع العملات على الأعضاء</span></div>'});}
        else if(e.event_type==='user_video_entrance'){items.push({at:new Date(e.created_at).getTime(),html:'<div class="hs-room-activity"><span class="hs-room-activity-icon">♛</span><span>✨ انضم <b>'+esc(e.payload?.user_name||e.actor?.displayName||'عضو')+'</b> إلى الغرفة بدخولية فيديو</span></div>'});}
      });}
      items.sort((a,b)=>a.at-b.at);
      chat.innerHTML=items.length?items.map(x=>x.html).join(''):'<p class="text-xs text-[#8a76a8] text-center py-10">لا توجد عناصر في هذا التصنيف بعد 🌙</p>';
      chat.scrollTop=chat.scrollHeight;
    };
    sheet.querySelectorAll('#room-chat-tabs [data-chat-filter]').forEach(button=>button.onclick=()=>{roomChatFilter=button.dataset.chatFilter;sheet.querySelectorAll('#room-chat-tabs [data-chat-filter]').forEach(x=>x.classList.toggle('active',x===button));drawMessages().catch(e=>toast(e.message,'error'));});
    const formatRoomDuration=(milliseconds)=>{const total=Math.max(0,Math.floor(milliseconds/1000)),hours=Math.floor(total/3600),minutes=Math.floor((total%3600)/60),seconds=total%60;return hours?`${String(hours).padStart(2,'0')}:${String(minutes).padStart(2,'0')}:${String(seconds).padStart(2,'0')}`:`${String(minutes).padStart(2,'0')}:${String(seconds).padStart(2,'0')}`;};
    const updateRoomSeatTimers=()=>{const now=Date.now();sheet.querySelectorAll('.hs-seat-duration[data-started-at]').forEach(el=>{const start=Date.parse(el.dataset.startedAt);el.textContent=Number.isFinite(start)?formatRoomDuration(now-start):'—';});const mine=[...sheet.querySelectorAll('#room-seats .hs-room-seat[data-own="true"]')][0];const timer=sheet.querySelector('#room-bomb-sit-time');if(timer){const start=Date.parse(mine?.querySelector('.hs-seat-duration')?.dataset.startedAt||'');timer.textContent=Number.isFinite(start)?formatRoomDuration(now-start):'00:00';timer.dataset.startedAt=Number.isFinite(start)?String(start):'';timer.classList.toggle('active',Number.isFinite(start));}};
    let previousSeatUsers=new Set();
    const mutedRoomUsers=new Set();
    const remotelyMutedUsers=new Set();
    let muteStateLoaded=false;
    const drawMembers=async()=>{
      const {members}=await api.roomMembers(r.id);const {seats}=await api.roomSeats(r.id);const giftCounts=await api.roomGiftCounts(r.id);
      if(!membersEl.isConnected)return;
      countEl.textContent=num(members.length);
      const seatCountBadge=sheet.querySelector('.hs-room-seat-count');
      if(seatCountBadge)seatCountBadge.textContent=String(r.seatLimit||10)+' مقاعد إجمالاً';
      const host=r.ownerUuid===state.profile?.uuid;
      if(host&&!muteStateLoaded){const savedMutes=await api.roomMutedUsers(r.id);savedMutes.userIds.forEach(id=>remotelyMutedUsers.add(id));muteStateLoaded=true;}
      const seatedUsers=new Set(seats.map(x=>x.user_id));
      // Use the already-loaded room member profile as a fallback when the seat join has no embedded profile.
      // This keeps the real avatar_url and equipped frame visible on every occupied microphone seat.
      const memberById=Object.fromEntries(members.map(member=>[member.userId,member]));
      const adminMembersEl=sheet.querySelector('#room-admin-members');
      const renderMemberRows=()=>members.length?members.map(m=>`<div class="hs-room-person">${m.handle?`<button type="button" class="hs-member-avatar-link" data-open-member-profile="${esc(m.handle)}" aria-label="عرض الملف">${avatar(m,34)}</button>`:avatar(m,34)}<span>${esc(m.displayName)}</span></div>`).join(''):'<span class="text-xs text-[#8a76a8]">لا يوجد أعضاء بعد</span>';
      membersEl.innerHTML=renderMemberRows();
      if(adminMembersEl)adminMembersEl.innerHTML=renderMemberRows();
      const actionRoots=[membersEl,adminMembersEl].filter(Boolean);
      actionRoots.forEach(root=>root.querySelectorAll('[data-open-member-profile]').forEach(button=>button.addEventListener('click',event=>{
        event.stopPropagation();
        location.hash='#/u/'+encodeURIComponent(button.dataset.openMemberProfile);
      })));
      actionRoots.forEach(root=>root.querySelectorAll('[data-invite-seat]').forEach(b=>b.onclick=async()=>{
        b.disabled=true;
        try{await api.inviteRoomMemberToSeat(r.id,b.dataset.inviteSeat);toast('تم إرسال دعوة المايك، بانتظار موافقة العضو');}
        catch(e){toast(e.message,'error');}
        finally{b.disabled=false;}
      }));
      actionRoots.forEach(root=>root.querySelectorAll('[data-local-mute]').forEach(b=>b.onclick=()=>{
        const uid=b.dataset.localMute,muted=!mutedRoomUsers.has(uid);
        if(muted)mutedRoomUsers.add(uid);else mutedRoomUsers.delete(uid);
        state.voiceRoom?.setParticipantMuted?.(uid,muted);
        b.textContent=muted?'إلغاء الكتم':'كتم صوته لدي';
        toast(muted?'تم كتم صوت العضو على جهازك':'تم إلغاء كتم الصوت');
      }));
      actionRoots.forEach(root=>root.querySelectorAll('[data-host-mute]').forEach(b=>b.onclick=async()=>{
        const uid=b.dataset.hostMute,muted=!remotelyMutedUsers.has(uid);
        b.disabled=true;
        try{await api.moderateRoomParticipant(r.id,uid,muted);await api.setRoomParticipantMuteState(r.id,uid,muted);if(muted)remotelyMutedUsers.add(uid);else remotelyMutedUsers.delete(uid);toast(muted?'تم كتم مايك العضو في الغرفة':'تم إرسال طلب إلغاء الكتم');await drawMembers();}
        catch(e){toast(e.message,'error');}
        finally{b.disabled=false;}
      }));
      actionRoots.forEach(root=>root.querySelectorAll('[data-remove-seat]').forEach(b=>b.onclick=async()=>{
        b.disabled=true;
        try{await api.hostRemoveRoomSeat(r.id,b.dataset.removeSeat);if(state.voiceRoom)await state.voiceRoom.refreshPermissions();await drawMembers();toast('تم إنزال العضو من كرسي المايك');}
        catch(e){toast(e.message,'error');b.disabled=false;}
      }));
      actionRoots.forEach(root=>root.querySelectorAll('[data-kick-room-member]').forEach(b=>b.onclick=async()=>{
        const uid=b.dataset.kickRoomMember;
        if(!confirm('سيتم طرد هذا العضو من الغرفة وإيقاف اتصاله الصوتي. هل تريدين المتابعة؟'))return;
        b.disabled=true;
        try{await api.kickRoomParticipant(r.id,uid);remotelyMutedUsers.delete(uid);toast('تم طرد العضو من الغرفة');await drawMembers();}
        catch(e){toast(e.message,'error');b.disabled=false;}
      }));
      const bySeat=Object.fromEntries(seats.map(x=>[x.seat_no,x]));
      seatsEl.dataset.layout=roomSeatLayout;seatsEl.dataset.seatCount=String(r.seatLimit);
      seatsEl.innerHTML=Array.from({length:r.seatLimit},(_,i)=>{
        const n=i+1,seat=bySeat[n],m=seat?(seat.member||memberById[seat.user_id]||null):null,own=seat?.user_id===state.profile?.uuid,isHost=r.ownerUuid===state.profile?.uuid&&n===1;
        if(!seat)return `<button type="button" data-seat="${n}" class="hs-room-seat empty" data-seat-state="empty" aria-label="طلب المايك ${n}"><span class="hs-seat-ring"><span class="hs-seat-orbit" aria-hidden="true"></span><span class="hs-seat-chair"><i data-lucide="armchair"></i></span><i class="hs-seat-center-mic" data-lucide="mic"></i></span><b>${isHost?'مقعد المضيفة':'مقعد '+n}</b><small>${isHost?'مقعد المضيفة':'اضغطي لطلب المايك'}</small><span class="hs-seat-number">${n}</span></button>`;
        return `<button type="button" data-seat="${n}" data-user-id="${esc(seat.user_id)}" data-user-handle="${esc(m?.handle||'')}" data-own="${own}" class="hs-room-seat occupied ${own?'mine':''}" data-seat-state="occupied" aria-label="${own?'مقعدك على المايك':'عرض ملف '+esc(m?.displayName||'العضو')}"><span class="hs-seat-ring occupied-ring"><span class="hs-seat-orbit" aria-hidden="true"></span>${m?avatar(m,58):'<span class="hs-seat-mic"><i data-lucide="user-round"></i></span>'}<i class="hs-seat-live-mic" data-lucide="mic"></i></span><b>${esc(m?.displayName||'عضو')}</b><small>${own?'أنتِ على المايك':'متحدث'}</small><small class="hs-seat-duration" data-started-at="${esc(seat.seated_at||'')}">00:00</small><small class="hs-seat-gift-count">🎁 ${num(giftCounts[seat.user_id]||0)} هدية</small>${isHost?'<em>المضيفة</em>':''}<span class="hs-seat-number">${n}</span></button>`;
      }).join('');
      const currentSeatUsers=new Set(seats.map(x=>x.user_id));
      seatsEl.querySelectorAll('.hs-room-seat.occupied[data-user-id]').forEach(el=>{if(!previousSeatUsers.has(el.dataset.userId))el.classList.add('hs-seat-arrive');});
      previousSeatUsers=currentSeatUsers;
      updateRoomSeatTimers();
      seatsEl.querySelectorAll('[data-seat]').forEach(b=>b.onclick=async()=>{
        if(b.dataset.userId&&b.dataset.own!=='true'){
          const uid=b.dataset.userId,handle=b.dataset.userHandle||'',member=memberById[uid]||{},owner=r.ownerUuid===state.profile?.uuid;
          const localMuted=mutedRoomUsers.has(uid),remoteMuted=remotelyMutedUsers.has(uid);
          const actions=[
            handle?'<button type="button" data-seat-profile class="hs-seat-action"><i data-lucide="user-round"></i><span>الملف الشخصي</span></button>':'',
            '<button type="button" data-seat-local-mute class="hs-seat-action"><i data-lucide="volume-x"></i><span>'+(localMuted?'إلغاء الكتم لدي':'كتم الصوت لدي')+'</span></button>',
            owner?'<button type="button" data-seat-remote-mute class="hs-seat-action"><i data-lucide="mic-off"></i><span>'+(remoteMuted?'إلغاء كتم المايك':'كتم المايك')+'</span></button><button type="button" data-seat-remove class="hs-seat-action"><i data-lucide="mic"></i><span>إنزال من المايك</span></button><button type="button" data-seat-kick class="hs-seat-action danger"><i data-lucide="user-x"></i><span>طرد من الغرفة</span></button>':''
          ].filter(Boolean).join('');
          const menu=document.createElement('div');menu.className='hs-seat-action-overlay';menu.innerHTML='<div class="hs-seat-action-sheet"><button type="button" class="hs-seat-action-close" aria-label="إغلاق">×</button><div class="hs-seat-action-profile">'+avatar(member,52)+'<b>'+esc(member.displayName||'عضو')+'</b></div><div class="hs-seat-action-grid">'+actions+'</div></div>';sheet.appendChild(menu);menu.querySelector('.hs-seat-action-close').onclick=()=>menu.remove();
            menu.querySelector('[data-seat-profile]')?.addEventListener('click',()=>{menu.remove();if(handle)location.hash='#/u/'+encodeURIComponent(handle);});
            menu.querySelector('[data-seat-local-mute]')?.addEventListener('click',()=>{const muted=!mutedRoomUsers.has(uid);if(muted)mutedRoomUsers.add(uid);else mutedRoomUsers.delete(uid);state.voiceRoom?.setParticipantMuted?.(uid,muted);menu.remove();toast(muted?'تم كتم الصوت على جهازك':'تم إلغاء الكتم');});
            menu.querySelector('[data-seat-remote-mute]')?.addEventListener('click',async e=>{const btn=e.currentTarget;btn.disabled=true;try{const muted=!remotelyMutedUsers.has(uid);await api.moderateRoomParticipant(r.id,uid,muted);await api.setRoomParticipantMuteState(r.id,uid,muted);if(muted)remotelyMutedUsers.add(uid);else remotelyMutedUsers.delete(uid);menu.remove();toast(muted?'تم كتم مايك العضو':'تم إلغاء كتم المايك');await drawMembers();}catch(error){toast(error.message,'error');btn.disabled=false;}});
            menu.querySelector('[data-seat-remove]')?.addEventListener('click',async e=>{const btn=e.currentTarget;btn.disabled=true;try{await api.hostRemoveRoomSeat(r.id,uid);if(state.voiceRoom)await state.voiceRoom.refreshPermissions();menu.remove();await drawMembers();toast('تم إنزال العضو من المايك');}catch(error){toast(error.message,'error');btn.disabled=false;}});
            menu.querySelector('[data-seat-kick]')?.addEventListener('click',async e=>{const btn=e.currentTarget;if(!confirm('سيتم طرد العضو من هذه الغرفة. متابعة؟'))return;btn.disabled=true;try{await api.kickRoomParticipant(r.id,uid);remotelyMutedUsers.delete(uid);menu.remove();await drawMembers();toast('تم طرد العضو من الغرفة');}catch(error){toast(error.message,'error');btn.disabled=false;}});
          return;
        }
        if(b.dataset.own!=='true'&&b.dataset.userHandle){location.hash='#/u/'+encodeURIComponent(b.dataset.userHandle);return;}
        const leaving=b.dataset.own==='true';
        try{
          b.disabled=true;
          if(leaving) await api.leaveRoomSeat(r.id);
          else await api.requestRoomSeat(r.id,Number(b.dataset.seat));

          // The LiveKit controller refreshes its token from room_seats realtime.
          // Ask it to sync immediately too, so the UI never waits for a network event.
          if(state.voiceRoom){
            await state.voiceRoom.refreshPermissions();
            if(leaving) await stopHostSessionTracking();
            else await ensureHostSessionTracking();
          }else if(!leaving) await voiceStart.onclick();

          await drawMembers();
          toast(leaving?'غادرتِ المايك':'تم حجز المقعد');
        }catch(e){
          toast(e.message,'error');
          await drawMembers().catch(()=>{});
        }
      });
      icons_();
    };
    const seatInviteModal=sheet.querySelector('#room-seat-invite-modal');
    let activeSeatInvitation=null;
    const hideSeatInvite=()=>{activeSeatInvitation=null;seatInviteModal?.classList.add('hidden');};
    const answerSeatInvite=async(accept)=>{
      if(!activeSeatInvitation)return;
      const invite=activeSeatInvitation;
      const acceptButton=sheet.querySelector('#room-seat-invite-accept'),declineButton=sheet.querySelector('#room-seat-invite-decline');
      acceptButton.disabled=true;declineButton.disabled=true;
      try{
        const result=await api.respondRoomSeatInvitation(invite.id,accept);
        hideSeatInvite();
        if(accept&&result?.status==='accepted'){
          if(state.voiceRoom&&state.activeRoomId===r.id)await state.voiceRoom.refreshPermissions();
          else await voiceStart.onclick();
          await drawMembers();
          toast('تم قبول الدعوة وصعدتِ تلقائياً إلى المايك');
        }else if(!accept){toast('رفضتِ دعوة المايك، وما زلتِ مستمعة');}
        else toast(result?.message||'انتهت صلاحية الدعوة','error');
      }catch(e){toast(e.message,'error');}
      finally{acceptButton.disabled=false;declineButton.disabled=false;}
    };
    sheet.querySelector('#room-seat-invite-accept').onclick=()=>answerSeatInvite(true);
    sheet.querySelector('#room-seat-invite-decline').onclick=()=>answerSeatInvite(false);
    const receiveSeatInvite=invite=>{
      if(!invite)return;
      if(invite.invitee_id===state.profile?.uuid&&invite.status==='pending'){
        if(activeSeatInvitation?.id===invite.id)return;
        activeSeatInvitation=invite;
        sheet.querySelector('#room-seat-invite-message').textContent='المضيفة تدعوك للصعود إلى المايك. هل تقبلين؟';
        seatInviteModal.classList.remove('hidden');icons_();
      }else if(invite.inviter_id===state.profile?.uuid&&invite.status==='accepted'){
        toast('قبل العضو دعوتك وصعد تلقائياً إلى المايك');
      }else if(invite.inviter_id===state.profile?.uuid&&invite.status==='declined'){
        toast('رفض العضو دعوة المايك');
      }
    };
    state.roomSeatInviteChannel=api.subscribeRoomSeatInvitations(r.id,payload=>receiveSeatInvite(payload?.new));
    try{const joinedRoom=await api.joinRoom(r.id);const pendingSeatInvites=await api.pendingRoomSeatInvitations(r.id);pendingSeatInvites.invitations.forEach(receiveSeatInvite);rememberRecentRoom(r);const myMembership=joinedRoom.members?.find(member=>member.userId===state.profile?.uuid);roomJoinedAt=Date.now();state.activeRoomId=r.id;if(state.roomPresenceTimer)clearInterval(state.roomPresenceTimer);state.roomPresenceTimer=window.setInterval(async()=>{try{await api.heartbeatRoomPresence(r.id);}catch(e){console.warn('Room presence heartbeat failed:',e);if(/عضويتك في الغرفة غير موجودة/.test(String(e?.message||''))){closeSheet(true);toast('تم إنهاء اتصال الغرفة على هذا الجهاز لأن الحساب دخل غرفة أخرى أو انتهت عضويته.');}}},20000);const savedRoomBackground=await api.roomBackground(r.id);r.backgroundUrl=savedRoomBackground.imageUrl;applyRoomBackground(savedRoomBackground.imageUrl);await Promise.all([drawMessages(),drawMembers()]);if(state.roomSeatTimer)clearInterval(state.roomSeatTimer);state.roomSeatTimer=window.setInterval(updateRoomSeatTimers,1000);state.roomChannel=api.subscribeRoomMessages(r.id,async payload=>{try{if(payload?.table==='rooms'&&payload.new){r.seatLimit=Math.min(12,Math.max(1,Number(payload.new.seat_limit)||12));r.seatLayout=['grid','one-top','two-top','row'].includes(payload.new.seat_layout)?payload.new.seat_layout:'grid';roomSeatLayout=r.seatLayout;const seatCountLabel=sheet.querySelector('.hs-room-seat-count');if(seatCountLabel)seatCountLabel.textContent=r.seatLimit+' مقاعد';}await Promise.all([drawMessages(),drawMembers()]);if(payload?.table==='room_backgrounds'||payload?.new?.image_url!==undefined){const bg=await api.roomBackground(r.id);r.backgroundUrl=bg.imageUrl;applyRoomBackground(bg.imageUrl);}}catch(e){toast(e.message,'error');}});state.roomEventChannel=api.subscribeRoomEvents(r.id,()=>Promise.all([drawMessages(),drawRoomBomb()]).catch(e=>toast(e.message,'error')));api.publishUserVideoEntrance(r.id).then(result=>{if(result?.published&&result.event_id&&!seenRoomEventIds.has(result.event_id)){seenRoomEventIds.add(result.event_id);enqueueUserVideoEntrance(result.event||{});}}).catch(e=>console.warn('Room video entrance was not published:',e));}
    catch(e){chat.innerHTML=emptyBox('wifi-off','تعذّر فتح الغرفة',e.message);}
    const minimizeRoom=()=>{cleanupPremiumVideoGifts();closeRoomGames();if(state.roomSeatInviteChannel){api.unsubscribeRoomChannel(state.roomSeatInviteChannel);state.roomSeatInviteChannel=null;}state.roomMinimized=true;state.minimizedRoom=r;if(state.roomSeatTimer){clearInterval(state.roomSeatTimer);state.roomSeatTimer=null;}$('#sheet-root').innerHTML='';renderRoomMiniBubble();toast('تم الاحتفاظ بالغرفة؛ الصوت مستمر ويمكنك العودة من الفقاعة.');};
    const exitRoom=async(button)=>{
      if(button)button.disabled=true;
      try{
        cleanupPremiumVideoGifts();
        if(state.voiceRoom){const voice=state.voiceRoom;state.voiceRoom=null;await voice.leave().catch(e=>console.warn('Could not stop room audio cleanly:',e));}
        if(state.roomPresenceTimer){clearInterval(state.roomPresenceTimer);state.roomPresenceTimer=null;}if(state.hostSessionTimer){clearInterval(state.hostSessionTimer);state.hostSessionTimer=null;}
        if(state.hostSessionId){const sessionId=state.hostSessionId;state.hostSessionId=null;await api.hostEndSession(sessionId).catch(e=>console.warn('Could not close host session',e));}
        if(state.roomChannel){await api.unsubscribeRoomChannel(state.roomChannel);state.roomChannel=null;}
        if(state.roomEventChannel){await api.unsubscribeRoomChannel(state.roomEventChannel);state.roomEventChannel=null;}
        if(state.roomBombTimer){clearInterval(state.roomBombTimer);state.roomBombTimer=null;}
        if(state.roomSeatTimer){clearInterval(state.roomSeatTimer);state.roomSeatTimer=null;}
        if(state.activeRoomId===r.id)state.activeRoomId=null;
        state.roomMinimized=false;state.minimizedRoom=null;$('#room-mini-root').innerHTML='';
        await api.leaveRoom(r.id);
        $('#sheet-root').innerHTML='';
        toast('غادرتِ الغرفة.');
      }catch(e){toast(e.message,'error');if(button)button.disabled=false;}
    };
    const showRoomExitChoice=()=>{
      let choice=sheet.querySelector('#room-exit-choice');
      if(!choice){
        sheet.insertAdjacentHTML('beforeend',`<div id="room-exit-choice" class="hs-room-exit-choice" role="dialog" aria-modal="true" aria-labelledby="room-exit-choice-title"><div class="hs-room-exit-card"><span class="hs-room-exit-mark"><i data-lucide="log-out"></i></span><h3 id="room-exit-choice-title">ماذا تريدين أن تفعلي؟</h3><p>يمكنك الاحتفاظ بالغرفة ومتابعة الصوت، أو الخروج منها نهائياً.</p><button type="button" id="room-choice-keep" class="hs-room-choice-keep"><i data-lucide="minimize-2"></i><span><b>الاحتفاظ بالغرفة</b><small>تصغير إلى فقاعة مع استمرار الصوت</small></span></button><button type="button" id="room-choice-exit" class="hs-room-choice-exit"><i data-lucide="log-out"></i><span><b>خروج</b><small>مغادرة الغرفة وإيقاف الصوت</small></span></button><button type="button" id="room-choice-cancel" class="hs-room-choice-cancel">إلغاء</button></div></div>`);
        choice=sheet.querySelector('#room-exit-choice');
        choice.querySelector('#room-choice-keep').onclick=minimizeRoom;
        choice.querySelector('#room-choice-exit').onclick=e=>exitRoom(e.currentTarget);
        choice.querySelector('#room-choice-cancel').onclick=()=>choice.classList.remove('is-visible');
        icons_();
      }
      choice.classList.add('is-visible');
    };
    sheet.querySelector('#room-private-messages')?.addEventListener('click',()=>{minimizeRoom();location.hash='#/inbox';});
    sheet.querySelector('#room-open-games-page')?.addEventListener('click',()=>{minimizeRoom();location.hash='#/games';});
    sheet.querySelector('#room-minimize').onclick=minimizeRoom;
    sheet.querySelector('#room-exit').onclick=showRoomExitChoice;
    sheet.querySelector('#room-close-prompt')?.addEventListener('click',showRoomExitChoice);
    const roomBackdrop=$('#sheet-root .sheet-backdrop');
    if(roomBackdrop)roomBackdrop.onclick=e=>{e.preventDefault();e.stopPropagation();showRoomExitChoice();};
    form.onsubmit=async e=>{e.preventDefault();const input=form.elements.message,button=form.querySelector('button'),value=input.value.trim();if(!value)return;button.disabled=true;try{await api.sendRoomMessage(r.id,value);input.value='';await drawMessages();}catch(err){toast(err.message,'error');}finally{button.disabled=false;input.focus();}};
    const emojiPanel=sheet.querySelector('#room-emoji-panel');
    const emojiSet=ROOM_EMOJI_ASSETS.map(item=>item.id);
    let emojiPage=0;
    const emojiGrid=sheet.querySelector('#room-emoji-grid'),emojiPagination=sheet.querySelector('#room-emoji-pagination');
    const drawEmojiPage=()=>{
      const pages=Math.ceil(emojiSet.length/20),start=emojiPage*20;
      emojiGrid.innerHTML=emojiSet.slice(start,start+20).map(id=>'<button type="button" data-room-emoji="'+id+'" aria-label="إرسال التفاعل">'+roomEmojiMarkup(id)+'</button>').join('');
      emojiPagination.innerHTML=Array.from({length:pages},(_,i)=>'<button type="button" data-emoji-page="'+i+'" class="'+(i===emojiPage?'active':'')+'" aria-label="صفحة '+(i+1)+'"></button>').join('');
      emojiPagination.querySelectorAll('[data-emoji-page]').forEach(b=>b.onclick=()=>{emojiPage=Number(b.dataset.emojiPage);drawEmojiPage();});
      emojiGrid.querySelectorAll('[data-room-emoji]').forEach(b=>b.onclick=async()=>{b.disabled=true;try{await api.sendRoomEmoji(r.id,b.dataset.roomEmoji);toast('تم إرسال التفاعل');}catch(e){if(/مقاعد المايك/.test(e.message||'')){try{await api.sendRoomMessage(r.id,b.dataset.roomEmoji);toast('تم إرسال الإيموجي في الدردشة');}catch(fallbackError){toast(fallbackError.message,'error');return;}}else{toast(e.message,'error');return;}}finally{b.disabled=false;}emojiPanel.classList.add('hidden');sheet.querySelector('#room-emoji-backdrop').classList.add('hidden');await drawMessages();});
    };
    drawEmojiPage();
    let emojiTouchStartX=0;emojiGrid.addEventListener('touchstart',e=>{emojiTouchStartX=e.changedTouches[0].clientX;},{passive:true});emojiGrid.addEventListener('touchend',e=>{const delta=e.changedTouches[0].clientX-emojiTouchStartX;if(Math.abs(delta)>45){emojiPage=Math.max(0,Math.min(Math.ceil(emojiSet.length/20)-1,emojiPage+(delta<0?1:-1)));drawEmojiPage();}},{passive:true});
    sheet.querySelector('#room-emoji-toggle')?.addEventListener('click',()=>{const opening=emojiPanel.classList.contains('hidden');if(opening){sheet.querySelector('#room-gift-panel').classList.add('hidden');sheet.querySelector('#room-gift-backdrop').classList.add('hidden');sheet.querySelector('#room-game-center').classList.add('hidden');sheet.querySelector('#room-game-backdrop').classList.add('hidden');}emojiPanel.classList.toggle('hidden',!opening);sheet.querySelector('#room-emoji-backdrop').classList.toggle('hidden',!opening);});
    const gamePanel=sheet.querySelector('#room-game-center'),gameBackdrop=sheet.querySelector('#room-game-backdrop'),gameGrid=sheet.querySelector('#room-games-grid'),gameStage=sheet.querySelector('#room-game-stage');
    let roomGameChannel=null,roomGameSessionId=null,roomGameRendering=false,roomGameRefreshQueued=false;
    const closeRoomGames=()=>{if(state.roomGameTimer){clearInterval(state.roomGameTimer);state.roomGameTimer=null;}gamePanel.classList.add('hidden');gameBackdrop.classList.add('hidden');gameGrid.classList.remove('hidden');gameStage.classList.add('hidden');if(roomGameChannel){api.unsubscribeRoomChannel(roomGameChannel).catch(()=>{});roomGameChannel=null;}roomGameSessionId=null;};
    sheet.querySelector('#room-game-page-link').onclick=()=>{closeRoomGames();minimizeRoom();location.hash='#/games';};
    sheet.querySelector('#room-game-close').onclick=closeRoomGames;gameBackdrop.onclick=closeRoomGames;
    sheet.querySelector('#room-game-balance-refresh').onclick=async()=>{try{state.wallet=(await api.wallet()).wallet;sheet.querySelector('#room-game-balance').textContent=num(state.wallet?.balance);}catch(e){toast(e.message,'error');}};
    const showRoomGameSession=async(sessionId)=>{
      if(roomGameRendering){roomGameRefreshQueued=true;return;}roomGameRendering=true;
      try{
        const data=await api.roomGameState(sessionId);
        if(state.roomGameTimer){clearInterval(state.roomGameTimer);state.roomGameTimer=null;}
        const game=(roomGameGames||[]).find(x=>x.id===data.game_id),isHost=data.host_id===state.profile?.id,joined=(data.players||[]).some(x=>x.user_id===state.profile?.id),question=data.question;
        const serverNowMs=Date.parse(data.server_now)||Date.now(),questionStartedMs=Date.parse(data.question_started_at);
        const remainingSeconds=Number.isFinite(questionStartedMs)?Math.max(0,Math.ceil((30000-Math.max(0,serverNowMs-questionStartedMs))/1000)):0;
        gameGrid.classList.add('hidden');gameStage.classList.remove('hidden');
        const players=(data.players||[]).map((p,i)=>'<div class="hs-room-game-player"><span>'+(i+1)+'. '+esc(p.display_name||'عضو')+'</span><b>'+num(p.score)+' نقطة</b></div>').join('');
        let body='';
        if(data.status==='lobby'){
          body='<p class="text-sm text-center mb-3">بانتظار اللاعبين للانضمام</p><div class="hs-room-game-players">'+(players||'<p>لا يوجد لاعبون بعد</p>')+'</div>';
          if(!joined)body+='<button type="button" id="room-game-join" class="btn-gold w-full mt-3">انضم إلى الجولة</button>';
          if(isHost)body+='<button type="button" id="room-game-start" class="btn-gold w-full mt-3" '+((data.players||[]).length<2?'disabled':'')+'>ابدأ الجولة ('+num((data.players||[]).length)+'/2 على الأقل)</button><button type="button" id="room-game-cancel" class="btn-ghost w-full mt-2">إلغاء الجولة</button>';
        }else if(data.status==='active'&&question){
          const myAnswer=data.my_answer;
          body='<div class="hs-room-game-progress"><b>'+esc(game?.name||'تحدي الغرفة')+'</b><span>'+num(data.current_question_index+1)+' / '+num(data.question_count)+'</span></div><div class="hs-room-game-track"><i style="width:'+(((data.current_question_index+1)/data.question_count)*100)+'%"></i></div><div id="room-game-countdown" class="text-center text-sm text-amber-300 my-2" aria-live="polite">الوقت المتبقي: '+num(remainingSeconds)+' ث</div><h4>'+esc(question.question||'')+'</h4><div class="hs-room-game-options">'+(myAnswer?'<p class="text-sm text-center">'+(myAnswer.is_correct?'إجابة صحيحة! ✨':'تم تسجيل إجابتك، حظاً أوفر في السؤال التالي.')+'</p>':(question.options||[]).map((o,i)=>'<button type="button" data-group-answer="'+i+'">'+esc(o)+'</button>').join(''))+'</div><div class="hs-room-game-players mt-4">'+players+'</div>';
          if(isHost)body+='<button type="button" id="room-game-next" class="btn-gold w-full mt-3">'+(data.current_question_index+1>=data.question_count?'إنهاء الجولة':'السؤال التالي')+'</button><button type="button" id="room-game-cancel" class="btn-ghost w-full mt-2">إنهاء وإلغاء الجولة</button>';
          else if(myAnswer)body+='<p class="text-xs text-center mt-3 opacity-70">بانتظار المضيف للانتقال إلى السؤال التالي</p>';
        }else{
          body='<div class="hs-room-game-result"><div>'+(data.status==='cancelled'?'↩️':'🏆')+'</div><h4>'+(data.status==='cancelled'?'تم إلغاء الجولة':'انتهت الجولة!')+'</h4><div class="hs-room-game-players">'+players+'</div><p class="text-xs mt-3">'+(data.status==='cancelled'?'لم تُحتسب مكافآت أو عملات لهذه الجولة.':'تم حفظ نتائج هذه الجولة داخل الغرفة.')+'</p></div>';
        }
        gameStage.innerHTML='<div class="flex items-center justify-between mb-3"><span class="text-xs text-gold-300">'+esc(game?.name||'تحدي جماعي')+'</span><span class="text-xs opacity-60">'+(data.status==='lobby'?'ردهة الانتظار':data.status==='active'?'جولة مباشرة':'مكتملة')+'</span></div>'+body;
        if(data.status==='active'&&question){
          const deadline=questionStartedMs+30000-(serverNowMs-Date.now());
          const updateGameCountdown=()=>{
            const left=Math.max(0,Math.ceil((deadline-Date.now())/1000));
            const timer=sheet.querySelector('#room-game-countdown');
            if(timer)timer.textContent=left>0?'الوقت المتبقي: '+num(left)+' ث':'انتهى وقت الإجابة';
            if(left===0){
              if(state.roomGameTimer){clearInterval(state.roomGameTimer);state.roomGameTimer=null;}
              gameStage.querySelectorAll('[data-group-answer]').forEach(button=>button.disabled=true);
            }
          };
          updateGameCountdown();
          if(remainingSeconds>0)state.roomGameTimer=window.setInterval(updateGameCountdown,250);
        }
        sheet.querySelector('#room-game-join')?.addEventListener('click',async e=>{e.currentTarget.disabled=true;try{await api.joinRoomGameSession(sessionId);await showRoomGameSession(sessionId);}catch(err){toast(err.message,'error');e.currentTarget.disabled=false;}});
        sheet.querySelector('#room-game-start')?.addEventListener('click',async e=>{e.currentTarget.disabled=true;try{await api.startRoomGameSession(sessionId);await showRoomGameSession(sessionId);}catch(err){toast(err.message,'error');e.currentTarget.disabled=false;}});
        sheet.querySelectorAll('[data-group-answer]').forEach(button=>button.onclick=async()=>{button.disabled=true;try{const result=await api.answerRoomGameSession(sessionId,Number(button.dataset.groupAnswer));toast(result.is_correct?'إجابة صحيحة!':'تم تسجيل الإجابة.');await showRoomGameSession(sessionId);}catch(err){toast(err.message,'error');button.disabled=false;}});
        sheet.querySelector('#room-game-next')?.addEventListener('click',async e=>{e.currentTarget.disabled=true;try{await api.nextRoomGameQuestion(sessionId);await showRoomGameSession(sessionId);}catch(err){toast(err.message,'error');e.currentTarget.disabled=false;}});
        sheet.querySelector('#room-game-cancel')?.addEventListener('click',async e=>{e.currentTarget.disabled=true;try{await api.cancelRoomGameSession(sessionId);await showRoomGameSession(sessionId);}catch(err){toast(err.message,'error');e.currentTarget.disabled=false;}});
        if(roomGameChannel&&roomGameSessionId!==sessionId){await api.unsubscribeRoomChannel(roomGameChannel);roomGameChannel=null;}
        roomGameSessionId=sessionId;
        if(!roomGameChannel){roomGameChannel=api.subscribeRoomGame(sessionId,()=>showRoomGameSession(sessionId).catch(err=>toast(err.message,'error')));}
      }catch(e){toast(e.message,'error');}
      finally{roomGameRendering=false;if(roomGameRefreshQueued&&roomGameSessionId){roomGameRefreshQueued=false;Promise.resolve().then(()=>showRoomGameSession(roomGameSessionId));}}
    };
    let roomGameGames=[];
    const loadRoomGames=async()=>{
      gameGrid.innerHTML='<p class="text-xs opacity-70">جارٍ تحميل الألعاب...</p>';
      try{
        const result=await Promise.all([api.games(),api.findRoomGameSession(r.id)]);
        roomGameGames=result[0].games||[];
        if(result[1]){await showRoomGameSession(result[1].id);return;}
        gameStage.classList.add('hidden');gameGrid.classList.remove('hidden');
        gameGrid.innerHTML=roomGameGames.length?roomGameGames.map(g=>'<article class="hs-room-game-card"><span>'+esc(g.icon||'🎮')+'</span><b>'+esc(g.name)+'</b><small>'+esc(g.description||'لعبة من مجتمع همسات')+'</small><small class="hs-game-mode">تحدي جماعي مباشر · بلا خصم من المحفظة</small>'+(r.ownerUuid===state.profile?.uuid?'<button type="button" data-room-create="'+esc(g.id)+'">إنشاء جولة جماعية</button>':'<small>بانتظار مضيف الغرفة لإنشاء جولة</small>')+'</article>').join(''):'<p class="text-xs opacity-70">لا توجد ألعاب منشورة بعد.</p>';
        gameGrid.querySelectorAll('[data-room-create]').forEach(b=>b.onclick=async()=>{b.disabled=true;try{const id=await api.createRoomGameSession(r.id,b.dataset.roomCreate);await showRoomGameSession(id);}catch(e){toast(e.message,'error');b.disabled=false;}});
      }catch(e){gameGrid.innerHTML='<p class="text-xs text-rose-300">'+esc(e.message)+'</p>';}
    };
    sheet.querySelector('#room-game-center-toggle').onclick=()=>{emojiPanel.classList.add('hidden');sheet.querySelector('#room-emoji-backdrop').classList.add('hidden');giftPanel.classList.add('hidden');sheet.querySelector('#room-gift-backdrop').classList.add('hidden');gamePanel.classList.remove('hidden');gameBackdrop.classList.remove('hidden');sheet.querySelector('#room-game-balance').textContent=num(state.wallet?.balance);loadRoomGames();};
    const bombPanel=sheet.querySelector('#room-bomb-panel'),bombBackdrop=sheet.querySelector('#room-bomb-backdrop');
    let roomBombEndsAt=null,bombExpiryHandled=false;
    const updateRoomBombCountdown=()=>{const el=sheet.querySelector('#room-bomb-countdown');if(!el)return;if(!roomBombEndsAt){el.textContent='بانتظار أول هدية';return;}const left=Math.max(0,roomBombEndsAt-Date.now());if(!left){el.textContent='انتهى الوقت · إعادة ضبط القنبلة';if(!bombExpiryHandled){bombExpiryHandled=true;drawRoomBomb();}return;}const total=Math.floor(left/1000),hours=Math.floor(total/3600),minutes=Math.floor((total%3600)/60),seconds=total%60;el.textContent='متبقي '+hours+'س '+minutes+'د '+seconds+'ث';};
    const drawRoomBomb=async()=>{
      try{
        const data=await api.roomBombState(r.id),bomb=data.bomb||{level:1,progress:0},level=Number(bomb.level||1),config=(data.levels||[]).find(x=>Number(x.level)===level),threshold=Number(config?.threshold||5000),progress=Number(bomb.progress||0),percent=Math.min(100,Math.floor(progress/threshold*100));
        roomBombEndsAt=bomb.ends_at?new Date(bomb.ends_at).getTime():null;bombExpiryHandled=false;
        sheet.querySelector('#room-bomb-level').textContent='LV.'+level;sheet.querySelector('#room-bomb-percent').textContent=percent+'%';sheet.querySelector('#room-bomb-bar').style.width=percent+'%';sheet.querySelector('#room-bomb-floating').dataset.level=String(level);sheet.querySelector('#room-bomb-floating').style.setProperty('--bomb-level',String(level));
        sheet.querySelector('#room-bomb-panel-level').textContent='LV.'+level;sheet.querySelector('#room-bomb-panel-percent').textContent=percent+'%';sheet.querySelector('#room-bomb-panel-bar').style.width=percent+'%';
        sheet.querySelector('#room-bomb-levels').innerHTML=(data.levels||[]).map(x=>'<span class="'+(Number(x.level)<level?'done':Number(x.level)===level?'current':'')+'">LV.'+num(x.level)+'</span>').join('');
        sheet.querySelector('#room-bomb-top3').innerHTML=(data.contributors||[]).length?data.contributors.map((x,i)=>'<div class="hs-room-bomb-contributor"><b>'+(i+1)+'</b><span>'+(esc(x.profile?.displayName||'عضو'))+'</span><strong>'+num(x.points)+'</strong></div>').join(''):'<p>لا توجد مساهمات بعد.</p>';
        updateRoomBombCountdown();
      }catch(error){console.warn('Room bomb is waiting for its database migration:',error.message);}
    };
    const closeRoomBomb=()=>{bombPanel.classList.add('hidden');bombBackdrop.classList.add('hidden');};
    sheet.querySelector('#room-bomb-floating').onclick=()=>{bombPanel.classList.remove('hidden');bombBackdrop.classList.remove('hidden');drawRoomBomb();};
    sheet.querySelector('#room-bomb-close').onclick=closeRoomBomb;bombBackdrop.onclick=closeRoomBomb;
    sheet.querySelector('#room-settings-shortcut').onclick=()=>{const settingsTile=sheet.querySelector('#room-owner-menu [data-owner-action="settings"]');if(settingsTile){settingsTile.click();return;}toast('إعدادات الغرفة وإدارة الأعضاء متاحة للمضيفة فقط');};
    state.roomBombTimer=window.setInterval(updateRoomBombCountdown,1000);

    sheet.querySelector('#room-emoji-close')?.addEventListener('click',()=>{emojiPanel.classList.add('hidden');sheet.querySelector('#room-emoji-backdrop').classList.add('hidden');});sheet.querySelector('#room-emoji-backdrop')?.addEventListener('click',()=>{emojiPanel.classList.add('hidden');sheet.querySelector('#room-emoji-backdrop').classList.add('hidden');});
    const giftPanel=sheet.querySelector('#room-gift-panel'),giftForm=sheet.querySelector('#room-gift-form'),giftGrid=sheet.querySelector('#room-gift-grid'),giftSubmit=giftForm.querySelector('[type="submit"]'),giftBalanceLabel=sheet.querySelector('#room-gift-balance');
    const giftSoundToggle=sheet.querySelector('#room-gift-sound-toggle');
    const syncGiftSoundToggle=()=>{if(!giftSoundToggle)return;giftSoundToggle.innerHTML='<i data-lucide="'+(giftEffectsMuted?'volume-x':'volume-2')+'"></i>';giftSoundToggle.setAttribute('aria-label',giftEffectsMuted?'تشغيل مؤثرات الهدايا':'كتم مؤثرات الهدايا');giftSoundToggle.title=giftEffectsMuted?'تشغيل مؤثرات الهدايا':'كتم مؤثرات الهدايا';giftSoundToggle.setAttribute('aria-pressed',String(giftEffectsMuted));icons_();};
    if(giftSoundToggle){syncGiftSoundToggle();giftSoundToggle.onclick=()=>{setGiftEffectsMuted(!giftEffectsMuted);syncGiftSoundToggle();toast(giftEffectsMuted?'تم كتم مؤثرات الهدايا فقط':'تم تشغيل مؤثرات الهدايا');};}
    let selectedGiftCategory='app',roomGiftRequestId=null;
    let roomGiftComboTimer=null,roomGiftComboRoot=null;
    const stopRoomGiftCombo=()=>{
      if(roomGiftComboTimer){clearTimeout(roomGiftComboTimer);roomGiftComboTimer=null;}
      roomGiftComboRoot?.remove();roomGiftComboRoot=null;
    };
    const launchRoomGiftProjectile=(gift,recipientId,button)=>{
      const source=button.getBoundingClientRect();
      const start={x:source.left+source.width*.88,y:source.top+source.height*.13};
      const seat=recipientId&&recipientId!=='__all__'
        ? [...sheet.querySelectorAll('#room-seats .hs-room-seat[data-user-id]')].find(el=>el.dataset.userId===String(recipientId))
        : null;
      const targetRect=seat?.getBoundingClientRect();
      const target=targetRect
        ? {x:targetRect.left+targetRect.width*.5,y:targetRect.top+targetRect.height*.45}
        : {x:start.x+(Math.random()-.5)*100,y:Math.max(36,start.y- Math.min(window.innerHeight*.55,300))};
      const imageUrl=safeGiftAssetUrl(gift?.image_url||gift?.imageUrl||gift?.image);
      const projectile=document.createElement('div');
      projectile.className='hs-gift-cannon-projectile';
      projectile.innerHTML=imageUrl
        ? '<img src="'+esc(imageUrl)+'" alt="" aria-hidden="true">'
        : '<span>'+esc(gift?.icon||'🎁')+'</span>';
      projectile.style.left=start.x+'px';projectile.style.top=start.y+'px';
      document.body.appendChild(projectile);
      const dx=target.x-start.x,dy=target.y-start.y;
      const control={x:start.x+dx*.5+(Math.random()-.5)*85,y:Math.min(start.y,target.y)-Math.min(190,Math.max(95,Math.abs(dy)*.38))};
      const began=performance.now(),duration=1180;
      const frame=now=>{
        const t=Math.min(1,(now-began)/duration),ease=1-Math.pow(1-t,2.35),inv=1-ease;
        const x=inv*inv*start.x+2*inv*ease*control.x+ease*ease*target.x;
        const y=inv*inv*start.y+2*inv*ease*control.y+ease*ease*target.y;
        projectile.style.transform='translate(-50%,-50%) scale('+(0.72+ease*.72)+') rotate('+(ease*28-14)+'deg)';
        projectile.style.left=x+'px';projectile.style.top=y+'px';
        projectile.style.opacity=String(t>.9?Math.max(.25,(1-t)/.1):1);
        if(t<1)requestAnimationFrame(frame);
        else{
          projectile.remove();
          showGiftImpact(gift,target.x,target.y);
        }
      };
      requestAnimationFrame(frame);
      if(seat){seat.classList.remove('hs-gift-cannon-target');void seat.offsetWidth;seat.classList.add('hs-gift-cannon-target');window.setTimeout(()=>seat.classList.remove('hs-gift-cannon-target'),2200);}
    };
    const showGiftImpact=(gift,x,y)=>{
      const imageUrl=safeGiftAssetUrl(gift?.image_url||gift?.imageUrl||gift?.image);
      const impact=document.createElement('div');
      impact.className='hs-gift-impact-showcase';
      impact.innerHTML='<div class="hs-gift-impact-rays"></div><div class="hs-gift-impact-art">'+(imageUrl?'<img src="'+esc(imageUrl)+'" alt="">':'<span>'+esc(gift?.icon||'🎁')+'</span>')+'</div><div class="hs-gift-impact-sparkles">✦　✧　✦</div>';
      impact.style.left=Math.max(12,Math.min(window.innerWidth-12,x))+'px';
      impact.style.top=Math.max(80,Math.min(window.innerHeight-120,y))+'px';
      document.body.appendChild(impact);
      window.setTimeout(()=>{impact.classList.add('is-leaving');window.setTimeout(()=>impact.remove(),850);},3900);
    };
    const startRoomGiftCombo=(gift,recipientId,recipientName)=>{
      if(roomGiftComboTimer){clearTimeout(roomGiftComboTimer);roomGiftComboTimer=null;}
      let root=roomGiftComboRoot;
      if(!root||!root.isConnected){
        root=document.createElement('div');
        root.className='hs-room-gift-combo hs-cannon-shot';
        root.setAttribute('aria-hidden','true');
        root.innerHTML='<button type="button" class="hs-cannon-stop" aria-label="إيقاف المدفع">إيقاف ✕</button><div class="hs-cannon-display"><img class="hs-cannon-art" src="/assets/gifts/hamsat-royal-cannon.png" alt=""><span class="hs-cannon-flash"></span><span class="hs-cannon-muzzle-point" style="position:absolute;left:79%;top:29%;width:9px;height:9px"></span></div>';
        document.body.appendChild(root);roomGiftComboRoot=root;
      }
      root.classList.remove('is-fading','is-firing');void root.offsetWidth;
      root.classList.add('is-firing','is-spinning');
      root.querySelector('.hs-cannon-stop').onclick=stopRoomGiftCombo;
      const muzzle=root.querySelector('.hs-cannon-muzzle-point');
      launchRoomGiftProjectile(gift,recipientId,muzzle);
      try{navigator.vibrate?.(22);}catch{}
      roomGiftComboTimer=null;
    };

    giftForm.elements.quantity.addEventListener('change',()=>{roomGiftRequestId=null;refreshGiftEstimate();});giftForm.elements.recipient.addEventListener('change',()=>{roomGiftRequestId=null;refreshGiftEstimate();});
    giftGrid.addEventListener('click',event=>{if(event.target.closest('[data-gift]'))roomGiftRequestId=null;});
    let roomGiftMembers=[];
    const getRoomGiftPickerItems=()=>giftCatalogForDisplay(state.gifts);
    const refreshGiftEstimate=()=>{const gift=getRoomGiftPickerItems().find(item=>String(item.id)===String(giftForm.elements.gift.value));const recipient=giftForm.elements.recipient.value;giftSubmit.classList.toggle('is-ready',Boolean(gift&&recipient));if(giftBalanceLabel)giftBalanceLabel.innerHTML='<i data-lucide="wallet"></i><b>'+num(state.wallet?.balance||0)+'</b>';if(!gift){giftSubmit.disabled=true;icons_();return;}const qty=Number(giftForm.elements.quantity.value||1),count=recipient==='__all__'?Number(sheet.querySelectorAll('#room-gift-recipient-grid [data-gift-recipient][data-gift-seated="true"]:not([data-gift-self="true"])').length):1,total=Number(gift.price||0)*qty*count,balance=Number(state.wallet?.balance||0);giftSubmit.disabled=!recipient||(!gift.previewOnly&&total>balance);giftSubmit.querySelector('span').textContent=gift.previewOnly?'تجربة':'إرسال';icons_();};
    const drawRoomGiftGrid=()=>{
      if(selectedGiftCategory==='premium'){
        const premium=getRoomGiftPickerItems().filter(g=>premiumVideoGiftIds.has(String(g.id||'')));
        giftGrid.innerHTML=premium.map(g=>'<button type="button" class="hs-gift-choice hs-gift-choice-video '+(String(g.id)===String(giftForm.elements.gift.value)?'selected':'')+'" data-gift="'+esc(g.id)+'" aria-pressed="'+(String(g.id)===String(giftForm.elements.gift.value))+'"><span class="hs-gift-choice-art"><video src="'+esc(safeGiftAssetUrl(g.animation_url||g.animationUrl)||'')+'" muted playsinline preload="metadata"></video><i class="hs-gift-video-mark">▶</i></span><b class="hs-gift-choice-name">'+esc(g.name)+'</b><small class="hs-gift-choice-price">'+(g.previewOnly?'0 Coins':num(g.price)+' Coins')+'</small></button>').join('')||'<p class="text-xs opacity-70">لا توجد هدايا فخمة متاحة حالياً</p>';
        icons_();return;
      }
      if(selectedGiftCategory==='custom'){
        giftGrid.innerHTML='<div class="hs-gift-custom-placeholder hs-gift-custom-placeholder-room"><div class="hs-gift-custom-mark">✦</div><b>هدايا مخصصة</b><p>سنضيف هنا هداياك الخاصة لاحقًا.</p></div>';icons_();return;
      }
      const filtered=getRoomGiftPickerItems().filter(g=>selectedGiftCategory==='app'?String(g.id||'').startsWith('fixed_'):String(g.id||'').startsWith('lucky_'));
      giftGrid.innerHTML=filtered.map(g=>'<button type="button" class="hs-gift-choice '+(String(g.id)===String(giftForm.elements.gift.value)?'selected':'')+'" data-gift="'+esc(g.id)+'" aria-pressed="'+(String(g.id)===String(giftForm.elements.gift.value))+'"><span class="hs-gift-choice-art">'+(g.image_url||g.imageUrl||g.image?'<img src="'+esc(g.image_url||g.imageUrl||g.image)+'" alt="'+esc(g.name)+'" loading="eager" decoding="async" fetchpriority="high">':'<span class="hs-gift-sprite hs-gift-sprite-'+esc(g.id)+'" aria-hidden="true"></span>')+'</span><small class="hs-gift-choice-price">'+num(g.price)+'</small></button>').join('')||'<p class="text-xs opacity-70">لا توجد هدايا في هذا التصنيف حالياً</p>';
      giftGrid.querySelectorAll('[data-gift]').forEach(b=>b.setAttribute('aria-pressed',String(String(b.dataset.gift)===String(giftForm.elements.gift.value))));
      icons_();
    };
    sheet.querySelectorAll('#room-gift-categories [data-gift-category]').forEach(button=>button.onclick=()=>{selectedGiftCategory=button.dataset.giftCategory;giftForm.elements.gift.value='';roomGiftRequestId=null;sheet.querySelectorAll('#room-gift-categories [data-gift-category]').forEach(x=>x.classList.toggle('active',x===button));drawRoomGiftGrid();refreshGiftEstimate();});
    giftGrid.addEventListener('click',event=>{const button=event.target.closest('.hs-gift-choice[data-gift]');if(!button)return;const chosen=getRoomGiftPickerItems().find(g=>String(g.id)===String(button.dataset.gift));if(!chosen){toast('تعذّر العثور على بيانات الهدية. أعيدي فتح نافذة الهدايا.','error');return;}giftForm.elements.gift.value=String(chosen.id);giftGrid.querySelectorAll('.hs-gift-choice').forEach(item=>{const active=item===button;item.classList.toggle('selected',active);item.setAttribute('aria-pressed',String(active));});roomGiftRequestId=null;refreshGiftEstimate();});
     const quickGift=sheet.querySelector('#room-send-gift-quick');if(quickGift)quickGift.onclick=()=>sheet.querySelector('#room-send-gift')?.click();
    sheet.querySelector('#room-send-gift').onclick=async()=>{
      unlockGiftEffectAudio();
      try{
        const [{members},{seats},giftData,walletData]=await Promise.all([api.roomMembers(r.id),api.roomSeats(r.id),state.gifts?Promise.resolve({gifts:state.gifts}):api.gifts(),api.wallet()]);
        roomGiftMembers=members||[];
        state.gifts=giftData.gifts;state.wallet=walletData.wallet;if(giftBalanceLabel)giftBalanceLabel.textContent='رصيدك الحالي: '+num(state.wallet.balance)+' عملة';
        const seatedIds=new Set(seats.map(x=>x.user_id));
        const seatNumbers=Object.fromEntries(seats.map(x=>[x.user_id,x.seat_no]));
        // Merge room presence with occupied seats: the room owner/seat profile can be
        // missing from room_members briefly, but must still be selectable as a recipient.
        const recipientProfiles=new Map((members||[]).map(m=>[String(m.userId),m]));
        (seats||[]).forEach(seat=>{if(seat.member?.uuid)recipientProfiles.set(String(seat.user_id),{...seat.member,userId:seat.user_id});});
        // Always include the signed-in user so they can test a gift on their own account.
        if(state.profile?.uuid)recipientProfiles.set(String(state.profile.uuid),{...state.profile,userId:state.profile.uuid,isSelf:true});
        const recipientMembers=[...recipientProfiles.values()];
        roomGiftMembers=recipientMembers;
        const recipientGrid=sheet.querySelector('#room-gift-recipient-grid');
        const renderRoomGiftRecipients=()=>{
          const selfId=String(state.profile?.uuid||'');
          const roomRecipients=recipientMembers;
          giftForm.elements.recipient.value='';
          recipientGrid.innerHTML=roomRecipients.length?roomRecipients.map(m=>{
            const isSelf=String(m.userId)===selfId;
            const seatNo=seatNumbers[m.userId];
            const seated=seatedIds.has(String(m.userId));
            const label=isSelf?'أنا (تجربة)':(String(m.userId)===String(r.ownerUuid)?'صاحب الغرفة':'');
            return '<button type="button" class="hs-gift-recipient '+(seated?'is-seated':'is-online')+(isSelf?' is-self':'')+'" data-gift-recipient="'+esc(m.userId)+'" data-gift-self="'+(isSelf?'true':'false')+'" data-gift-seated="'+(seated?'true':'false')+'" title="'+esc(m.displayName)+(label?' · '+label:'')+'" aria-label="اختيار '+esc(m.displayName)+(label?' · '+label:'')+'">'+avatar(m,48)+(isSelf?'<span class="hs-gift-self-badge">أنتِ</span>':seatNo!=null?'<span class="hs-gift-mic-badge">'+esc(seatNo)+'</span>':'<span class="hs-gift-online-dot" aria-label="متصل"></span>')+'</button>';
          }).join(''):'';
          const allButton=sheet.querySelector('#room-gift-select-all');
          allButton.classList.remove('active');allButton.setAttribute('aria-pressed','false');
          recipientGrid.querySelectorAll('[data-gift-recipient]').forEach(button=>button.onclick=()=>{
            giftForm.elements.recipient.value=button.dataset.giftRecipient;
            recipientGrid.querySelectorAll('.hs-gift-recipient').forEach(item=>item.classList.toggle('selected',item===button));
            allButton.classList.remove('active');allButton.setAttribute('aria-pressed','false');
            roomGiftRequestId=null;refreshGiftEstimate();
          });
          allButton.onclick=()=>{
            const otherRecipients=roomRecipients.filter(m=>seatedIds.has(String(m.userId)));
            if(!otherRecipients.length){toast('لا يوجد أعضاء آخرون على المايك');return;}
            giftForm.elements.recipient.value='__all__';
            recipientGrid.querySelectorAll('.hs-gift-recipient').forEach(item=>item.classList.toggle('selected',item.dataset.giftSelf!=='true'&&item.dataset.giftSeated==='true'));
            allButton.classList.add('active');allButton.setAttribute('aria-pressed','true');
            roomGiftRequestId=null;refreshGiftEstimate();
          };
          /* Empty receiver strip stays visually clean when no one is seated. */
        };
        renderRoomGiftRecipients();
        roomGiftRequestId=null;giftForm.elements.gift.value='';giftSubmit.disabled=true;
        const selectionHint=sheet.querySelector('#room-gift-selection');if(selectionHint)selectionHint.textContent='';
        selectedGiftCategory='app';sheet.querySelectorAll('#room-gift-categories [data-gift-category]').forEach(x=>x.classList.toggle('active',x.dataset.giftCategory==='app'));drawRoomGiftGrid();
        refreshGiftEstimate();emojiPanel.classList.add('hidden');sheet.querySelector('#room-emoji-backdrop').classList.add('hidden');sheet.querySelector('#room-game-center').classList.add('hidden');sheet.querySelector('#room-game-backdrop').classList.add('hidden');giftPanel.classList.remove('hidden');sheet.querySelector('#room-gift-backdrop').classList.remove('hidden');icons_();
      }catch(e){toast(e.message,'error');}
    };
    sheet.querySelector('#room-gift-close').onclick=()=>{giftPanel.classList.add('hidden');sheet.querySelector('#room-gift-backdrop').classList.add('hidden');};sheet.querySelector('#room-gift-backdrop').onclick=()=>{giftPanel.classList.add('hidden');sheet.querySelector('#room-gift-backdrop').classList.add('hidden');};
    giftForm.onsubmit=async e=>{e.preventDefault();const b=giftSubmit;if(!giftForm.elements.gift.value){toast('اختاري هدية أولاً');return;}const chosenId=String(giftForm.elements.gift.value),recipientId=giftForm.elements.recipient.value,gift=getRoomGiftPickerItems().find(g=>String(g.id)===chosenId);if(!gift){toast('اختاري هدية من الصور أولاً','error');return;}if(!recipientId){toast('اختاري مستلماً أولاً','error');return;}if(gift.previewOnly){b.disabled=true;try{const recipientName=recipientId==='__all__'?'كل المايكات':String(recipientId)===String(state.profile?.uuid)?'نفسي':roomGiftMembers.find(m=>String(m.userId)===String(recipientId))?.displayName||'العضو';if(premiumVideoGiftIds.has(String(gift.id||''))){const result=await api.previewRoomVideoGift(r.id,recipientId==='__all__'?null:recipientId,gift.id,recipientId==='__all__');if(result?.success!==true)throw new Error('لم يؤكد الخادم إرسال تجربة الهدية.');giftPanel.classList.add('hidden');sheet.querySelector('#room-gift-backdrop').classList.add('hidden');startRoomGiftCombo(gift,recipientId,recipientName);await drawMessages();toast('تم إرسال تجربة «'+gift.name+'» إلى '+recipientName+' داخل الغرفة · بلا خصم Coins.');}else{const source=giftGrid.querySelector('[data-gift="'+CSS.escape(chosenId)+'"]')||giftSubmit;giftPanel.classList.add('hidden');startRoomGiftCombo(gift,recipientId,recipientName);sheet.querySelector('#room-gift-backdrop').classList.add('hidden');}/* visual preview only: no balance change, inventory change, RPC or room chat text */}finally{b.disabled=false;}return;}b.disabled=true;try{const v=Object.fromEntries(new FormData(giftForm)),quantity=Number(v.quantity||1);state.wallet=(await api.wallet()).wallet;const seatsNow=recipientId==='__all__'?(await api.roomSeats(r.id)).seats.filter(x=>x.user_id!==state.profile?.uuid).length:1,total=Number(gift.price||0)*quantity*seatsNow;if(total>Number(state.wallet?.balance||0))throw new Error('رصيدك الحالي غير كافٍ لهذه الهدية. رصيدك '+num(state.wallet?.balance||0)+' عملة.');if(recipientId==='__all__'&&!confirm('سيتم إرسال '+(gift.name||'الهدية')+' ×'+quantity+' إلى '+num(seatsNow)+' أعضاء. الإجمالي المتوقع: '+num(total)+' عملة. هل تريدين المتابعة؟'))return;if(!roomGiftRequestId)roomGiftRequestId=crypto.randomUUID();const recipientName=recipientId==='__all__'?'كل المايكات':String(recipientId)===String(state.profile?.uuid)?'نفسي':roomGiftMembers.find(m=>String(m.userId)===String(recipientId))?.displayName||'العضو';const result=recipientId==='__all__'?await api.sendRoomGiftToAll(r.id,chosenId,quantity,roomGiftRequestId):await api.sendRoomGift(r.id,recipientId,chosenId,quantity,roomGiftRequestId);state.wallet=(await api.wallet()).wallet;if(giftBalanceLabel)giftBalanceLabel.innerHTML='<i data-lucide="wallet"></i><b>'+num(state.wallet.balance)+'</b>';roomGiftRequestId=null;giftPanel.classList.add('hidden');sheet.querySelector('#room-gift-backdrop').classList.add('hidden');if(!premiumVideoGiftIds.has(String(gift.id||''))){startRoomGiftCombo(gift,recipientId,recipientName);}toast('أرسلتِ '+num(quantity)+' × '+gift.name+' إلى '+recipientName+(result?.recipients_count?' · '+num(result.recipients_count)+' مستلم':''));const luckyReturn=Number(result?.win_amount||result?.payload?.win_amount||result?.reward?.amount||0),luckyMultiplier=Number(result?.win_multiplier||result?.payload?.win_multiplier||result?.reward?.multiplier||0);const giftNotice='🎁 '+(state.profile?.displayName||'عضو')+' أرسل '+num(quantity)+' × '+gift.name+' إلى '+recipientName+' · السعر: '+num(Number(gift.price||0)*quantity)+' كوينز'+(String(gift.id||'').startsWith('lucky_')&&luckyReturn>0?' · مردود المحظوظ: +'+num(luckyReturn)+' كوينز'+(luckyMultiplier>0?' (×'+num(luckyMultiplier)+')':''):'');api.sendRoomMessage(r.id,giftNotice).catch(error=>console.warn('Gift room notice could not be posted:',error));refreshGiftEstimate();}catch(err){toast(err.message,'error');}finally{b.disabled=false;}};
    drawRoomBomb();
    const del=sheet.querySelector('#del-room');if(del)del.onclick=async()=>{if(!confirm('هل تريد حذف هذه الغرفة؟'))return;del.disabled=true;try{await api.deleteRoom(r.id);closeSheet();toast('تم حذف الغرفة');render();}catch(e){toast(e.message,'error');del.disabled=false;}};
  });
}
let roomFilter = 'الكل';
const RECENT_ROOMS_LIMIT = 50;
function recentRoomsStorageKey() {
  const userId = state.profile?.uuid || state.account?.id || 'guest';
  return 'hamsat:recent-rooms:' + String(userId);
}
function readRecentRooms() {
  try {
    const value = JSON.parse(localStorage.getItem(recentRoomsStorageKey()) || '[]');
    return Array.isArray(value) ? value.filter(item => item && typeof item.id === 'string') : [];
  } catch { return []; }
}
function rememberRecentRoom(room) {
  if (!room?.id) return;
  const entries = readRecentRooms().filter(item => item.id !== String(room.id));
  entries.unshift({
    id: String(room.id),
    title: String(room.title || 'غرفة همسات'),
    topic: String(room.topic || 'عام'),
    coverUrl: room.coverUrl || null,
    publicId: room.publicId || null,
    roomEmoji: room.roomEmoji || '🎙️',
    ownerName: room.ownerName || '',
    ownerUuid: room.ownerUuid || '',
    visitedAt: new Date().toISOString()
  });
  try { localStorage.setItem(recentRoomsStorageKey(), JSON.stringify(entries.slice(0, RECENT_ROOMS_LIMIT))); }
  catch (error) { console.warn('تعذّر حفظ سجل الغرف الأخيرة:', error); }
}
async function recentRoomsScreen() {
  screen.innerHTML = header('غرفي', '<button id="refresh-recent-rooms" class="btn-ghost text-sm py-2 px-3"><i data-lucide="refresh-cw" class="w-4 h-4"></i>تحديث</button>') + `
    <div class="px-4 pt-4 pb-6 fade-in">
      <section class="card p-4 mb-4">
        <span class="text-[10px] tracking-[.2em] text-gold-400">H A M S A T · MY ROOMS</span>
        <h2 class="text-lg font-extrabold mt-1">الغرف التي زرتِها مؤخرًا</h2>
        <p class="text-xs mt-1 leading-6">تجدين هنا آخر الغرف التي دخلتِ إليها، ويمكنك العودة إليها بضغطة واحدة.</p>
      </section>
      <div id="recent-room-list" class="hs-home-room-list space-y-3"><div class="skeleton h-32"></div></div>
    </div>`;
  icons_();
  const root = $('#recent-room-list');
  const draw = async () => {
    root.innerHTML = loading();
    try {
      const recent = readRecentRooms();
      if (!recent.length) {
        root.innerHTML = emptyBox('history', 'لم تدخلي أي غرفة بعد', 'عندما تدخلين غرفة صوتية ستظهر هنا تلقائيًا لتعودي إليها لاحقًا.');
        return;
      }
      const { rooms = [] } = await api.rooms();
      const byId = new Map(rooms.map(room => [String(room.id), room]));
      const ordered = recent.map(entry => ({ entry, room: byId.get(entry.id) || null }));
      root.innerHTML = ordered.map(({ entry, room }) => {
        if (room) return roomCard(room);
        const dateLabel = entry.visitedAt ? new Date(entry.visitedAt).toLocaleDateString('ar-DZ') : '';
        return `<article class="card recent-unavailable-card flex items-center gap-3 p-3" aria-label="غرفة زرتها سابقًا وغير متاحة الآن">
          <div class="recent-unavailable-icon">${esc(entry.roomEmoji || '🎙️')}</div>
          <div class="min-w-0 flex-1"><b class="block truncate">${esc(entry.title || 'غرفة همسات')}</b><p class="text-xs mt-1">${esc(entry.topic || 'عام')}${dateLabel ? ' · ' + esc(dateLabel) : ''}</p><small class="block mt-1">زرتِ هذه الغرفة سابقًا · غير متاحة الآن</small></div>
          <i data-lucide="clock-3" class="w-4 h-4"></i>
        </article>`;
      }).join('');
      bindRoomCards(root, ordered.filter(item => item.room).map(item => item.room));
      icons_();
    } catch (error) {
      root.innerHTML = emptyBox('wifi-off', 'تعذّر تحميل غرفك الأخيرة', error.message || 'حاولي مرة أخرى');
      icons_();
    }
  };
  $('#refresh-recent-rooms').onclick = draw;
  await draw();
}
async function newRoomSheet() {
  try {
    const { rooms } = await api.rooms();
    const ownedRoom = rooms.find(room => String(room.ownerUuid || '').toLowerCase() === String(state.profile?.uuid || state.account?.id || '').toLowerCase());
    if (ownedRoom) {
      toast('يمكن لكل عضو إنشاء غرفة واحدة فقط. هذه غرفتك الحالية.');
      openRoom(ownedRoom);
      return;
    }
  } catch (error) {
    toast('تعذر التحقق من غرفتك الآن. حاولي مرة أخرى.', 'error');
    return;
  }
  openSheet(`
    <h2 class="text-lg font-bold mb-4">غرفة جديدة</h2>
    <form id="room-form" class="space-y-4">
      <div><label class="label">عنوان الغرفة</label><input name="title" class="field" maxlength="50" required placeholder="مثال: سهرة شعرية"></div>
      <div><label class="label">الموضوع</label><div id="topic-pick" class="flex flex-wrap gap-2">${TOPICS.map((t, i) => `<button type="button" data-t="${t}" class="chip ${i === 0 ? 'active' : ''}">${t}</button>`).join('')}</div><input type="hidden" name="topic" value="${TOPICS[0]}"></div>
      <div><label class="label">وصف قصير</label><textarea name="description" class="field resize-none" rows="3" maxlength="160" placeholder="اختياري"></textarea></div>
      <div><label class="label">صورة الغرفة</label><label class="photo-picker room-photo-picker"><i data-lucide="image-plus"></i><span>اختيار غلاف من الهاتف</span><input type="file" name="coverFile" accept="image/*" hidden></label><input type="hidden" name="coverUrl" value=""></div>
      <button class="btn-gold w-full" type="submit"><i data-lucide="check" class="w-5 h-5"></i>إنشاء الغرفة</button>
    </form>`, (sheet) => {
    const f = sheet.querySelector('#room-form');
    f.elements.coverFile.onchange=async()=>{const file=f.elements.coverFile.files?.[0];if(!file)return;if(file.size>5*1024*1024){toast('حجم الصورة يجب ألا يتجاوز 5 ميغابايت','error');return;}const label=sheet.querySelector('.room-photo-picker span');label.textContent='جارٍ رفع الغلاف...';try{const uploaded=await api.uploadMedia(file,'rooms');f.elements.coverUrl.value=uploaded.url;label.textContent='تم اختيار الغلاف ✓';}catch(err){toast(err.message,'error');label.textContent='اختيار غلاف من الهاتف';}};
    sheet.querySelectorAll('#topic-pick [data-t]').forEach(b => b.onclick = () => {
      f.topic.value = b.dataset.t;
      sheet.querySelectorAll('#topic-pick .chip').forEach(c => c.classList.toggle('active', c === b));
    });
    f.onsubmit = async (e) => {
      e.preventDefault();
      const btn = f.querySelector('[type=submit]'); btn.disabled = true;
      try {
        await api.createRoom(Object.fromEntries(new FormData(f)));
        closeSheet(); toast('تم إنشاء الغرفة');
        if (location.hash.startsWith('#/rooms')) render(); else location.hash = '#/rooms';
      } catch (err) { toast(err.message, 'error'); btn.disabled = false; }
    };
  });
}

const GIFT_EFFECTS={
  rose:'rose',heart:'heart',coffee:'ember',star:'starburst',moon:'moon',golden_rose:'rose',
  gem:'gem',moonlight:'galaxy',crown:'crown',royal_crown:'crown',rocket:'rocket',
  diamond_heart:'heart',car:'car',royal_fireworks:'fireworks',castle:'castle',
  golden_carriage:'carriage',fireworks:'fireworks',diamond_ring:'ring',
  fixed_01:'castle',fixed_02:'car',fixed_03:'carriage',fixed_04:'crown',
  fixed_05:'gem',fixed_06:'ring',fixed_07:'galaxy',fixed_08:'legendary',
  fixed_09:'heart',fixed_10:'rose',fixed_11:'heart',fixed_12:'starburst',
  lucky_01:'starburst',lucky_02:'rose',lucky_03:'gem',lucky_04:'moon',
  lucky_05:'heart',lucky_06:'galaxy',lucky_07:'crown',lucky_08:'ring',
  lucky_09:'fireworks',lucky_10:'rocket',lucky_11:'carriage',lucky_12:'legendary'
};
const GIFT_EFFECT_EMOJI={
  rose:'🌹',heart:'💖',ember:'☕',starburst:'🌟',moon:'🌙',gem:'💎',galaxy:'🌌',
  crown:'👑',rocket:'🚀',car:'🏎️',fireworks:'🎆',castle:'🏰',carriage:'🎠',ring:'💍'
};
let giftEffectsMuted=(()=>{try{return localStorage.getItem('hamsat-gift-effects-muted')==='1';}catch{return false;}})();
let giftEffectAudioContext=null;
function setGiftEffectsMuted(muted){
  giftEffectsMuted=Boolean(muted);
  try{localStorage.setItem('hamsat-gift-effects-muted',giftEffectsMuted?'1':'0');}catch{}
}
function unlockGiftEffectAudio(){
  try{
    const AudioContextClass=window.AudioContext||window.webkitAudioContext;
    if(!AudioContextClass)return;
    if(!giftEffectAudioContext)giftEffectAudioContext=new AudioContextClass();
    if(giftEffectAudioContext.state==='suspended')giftEffectAudioContext.resume().catch(()=>{});
  }catch(error){console.warn('HAMSAT gift effects audio is unavailable:',error);}
}
function playGiftEffectSound(){
  if(giftEffectsMuted)return;
  unlockGiftEffectAudio();
  const context=giftEffectAudioContext;
  if(!context||context.state!=='running')return;
  const start=context.currentTime;
  [0,0.085,0.17].forEach((delay,index)=>{
    const oscillator=context.createOscillator(),gain=context.createGain();
    const base=[520,780,1040][index];
    oscillator.type='sine';
    oscillator.frequency.setValueAtTime(base,start+delay);
    oscillator.frequency.exponentialRampToValueAtTime(base*1.38,start+delay+0.28);
    gain.gain.setValueAtTime(0.0001,start+delay);
    gain.gain.exponentialRampToValueAtTime(0.035,start+delay+0.025);
    gain.gain.exponentialRampToValueAtTime(0.0001,start+delay+0.46);
    oscillator.connect(gain);gain.connect(context.destination);
    oscillator.start(start+delay);oscillator.stop(start+delay+0.48);
  });
}
function safeGiftAssetUrl(value){
  const url=String(value||'').trim();
  if(/^https?:\/\//i.test(url))return url;
  if(url.startsWith('/')&&!url.startsWith('//')&&!url.includes('..')&&!url.includes('\\'))return url;
  return '';
}
let roomGiftCatalogPromise=null;
async function getRoomGift(giftId){
  const findGift=()=> (state.gifts||[]).find(item=>String(item.id)===String(giftId))||null;
  if(!Array.isArray(state.gifts)||!state.gifts.length||!findGift()){
    if(!roomGiftCatalogPromise){
      roomGiftCatalogPromise=api.gifts().then(({gifts})=>{state.gifts=Array.isArray(gifts)?gifts:[];return state.gifts;}).finally(()=>{roomGiftCatalogPromise=null;});
    }
    await roomGiftCatalogPromise;
  }
  return findGift();
}
const giftCelebrationQueue=[];
let giftCelebrationActive=false;
function showGiftCelebration(gift, quantity = 1, meta = {}) {
  giftCelebrationQueue.push({gift,quantity,meta});
  if(giftCelebrationActive)return;
  const playNext=()=>{
    const next=giftCelebrationQueue.shift();
    if(!next){giftCelebrationActive=false;return;}
    giftCelebrationActive=true;
    const item=next.gift||{};
    const effect=GIFT_EFFECTS[String(item.id||'')]||'legendary';
    const animationUrl=safeGiftAssetUrl(item.animation_url||item.animationUrl);
    const imageUrl=safeGiftAssetUrl(item.image_url||item.imageUrl||item.image);
    const isVideo=!!animationUrl&&/\.(mp4|webm|mov)(?:[?#]|$)/i.test(animationUrl);
    const emoji=GIFT_EFFECT_EMOJI[effect]||'🎁';
    const visual=isVideo
      ? '<video class="hs-gift-object-media" src="'+esc(animationUrl)+'" autoplay muted playsinline loop preload="auto"></video>'
      : animationUrl
        ? '<img class="hs-gift-object-media" src="'+esc(animationUrl)+'" alt="" aria-hidden="true">'
        : imageUrl
          ? '<img class="hs-gift-object-media" src="'+esc(imageUrl)+'" alt="" aria-hidden="true">'
          : '<span class="hs-gift-object-emoji">'+emoji+'</span>';
    const isFixedGift=String(item.id||'').startsWith('fixed_')||item.category==='fixed';
    const isLuckyGift=String(item.id||'').startsWith('lucky_')||item.category==='lucky';
    const particles=Array.from({length:isFixedGift?28:20},(_,index)=>'<i class="hs-gift-particle" style="--particle:'+index+'"></i>').join('');
    const sender=next.meta?.sender||'عضو';
    const recipient=next.meta?.recipient||'عضو';
    const caption=next.meta?.allRecipients?'إلى جميع الجالسين على المايك':sender+' أرسل هدية إلى '+recipient;
    const root=document.createElement('div');
    root.className='gift-celebration hs-gift-cinematic-root '+(isFixedGift?'is-fixed-gift':isLuckyGift?'is-lucky-gift':'is-standard-gift');
    root.setAttribute('role','status');
    root.innerHTML='<div class="hs-gift-cinematic-card" data-effect="'+effect+'" data-tier="'+(isFixedGift?'luxury':isLuckyGift?'lucky':'standard')+'"><span class="hs-gift-cinematic-kicker">'+(isFixedGift?'HAMSAT · LUXURY GIFT':isLuckyGift?'HAMSAT · LUCKY GIFT':'HAMSAT · GIFT DROP')+'</span><div class="hs-gift-cinematic-scene"><span class="hs-gift-cinematic-halo"></span><span class="hs-gift-cinematic-orbit"></span><span class="hs-gift-cinematic-aura"></span><div class="hs-gift-cinematic-particles">'+particles+'</div><div class="hs-gift-cinematic-object">'+visual+'</div></div><strong>'+esc(item.name||'هدية')+'</strong><small class="hs-gift-cinematic-caption">'+esc(caption)+'</small><span class="hs-gift-cinematic-quantity">'+(next.quantity>1?'× '+num(next.quantity):'هدية من القلب')+'</span></div>';
    document.body.appendChild(root);
    const elapsed=Math.max(0,Date.now()-(Date.parse(next.meta?.createdAt)||Date.now()));
    const video=root.querySelector('video');
    if(video){
      video.addEventListener('loadedmetadata',()=>{if(Number.isFinite(video.duration)&&video.duration>0)video.currentTime=(elapsed/1000)%video.duration;video.play().catch(()=>{});},{once:true});
    }
    playGiftEffectSound();
    requestAnimationFrame(()=>root.classList.add('show'));
    const displayDuration=isFixedGift?4300:isLuckyGift?3200:3000;
    window.setTimeout(()=>{root.classList.remove('show');window.setTimeout(()=>{video?.pause();root.remove();giftCelebrationActive=false;playNext();},520);},displayDuration);
  };
  playNext();
}
async function gamesScreen() {
  screen.innerHTML = header('الألعاب') + `
    <div class="px-5 pt-4 pb-8 fade-in">
      <div class="card ornament p-4 mb-4"><p class="font-bold text-gold-300">تحديات همسات الجماعية</p><p class="text-xs text-[#c7bdab] leading-6 mt-1">اختاري لعبة منشورة، ثم ادخلي إحدى الغرف الصوتية لبدء جولة جماعية مع الأعضاء. النتائج تُحسب داخل الجولة فقط ولا تخصم من رصيد العملات.</p></div>
      <div id="games-grid" class="grid grid-cols-1 gap-3">${loading()}</div>
    </div>`;
  icons_();
  try {
    const games=(await api.games()).games||[];
    const root=$('#games-grid');
    root.innerHTML=games.length?games.map(g=>`
      <article class="card p-4 flex items-center gap-3">
        <div class="w-14 h-14 rounded-2xl bg-[#302713] border border-amber-400/30 flex items-center justify-center text-3xl">${esc(g.icon||'🎮')}</div>
        <div class="min-w-0 flex-1"><b class="block">${esc(g.name)}</b><p class="text-xs text-[#bba9d6] mt-1">${esc(g.description||'تحدي ممتع من مجتمع همسات')}</p><small class="text-[10px] text-gold-300">لعب جماعي مباشر داخل الغرف</small></div>
      </article>`).join(''):emptyBox('gamepad-2','لا توجد ألعاب منشورة','ستظهر الألعاب هنا بعد نشرها من لوحة الإدارة.');
    icons_();
  } catch(e) { $('#games-grid').innerHTML=emptyBox('wifi-off','تعذّر تحميل الألعاب',e.message); }
}

async function giftsScreen() {
  screen.innerHTML = header('الهدايا', `<a href="#/wallet" class="flex items-center gap-1.5 text-sm">${coin(18)}<span class="font-bold text-gold-300">${num(state.wallet?.balance)}</span></a>`) + `
    <div class="px-5 pt-4 pb-6 fade-in">
      <div class="rounded-2xl border border-dashed border-ink-500 p-4 flex gap-3 mb-5">
        <i data-lucide="info" class="w-5 h-5 text-gold-400 shrink-0 mt-0.5"></i>
        <p class="text-[13px] text-[#cbb9e6] leading-6">هدايا همسات الأصلية: ثابتة، وهدايا حظ، وهدايا مخصصة، وهدايا فخمة متحركة. اختاري ما يعجبك.</p>
      </div>
      <div id="gift-catalog-tabs" class="hs-room-gift-categories mb-3"><button type="button" data-catalog-category="fixed" class="active">هدايا ثابتة</button><button type="button" data-catalog-category="lucky">هدايا الحظ</button><button type="button" data-catalog-category="custom">هدايا مخصصة</button><button type="button" data-catalog-category="premium">هدايا فخمة</button></div>
      <label for="gift-search" class="block text-xs font-semibold text-[#cbb9e6] mb-2">ابحثي عن هدية</label>
      <input id="gift-search" type="search" dir="rtl" autocomplete="off" placeholder="اكتبي اسم الهدية…" aria-label="البحث في الهدايا" class="w-full rounded-xl border border-[#6c5730] bg-[#17131f] px-4 py-3 text-sm text-white outline-none focus:border-amber-300 mb-3">
      <div id="gifts-grid" class="grid grid-cols-2 gap-3">${loading()}</div>
      <section class="mt-7"><div class="flex items-center justify-between mb-3"><h3 class="font-bold">اختاري عضوًا لإرسال هدية</h3><span id="gift-member-count" class="text-xs text-[#a993c8]"></span></div><label for="gift-member-search" class="sr-only">ابحثي عن عضو</label><input id="gift-member-search" type="search" dir="rtl" autocomplete="off" placeholder="ابحثي باسم العضو أو اسم المستخدم…" aria-label="البحث عن عضو لإرسال هدية" class="w-full rounded-xl border border-[#6c5730] bg-[#17131f] px-4 py-3 text-sm text-white outline-none focus:border-amber-300 mb-3"><div id="gift-members" class="space-y-2">${loading()}</div></section>
    </div>`;
  icons_();
  try {
    const [giftResult,memberResult]=await Promise.all([state.gifts?Promise.resolve({gifts:state.gifts}):api.gifts(),api.users()]);
    state.gifts=giftResult.gifts; const el=$('#gifts-grid');if(!el)return;
    let selectedCatalogCategory='fixed';
    const renderGiftCatalog=(query='')=>{
      const normalized=query.trim().toLocaleLowerCase('ar');
      const displayCatalog=giftCatalogForDisplay(state.gifts);
      if(selectedCatalogCategory==='custom'){
        el.innerHTML='<section class="hs-gift-custom-placeholder"><div class="hs-gift-custom-mark">✦</div><h3>هدايا مخصصة</h3><p>هذا القسم جاهز لإضافة هداياك الخاصة لاحقًا، وستظهر هنا كل هدية جديدة بصورة وسعر وتأثير مستقل.</p><span>قريبًا · مساحة مخصصة لإبداعات همسات</span></section>';
        icons_();return;
      }
      const categoryMatch=g=>{
        const id=String(g.id||'');
        if(selectedCatalogCategory==='fixed')return id.startsWith('fixed_');
        if(selectedCatalogCategory==='lucky')return id.startsWith('lucky_');
        if(selectedCatalogCategory==='premium')return /^luxury_/.test(id);
        return false;
      };
      const filtered=displayCatalog.filter(g=>categoryMatch(g)&&String(g.name||'').toLocaleLowerCase('ar').includes(normalized));
      el.innerHTML=filtered.length?filtered.map(g=>{
        const videoUrl=safeGiftAssetUrl(g.animation_url||g.animationUrl||'');
        const isVideo=videoUrl&&/\.(mp4|webm|mov)(?:[?#]|$)/i.test(videoUrl);
        const image=g.image_url||g.imageUrl||g.image;
        const visual=isVideo?'<video class="hs-gift-catalog-video" src="'+esc(videoUrl)+'" muted loop autoplay playsinline preload="metadata"></video>':image?'<img class="hs-gift-catalog-image" src="'+esc(image)+'" alt="'+esc(g.name)+'" loading="lazy" decoding="async">':'<span class="hs-gift-sprite hs-gift-sprite-'+esc(g.id)+'" aria-hidden="true"></span>';
        const categoryLabel=selectedCatalogCategory==='fixed'?'هدية ثابتة':selectedCatalogCategory==='premium'?'هدية فخمة متحركة':'هدية حظ';
        return `<article class="gift-card card p-4 flex flex-col items-center text-center"><div class="gift-art gift-art-luxe">${visual}</div><p class="font-bold">${esc(g.name)}</p><p class="flex items-center gap-1 text-sm text-gold-300 mt-1">${coin(16)}${num(g.price)}</p><small class="gift-card-note">${categoryLabel}${g.previewOnly?' · معاينة':''}</small></article>`;
      }).join(''):emptyBox('gift','لا توجد هدايا في هذا القسم حاليًا','يمكن إضافة المزيد من الهدايا إلى هذا القسم لاحقًا.');
      icons_();
    };
    renderGiftCatalog();
    $('#gift-search')?.addEventListener('input',event=>renderGiftCatalog(event.target.value));
    $('#gift-catalog-tabs')?.querySelectorAll('[data-catalog-category]').forEach(button=>button.addEventListener('click',()=>{
      selectedCatalogCategory=button.dataset.catalogCategory;
      $('#gift-catalog-tabs').querySelectorAll('[data-catalog-category]').forEach(x=>x.classList.toggle('active',x===button));
      renderGiftCatalog($('#gift-search')?.value||'');
    }));
    const members=$('#gift-members');
    const giftRecipients=memberResult.users.filter(u=>u.uuid!==state.profile?.uuid);
    const renderGiftRecipients=(query='')=>{
      const normalized=query.trim().toLocaleLowerCase('ar');
      const filtered=giftRecipients.filter(u=>[u.displayName,u.handle].some(value=>String(value||'').toLocaleLowerCase('ar').includes(normalized)));
      $('#gift-member-count').textContent=`${num(filtered.length)} من ${num(giftRecipients.length)} عضو`;
      members.innerHTML=filtered.map(u=>`<a href="#/u/${encodeURIComponent(u.publicId || u.handle)}" class="gift-member-row card flex items-center gap-3 p-3">${avatar(u,42)}<span class="flex-1 min-w-0"><strong class="block text-sm truncate">${esc(u.displayName)}</strong><small class="text-xs text-[#a993c8]">@${esc(u.handle)}</small></span><span class="text-xs text-gold-300">إرسال هدية ←</span></a>`).join('')||emptyBox('search','لا يوجد عضو مطابق','جرّبي اسمًا آخر أو جزءًا من اسم المستخدم');
    };
    renderGiftRecipients();
    $('#gift-member-search')?.addEventListener('input',event=>renderGiftRecipients(event.target.value));
    icons_();
  } catch(e){const el=$('#gifts-grid');if(el){el.className='';el.innerHTML=emptyBox('wifi-off','تعذّر تحميل الهدايا',e.message);}const m=$('#gift-members');if(m)m.innerHTML=emptyBox('wifi-off','تعذّر تحميل الأعضاء',e.message);icons_();}
}


async function shopScreen() {
  tabbar.classList.remove('hidden');
  const meTabAvatar = tabbar.querySelector('#tab-me-avatar');
  if (meTabAvatar) meTabAvatar.innerHTML = avatar(state.profile, 26);
  state.wallet = (await api.wallet().catch(() => ({wallet:state.wallet||{balance:0}}))).wallet || state.wallet || {balance:0};
  screen.innerHTML = `<section class="hs-vstore fade-in" dir="rtl">
      <header class="hs-vstore-header">
        <button type="button" id="vstore-back" class="hs-vstore-back" aria-label="رجوع"><i data-lucide="arrow-right"></i></button>
        <h1>المتجر</h1>
        <button type="button" id="vstore-backpack" class="hs-vstore-backpack"><i data-lucide="backpack"></i><span>الحقيبة</span></button>
      </header>
      <div class="hs-vstore-intro"><span>H A M S A T</span><strong>مقتنيات تليق بك</strong><small>اختاري لمستك الخاصة داخل همسات</small></div>
      <div class="hs-vstore-layout">
        <aside class="hs-vstore-sidebar" aria-label="تصنيفات المتجر">
          <button type="button" class="active" data-vcat="frame"><i data-lucide="circle-user-round"></i><span>الإطار</span></button>
          <button type="button" data-vcat="ride"><i data-lucide="car-front"></i><span>الركوب</span></button>
          <button type="button" data-vcat="bubble"><i data-lucide="message-circle"></i><span>الفقاعة</span></button>
          <button type="button" data-vcat="wave"><i data-lucide="audio-waveform"></i><span>تأثير صوتي</span></button>
          <button type="button" data-vcat="banner"><i data-lucide="panels-top-left"></i><span>تأثير الدخول</span></button>
        </aside>
        <main class="hs-vstore-main">
          <div class="hs-vstore-section-head"><div><small id="vstore-mode-label">المتجر الافتراضي</small><h2 id="vstore-category-title">إطارات الصور</h2></div><label class="hs-vstore-search"><i data-lucide="search"></i><input id="vstore-search" type="search" placeholder="بحث" aria-label="بحث في العناصر"></label></div>
          <div id="vstore-grid" class="hs-vstore-grid"><div class="hs-vstore-loading">جارٍ تحميل المقتنيات…</div></div>
        </main>
      </div>
      <div class="hs-vstore-footer">
        <div class="hs-vstore-balance"><span>رصيدك</span><strong id="vstore-balance">0</strong><i class="hs-vstore-coin">✦</i></div>
        <button type="button" id="vstore-buy" class="hs-vstore-buy" disabled>اختاري عنصرًا</button>
      </div>
      <div id="vstore-preview-root"></div>
    </section>`;
  icons_();

  let items=[],owned=[],mode='store',category='frame',searchQuery='',selectedId=null;
  const categoryTypes={
    frame:['frame','profile_frame'],
    ride:['ride','vehicle','entrance_vehicle'],
    bubble:['chat_bubble'],
    wave:['sound_frame','voice_wave'],
    banner:['entrance','entrance_banner']
  };
  const categoryLabels={frame:'إطارات الصور',ride:'مركبات الدخول',bubble:'فقاعات الدردشة',wave:'تأثيرات المايك',banner:'دخوليات فاخرة'};
  const typeCategory=(type)=>{
    for(const key of Object.keys(categoryTypes)) if(categoryTypes[key].includes(type)) return key;
    return 'frame';
  };
  const findSelected=()=> (mode==='bag'?owned:items).find(x=>String(x.id)===String(selectedId)) || null;
  const equippedFor=(it)=>{
    const map={frame:state.profile?.equippedFrameId,profile_frame:state.profile?.equippedProfileFrameId,entrance:state.profile?.equippedEntranceId,entrance_banner:state.profile?.equippedEntranceId,chat_bubble:state.profile?.equippedBubbleId,special_id:state.profile?.equippedSpecialId,sound_frame:state.profile?.equippedSoundFrameId,voice_wave:state.profile?.equippedVoiceWaveId};
    return String(map[it.item_type]||'')===String(it.id);
  };
  const durationLabel=(it)=>{
    if(it.expiresAt){const remaining=Math.max(0,Math.ceil((new Date(it.expiresAt).getTime()-Date.now())/86400000));return 'متبقي '+num(remaining)+' يوم';}
    const d=Number(it.duration_days||0);
    return d>0?'يوم '+num(d):'دائم';
  };
  const refreshBalance=()=>{
    const el=$('#vstore-balance');
    if(el)el.textContent=num(state.wallet?.balance||0);
  };
  const draw=()=>{
    const grid=$('#vstore-grid');if(!grid)return;
    const types=categoryTypes[category]||[];
    const source=mode==='bag'?owned:items;
    const query=searchQuery.trim().toLocaleLowerCase('ar');
    const list=source.filter(it=>(types.includes(it.item_type))&&(!query||[it.name,it.rarity,it.description,it.item_type].some(v=>String(v||'').toLocaleLowerCase('ar').includes(query))));
    $('#vstore-mode-label').textContent=mode==='bag'?'مقتنياتي المحفوظة':'المتجر الافتراضي';
    $('#vstore-category-title').textContent=categoryLabels[category]||'العناصر';
    $('#vstore-backpack').classList.toggle('active',mode==='bag');
    grid.innerHTML=list.length?list.map(it=>{
      const isOwned=owned.some(o=>String(o.id)===String(it.id));
      const selected=String(selectedId)===String(it.id);
      const image=it.image_url?'<img class="hs-vstore-product-image" src="'+esc(it.image_url)+'" alt="'+esc(it.name)+'" loading="lazy" decoding="async">':'<div class="hs-vstore-art-fallback"><span>'+(category==='ride'?'🏎️':category==='bubble'?'💬':category==='wave'?'🎙️':category==='banner'?'✨':'👑')+'</span><small>HAMSAT</small></div>';
      return '<article class="hs-vstore-card '+(selected?'is-selected':'')+'" data-vproduct="'+esc(it.id)+'" role="button" tabindex="0" aria-pressed="'+selected+'">'
        +'<div class="hs-vstore-art">'+image+'<span class="hs-vstore-duration">'+esc(durationLabel(it))+'</span><button type="button" class="hs-vstore-play" data-vpreview="'+esc(it.id)+'" aria-label="معاينة '+esc(it.name)+'"><i data-lucide="play"></i></button></div>'
        +'<div class="hs-vstore-card-copy"><strong>'+esc(it.name)+'</strong><small>'+esc(it.rarity||categoryLabels[category])+'</small><div class="hs-vstore-card-meta"><span>'+num(it.price||0)+' <b>✦</b></span>'+(isOwned?'<em>في الحقيبة</em>':'')+'</div></div>'
        +(mode==='store'?'<div class="hs-vstore-card-actions"><button type="button" class="hs-vstore-card-buy" data-vbuy="'+esc(it.id)+'" '+(isOwned?'disabled':'')+'><i data-lucide="shopping-bag"></i>'+(isOwned?'في الحقيبة':'شراء')+'</button><button type="button" class="hs-vstore-card-gift" data-vsend="'+esc(it.id)+'"><i data-lucide="gift"></i>إرسال لشخص</button></div>':'')+'</article>';
    }).join(''):'<div class="hs-vstore-empty"><span>✧</span><strong>'+(mode==='bag'?'لا توجد مقتنيات في هذا القسم':'لا توجد عناصر في هذا القسم')+'</strong><small>'+(mode==='bag'?'ستظهر هنا العناصر التي اقتنيتها':'اختاري قسمًا آخر أو عودي لاحقًا للعناصر الجديدة')+'</small></div>';
    grid.querySelectorAll('.hs-vstore-product-image').forEach(img=>img.addEventListener('error',()=>{
      const art=img.closest('.hs-vstore-art');if(!art)return;
      img.remove();const fallback=document.createElement('div');fallback.className='hs-vstore-art-fallback';fallback.innerHTML='<span>✧</span><small>HAMSAT</small>';art.prepend(fallback);
    },{once:true}));
    grid.querySelectorAll('[data-vproduct]').forEach(card=>{
      const select=()=>{selectedId=card.dataset.vproduct;draw();};
      card.addEventListener('click',e=>{if(e.target.closest('[data-vpreview]'))return;select();});
      card.addEventListener('keydown',e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();select();}});
    });
    grid.querySelectorAll('[data-vpreview]').forEach(btn=>btn.addEventListener('click',e=>{e.stopPropagation();const item=source.find(x=>String(x.id)===String(btn.dataset.vpreview));if(item)openVirtualPreview(item);}));
    grid.querySelectorAll('[data-vbuy]').forEach(btn=>btn.addEventListener('click',e=>{
      e.stopPropagation();const item=items.find(x=>String(x.id)===String(btn.dataset.vbuy));if(!item)return;
      selectedId=item.id;draw();const footerBuy=$('#vstore-buy');if(footerBuy)footerBuy.click();
    }));
    grid.querySelectorAll('[data-vsend]').forEach(btn=>btn.addEventListener('click',e=>{
      e.stopPropagation();const item=items.find(x=>String(x.id)===String(btn.dataset.vsend));if(!item)return;
      openSheet('<div class="hs-vstore-confirm" dir="rtl"><p class="hs-vstore-confirm-kicker">إرسال كهدية</p><h3>'+esc(item.name)+'</h3><div class="hs-vstore-confirm-row"><span>السعر</span><strong>'+num(item.price||0)+' ✦</strong></div><label class="hs-vstore-gift-label" for="vstore-gift-recipient">ID المستلم</label><input id="vstore-gift-recipient" class="field" dir="ltr" autocomplete="off" placeholder="HAMSAT-000000"><p class="hs-vstore-confirm-note">واجهة الإهداء جاهزة، لكن تنفيذ الخصم وإضافة الهدية يحتاج تفعيل خدمة آمنة على الخادم. لن يتم خصم أي رصيد الآن.</p><button type="button" class="hs-vstore-confirm-buy" id="vstore-gift-request">متابعة</button></div>',sheet=>{
        const input=sheet.querySelector('#vstore-gift-recipient');
        sheet.querySelector('#vstore-gift-request').onclick=()=>{
          const recipientId=input.value.trim();
          if(!/^HAMSAT-[0-9]{6,}$/i.test(recipientId)){toast('أدخلي ID همسات صحيحًا','error');input.focus();return;}
          toast('تم إدخال ID. الإهداء الفعلي لم يُفعّل بعد، ولم يتم خصم أي عملات.','error');
        };
      });
    }));
    refreshBalance();
    const selected=findSelected(),buy=$('#vstore-buy');
    if(buy){
      if(!selected){buy.disabled=true;buy.textContent='اختاري عنصرًا';}
      else if(mode==='bag'){buy.disabled=false;buy.textContent=equippedFor(selected)?'إزالة التفعيل':'تفعيل العنصر';}
      else if(owned.some(o=>String(o.id)===String(selected.id))){buy.disabled=false;buy.textContent='عرض في الحقيبة';}
      else{buy.disabled=false;buy.textContent='شراء';}
    }
    icons_();
  };

  const scriptCache={};
  const loadScript=(url)=>scriptCache[url]||(scriptCache[url]=new Promise((resolve,reject)=>{
    const script=document.createElement('script');script.src=url;script.async=true;
    script.onload=resolve;script.onerror=()=>reject(new Error('تعذّر تحميل مشغل الحركة'));document.head.appendChild(script);
  }));
  function openVirtualPreview(item){
    const root=$('#vstore-preview-root');if(!root)return;
    const url=String(item.animation_url||'').trim();
    root.innerHTML='<div class="hs-vstore-preview-backdrop" data-preview-close></div><section class="hs-vstore-preview" role="dialog" aria-modal="true" aria-label="معاينة '+esc(item.name)+'"><button type="button" class="hs-vstore-preview-close" data-preview-close aria-label="إغلاق"><i data-lucide="x"></i></button><div class="hs-vstore-preview-kicker">H A M S A T · LIVE PREVIEW</div><h3>'+esc(item.name)+'</h3><div id="hs-vstore-animation-stage" class="hs-vstore-animation-stage"><div class="hs-vstore-art-fallback"><span>✧</span><small>جارٍ تجهيز المعاينة</small></div></div><p>معاينة العنصر قبل الاقتناء</p></section>';
    root.querySelectorAll('[data-preview-close]').forEach(b=>b.addEventListener('click',()=>{root.innerHTML='';}));
    icons_();
    const stage=$('#hs-vstore-animation-stage');
    const fallback=()=>{if(stage)stage.innerHTML=item.image_url?'<img src="'+esc(item.image_url)+'" alt="'+esc(item.name)+'" class="hs-vstore-preview-image">':'<div class="hs-vstore-art-fallback"><span>✧</span><small>لا تتوفر معاينة متحركة لهذا العنصر بعد</small></div>';};
    if(!url){fallback();return;}
    const clean=url.split('?')[0].toLowerCase();
    if(/\.(mp4|webm|mov)$/.test(clean)){stage.innerHTML='<video class="hs-vstore-preview-video" src="'+esc(url)+'" autoplay muted loop playsinline controls></video>';return;}
    if(/\.(gif|webp|png|jpe?g)$/.test(clean)){stage.innerHTML='<img src="'+esc(url)+'" alt="'+esc(item.name)+'" class="hs-vstore-preview-image">';return;}
    if(clean.endsWith('.json')){
      loadScript('https://cdn.jsdelivr.net/npm/lottie-web@5.12.2/build/player/lottie.min.js').then(()=>{
        if(!stage.isConnected)return;stage.innerHTML='<div id="hs-vstore-lottie" class="hs-vstore-lottie"></div>';
        window.lottie.loadAnimation({container:$('#hs-vstore-lottie'),renderer:'svg',loop:true,autoplay:true,path:url});
      }).catch(fallback);return;
    }
    if(clean.endsWith('.svga')){
      loadScript('https://cdn.jsdelivr.net/npm/svgaplayerweb@2.3.2/build/svga.lite.min.js').then(()=>{
        if(!stage.isConnected)return;stage.innerHTML='<canvas id="hs-vstore-svga" class="hs-vstore-svga"></canvas>';
        const player=new window.SVGA.Player('#hs-vstore-svga');const parser=new window.SVGA.Parser('#hs-vstore-svga');
        parser.load(url,videoItem=>{if(stage.isConnected){player.setVideoItem(videoItem);player.startAnimation();}},fallback);
      }).catch(fallback);return;
    }
    fallback();
  }

  try{
    const results=await Promise.all([api.shopItems(),api.inventory()]);
    items=results[0].items||[];owned=results[1].items||[];
  }catch(e){
    $('#vstore-grid').innerHTML='<div class="hs-vstore-empty"><span>!</span><strong>تعذّر تحميل المتجر</strong><small>'+esc(e.message||'حاولي مرة أخرى')+'</small></div>';
  }
  const firstAvailable=Object.keys(categoryTypes).find(key=>items.some(it=>categoryTypes[key].includes(it.item_type)));
  if(firstAvailable)category=firstAvailable;
  screen.querySelectorAll('[data-vcat]').forEach(btn=>btn.classList.toggle('active',btn.dataset.vcat===category));
  selectedId=(mode==='bag'?owned:items).find(it=>categoryTypes[category].includes(it.item_type))?.id||null;
  screen.querySelectorAll('[data-vcat]').forEach(btn=>btn.addEventListener('click',()=>{
    category=btn.dataset.vcat;selectedId=null;
    screen.querySelectorAll('[data-vcat]').forEach(x=>x.classList.toggle('active',x===btn));draw();
  }));
  $('#vstore-back').onclick=()=>{location.hash='#/home';};
  $('#vstore-backpack').onclick=()=>{
    mode=mode==='store'?'bag':'store';selectedId=null;
    $('#vstore-backpack').innerHTML=mode==='bag'?'<i data-lucide="store"></i><span>المتجر</span>':'<i data-lucide="backpack"></i><span>الحقيبة</span>';
    const available=mode==='bag'?owned:items;const preferred=Object.keys(categoryTypes).find(key=>available.some(it=>categoryTypes[key].includes(it.item_type)));if(preferred)category=preferred;
    screen.querySelectorAll('[data-vcat]').forEach(x=>x.classList.toggle('active',x.dataset.vcat===category));
    selectedId=available.find(it=>categoryTypes[category].includes(it.item_type))?.id||null;draw();
  };
  $('#vstore-search').addEventListener('input',e=>{searchQuery=e.target.value;draw();});
  $('#vstore-buy').addEventListener('click',async()=>{
    const item=findSelected();if(!item)return;
    if(mode==='bag'){
      try{
        const wasEquipped=equippedFor(item);if(wasEquipped)await api.unequipShopItem(item.item_type);else await api.equipShopItem(item.id);
        state.profile=(await api.me()).profile;toast(wasEquipped?'تم إلغاء تفعيل العنصر':'تم تفعيل العنصر');draw();
      }catch(e){toast(e.message,'error');}
      return;
    }
    if(owned.some(o=>String(o.id)===String(item.id))){mode='bag';draw();return;}
    openSheet('<div class="hs-vstore-confirm" dir="rtl"><p class="hs-vstore-confirm-kicker">تأكيد الاقتناء</p><h3>'+esc(item.name)+'</h3><div class="hs-vstore-confirm-row"><span>السعر</span><strong>'+num(item.price||0)+' ✦</strong></div><div class="hs-vstore-confirm-row"><span>مدة الصلاحية المسجلة للعنصر</span><strong>'+esc(durationLabel(item))+'</strong></div><p class="hs-vstore-confirm-note">سيتم خصم السعر وإضافة العنصر إلى حقيبتك بعد تأكيد العملية عبر خادم همسات.</p><button type="button" class="hs-vstore-gift" disabled title="الإهداء غير مفعّل في خدمة المتجر الحالية"><i data-lucide="gift"></i> إهداء لصديق · قريبًا</button><button type="button" id="vstore-confirm-purchase" class="hs-vstore-confirm-buy">تأكيد الشراء</button></div>',async sheet=>{
      const confirmButton=sheet.querySelector('#vstore-confirm-purchase');
      confirmButton.onclick=async()=>{
        confirmButton.disabled=true;confirmButton.textContent='جارٍ تأكيد الشراء…';
        try{
          await api.purchaseShopItem(item.id);
          closeSheet();mode='bag';toast('تم الشراء وإضافة العنصر إلى الحقيبة');
          try{state.wallet=(await api.wallet()).wallet;owned=(await api.inventory()).items;}catch(refreshError){console.warn('Purchase succeeded, but store data refresh failed.',refreshError);}
          const preferred=Object.keys(categoryTypes).find(key=>owned.some(x=>categoryTypes[key].includes(x.item_type)));if(preferred)category=preferred;
          screen.querySelectorAll('[data-vcat]').forEach(x=>x.classList.toggle('active',x.dataset.vcat===category));selectedId=owned.find(x=>categoryTypes[category].includes(x.item_type))?.id||null;draw();
        }catch(e){toast(e.message,'error');confirmButton.disabled=false;confirmButton.textContent='تأكيد الشراء';}
      };
    });
  });
  draw();
}


async function walletScreen() {
  screen.innerHTML = header('المحفظة') + `<div id="wallet-body" class="px-5 pt-4 pb-6 fade-in">${loading()}</div>`;
  try { state.wallet = (await api.wallet()).wallet; } catch (e) { toast(e.message, 'error'); }
  drawWallet();
}
function drawWallet() {
  const el = $('#wallet-body'); if (!el) return;
  const w = state.wallet || { balance: 0, transactions: [] };
  const canClaim = !w.nextDailyAt || Date.now() >= w.nextDailyAt;
  const hoursLeft = canClaim ? 0 : Math.ceil((w.nextDailyAt - Date.now()) / 3600000);
  el.innerHTML = `
    <div class="card ornament p-6 border-gold-600/30 mb-4">
      <p class="text-sm text-[#bba9d6] mb-2">رصيدك الحالي</p>
      <div class="flex items-center gap-3">${coin(36)}<span class="text-4xl font-extrabold text-gold-300">${num(w.balance)}</span><span class="text-sm text-[#a993c8] mt-2">عملة</span></div>
      <p class="text-[12px] text-[#8a76a8] mt-4">عملات افتراضية للاستخدام داخل همسات فقط، ولا قيمة نقدية لها.</p>
    </div>
    <div class="card p-4 flex items-center gap-3 mb-6">
      <div class="w-12 h-12 rounded-2xl bg-ink-700 flex items-center justify-center"><i data-lucide="calendar-check" class="w-6 h-6 text-gold-400"></i></div>
      <div class="flex-1"><p class="font-bold text-sm">المكافأة اليومية</p><p class="text-xs text-[#a993c8] mt-0.5">${canClaim ? `احصل على ${num(w.dailyReward || 20)} عملة مجانًا` : `متاحة بعد ${num(hoursLeft)} ساعة`}</p></div>
      <button id="claim" class="btn-gold text-sm py-2 px-4" ${canClaim ? '' : 'disabled'}>${canClaim ? 'استلام' : 'تم'}</button>
    </div>
    <h3 class="font-bold mb-3">سجل المعاملات</h3>
    <div class="card divide-y divide-ink-700">
      ${w.transactions?.length ? w.transactions.map(t => `
        <div class="flex items-center gap-3 p-4">
          <div class="w-10 h-10 rounded-full ${t.type === 'credit' ? 'bg-emerald-900/40 text-emerald-300' : 'bg-rose-900/40 text-rose-300'} flex items-center justify-center"><i data-lucide="${t.type === 'credit' ? 'arrow-down-left' : 'arrow-up-right'}" class="w-5 h-5"></i></div>
          <div class="flex-1"><p class="text-sm font-medium">${esc(t.label)}</p><p class="text-[11px] text-[#8a76a8]">${dateAr(t.at)}</p></div>
          <span class="font-bold ${t.type === 'credit' ? 'text-emerald-300' : 'text-rose-300'}" dir="ltr">${t.type === 'credit' ? '+' : '-'}${num(t.amount)}</span>
        </div>`).join('') : `<p class="p-6 text-center text-sm text-[#8a76a8]">لا توجد معاملات بعد</p>`}
    </div>`;
  icons_();
  const btn = $('#claim');
  if (btn && canClaim) btn.onclick = async () => {
    btn.disabled = true;
    try { state.wallet = (await api.claimDaily()).wallet; toast(`أُضيفت ${num(state.wallet.dailyReward)} عملة إلى محفظتك`); drawWallet(); }
    catch (e) { toast(e.message, 'error'); btn.disabled = false; }
  };
}

function profileStatsMarkup() {
  return `
    <div class="hs-profile-stats" aria-label="إحصائيات الحساب">
      <button type="button" data-profile-stat-go="following"><b data-profile-stat="following">—</b><span>يتابع</span></button>
      <button type="button" data-profile-stat-go="followers"><b data-profile-stat="followers">—</b><span>المتابعون</span></button>
      <button type="button" data-profile-stat-go="friends"><b data-profile-stat="friends">—</b><span>الأصدقاء</span></button>
      <button type="button" data-profile-stat-go="visitors"><b data-profile-stat="visitors">—</b><span>الزوار</span></button>
    </div>`;
}
function profileRewardsMarkup() {
  return `
    <section class="hs-rewards" data-profile-rewards>
      <div class="hs-rewards-loading">جارٍ تحميل المستوى والشارات والمقتنيات…</div>
    </section>`;
}
function xpThreshold(level) {
  return [0,100,250,500,900,1400,2000,2800,3800,5000][Math.max(0,Math.min(9,level-1))] || 0;
}
function renderProfileRewards(host, rewards, profile) {
  if(!host) return;
  const xp=Number(rewards.progress?.xp||0), level=Number(rewards.progress?.level||1);
  const start=xpThreshold(level), next=level>=10?xp:xpThreshold(level+1);
  const percent=level>=10?100:Math.max(0,Math.min(100,((xp-start)/Math.max(1,next-start))*100));
  const badges=rewards.badges||[], items=rewards.items||[];
  const typeNames={frame:'إطار',emoji_pack:'زينة',entrance:'دخولية',sound_frame:'إطار صوتي',voice_wave:'موجة صوت'};
  const levelDetails=`
    <div class="hs-level-card">
      <div class="hs-level-top"><span class="hs-level-emblem">✦</span><div><small>مستوى العضو</small><b>المستوى ${num(level)}</b></div><strong>${num(xp)} XP</strong></div>
      <div class="hs-level-track"><span style="width:${percent}%"></span></div>
      <div class="hs-level-foot"><span>${level>=10?'وصلتِ إلى أعلى مستوى حالياً':num(xp-start)+' نقطة في هذا المستوى'}</span><span>${level>=10?'MAX':num(next-xp)+' XP للمستوى التالي'}</span></div>
    </div>`;
  const badgeDetails=badges.length?'<div class="hs-badge-grid">'+badges.map(b=>`<div class="hs-badge-chip" title="${esc(b.description||'')}"><span>${esc(b.icon||'✦')}</span><b>${esc(b.name)}</b><small>${esc(b.rarity||'')}</small></div>`).join('')+'</div>':'<p class="hs-reward-empty">إنجازاتك الأولى بانتظارك — شاركي في الغرف وكوني صداقات.</p>';
  const itemDetails=items.length?'<div class="hs-collection-grid">'+items.map(item=>`<div class="hs-collection-item">${item.image_url?'<img src="'+esc(item.image_url)+'" alt="" loading="lazy">':'<span class="hs-collection-symbol">✧</span>'}<b>${esc(item.name)}</b><small>${esc(typeNames[item.item_type]||'عنصر')} · ${esc(item.rarity||'عادي')}</small>${(profile.equippedFrameId===item.id||profile.equippedEmojiPackId===item.id)?'<em>مجهز</em>':''}</div>`).join('')+'</div>':'<p class="hs-reward-empty">لا توجد مقتنيات بعد. اكتشفي المتجر لإضافة أول زينة إلى حسابك.</p>';
  host.innerHTML=`
    <div class="hs-profile-shortcuts" aria-label="اختصارات الحساب">
      <button type="button" data-reward-open="level"><i data-lucide="chart-no-axes-column-increasing"></i><b>المستوى</b><small>LV.${num(level)}</small></button>
      <button type="button" data-reward-open="badges"><i data-lucide="award"></i><b>الشارات والإنجازات</b><small>${num(badges.length)} شارة</small></button>
      <button type="button" data-reward-open="items"><i data-lucide="gem"></i><b>المقتنيات</b><small>${num(items.length)} عنصر</small></button>
    </div>`;
  if(host.closest('.hs-me-badges-card')&&badges.length){
    host.querySelector('.hs-profile-shortcuts')?.insertAdjacentHTML('afterend',
      '<div class="hs-me-earned-badges" aria-label="الشارات المكتسبة">'+badges.slice(0,8).map(b=>
        '<span class="hs-me-earned-badge" title="'+esc(b.description||b.name||'')+'"><i>'+esc(b.icon||'✦')+'</i><b>'+esc(b.name||'شارة')+'</b></span>'
      ).join('')+'</div>');
  }
  host.querySelector('[data-reward-open="level"]').onclick=()=>openSheet('<h2 class="hs-profile-detail-title">المستوى</h2>'+levelDetails);
  host.querySelector('[data-reward-open="badges"]').onclick=()=>openSheet('<h2 class="hs-profile-detail-title">الشارات والإنجازات</h2>'+badgeDetails);
  host.querySelector('[data-reward-open="items"]').onclick=()=>openSheet('<h2 class="hs-profile-detail-title">المقتنيات</h2>'+itemDetails);
}
async function loadProfileRewards(profileId, profile) {
  const host=document.querySelector('[data-profile-rewards]');
  if(!host||!profileId)return;
  try{const rewards=await api.profileRewards(profileId);renderProfileRewards(host,rewards,profile||state.profile||({equippedFrameId:null,equippedEmojiPackId:null}));}
  catch(error){host.innerHTML='<p class="hs-reward-empty">تعذر تحميل المستوى والشارات حالياً.</p>';console.warn('تعذر تحميل إنجازات الملف:',error);}
}
async function loadProfileStats(profileId, recordVisit = false) {
  if (!profileId) return;
  try {
    const stats = await api.profileStats(profileId, recordVisit);
    document.querySelectorAll('[data-profile-stat]').forEach(node => {
      const key = node.getAttribute('data-profile-stat');
      node.textContent = num(stats[key] || 0);
    });
  } catch (error) {
    document.querySelectorAll('[data-profile-stat]').forEach(node => node.textContent = '—');
    console.warn('تعذر تحميل إحصائيات الملف الشخصي:', error);
  }
}


async function bindProfileSocial(profile,own){
 const root=document.querySelector('.hs-profile-page, .hs-public-me');if(!root)return;
 const buttons=[...root.querySelectorAll('[data-profile-tab]')],panels=[...root.querySelectorAll('[data-profile-panel]')];
 const show=name=>{buttons.forEach(b=>b.classList.toggle('active',b.dataset.profileTab===name));panels.forEach(p=>p.hidden=p.dataset.profilePanel!==name);if(name==='moments')loadProfileMoments(profile.uuid,own);};
 buttons.forEach(b=>b.onclick=()=>show(b.dataset.profileTab));
 const coverButton=root.querySelector('#edit-profile-cover');if(coverButton&&own)coverButton.onclick=()=>{
  const picker=document.createElement('input');picker.type='file';picker.accept='image/jpeg,image/png,image/webp';picker.hidden=true;root.appendChild(picker);
  picker.onchange=async()=>{
   const file=picker.files?.[0];picker.remove();if(!file)return;
   if(!['image/jpeg','image/png','image/webp'].includes(file.type)||file.size>5*1024*1024){toast('اختاري صورة JPG أو PNG أو WEBP لا تتجاوز 5MB','error');return;}
   coverButton.disabled=true;
   try{
    const uploaded=await api.uploadMedia(file,'profile-covers');
    const saved=await api.saveProfile({...profile,coverUrl:uploaded.url});
    if(!saved?.profile?.coverUrl)throw new Error('لم يؤكد الخادم حفظ غلاف الحساب');
    Object.assign(profile,saved.profile);
    state.profile=saved.profile;
    const cover=root.querySelector('.hs-profile-cover');
    if(cover){
      cover.style.backgroundImage='linear-gradient(180deg,rgba(7,8,12,.02),rgba(7,8,12,.82)),url('+JSON.stringify(saved.profile.coverUrl)+')';
      let image=cover.querySelector('.hs-profile-cover-image');
      if(!image){image=document.createElement('img');image.className='hs-profile-cover-image';image.alt='غلاف الحساب';cover.prepend(image);}
      image.src=saved.profile.coverUrl;
    }
    toast('تم حفظ غلاف الحساب وإظهاره في ملفك');
   }catch(error){toast('تعذر حفظ غلاف الحساب: '+error.message,'error');}
   finally{coverButton.disabled=false;}
  };
  picker.click();
 };
 const share=root.querySelector('#share-profile-cover');if(share)share.onclick=async()=>{const url=location.origin+location.pathname+'#/u/'+encodeURIComponent(profile.handle||profile.publicId||'');try{if(navigator.share)await navigator.share({title:'HAMSAT',url});else{await navigator.clipboard.writeText(url);toast('تم نسخ رابط الحساب');}}catch(e){if(e.name!=='AbortError')toast(url);}};
 if(!own) await loadCoupleSpace(profile,own); else loadProfileMoments(profile.uuid,true);
 const form=root.querySelector('[data-moment-form]');if(form)form.onsubmit=async e=>{e.preventDefault();const body=form.elements.body.value.trim(),file=form.elements.momentImage.files?.[0],btn=form.querySelector('[type=submit]');btn.disabled=true;try{let imageUrl=null;if(file)imageUrl=(await api.uploadMedia(file,'moments')).url;if(!body&&!imageUrl)throw new Error('اكتبي شيئاً أو أضيفي صورة');await api.createMoment(body,imageUrl);form.reset();toast('تم نشر لحظتك');await loadProfileMoments(profile.uuid,true);}catch(err){toast(err.message,'error');}finally{btn.disabled=false;}};
}
async function loadProfileMoments(id,own){
 const host=document.querySelector('[data-moments-list]');if(!host)return;host.textContent='جارٍ تحميل اللحظات…';
 try{
  const {moments}=await api.moments(id);
  host.innerHTML=moments.length?moments.map(m=>'<article class="hs-moment-card" data-moment-card="'+esc(m.id)+'">'+(m.image_url?'<img src="'+esc(m.image_url)+'" alt="صورة لحظة" loading="lazy">':'')+(m.body?'<p>'+esc(m.body)+'</p>':'')+'<small>'+dateAr(new Date(m.created_at).getTime())+'</small>'+
   '<div class="hs-moment-social"><button type="button" data-moment-like="'+esc(m.id)+'" data-liked="'+(m.likedByMe?'true':'false')+'">'+(m.likedByMe?'♥':'♡')+' إعجاب · '+num(m.likesCount)+'</button><span>التعليقات · '+num(m.comments.length)+'</span></div>'+
   '<div class="hs-moment-comments">'+m.comments.map(c=>'<p><b>'+esc(c.profile?.display_name||'عضو')+'</b> '+esc(c.body)+'</p>').join('')+'</div>'+
   '<form data-moment-comment="'+esc(m.id)+'" class="hs-moment-comment-form"><input name="body" maxlength="500" placeholder="اكتبي تعليقاً…" required><button type="submit">إرسال</button></form>'+
   (own?'<button type="button" data-delete-moment="'+esc(m.id)+'">حذف</button>':'')+'</article>').join(''):'<div class="hs-moment-empty">لا توجد لحظات منشورة بعد.</div>';
  host.querySelectorAll('[data-moment-like]').forEach(b=>b.onclick=async()=>{b.disabled=true;try{await api.toggleMomentLike(b.dataset.momentLike,b.dataset.liked==='true');await loadProfileMoments(id,own);}catch(e){toast(e.message,'error');b.disabled=false;}});
  host.querySelectorAll('[data-moment-comment]').forEach(form=>form.onsubmit=async e=>{e.preventDefault();const button=form.querySelector('button');button.disabled=true;try{await api.addMomentComment(form.dataset.momentComment,form.elements.body.value);await loadProfileMoments(id,own);}catch(err){toast(err.message,'error');button.disabled=false;}});
  host.querySelectorAll('[data-delete-moment]').forEach(b=>b.onclick=async()=>{if(!confirm('حذف هذه اللحظة؟'))return;try{await api.deleteMoment(b.dataset.deleteMoment);await loadProfileMoments(id,own);}catch(e){toast(e.message,'error');}});
 }catch(e){host.innerHTML='<div class="hs-moment-empty">تعذر تحميل اللحظات: '+esc(e.message)+'</div>';}
}
async function loadCoupleSpace(profile,own){const host=document.querySelector('[data-couple-space]');if(!host)return;try{const {space,partner}=await api.coupleSpace(profile.uuid),title='<div class="hs-cp-title"><b>مساحة CP</b><small>مساحتكما المشتركة</small></div>';if(!space){host.innerHTML=title+(own?'<p class="hs-cp-empty">لا توجد مساحة CP مرتبطة بحسابك بعد.</p>':'<p class="hs-cp-empty">لا توجد مساحة CP لهذا العضو حالياً.</p><button type="button" class="btn-gold" data-cp-invite>إرسال دعوة CP</button>');host.querySelector('[data-cp-invite]')?.addEventListener('click',async()=>{try{await api.inviteCouple(profile.uuid);toast('تم إرسال دعوة CP');await loadCoupleSpace(profile,false);}catch(e){toast(e.message,'error');}});return;}host.innerHTML=title+'<div class="hs-cp-pair">'+avatar(profile,54)+'<span>♡</span>'+avatar(partner||{},54)+'</div><b class="hs-cp-names">'+esc(profile.displayName)+' & '+esc(partner?.displayName||'عضو')+'</b><small class="hs-cp-state">'+(space.status==='active'?'مرتبطان في همسات':'دعوة CP بانتظار الرد')+'</small>'+(space.status==='pending'&&space.partner_id===state.profile?.uuid?'<div class="hs-cp-actions"><button data-cp-accept>قبول</button><button data-cp-reject>رفض</button></div>':'')+(space.status==='active'&&own?'<button data-cp-end>إنهاء الارتباط</button>':'');host.querySelector('[data-cp-accept]')?.addEventListener('click',async()=>{await api.respondCoupleSpace(space.id,true);loadCoupleSpace(profile,own);});host.querySelector('[data-cp-reject]')?.addEventListener('click',async()=>{await api.respondCoupleSpace(space.id,false);loadCoupleSpace(profile,own);});host.querySelector('[data-cp-end]')?.addEventListener('click',async()=>{if(confirm('إنهاء مساحة CP؟')){await api.endCoupleSpace(space.id);loadCoupleSpace(profile,own);}});}catch(e){host.innerHTML='<div class="hs-cp-empty">تعذر تحميل مساحة CP: '+esc(e.message)+'</div>';}}

function profileView(p, own) {
  if (!own) {
    const safeHandle=p.handle&&!String(p.handle).includes('@')?p.handle:'';
    const flag=p.country&&/الجزائر|algeria/i.test(p.country)?'🇩🇿':p.country&&/tunisia/i.test(p.country)?'🇹🇳':p.country&&/morocco/i.test(p.country)?'🇲🇦':p.country&&/egypt/i.test(p.country)?'🇪🇬':'🌍';
    return `
      <main class="hs-me-v2 hs-me-reference hs-public-me" dir="rtl">
        <section class="hs-me-hero">
          <div class="hs-me-hero-glow"></div>
          <div class="hs-me-hero-top"><span class="hs-me-brand-mark">HAMSAT <i>✦</i></span><span class="hs-me-public-label">ملف عضو همسات</span></div>
          <div class="hs-me-user">
            <div class="hs-me-avatar">${avatar(p,80)}</div>
            <div class="hs-me-user-copy">
              <div class="hs-me-name">${esc(p.displayName||'عضو همسات')} <span>${flag}</span></div>
              <div class="hs-me-handle" dir="ltr">${safeHandle?'@'+esc(safeHandle):''}</div>
              ${p.publicId?'<button class="hs-me-uid" data-copy-public-id="'+esc(p.publicId)+'" dir="ltr"><i data-lucide="copy"></i> ID: '+esc(p.publicId)+'</button>':''}
              <span class="hs-me-level"><i data-lucide="star"></i> LEVEL ${num(p.charismaLevel||1)}</span>
            </div>
          </div>
          <div class="hs-me-level-image-grid">
            <a href="#/charisma" class="hs-me-level-image hs-me-level-image-charisma" aria-label="مستوى الكاريزما"><img src="assets/me-page/مستوى كريزما Picsart_26-12-06_19-28-34-456.png" alt="مستوى الكاريزما"></a>
            <a href="#/wallet" class="hs-me-level-image hs-me-level-image-wealth" aria-label="مستوى الثروة"><img src="assets/me-page/مستوى الثروة Picsart_26-12-06_19-26-24-364.png" alt="مستوى الثروة"></a>
            <a href="#/aristocracy" class="hs-me-level-image hs-me-level-image-vip" aria-label="مستوى VIP"><img src="assets/me-page/مستوى VIPPicsart_26-12-06_19-27-04-328.png" alt="مستوى VIP"></a>
          </div>
          <section class="hs-me-vip-strip hs-me-vip-strip-inline" aria-label="عضويات همسات">
            <a href="#/aristocracy" class="hs-me-vip-tile hs-me-vip-green"><span class="hs-me-vip-art"><img class="hs-me-custom-icon hs-me-vip-custom-icon hs-me-vip-banner-vip" src="assets/me-page/membership-banners.webp" alt="VIP"></span></a>
            <a href="#/aristocracy" class="hs-me-vip-tile hs-me-vip-gold"><span class="hs-me-vip-art"><img class="hs-me-custom-icon hs-me-vip-custom-icon hs-me-vip-banner-noble" src="assets/me-page/membership-banners.webp" alt="النبيل"></span></a>
          </section>
          <div class="hs-me-stats">
            <button type="button" data-profile-stat-go="following"><b data-profile-stat="following">—</b><span>المتابعة</span></button><i></i>
            <button type="button" data-profile-stat-go="followers"><b data-profile-stat="followers">—</b><span>المعجبون</span></button><i></i>
            <button type="button" class="hs-me-charisma-stat"><b>${num(p.charismaLevel||0)}</b><span>الكاريزما</span></button>
          </div>
          <button type="button" class="hs-me-uid hs-public-profile-uid" data-copy-public-id="${esc(p.publicId||'')}" dir="ltr" ${p.publicId?'':'disabled'}><i data-lucide="copy"></i> ID: ${esc(p.publicId||'—')}</button>
        </section>
        <section class="hs-me-currency-grid" aria-label="مستويات العضو">
          <div class="hs-me-currency-card hs-me-coins-card"><span class="hs-me-currency-art"><img class="hs-me-custom-icon hs-me-currency-icon" src="assets/me-page/الكوينزات Picsart_26-12-10_10-07-15-879.png" alt=""></span><span class="hs-me-currency-copy"><small>COINS · العملات</small><strong>— <em>Coins</em></strong><span>الرصيد خاص بصاحبه</span></span></div>
          <div class="hs-me-currency-card hs-me-diamonds-card"><span class="hs-me-currency-art"><img class="hs-me-custom-icon hs-me-currency-icon" src="assets/me-page/الماس Picsart_26-12-10_10-07-00-638.png" alt=""></span><span class="hs-me-currency-copy"><small>DIAMONDS · الماسات</small><strong>${p.vipLevel>0?'VIP '+num(p.vipLevel):'غير مفعّل'}</strong><span>مستوى العضوية</span></span></div>
        </section>
        <div class="hs-profile-public-content">
          <div class="hs-me-public-actions">
            <div id="friend-actions" class="grid grid-cols-2 gap-2"><button id="friend-action" class="btn-ghost w-full">إضافة صديق</button><button id="follow-action" class="btn-gold w-full">متابعة</button></div>
            <button id="send-message" class="btn-ghost w-full"><i data-lucide="message-circle"></i> إرسال رسالة</button>
            <button id="send-gift" class="btn-gold w-full"><i data-lucide="gift"></i> إرسال هدية</button>
            <div class="grid grid-cols-2 gap-2"><button id="block-user" class="btn-ghost w-full">حظر المستخدم</button><button id="report-user" class="btn-ghost w-full">إبلاغ</button></div>
          </div>
          <div class="hs-profile-tabs"><button class="active" type="button" data-profile-tab="profile">الملف الشخصي</button><button type="button" data-profile-tab="moments">لحظة</button></div>
          <div data-profile-panel="profile">${profileStatsMarkup()}${profileRewardsMarkup()}<section class="hs-cp-card" data-couple-space><div class="hs-cp-title"><b>مساحة CP</b><small>مساحتكما المشتركة</small></div><div class="hs-cp-loading">جارٍ تحميل مساحة CP…</div></section></div>
          <section data-profile-panel="moments" class="hs-moments-panel" hidden><div data-moments-list class="hs-moments-list">جارٍ تحميل اللحظات…</div></section>
        </div>
      </main>`;
  }
  const safeHandle=p.handle&&!String(p.handle).includes('@')?p.handle:'';
  const avatarFrame = `
    <div class="hs-profile-frame"><div class="hs-profile-frame-glow"></div><div class="hs-profile-avatar">${avatar(p, 104)}</div><span class="hs-frame-spark hs-frame-spark-a">✦</span><span class="hs-frame-spark hs-frame-spark-b">✧</span></div>`;
  return `<section class="hs-profile-page hs-profile-own">${avatarFrame}<div class="hs-profile-identity"><h2>${esc(p.displayName)}</h2>${safeHandle?'<p dir="ltr">@'+esc(safeHandle)+'</p>':''}</div>${profileStatsMarkup()}${profileRewardsMarkup()}</section>`;
}
function meScreen() {
 const p=state.profile||{}, wallet=Number(state.wallet?.balance||0), safeHandle=p.handle&&!String(p.handle).includes('@')?p.handle:'';
 const flag=p.country&&/الجزائر|algeria/i.test(p.country)?'🇩🇿':p.country&&/tunisia/i.test(p.country)?'🇹🇳':p.country&&/morocco/i.test(p.country)?'🇲🇦':p.country&&/egypt/i.test(p.country)?'🇪🇬':'🌍';
 const tiles=[
  ['agency','الوكالة','#/agency','agency'],
  ['users','دعوة مستخدم','#/invite','invite'],
  ['shop','متجر العناصر','#/shop','shop'],
  ['bag','الحقيبة','#/inventory','bag'],
  ['tasks','مركز المهام','#/tasks','tasks'],
  ['level','المستويات','#/levels','level'],
  ['vip','VIP والنبـلاء','#/aristocracy','vip'],
  ['crown','الشارات والإنجازات','#/me','crown']
 ];
 const rows=[['coins','سجل المكافآت','#/wallet'],['medal','التعليقات والاقتراحات','#/feedback'],['settings','الإعدادات','#/settings']];
 screen.innerHTML='<main class="hs-me-v2 hs-me-reference" dir="rtl">'+
 '<section class="hs-me-hero"><div class="hs-me-hero-glow"></div><div class="hs-me-hero-top"><span class="hs-me-brand-mark">HAMSAT <i>✦</i></span>'+(state.isAdmin?'<a class="hs-me-admin-link" href="admin.html"><i data-lucide="shield-check"></i><span>لوحة المدير</span></a>':'')+'<button id="me-checkin" class="hs-me-checkin"><i data-lucide="calendar-check"></i><span>تسجيل الحضور</span></button></div>'+
 '<div class="hs-me-user"><button type="button" id="me-edit-profile" class="hs-me-avatar" aria-label="تعديل الملف الشخصي">'+avatar(p,80)+'<span class="hs-me-avatar-edit">✎</span></button><div class="hs-me-user-copy"><div class="hs-me-name">'+esc(p.displayName||'عضو همسات')+' <span>'+flag+'</span></div><div class="hs-me-handle" dir="ltr">'+(safeHandle?'@'+esc(safeHandle):'')+'</div><button type="button" id="me-edit-profile-action" class="hs-me-edit-profile-action"><i data-lucide="user-round-pen"></i> تعديل الملف الشخصي</button><button class="hs-me-uid" data-copy-public-id="'+esc(p.publicId||'')+'" dir="ltr"><i data-lucide="copy"></i> UID: '+esc(p.publicId||'—')+'</button><span class="hs-me-level"><i data-lucide="star"></i> LEVEL '+num(p.charismaLevel||1)+'</span></div></div>'+
 '<div class="hs-me-level-image-grid">'+
 '<a href="#/me" class="hs-me-level-image hs-me-level-image-charisma" aria-label="مستوى الكاريزما"><img src="assets/me-page/مستوى كريزما Picsart_26-12-06_19-28-34-456.png" alt="مستوى الكاريزما"></a>'+
 '<a href="#/wallet" class="hs-me-level-image hs-me-level-image-wealth" aria-label="مستوى الثروة"><img src="assets/me-page/مستوى الثروة Picsart_26-12-06_19-26-24-364.png" alt="مستوى الثروة"></a>'+
 '<a href="#/aristocracy" class="hs-me-level-image hs-me-level-image-vip" aria-label="مستوى VIP"><img src="assets/me-page/مستوى VIPPicsart_26-12-06_19-27-04-328.png" alt="مستوى VIP"></a>'+
 '</div>'+
 '<section class="hs-me-vip-strip hs-me-vip-strip-inline" aria-label="عضويات همسات">'+
 '<a href="#/aristocracy" class="hs-me-vip-tile hs-me-vip-gold"><span class="hs-me-vip-art"><img class="hs-me-custom-icon hs-me-vip-custom-icon hs-me-vip-banner-noble" src="assets/me-page/membership-banners.webp" alt="النبيل"></span><span><small>HAMSAT MEMBERSHIP</small><b>النبيل</b><em>المزايا والشارات الملكية</em></span><i data-lucide="chevron-left"></i></a>'+
 '<a href="#/aristocracy" class="hs-me-vip-tile hs-me-vip-green"><span class="hs-me-vip-art"><img class="hs-me-custom-icon hs-me-vip-custom-icon hs-me-vip-banner-vip" src="assets/me-page/membership-banners.webp" alt="VIP"></span><span><small>VIP EXPERIENCE</small><b>عضوية VIP</b><em>'+(p.vipLevel>0?'عضويتك الحالية: VIP '+num(p.vipLevel):'اكتشفي مزايا VIP')+'</em></span><i data-lucide="chevron-left"></i></a>'+
 '</section>'+ '<div class="hs-me-stats"><button data-profile-stat-go="following"><b data-profile-stat="following">—</b><span>المتابعة</span></button><i></i><button data-profile-stat-go="followers"><b data-profile-stat="followers">—</b><span>المعجبون</span></button><i></i><button type="button" class="hs-me-charisma-stat"><b>'+num(p.charismaLevel||0)+'</b><span>الكاريزما</span></button></div></section>'+
 
'<section class="hs-me-currency-grid" aria-label="محفظة همسات">'+
 '<a href="#/wallet" class="hs-me-currency-card hs-me-coins-card"><span class="hs-me-currency-art"><img class="hs-me-custom-icon hs-me-currency-icon" src="assets/me-page/الكوينزات Picsart_26-12-10_10-07-15-879.png" alt=""></span><span class="hs-me-currency-copy"><small>COINS · العملات</small><strong>'+num(wallet)+' <em>Coins</em></strong><span>الرصيد المتاح</span></span><i data-lucide="chevron-left"></i></a>'+
 '<a href="#/wallet" class="hs-me-currency-card hs-me-diamonds-card"><span class="hs-me-currency-art"><img class="hs-me-custom-icon hs-me-currency-icon" src="assets/me-page/الماس Picsart_26-12-10_10-07-00-638.png" alt=""></span><span class="hs-me-currency-copy"><small>DIAMONDS · الماسات</small><strong>غير مفعّل</strong><span>بانتظار اعتماد نظام الماس</span></span><i data-lucide="chevron-left"></i></a>'+
 '</section>'+
 '<section class="hs-me-spin-banner" aria-label="عجلة الحظ والماس"><button type="button" id="me-spin-info" class="hs-me-spin-go">GO</button><div class="hs-me-wheel-art"><span class="hs-wheel-center">✦</span><i></i></div><div class="hs-me-cash"><small>LUCKY SPIN · DIAMONDS</small><b>عجلة الحظ والسحب</b><span>الماس: غير مفعّل حالياً</span><strong>السحب <em>غير متاح</em></strong><small>سيظهر الرصيد والحد بعد اعتماد نظام الماس</small></div><i data-lucide="sparkles" class="hs-spin-arrow"></i></section>'+
 '<section class="hs-me-quick-card"><div class="hs-me-section-heading"><div><small>HAMSAT SERVICES</small><h2>الخدمات والأدوات</h2></div><span>08</span></div><div class="hs-me-quick-grid">'+tiles.map((x,i)=>'<a href="'+x[2]+'" class="hs-me-service hs-me-service-'+i+'"><span class="hs-me-3d-icon hs-me-icon-'+x[3]+'" aria-hidden="true">'+(x[3]==='agency'?'<img class="hs-me-custom-icon" src="assets/me-page/الوكالة Picsart_26-12-09_22-55-29-948.png" alt="">':x[3]==='invite'?'<img class="hs-me-custom-icon" src="assets/me-page/دعوة مستخدم Picsart_26-12-09_22-55-52-106.png" alt="">':x[3]==='shop'?'<img class="hs-me-custom-icon" src="assets/me-page/متجر Picsart_26-12-09_22-56-29-157.png" alt="">':x[3]==='bag'?'<img class="hs-me-custom-icon" src="assets/me-page/الحقيبة Picsart_26-12-09_22-57-00-965.png" alt="">':x[3]==='tasks'?'<img class="hs-me-custom-icon" src="assets/me-page/مهام Picsart_26-12-09_22-57-32-171.png" alt="">' :'<img class="hs-me-custom-icon" src="'+(x[3]==='level'?'assets/me-page/مستويات Picsart_26-12-10_00-18-17-461.png':x[3]==='vip'?'assets/me-page/vip ونبلاء Picsart_26-12-10_00-17-49-040.png':'assets/me-page/الشارات والانجازات Picsart_26-12-10_00-17-09-817.png')+'" alt="">')+'</span><b>'+x[1]+'</b></a>').join('')+'</div></section>'+
 '<a href="#/bookmarks" class="hs-me-saved-moments-link"><img class="hs-me-custom-icon hs-me-saved-custom-icon" src="assets/me-page/اللحظات المحفوظة Picsart_26-12-10_00-18-41-099.png" alt=""><span><b>اللحظات المحفوظة</b><small>المنشورات التي احتفظتِ بها للعودة إليها</small></span><i data-lucide="chevron-left"></i></a>'+
  '<section class="hs-me-settings-card"><div class="hs-me-section-heading"><div><small>ACCOUNT & SUPPORT</small><h2>الحساب والخدمات</h2></div><i data-lucide="sliders-horizontal"></i></div>'+rows.map(x=>'<a href="'+x[2]+'"><span>'+(x[0]==='settings'?'<img class="hs-me-custom-icon hs-me-custom-icon-row" src="assets/me-page/الاعدادات Picsart_26-12-09_22-54-28-827.png" alt="">':x[0]==='coins'?'<img class="hs-me-custom-icon hs-me-custom-icon-row" src="assets/me-page/سجل المكافات Picsart_26-12-10_00-21-20-942.png" alt="">':'<img class="hs-me-custom-icon hs-me-custom-icon-row" src="assets/me-page/التعليقات والاقترحاتPicsart_26-12-10_00-22-03-429.png" alt="">')+'</span><b>'+x[1]+'</b><i data-lucide="chevron-left" class="hs-me-chevron"></i></a>').join('')+'<button id="me-logout"><span><img class="hs-me-custom-icon hs-me-custom-icon-row" src="assets/me-page/تسجيل الخروج Picsart_26-12-10_09-59-59-068.png" alt=""></span><b>تسجيل الخروج</b><i data-lucide="chevron-left" class="hs-me-chevron"></i></button></section><div class="hs-me-footer">H A M S A T <i>✦</i></div></main>';
 icons_(); loadProfileStats(p.uuid,false);
 const copy=$('[data-copy-public-id]');if(copy)copy.onclick=async()=>{const value=String(p.publicId||'');if(!value){toast('لا يوجد UID لنسخه','error');return;}try{await navigator.clipboard.writeText(value);toast('تم نسخ UID');}catch(_){const field=document.createElement('textarea');field.value=value;field.setAttribute('readonly','');field.style.position='fixed';field.style.opacity='0';document.body.appendChild(field);field.select();const copied=document.execCommand('copy');field.remove();toast(copied?'تم نسخ UID':'تعذّر النسخ؛ حددي UID وانسخيه يدوياً',copied?'':'error');}};
 const openProfileEditor=()=>openSheet('<h2 class="text-lg font-bold mb-3">تعديل الملف الشخصي</h2>'+profileForm(p,false),sheet=>bindProfileForm(sheet,()=>{closeSheet();toast('تم حفظ الملف الشخصي');meScreen();}));$('#me-edit-profile').onclick=openProfileEditor;$('#me-edit-profile-action')?.addEventListener('click',openProfileEditor);
 $('#me-checkin').onclick=dailyCheckinSheet;
 $('#me-spin-info').onclick=()=>toast('عجلة الحظ ونظام الماس والسحب لم تُفعّل بعد، ولن نعرض رصيداً أو هدف سحب غير حقيقي.');
 $('#me-logout').onclick=()=>openSheet('<h2 class="font-bold mb-2">تسجيل الخروج</h2><p class="text-sm mb-4">هل تريدين تسجيل الخروج من همسات؟</p><div class="grid grid-cols-2 gap-2"><button data-close class="btn-ghost">إلغاء</button><button id="confirm-me-logout" class="btn-danger">تسجيل الخروج</button></div>',s=>s.querySelector('#confirm-me-logout').onclick=signOut);
 document.querySelectorAll('[data-profile-stat-go]').forEach(x=>x.onclick=()=>location.hash='#/friends');
}
function levelsScreen(){
 const p=state.profile||{};
 const cards=[
  ['level','المستوى العام',p.level??'—','التقدم العام للحساب'],
  ['mic','الكاريزما',p.charismaLevel??'—','نشاطك وتفاعلك في همسات'],
  ['diamond','الثروة',p.wealthLevel??'—','مستوى الثروة المعتمد من الخادم'],
  ['vip','VIP',p.vipLevel>0?'VIP '+p.vipLevel:'غير مشترك','عضوية VIP الحالية']
 ];
 mePage('المستويات','<section class="hs-levels-page" dir="rtl"><div class="hs-levels-intro"><small>HAMSAT LEVEL CENTER</small><h2>مستوياتك وإنجازاتك</h2><p>تعرض هذه الصفحة المستويات المسجلة فعلياً في حسابك.</p></div><div class="hs-levels-grid">'+cards.map(x=>'<article class="hs-level-card"><span><svg class="hs-me-asset-icon"><use href="assets/me-icons.svg?v=20261203-3d-icons-v3#'+x[0]+'"></use></svg></span><small>'+x[1]+'</small><b>'+x[2]+'</b><p>'+x[3]+'</p></article>').join('')+'</div><a href="#/charisma" class="hs-levels-ranking">عرض ترتيب الكاريزما <i data-lucide="chevron-left"></i></a></section>');
}
async function dailyCheckinSheet(){
 let wallet=state.wallet;
 try { const result=await api.wallet(); wallet=result.wallet; state.wallet=wallet; } catch(error) { toast(error.message||'تعذّر تحميل حالة المكافأة','error'); return; }
 const canClaim=!wallet?.nextDailyAt||Date.now()>=wallet.nextDailyAt;
 const status=canClaim?'يمكنكِ تأكيد استلام مكافأة الدخول الحالية.':'تم استلام مكافأة اليوم بالفعل.';
 const html=`<section class="hs-daily-reward" dir="rtl">
  <button type="button" class="hs-daily-close" data-close aria-label="إغلاق">×</button>
  <div class="hs-daily-gift" aria-hidden="true"><span class="hs-daily-coin c1">✦</span><span class="hs-daily-coin c2">✧</span><span class="hs-daily-box">🎁</span></div>
  <p class="hs-daily-kicker">HAMSAT DAILY GIFT</p><h2>مكافأة الدخول اليومي</h2>
  <p class="hs-daily-status">${status}</p>
  <div class="hs-daily-reward-value"><span>✦</span><b>مكافأتك اليومية</b><small>تُحدَّد قيمتها من الخادم عند الاستلام</small></div>
  <button type="button" id="daily-weekly-open" class="hs-daily-more">عرض سجل الحضور الأسبوعي</button><button type="button" id="daily-more-rewards" class="hs-daily-more">المزيد من المكافآت</button>
  <button type="button" id="daily-confirm" class="hs-daily-confirm" ${canClaim?'':'disabled'}>${canClaim?'تأكيد واستلام':'تم الاستلام'}</button>
  <p class="hs-daily-foot">يتم تسجيل الاستلام مرة واحدة وفق توقيت الخادم</p>
 </section>`;
 openSheet(html,root=>{
  root.querySelector('#daily-more-rewards').onclick=()=>{closeSheet();location.hash='#/tasks';};
  root.querySelector('#daily-weekly-open').onclick=()=>weeklyCheckinSheet();
  root.querySelector('#daily-confirm').onclick=async event=>{
   const button=event.currentTarget;button.disabled=true;
   try{const result=await api.claimDaily();state.wallet=result.wallet;closeSheet();toast('تم تأكيد استلام مكافأة الدخول');if(location.hash==='#/wallet')drawWallet();else if(location.hash==='#/me')meScreen();}
   catch(error){toast(error.message||'تعذّر استلام المكافأة','error');button.disabled=false;}
  };
 });
}
function weeklyCheckinSheet(){
 const days=['السبت','الأحد','الإثنين','الثلاثاء','الأربعاء','الخميس','الجمعة'];
 const html=`<section class="hs-weekly-checkin" dir="rtl">
  <button type="button" class="hs-daily-close" data-close aria-label="إغلاق">×</button>
  <div class="hs-weekly-head"><span>✦</span><small>HAMSAT WEEKLY STREAK</small><h2>تسجيل الحضور الأسبوعي</h2><p>سبعة أيام من النشاط والاستمرارية</p></div>
  <div class="hs-weekly-rings" aria-hidden="true"><i></i><i></i><i></i></div>
  <div class="hs-weekly-grid">${days.map((day,index)=>`<article class="hs-weekly-day ${index===6?'hs-weekly-day-last':''}"><small>${day}</small><b>${index+1}</b><span>بانتظار المزامنة</span></article>`).join('')}</div>
  <p class="hs-weekly-note">لم يتم ربط سجل الأيام المتتالية بالخادم بعد؛ لذلك لا نعرض أياماً مكتملة أو مكافآت غير مؤكدة.</p>
  <button type="button" class="hs-weekly-disabled" disabled>تسجيل الحضور الأسبوعي غير متاح حالياً</button>
 </section>`;
 openSheet(html);
}
function mePage(title,body){screen.innerHTML=header(title)+'<main class="hs-me-subpage" dir="rtl">'+body+'</main>';icons_();}
async function cpHouseScreen(){
 mePage('المنزل CP','<section class="hs-cp-house"><button id="cp-help" class="hs-cp-help">؟</button><div class="hs-cp-palace">🏰</div><div class="hs-cp-mascot">🥺</div><h2>ليس لديكِ CP بعد</h2><p>ابحثي عن شخص مميز وابدئي مساحة مشتركة.</p><a href="#/friends" class="hs-cp-meet">للقاء أصدقاء جدد</a></section>');
 $('#cp-help').onclick=()=>openSheet('<h2 class="font-bold">مساحة CP</h2><p class="text-sm">مساحة مشتركة بينك وبين صديق بعد قبول الدعوة.</p>');
 try{const r=await api.coupleSpace(state.profile.uuid);if(r.space&&r.partner){$('.hs-cp-house h2').textContent=r.space.status==='active'?'لديكِ مساحة CP':'دعوة CP بانتظار الرد';$('.hs-cp-house p').textContent=r.partner.displayName||'شريك CP';}}catch(e){console.warn(e);}
}
function honorScreen(){
 mePage('ميدالية الشرف','<section class="hs-honor-page"><div class="hs-honor-medal">🏅</div><h2>ميدالية الشرف</h2><div class="hs-honor-slots">'+Array.from({length:5},()=>'<span>＋</span>').join('')+'</div><div class="hs-honor-counters"><span><b>C</b><small>0</small></span><span><b>B</b><small>0</small></span><span><b>A</b><small>0</small></span><span><b>S</b><small>0</small></span></div><div class="hs-honor-tabs"><button class="active" data-honor="achievement">ميداليات الإنجاز</button><button data-honor="activity">ميداليات النشاط</button></div><div class="hs-honor-empty">لا توجد ميداليات مسجلة بعد.</div></section>');
 document.querySelectorAll('[data-honor]').forEach(b=>b.onclick=()=>{document.querySelectorAll('[data-honor]').forEach(x=>x.classList.toggle('active',x===b));$('.hs-honor-empty').textContent=b.dataset.honor==='achievement'?'لا توجد ميداليات إنجاز بعد.':'لا توجد ميداليات نشاط بعد.';});
}
async function charismaRankingScreen(){
  screen.innerHTML=header('ترتيب الكاريزما')+'<div id="hs-charisma-ranking" class="p-4 space-y-3">'+loading()+'</div>';icons_();
  const root=$('#hs-charisma-ranking');
  try{
    const {charisma=[]}=await api.partyLeaderboardData();
    root.innerHTML=charisma.length?charisma.map((p,i)=>'<article class="hs-charisma-rank-row"><span class="hs-charisma-rank-medal">'+(['🥇','🥈','🥉'][i]||'✦')+'</span>'+avatar(p,46)+'<div class="hs-charisma-rank-name"><b>'+esc(p.displayName||'عضو')+'</b><small>UID: '+esc(p.publicId||'—')+'</small></div><strong>'+num(p.charismaLevel||1)+'</strong></article>').join(''):'<div class="card p-5 text-center text-sm">لا توجد بيانات كافية للترتيب بعد.</div>';
  }catch(error){root.innerHTML=emptyBox('wifi-off','تعذّر تحميل الترتيب',error.message||'حاولي لاحقاً');}
  icons_();
}
function familyScreen(){
 mePage('ترتيب العائلة للشهر','<section class="hs-family-page"><div class="hs-family-countdown">الوقت المتبقي <b>— : — : —</b></div><h2>أفضل العائلات</h2><div class="hs-family-podium"><div class="hs-family-place second"><span>🥈</span><b>TOP 2</b><small>— EXP</small></div><div class="hs-family-place first"><span>👑</span><b>TOP 1</b><small>— EXP</small></div><div class="hs-family-place third"><span>🥉</span><b>TOP 3</b><small>— EXP</small></div></div><p class="hs-family-empty">ترتيب العائلات يحتاج إلى ربط بيانات الخادم.</p><div class="hs-family-actions"><button id="family-create">إنشاء</button><button id="family-join">إنضم إلى</button></div></section>');
 $('#family-create').onclick=()=>toast('خدمة إنشاء العائلات غير مربوطة بالخادم بعد.');$('#family-join').onclick=()=>toast('خدمة العائلات غير مربوطة بالخادم بعد.');
}
function tasksScreen(){
 mePage('مركز المهام',`<section class="hs-tasks-v2" dir="rtl">
  <header class="hs-tasks-hero"><small>HAMSAT REWARDS</small><h2>مركز المهام</h2><p>تابعي إنجازك واجمعي المكافآت المتاحة</p><div class="hs-tasks-reset"><span>⏳</span><div><small>إعادة ضبط المهام اليومية</small><b>يُحدَّد حسب توقيت الخادم</b></div></div></header>
  <div class="hs-tasks-summary"><div><small>إنجاز اليوم</small><b>—</b><em>بانتظار ربط سجل المهام</em></div><div><small>إنجاز الأسبوع</small><b>—</b><em>بانتظار ربط سجل المهام</em></div></div>
  <div class="hs-tasks-switch"><button type="button" class="active" data-task-kind="daily">يومياً</button><button type="button" data-task-kind="host">المضيف</button></div>
  <div class="hs-tasks-list"><article class="hs-task-v2-card"><span class="hs-task-v2-icon">🎙️</span><div class="hs-task-v2-copy"><b>نشاط الغرفة الصوتية</b><small>سيظهر تقدم وقت المايك بعد ربط سجل النشاط</small><div class="hs-task-v2-track"><i></i></div></div><span class="hs-task-v2-state">غير متاح</span></article>
   <article class="hs-task-v2-card"><span class="hs-task-v2-icon">🎁</span><div class="hs-task-v2-copy"><b>مكافآت المهام</b><small>قيمة المكافأة وشروطها تُحمّل من الخادم</small><div class="hs-task-v2-track"><i></i></div></div><span class="hs-task-v2-state">قريباً</span></article>
  </div>
  <p class="hs-tasks-safe-note">لن تظهر أرقام تقدم أو ماسات تقديرية. ستُفعّل أزرار «لإكمال» و«استلام» بعد ربط شروط المهمة ومكافأتها والتحقق منها على الخادم.</p>
 </section>`);
 document.querySelectorAll('[data-task-kind]').forEach(button=>button.onclick=()=>{document.querySelectorAll('[data-task-kind]').forEach(item=>item.classList.toggle('active',item===button));});
}
async function hostDataScreen(){
 const profile=state.profile||{};
 mePage('بيانات المضيف',`<section class="hs-host-v2" dir="rtl">
  <header class="hs-host-v2-hero"><div class="hs-host-v2-identity">${avatar(profile,64)}<div><b>${esc(profile.displayName||'عضو همسات')}</b><small>UID: ${esc(profile.publicId||'—')}</small></div></div><span class="hs-host-v2-status">جارٍ التحقق من حالة الاستضافة</span><p>حالة الوكالة: <b id="hs-host-agency-status">جارٍ التحميل</b></p><p>توقيت التقارير: <b>UTC</b></p><div class="hs-host-v2-salary"><small>الراتب الأساسي بالساعة</small><strong>غير متاح</strong><span>تُعرض التعرفة بعد اعتماد سياسة الرواتب وربط سجل الاستحقاقات</span></div><div class="hs-host-v2-progress"><div><small>التقدم إلى المستوى التالي</small><b>غير متاح</b></div><i></i></div><button type="button" id="hs-host-claim" disabled>المطالبة بالراتب — غير مفعّل</button></header>
  <div class="hs-host-v2-toolbar"><h3>ملخص الماسات</h3><button type="button" id="host-range">آخر 7 أيام ▾</button></div>
  <div class="hs-host-v2-grid"><article><small>إجمالي الدخل</small><b id="hs-host-income">—</b></article><article><small>الاستهلاك</small><b>—</b></article><article><small>الهدايا</small><b id="hs-host-gifts">—</b></article><article><small>الراتب الأساسي</small><b>—</b></article><article><small>المهام</small><b>—</b></article></div>
  <p class="hs-host-v2-note">لا يوجد حالياً سجل موثوق مستقل للراتب الأساسي أو الماسات أو المطالبات. لن نعتبر عملات الهدايا راتباً، ولن نسمح بالمطالبة حتى اعتماد سياسة الصرف وربط سجل مالي آمن.</p>
 </section>`);
 $('#host-range').onclick=()=>openSheet('<h2 class="font-bold mb-3">فترة التقرير</h2><div class="grid grid-cols-2 gap-2"><button class="btn-ghost" data-close>7 أيام</button><button class="btn-ghost" data-close>30 يوماً</button><button class="btn-ghost" data-close>هذا الشهر</button><button class="btn-ghost" data-close>الشهر السابق</button></div>');
 try{
  const result=await api.myAgencies();
  const agency=(result.agencies||[]).find(item=>['hosts','both'].includes(item.agency_type));
  const status=$('#hs-host-agency-status');
  if(status)status.textContent=agency?(agency.status==='active'?'وكالة مرتبطة':String(agency.status||'حالة غير محددة')):'لا يوجد وكيل';
  if(agency){
   // Existing agency gift totals are Coins, not Diamonds or salary; keep financial cards unfilled until dedicated ledgers exist.
   await api.agencyHostStats(agency.id);
  }
 }catch(error){const status=$('#hs-host-agency-status');if(status)status.textContent='تعذّر تحميل الحالة';console.warn('Host dashboard load failed',error);}
}
async function dmPrivacySettingsSheet(){
  let settings;
  try{settings=await api.dmPrivacySettings();}
  catch(error){toast('تعذر تحميل خصوصية الرسائل: '+error.message,'error');return;}
  const html='<h2 class="text-lg font-bold mb-3">خصوصية الرسائل</h2><form id="dm-privacy-form" class="space-y-4"><label class="label">من يستطيع بدء محادثة معي<select class="field" name="who_can_message"><option value="everyone">الجميع</option><option value="friends">الأصدقاء فقط</option><option value="nobody">لا أحد</option></select></label><label class="flex items-center gap-3"><input type="checkbox" name="show_online"><span>إظهار حالة الاتصال</span></label><label class="flex items-center gap-3"><input type="checkbox" name="read_receipts"><span>إرسال تأكيد قراءة الرسائل</span></label><button type="submit" class="btn-gold w-full">حفظ إعدادات الخصوصية</button></form>';
  openSheet(html,sheet=>{
    const form=sheet.querySelector('#dm-privacy-form');form.elements.who_can_message.value=settings.who_can_message||'everyone';form.elements.show_online.checked=settings.show_online!==false;form.elements.read_receipts.checked=settings.read_receipts!==false;
    form.onsubmit=async e=>{e.preventDefault();const b=form.querySelector('button');b.disabled=true;try{await api.saveDmPrivacySettings({who_can_message:form.elements.who_can_message.value,show_online:form.elements.show_online.checked,read_receipts:form.elements.read_receipts.checked});closeSheet();toast('تم حفظ خصوصية الرسائل');}catch(error){toast(error.message,'error');b.disabled=false;}};
  });
}
function settingsScreen(){
 const items=[['bell','إشعار الرسالة','notify'],['link','ربط الحساب','bind'],['languages','إعداد اللغة','language'],['info','حول','about'],['message-square','التعليقات والاقتراحات','feedback'],['ban','القائمة السوداء','blacklist'],['shield-check','بيان الخصوصية','privacy'],['message-square-lock','خصوصية الرسائل','dm-privacy']];
 mePage('إعدادات','<section class="hs-settings-page">'+items.map(x=>'<button data-setting="'+x[2]+'"><i data-lucide="'+x[0]+'"></i><b>'+x[1]+'</b><i data-lucide="chevron-left" class="hs-me-chevron"></i></button>').join('')+'<button id="settings-logout" class="hs-settings-logout">تسجيل الخروج</button></section>');
 document.querySelectorAll('[data-setting]').forEach(b=>b.onclick=()=>{const k=b.dataset.setting;if(k==='notify'){const on=localStorage.getItem('hamsat:message-notifications')!=='off';localStorage.setItem('hamsat:message-notifications',on?'off':'on');toast(on?'تم إيقاف التفضيل المحلي':'تم تفعيل التفضيل المحلي');}else if(k==='feedback')location.hash='#/feedback';else if(k==='dm-privacy')void dmPrivacySettingsSheet();else if(k==='language')openSheet('<h2 class="font-bold mb-3">إعداد اللغة</h2><button class="btn-gold w-full" data-close>العربية</button>');else openSheet('<h2 class="font-bold mb-2">'+(k==='privacy'?'بيان الخصوصية':k==='blacklist'?'القائمة السوداء':k==='about'?'حول همسات':'ربط الحساب')+'</h2><p class="text-sm">هذه الخدمة تحتاج إلى ربط إعداداتها بالخادم.</p>');});
 $('#settings-logout').onclick=()=>openSheet('<h2 class="font-bold mb-3">تسجيل الخروج</h2><button id="settings-confirm-out" class="btn-danger w-full">تأكيد تسجيل الخروج</button>',s=>s.querySelector('#settings-confirm-out').onclick=signOut);
}
function feedbackScreen(){
 mePage('التعليقات والاقتراحات','<form id="me-feedback-form" class="hs-feedback-page"><label>نوع الملاحظة<select name="type" class="field"><option>اقتراح</option><option>مشكلة تقنية</option><option>شكوى</option></select></label><label>التفاصيل<textarea name="body" class="field" rows="5" required minlength="5" maxlength="1500" placeholder="اكتبي ملاحظتك"></textarea></label><button class="btn-gold w-full" type="submit">إرسال</button><p class="hs-task-note">نستقبل ملاحظتك ونحفظها لفريق همسات لمراجعتها.</p></form>');
 const form=$('#me-feedback-form');
 form.onsubmit=async e=>{
  e.preventDefault();
  const button=form.querySelector('button[type="submit"]');
  const body=form.elements.body.value.trim();
  if(body.length<5){toast('اكتبي ملاحظة من 5 أحرف على الأقل.','error');return;}
  button.disabled=true;
  try{
   await api.submitFeedback(form.elements.type.value,body);
   form.reset();
   toast('تم إرسال ملاحظتك بنجاح، شكرًا لمساعدتنا.');
  }catch(error){toast(error.message||'تعذّر إرسال الملاحظة.','error');}
  finally{button.disabled=false;}
 };
}
async function inventoryScreen(){
 mePage('الحقيبة','<div id="me-inventory" class="hs-inventory-list">جارٍ تحميل المقتنيات…</div>');
 const root=$('#me-inventory');if(!root)return;
 const renderItems=async()=>{
  const result=await api.inventory(),items=result.items||[];
  const entrances=items.filter(item=>item.item_type==='entrance');
  const others=items.filter(item=>item.item_type!=='entrance');
  const equippedId=state.profile?.equippedEntranceId||null;
  const duration=item=>item.expiresAt?(new Date(item.expiresAt).getTime()<=Date.now()?'انتهت الصلاحية':'تنتهي في '+new Date(item.expiresAt).toLocaleDateString('ar-DZ')):(Number(item.duration_days)>0?num(item.duration_days)+' يوم':'دائمة');
  root.innerHTML='<section class="hs-entrance-inventory"><header><span>HAMSAT · ROYAL ENTRANCES</span><h2>دخولياتي الملكية</h2><p>اختاري دخولية واحدة ليراها أعضاء الغرفة عند انضمامك، أو اخلعيها للدخول بشكل عادي.</p></header>'+(entrances.length?'<div class="hs-entrance-inventory-grid">'+entrances.map(item=>{
   const active=String(equippedId||'')===String(item.id);
   const expired=Boolean(item.expiresAt&&new Date(item.expiresAt).getTime()<=Date.now());
   const url=safeGiftAssetUrl(item.animation_url||'');
   const isVideo=url&&/\.(mp4|webm|mov)(?:[?#]|$)/i.test(url);
   const visual=isVideo?'<video src="'+esc(url)+'" muted loop autoplay playsinline preload="metadata"></video>':item.image_url?'<img src="'+esc(item.image_url)+'" alt="">':'<span class="hs-entrance-inventory-fallback">✦</span>';
   return '<article class="hs-entrance-inventory-card '+(active?'is-equipped':'')+'"><div class="hs-entrance-inventory-art">'+visual+'</div><div class="hs-entrance-inventory-copy"><b>'+esc(item.name)+'</b><small>'+esc(duration(item))+'</small><em>'+(active?'مرتداة الآن':'في الحقيبة')+'</em></div><button type="button" data-entrance-toggle="'+esc(item.id)+'" data-equipped="'+active+'" '+(expired&&!active?'disabled':'')+'>'+(active?'خلع الدخولية':expired?'منتهية الصلاحية':'ارتداء')+'</button></article>';
  }).join('')+'</div>':'<div class="hs-entrance-inventory-empty"><span>♛</span><b>لا توجد دخوليات في حقيبتك بعد</b><small>عندما تمنحك الإدارة دخولية فيديو ستظهر هنا مباشرة.</small><a href="#/shop">استكشاف المتجر والمقتنيات</a></div>')+'</section>'+
  (others.length?'<section class="hs-inventory-other"><h3>مقتنيات أخرى</h3>'+others.map(item=>'<article><b>'+esc(item.name)+'</b><small>'+esc(item.item_type||'عنصر')+'</small></article>').join('')+'</section>':'');
  root.querySelectorAll('[data-entrance-toggle]').forEach(button=>button.onclick=async()=>{
   const id=button.dataset.entranceToggle,wasEquipped=button.dataset.equipped==='true';
   button.disabled=true;
   try{
    if(wasEquipped)await api.unequipShopItem('entrance');else await api.equipShopItem(id);
    const me=await api.me();state.profile=me.profile;state.wallet=me.wallet||state.wallet;
    toast(wasEquipped?'تم خلع الدخولية. ستدخلين الغرف بشكل عادي.':'تم ارتداء الدخولية. ستظهر عند دخولك الغرف.');
    await renderItems();
   }catch(error){toast(error.message||'تعذر تحديث الدخولية.','error');button.disabled=false;}
  });
  icons_();
 };
 try{await renderItems();}catch(error){root.textContent=error.message||'تعذر تحميل الحقيبة.';}
}

async function userScreen(handle) {
  if (handle === state.profile?.handle) { location.hash = '#/me'; return; }
  screen.innerHTML = header('الملف الشخصي', `<button onclick="history.back()" class="p-2 -ml-2"><i data-lucide="arrow-left" class="w-5 h-5"></i></button>`) + `<div id="user-body">${loading()}</div>`;
  icons_();
  let profile;
  try {
    ({ profile } = await api.user(handle));
    if (profile?.uuid === state.profile?.uuid) { location.hash = '#/me'; return; }
    $('#user-body').innerHTML = `<div class="fade-in">${profileView(profile, false)}</div>`;
  } catch (e) { $('#user-body').innerHTML = `<div class="p-5">${emptyBox('user-x', 'المستخدم غير موجود', e.message)}</div>`; }
  icons_();
  if (profile) { loadProfileStats(profile.uuid, true); loadProfileRewards(profile.uuid,profile); bindProfileSocial(profile,false); }
  const idCopy=$('[data-copy-public-id]');
  if(idCopy) idCopy.onclick=async()=>{try{await navigator.clipboard.writeText(profile.publicId);toast('تم نسخ ID المستخدم');}catch(e){toast(profile.publicId);}};

  if(profile){
    try{
      const blockState=await api.blockState(profile.uuid),blockBtn=$('#block-user');
      if(blockBtn){blockBtn.textContent=blockState.blocked?'إلغاء الحظر':'حظر المستخدم';blockBtn.onclick=async()=>{try{if(blockState.blocked){await api.unblockUser(profile.publicId);toast('تم إلغاء الحظر');}else{if(!confirm('هل تريدين حظر هذا المستخدم؟ لن تتمكني من مراسلته ما دام الحظر مفعلاً.'))return;await api.blockUser(profile.publicId);toast('تم حظر المستخدم');}userScreen(handle);}catch(e){toast(e.message,'error');}};}
      const reportBtn=$('#report-user');if(reportBtn)reportBtn.onclick=()=>openSheet('<h2 class="text-lg font-bold mb-3">الإبلاغ عن حساب</h2><form id="report-user-form" class="space-y-3"><label class="label">سبب البلاغ<select class="field" name="reason"><option>إساءة أو مضايقة</option><option>انتحال شخصية</option><option>محتوى غير مناسب</option><option>احتيال أو طلب أموال</option><option>رسائل مزعجة</option><option>سبب آخر</option></select></label><label class="label">تفاصيل إضافية<textarea class="field" name="details" rows="3" maxlength="2000" placeholder="اكتبي ما حدث باختصار"></textarea></label><button class="btn-gold w-full" type="submit">إرسال البلاغ</button></form>',sheet=>{sheet.querySelector('#report-user-form').onsubmit=async e=>{e.preventDefault();const f=e.currentTarget,b=f.querySelector('button');b.disabled=true;try{await api.reportUser(profile.publicId,f.elements.reason.value,f.elements.details.value);closeSheet();toast('تم إرسال البلاغ إلى الإدارة');}catch(err){toast(err.message,'error');b.disabled=false;}};});
      const status=await api.friendState(profile.uuid), req=status.request;
      const friendBtn=$('#friend-action'), followBtn=$('#follow-action');
      if(req?.status==='accepted') friendBtn.textContent='✓ صديق';
      else if(req?.status==='pending'&&req.sender_id===state.profile.uuid){friendBtn.textContent='تم إرسال الطلب';friendBtn.disabled=true;}
      else if(req?.status==='pending'&&req.receiver_id===state.profile.uuid){friendBtn.textContent='قبول طلب الصداقة';friendBtn.onclick=async()=>{try{await api.respondFriendRequest(req.id,true);toast('أصبحتم أصدقاء');userScreen(handle);}catch(e){toast(e.message,'error');}};}
      else friendBtn.onclick=async()=>{friendBtn.disabled=true;try{await api.sendFriendRequest(profile.uuid);friendBtn.textContent='تم إرسال الطلب';toast('تم إرسال طلب الصداقة');}catch(e){toast(e.message,'error');friendBtn.disabled=false;}};
      followBtn.textContent=status.following?'إلغاء المتابعة':'متابعة';
      followBtn.onclick=async()=>{try{if(status.following)await api.unfollowUser(profile.uuid);else await api.followUser(profile.uuid);toast(status.following?'تم إلغاء المتابعة':'بدأتِ متابعة هذا المستخدم');userScreen(handle);}catch(e){toast(e.message,'error');}};
    }catch(e){toast(e.message,'error');}
  }
  const messageButton = $('#send-message');
  if (messageButton) messageButton.onclick = async () => {
    try { const result = await api.startConversation(profile.uuid); location.hash = '#/dm/' + result.conversationId; }
    catch (err) { toast(err.message, 'error'); }
  };
  const giftButton = $('#send-gift');
  if (giftButton) giftButton.onclick = async () => {
    try {
      if (!state.gifts) state.gifts = (await api.gifts()).gifts;
      const options = state.gifts.map(g => `<option value="${esc(g.id)}">${esc(g.name)} — ${num(g.price)} عملة</option>`).join('');
      openSheet(`
        <h2 class="text-lg font-bold mb-2">إرسال هدية إلى ${esc(profile.displayName)}</h2>
        <p class="text-xs text-[#a993c8] mb-4">رصيدك الحالي: ${num(state.wallet?.balance)} عملة</p>
        <form id="gift-send-form" class="space-y-4">
          <div><label class="label">اختاري الهدية</label><select name="giftId" class="field">${options}</select></div>
          <div><label class="label">الكمية</label><input name="quantity" class="field" type="number" min="1" max="100" value="1" required></div>
          <button type="submit" class="btn-gold w-full"><i data-lucide="send" class="w-5 h-5"></i>تأكيد الإرسال</button>
        </form>`, sheet => {
          const form = sheet.querySelector('#gift-send-form');
          let directGiftRequestId = null;
          let directGiftRequestSignature = null;
          form.onsubmit = async e => {
            e.preventDefault();
            const button = form.querySelector('[type="submit"]');
            const values = Object.fromEntries(new FormData(form));
            const quantity = Number(values.quantity);
            const signature = JSON.stringify([profile.uuid, values.giftId, quantity]);
            if (directGiftRequestId && directGiftRequestSignature !== signature) {
              toast('لم يتأكد الإرسال السابق بعد. أعيدي المحاولة بنفس الهدية والكمية أو أغلقي النافذة وافتحيها لبدء طلب جديد.', 'error');
              return;
            }
            if (!directGiftRequestId) {
              directGiftRequestId = crypto.randomUUID();
              directGiftRequestSignature = signature;
            }
            button.disabled = true;
            try {
              // Keep the same request UUID across retries, including wallet refresh failures.
              await api.sendGift(profile.uuid, values.giftId, quantity, directGiftRequestId);
              state.wallet = (await api.wallet()).wallet;
              const sentGift = state.gifts.find(g => g.id === values.giftId);
              closeSheet();
              showGiftCelebration(sentGift, quantity);
              toast('تم إرسال الهدية بنجاح');
              render();
            } catch (err) {
              toast(err.message, 'error');
              button.disabled = false;
            }
          };
        });
    } catch (err) { toast(err.message, 'error'); }
  };
}


async function friendsScreen(){
  screen.innerHTML=header('الأصدقاء والمتابعة')+`
    <div class="p-4 space-y-4 fade-in">
      <div class="card p-4"><h2 class="font-bold text-gold-300 mb-2">ابحثي عن الأعضاء</h2><input id="friend-search" class="field" placeholder="الاسم أو اسم المستخدم أو HAMSAT-ID..." autocomplete="off"><div id="friend-search-results" class="space-y-2 mt-3"></div></div>
      <section><div class="flex justify-between items-center mb-2"><h3 class="font-bold">طلبات الصداقة</h3><span id="friend-request-count" class="text-xs text-gold-300"></span></div><div id="friend-requests" class="space-y-2">${loading()}</div></section>
      <section><h3 class="font-bold mb-2">أصدقائي</h3><div id="friends-list" class="space-y-2">${loading()}</div></section>
    </div>`;
  icons_();
  const requestsRoot=$('#friend-requests'),friendsRoot=$('#friends-list'),searchRoot=$('#friend-search-results');
  const [requestResult,friendsResult]=await Promise.allSettled([api.friendRequests(),api.friends()]);
  if(requestResult.status==='fulfilled'){
    const requests=requestResult.value;
    $('#friend-request-count').textContent=requests.incoming.length+' واردة';
    requestsRoot.innerHTML=requests.incoming.length?requests.incoming.map(x=>`<div class="card p-3 flex items-center gap-2">${avatar(x.user,42)}<div class="flex-1 min-w-0"><b>${esc(x.user.displayName)}</b><small class="block text-xs opacity-70">@${esc(x.user.handle)} · ${esc(x.user.publicId || "")}</small></div><button class="btn-gold px-3 py-2 text-xs" data-accept="${esc(x.id)}">قبول</button><button class="btn-ghost px-3 py-2 text-xs" data-reject="${esc(x.id)}">رفض</button></div>`).join(''):'<p class="text-sm opacity-70 p-3">لا توجد طلبات جديدة.</p>';
    requestsRoot.querySelectorAll('[data-accept]').forEach(b=>b.onclick=async()=>{try{await api.respondFriendRequest(b.dataset.accept,true);toast('تمت إضافة الصديق');friendsScreen();}catch(e){toast(e.message,'error');}});
    requestsRoot.querySelectorAll('[data-reject]').forEach(b=>b.onclick=async()=>{try{await api.respondFriendRequest(b.dataset.reject,false);toast('تم رفض الطلب');friendsScreen();}catch(e){toast(e.message,'error');}});
  }else{requestsRoot.innerHTML=emptyBox('wifi-off','تعذّر تحميل الطلبات',requestResult.reason?.message||'حاولي مجدداً');}
  if(friendsResult.status==='fulfilled'){
    const friends=friendsResult.value.friends||[];
    friendsRoot.innerHTML=friends.length?friends.map(u=>`<a href="#/u/${encodeURIComponent(u.publicId || u.handle)}" class="card p-3 flex items-center gap-3">${avatar(u,44)}<span class="flex-1 min-w-0"><b class="block">${esc(u.displayName)}</b><small class="opacity-70">@${esc(u.handle)}</small></span><span class="text-xs text-gold-300">عرض الملف ←</span></a>`).join(''):'<p class="text-sm opacity-70 p-3">لا توجد صداقات مؤكدة بعد. ستظهر هنا الحسابات التي تقبلين طلب صداقتها أو تقبل طلبك.</p>';
  }else{friendsRoot.innerHTML=emptyBox('wifi-off','تعذّر تحميل الأصدقاء',friendsResult.reason?.message||'حاولي مجدداً');}
  let searchTimer;
  $('#friend-search').oninput=()=>{
    clearTimeout(searchTimer);const term=$('#friend-search').value.trim();
    if(term.length<2){searchRoot.innerHTML='';return;}
    searchTimer=setTimeout(async()=>{
      try{
        const {users}=await api.searchUsers(term);
        searchRoot.innerHTML=users.length?users.map(u=>`<div class="flex items-center gap-2 py-3 border-b border-white/5"><a class="flex items-center gap-3 flex-1 min-w-0 text-right" href="#/u/${encodeURIComponent(u.publicId || u.handle)}">${avatar(u,44)}<span class="min-w-0"><b class="block truncate">${esc(u.displayName || 'عضو جديد')}</b><small class="opacity-70 block truncate">${u.handle?'@'+esc(u.handle)+' · ':''}${esc(u.publicId || '')}</small><small class="text-gold-300">عرض الحساب</small></span></a><button class="btn-gold px-3 py-2 text-xs shrink-0" data-quick-add="${esc(u.uuid)}">إضافة صديق</button></div>`).join(''):'<p class="text-xs opacity-70">لم نعثر على مستخدم بهذا الاسم أو الرقم.</p>';
        searchRoot.querySelectorAll('[data-quick-add]').forEach(b=>b.onclick=async()=>{
          const targetId=b.dataset.quickAdd;
          b.disabled=true;
          try{
            const status=await api.friendState(targetId), req=status.request;
            if(req?.status==='accepted'){b.textContent='✓ صديق';return;}
            if(req?.status==='pending'&&req.sender_id===state.profile.uuid){b.textContent='تم الإرسال';return;}
            if(req?.status==='pending'&&req.receiver_id===state.profile.uuid){
              await api.respondFriendRequest(req.id,true);b.textContent='✓ صديق';toast('تم قبول طلب الصداقة');
            }else{
              await api.sendFriendRequest(targetId);b.textContent='تم إرسال الطلب';toast('تم إرسال طلب الصداقة');
            }
          }catch(e){toast(e.message,'error');b.disabled=false;}
        });
      }catch(e){searchRoot.innerHTML='<p class="text-xs text-red-300">'+esc(e.message)+'</p>';}
    },250);
  };
}

async function refreshBottomUnreadBadge(){
 const badge=document.querySelector('#tabbar [data-unread-badge]');if(!badge||!state.account)return;
 try{const result=await api.conversations();const count=(result.conversations||[]).reduce((sum,item)=>sum+Number(item.unread||0),0);badge.textContent=count>99?'99+':String(count);badge.hidden=count<1;badge.setAttribute('aria-label',count+' رسائل غير مقروءة');}
 catch(_){badge.hidden=true;}
}
/* ---------- router ---------- */
async function inviteScreen() {
  const inviteUrl=location.origin+location.pathname+'#/u/'+encodeURIComponent(state.profile?.handle||'');
  screen.innerHTML=header('دعوة الأصدقاء')+`<section class="hs-coming-soon"><span><i data-lucide="user-plus"></i></span><h2>ادعي أصدقاءك إلى همسات</h2><p>شاركي رابط ملفك الشخصي حتى يتمكن أصدقاؤك من العثور عليك والانضمام إلى مجتمع HAMSAT.</p><button type="button" id="copy-invite-link" class="btn-gold">نسخ رابط الدعوة</button><small>نظام مكافآت الإحالة غير مفعّل حالياً.</small></section>`;
  icons_();
  $('#copy-invite-link').onclick=async()=>{try{await navigator.clipboard.writeText(inviteUrl);toast('تم نسخ رابط ملفك لمشاركته');}catch(e){toast(inviteUrl);}};
}
function comingSoonScreen(route) {
  const pages={moments:['لحظة','مساحة الصور واليوميات ومشاركة اللحظات مع المجتمع','images'],aristocracy:['الأرستقراطية VIP','عضويات كبار الشخصيات ومزاياها الحصرية','crown'],tasks:['المهام','التحديات اليومية والأسبوعية ومكافآت النشاط','target'],agency:['مركز الوكالة','إدارة المضيفين والوكلاء والتقارير','building-2'],family:['العائلة','مجتمعك ومجموعتك داخل همسات','users-round'],invite:['دعوة الأصدقاء','شاركي رابط ملفك وادعي أصدقاءك إلى همسات','user-plus']};
  const [title,description,icon]=pages[route]||['قريباً','هذه الميزة قيد التجهيز','sparkles'];
  screen.innerHTML=header(title)+`<section class="hs-coming-soon"><span><i data-lucide="${icon}"></i></span><h2>${title}</h2><p>${description}</p><small>نعمل على تجهيزها لتكون جزءاً من تجربة HAMSAT</small><a href="#/me" class="btn-gold">العودة إلى حسابي</a></section>`;
  icons_();
}
async function render() {
  closeSheet();
  if (!state.account) return welcomeScreen();
  if (!state.profile) return onboardingScreen();

  const [path, query] = (location.hash.slice(1) || '/home').split('?');
  const params = new URLSearchParams(query || '');
  const parts = path.split('/').filter(Boolean);
  const route = parts[0] || 'home';

  closeSideMenu();
  tabbar.classList.remove('hidden');
  screen.className = 'flex-1 flex flex-col has-tabbar';
  const activeTab = route === 'inbox' || route === 'dm' ? 'messages' : route === 'activities' ? 'discover' : ['rooms','home','recent-rooms','charisma'].includes(route) ? 'home' : route;
  tabbar.querySelectorAll('.tab').forEach(t => t.classList.toggle('active', t.dataset.tab === activeTab));
  refreshBottomUnreadBadge();
  window.scrollTo(0, 0);

  try {


async function agencyScreen(){
  screen.innerHTML=header('مركز الوكالة')+'<div class="p-4" id="agency-root">'+loading()+'</div>';icons_();
  const root=$('#agency-root');
  try{
    const {agencies}=await api.myAgencies();
    if(!agencies.length){root.innerHTML=emptyBox('building-2','لا توجد وكالة مرتبطة بحسابك','إذا كنتِ صاحبة وكالة أو وكيلة، يجب أن تضيف الإدارة حسابك إلى الوكالة أولاً.');return;}
    const agency=agencies[0],role=agency.memberRole,canManage=role==='owner'||role==='manager',canRecharge=['owner','manager','agent'].includes(role)&&['recharge','both'].includes(agency.agency_type);
    const [finance,rechargeData,packageData,memberData,hostStatsData]=await Promise.all([api.agencyFinance(agency.id,canManage),canRecharge?api.agencyRecharges(agency.id):Promise.resolve({recharges:[]}),api.topupPackages(),canManage?api.agencyMembers(agency.id):Promise.resolve({members:[]}),(agency.agency_type==='hosts'||agency.agency_type==='both')?api.agencyHostStats(agency.id).catch(()=>({stats:[]})):Promise.resolve({stats:[]})]);
    const packages=packageData.packages||[],recharges=rechargeData.recharges||[],members=memberData.members||[],hostStats=hostStatsData.stats||[];
    const hostGroups=Object.values(hostStats.reduce((acc,x)=>{const id=x.host_id;if(!acc[id])acc[id]={profile:x.profile,live_seconds:0,gift_coins:0,session_count:0};acc[id].live_seconds+=Number(x.live_seconds||0);acc[id].gift_coins+=Number(x.gift_coins||0);acc[id].session_count+=Number(x.session_count||0);return acc;},{}));
    root.innerHTML='<div class="space-y-4">'+
      '<section class="card p-4"><div class="flex items-center justify-between gap-3"><div><small class="text-amber-300">HAMSAT AGENCY</small><h2 class="text-xl font-bold mt-1">'+esc(agency.name)+'</h2><p class="text-xs opacity-70 mt-1">'+(agency.agency_type==='recharge'?'وكالة شحن':agency.agency_type==='hosts'?'وكالة مضيفين':'وكالة شحن ومضيفين')+' · '+(role==='owner'?'المالكة':role==='manager'?'مديرة':role==='agent'?'وكيلة':'مضيفة')+'</p></div><span class="pill">'+esc(agency.status)+'</span></div></section>'+
      '<div class="grid grid-cols-2 gap-3">'+(canManage?'<div class="card p-3"><small>رصيد الوكالة</small><b class="block text-lg text-amber-300 mt-1">'+num(finance.agencyBalance||0)+' دج</b></div>':'')+'<div class="card p-3"><small>عمولتي</small><b class="block text-lg text-amber-300 mt-1">'+num(finance.agentBalance||0)+' دج</b></div></div>'+
      (canRecharge?'<section class="card p-4"><h3 class="font-bold mb-3">شحن لاعب عبر الوكالة</h3><form id="agency-recharge-form" class="space-y-3"><label class="block text-sm">المعرّف العام للاعب<input class="field mt-1" name="public_id" type="number" required placeholder="أدخلي ID اللاعب"></label><label class="block text-sm">باقة الشحن<select class="field mt-1" name="package_id" required>'+packages.map(p=>'<option value="'+esc(p.id)+'">'+esc(p.name)+' · '+num(p.coins)+' عملة · '+num(p.price_dzd)+' دج</option>').join('')+'</select></label><label class="block text-sm">طريقة استلام الدفع<input class="field mt-1" name="payment_method" required placeholder="نقداً أو طريقة الدفع المتفق عليها"></label><label class="block text-sm">مرجع/رقم الإيصال<input class="field mt-1" name="payment_reference" required minlength="4" placeholder="رقم الإيصال لمنع التكرار"></label><button class="btn-gold w-full" type="submit" '+(!packages.length?'disabled':'')+'>تأكيد الشحن وإضافة العملات</button><p class="text-[10px] opacity-60">لا تؤكدي العملية إلا بعد استلام المبلغ فعلياً. سيتم تسجيلها في سجل الوكالة ومحفظة اللاعب.</p></form></section>':'')+
      (canManage?'<section class="card p-4"><h3 class="font-bold mb-3">إضافة وكيل أو مضيف</h3><form id="agency-add-member-form" class="space-y-3"><label class="block text-sm">المعرّف العام للمستخدم<input class="field mt-1" name="public_id" type="number" required></label><label class="block text-sm">الدور<select class="field mt-1" name="role"><option value="agent">وكيل شحن</option><option value="host">مضيف</option><option value="support">دعم</option><option value="manager">مدير</option></select></label><button class="btn w-full" type="submit">إضافة العضو</button></form><div class="mt-3 space-y-2">'+members.map(m=>'<div class="item"><div><b>'+esc(m.profile?.display_name||m.profile?.handle||'عضو')+'</b><p class="text-xs opacity-60">#'+esc(m.profile?.public_id||'—')+' · '+esc(m.member_role)+'</p></div>'+(m.member_role==='owner'?'':'<button type="button" class="ghost text-xs" data-agency-remove="'+esc(m.profile?.public_id||'')+'">إزالة</button>')+'</div>').join('')+'</div></section>':'')+
      '<section class="card p-4"><h3 class="font-bold mb-3">آخر عمليات الشحن</h3><div class="space-y-2">'+(recharges.length?recharges.map(x=>'<div class="item"><div><b>'+num(x.coins)+' عملة</b><p class="text-xs opacity-70">اللاعب #'+esc(x.target?.public_id||'—')+' · '+num(x.price_dzd)+' دج · '+esc(x.payment_method)+'</p><small class="opacity-50">'+timeAgo(new Date(x.created_at).getTime())+'</small></div><span class="pill">مكتملة</span></div>').join(''):'<p class="text-xs opacity-60">لا توجد عمليات شحن بعد.</p>')+'</div></section>'+
      (agency.agency_type==='hosts'||agency.agency_type==='both'?'<section class="card p-4"><h3 class="font-bold mb-3">أداء المضيفين</h3><div class="grid grid-cols-2 gap-3 mb-3"><div class="rounded-xl bg-white/5 p-3"><small>ساعات البث المسجلة</small><b class="block text-lg text-amber-300">'+num(Math.floor(hostGroups.reduce((n,x)=>n+x.live_seconds,0)/3600))+' س</b></div><div class="rounded-xl bg-white/5 p-3"><small>عملات الهدايا</small><b class="block text-lg text-amber-300">'+num(hostGroups.reduce((n,x)=>n+x.gift_coins,0))+'</b></div></div><div class="space-y-2">'+(hostGroups.length?hostGroups.map(x=>'<div class="item"><div><b>'+esc(x.profile?.display_name||x.profile?.handle||'مضيفة')+'</b><p class="text-xs opacity-70">'+num(Math.floor(x.live_seconds/3600))+' ساعة · '+num(x.session_count)+' جلسة</p></div><strong class="text-amber-300">'+num(x.gift_coins)+'</strong></div>').join(''):'<p class="text-xs opacity-60">لا توجد جلسات أو هدايا مسجلة بعد.</p>')+'</div></section>':'')+
      '</div>';
    const rechargeForm=$('#agency-recharge-form');if(rechargeForm)rechargeForm.onsubmit=async e=>{e.preventDefault();const f=e.currentTarget,b=f.querySelector('button[type=submit]');b.disabled=true;try{const result=await api.agentRechargeUser(agency.id,Number(f.elements.public_id.value),f.elements.package_id.value,f.elements.payment_method.value.trim(),f.elements.payment_reference.value.trim());toast('تم شحن '+num(result.coins)+' عملة بنجاح');await agencyScreen();}catch(err){toast(err.message,'error');}finally{b.disabled=false;}};
    const memberForm=$('#agency-add-member-form');if(memberForm)memberForm.onsubmit=async e=>{e.preventDefault();const f=e.currentTarget,b=f.querySelector('button[type=submit]');b.disabled=true;try{await api.agencyAddMember(agency.id,Number(f.elements.public_id.value),f.elements.role.value);toast('تمت إضافة العضو');await agencyScreen();}catch(err){toast(err.message,'error');}finally{b.disabled=false;}};
    root.querySelectorAll('[data-agency-remove]').forEach(b=>b.onclick=async()=>{if(!confirm('هل تريدين إزالة هذا العضو من الوكالة؟'))return;try{await api.agencyRemoveMember(agency.id,Number(b.dataset.agencyRemove));toast('تمت إزالة العضو');await agencyScreen();}catch(err){toast(err.message,'error');}});
  }catch(e){root.innerHTML=emptyBox('triangle-alert','تعذّر تحميل مركز الوكالة',e.message);}
}
async function notificationsScreen() {
  screen.innerHTML = header('الإشعارات', '<button id="read-all" class="text-xs text-amber-300">تحديد الكل كمقروء</button>') + `<div class="p-4 space-y-3" id="notifications-list">${loading()}</div>`;
  icons_();
  const root=$('#notifications-list');
  let refreshing=false, refreshQueued=false;
  const refresh=async()=>{
    if(!root?.isConnected)return;
    if(refreshing){refreshQueued=true;return;}
    refreshing=true;
    try{
      const {notifications}=await api.notifications();
      if(!root.isConnected)return;
      root.innerHTML=notifications.length?notifications.map(n=>`
        <a href="${esc(n.target_url||'#/home')}" data-notification="${esc(n.id)}" class="card p-3 flex gap-3 items-start ${n.read_at?'opacity-70':'border border-amber-400/40'}">
          <span class="w-10 h-10 rounded-full bg-[#302713] text-amber-300 flex items-center justify-center"><i data-lucide="${n.type==='gift'?'gift':n.type==='message'?'message-circle':'bell'}"></i></span>
          <span class="flex-1 min-w-0"><b class="block">${esc(n.title)}</b><span class="block text-sm text-[#bba9d6]">${esc(n.body||'')}</span><small class="text-[10px] opacity-60">${timeAgo(new Date(n.created_at).getTime())}</small></span>
          ${n.read_at?'':'<span class="w-2 h-2 rounded-full bg-amber-400 mt-2"></span>'}
        </a>`).join(''):emptyBox('bell','لا توجد إشعارات','ستظهر هنا رسائل الأعضاء والهدايا الجديدة.');
      root.querySelectorAll('[data-notification]').forEach(el=>el.addEventListener('click',()=>api.markNotificationRead(el.dataset.notification).catch(()=>{})));
      icons_();
    }finally{
      refreshing=false;
      if(refreshQueued){refreshQueued=false;refresh();}
    }
  };
  const channel=await api.subscribeNotifications(()=>refresh().catch(e=>console.warn('Notifications refresh:',e.message)));
  window.addEventListener('hashchange',()=>api.unsubscribeRoomChannel(channel),{once:true});
  await refresh();
  $('#read-all').onclick=async()=>{try{await api.markAllNotificationsRead();await refresh();}catch(e){toast(e.message,'error');}};
}
async function inboxScreen() {
  screen.innerHTML = header('الرسائل الخاصة', '<a href="#/friends" class="text-xs text-gold-300">اكتشاف الأعضاء</a>') + `
    <div class="hs-inbox-page"><div class="hs-inbox-intro"><span>HAMSAT · PRIVATE</span><h2>مساحتك الخاصة للحديث</h2><p>محادثاتك تبقى بينك وبين الشخص الذي تراسلينه، بعيداً عن الغرف.</p></div><div id="inbox-list" class="hs-inbox-list">${loading()}</div></div>`;
  icons_();
  const root=$('#inbox-list');
  let refreshing=false, refreshQueued=false;
  const refresh=async()=>{
    if(!root?.isConnected)return;
    if(refreshing){refreshQueued=true;return;}
    refreshing=true;
    try{
      const {conversations=[]}=await api.conversations();
      if(!root.isConnected)return;
      root.innerHTML=conversations.length?conversations.map(c=>`
        <a href="#/dm/${encodeURIComponent(c.id)}" class="hs-inbox-row">
          ${avatar(c.other,52)}
          <div class="min-w-0 flex-1"><div class="hs-inbox-name">${esc(c.other.displayName||c.other.handle)}</div>
          <div class="hs-inbox-preview">${esc(c.lastMessage||'ابدئي المحادثة')}</div></div>
          <div class="hs-inbox-trailing">${c.unread?`<span>${num(c.unread)}</span>`:''}<small>${timeAgo(new Date(c.updatedAt).getTime())}</small></div>
        </a>`).join(''):emptyBox('message-circle','لا توجد محادثات بعد','افتحي ملف أي عضو واضغطي «رسالة خاصة» لبدء محادثة لا يراها الآخرون.');
      icons_();
    }catch(e){if(root?.isConnected)root.innerHTML=emptyBox('wifi-off','تعذّر تحميل المحادثات',e.message);}
    finally{
      refreshing=false;
      if(refreshQueued&&root?.isConnected){refreshQueued=false;void refresh();}
    }
  };
  // Subscribe before the first fetch so an incoming message cannot land in
  // the gap between rendering the initial inbox and opening the channel.
  const channel=api.subscribeInbox(payload=>{
    void refresh();
    const incoming=payload?.eventType==='INSERT'&&payload?.new?.sender_id&&payload.new.sender_id!==state.account?.id;
    if(incoming&&localStorage.getItem('hamsat:message-notifications')!=='off')toast('وصلتك رسالة جديدة');
  },status=>{if(status!=='SUBSCRIBED'&&root?.isConnected)void refresh();});
  // Realtime can disconnect on mobile networks; refresh while visible as a safe fallback.
  const inboxPoll=window.setInterval(()=>{if(root?.isConnected&&document.visibilityState!=='hidden')void refresh();},15000);
  window.addEventListener('hashchange',()=>{window.clearInterval(inboxPoll);api.unsubscribeRoomChannel(channel);},{once:true});
  await refresh();
}
async function directMessageScreen(conversationId) {
  let conversation=null;
  try { const list=await api.conversations(); conversation=list.conversations.find(c=>String(c.id)===String(conversationId))||null; } catch(e) { toast(e.message,'error'); }
  const person=conversation?.other;
  screen.innerHTML = header(person?.displayName || 'محادثة خاصة', '<a href="#/inbox" class="text-xs text-gold-300">كل الرسائل</a>') + `
    <div class="hs-dm-page"><div class="hs-dm-person">${person?avatar(person,48):'<span class="hs-dm-avatar">✦</span>'}<div><b>${esc(person?.displayName||'محادثة خاصة')}</b><small>محادثة خاصة · خارج الغرف</small></div><a id="dm-open-profile" href="#/u/${encodeURIComponent(person?.handle||'')}" aria-label="عرض الملف الشخصي"><i data-lucide="user-round"></i></a><button type="button" id="dm-block-user" aria-label="حظر المستخدم"><i data-lucide="shield-ban"></i></button></div>
      <div id="dm-messages" class="hs-dm-messages">${loading()}</div>
      <div id="dm-attachment-preview" class="hs-dm-attachment-preview hidden"></div><form id="dm-form" class="hs-dm-compose"><input name="body" maxlength="2000" placeholder="اكتبي رسالتك هنا..." autocomplete="off"><input id="dm-file" type="file" accept="image/jpeg,image/png,image/webp" hidden><button type="button" id="dm-attach" aria-label="إرفاق صورة"><i data-lucide="paperclip"></i></button><button type="button" id="dm-record" aria-label="اضغطي مطولاً لتسجيل رسالة صوتية"><i data-lucide="mic"></i></button><button type="submit" aria-label="إرسال"><i data-lucide="send"></i></button></form>
    </div>`;
  icons_();
  const root=$('#dm-messages'), form=$('#dm-form'),fileInput=$('#dm-file'),attachButton=$('#dm-attach'),recordButton=$('#dm-record'),attachmentPreview=$('#dm-attachment-preview');
  const dmBlockButton=$('#dm-block-user');
  if(dmBlockButton&&person?.publicId)dmBlockButton.onclick=async()=>{if(!confirm('هل تريدين حظر هذا المستخدم؟ ستتوقف الرسائل بينكما.'))return;dmBlockButton.disabled=true;try{await api.blockUser(person.publicId);toast('تم حظر المستخدم');location.hash='#/inbox';}catch(error){toast(error.message,'error');dmBlockButton.disabled=false;}};

  let drawing=false, drawQueued=false,selectedAttachment=null,attachmentDurationMs=null,attachmentPreviewUrl=null,mediaRecorder=null,recorderStream=null,recordingStartedAt=0,stopRecordingRequested=false,recordChunks=[];
  const clearAttachment=()=>{selectedAttachment=null;attachmentDurationMs=null;if(attachmentPreviewUrl)URL.revokeObjectURL(attachmentPreviewUrl);attachmentPreviewUrl=null;if(attachmentPreview){attachmentPreview.classList.add('hidden');attachmentPreview.innerHTML='';}if(fileInput)fileInput.value='';};
  const showAttachment=(file,isVoice=false)=>{
    selectedAttachment=file;if(attachmentPreviewUrl)URL.revokeObjectURL(attachmentPreviewUrl);attachmentPreviewUrl=null;if(!isVoice)attachmentPreviewUrl=URL.createObjectURL(file);attachmentPreview.classList.remove('hidden');
    attachmentPreview.innerHTML=(isVoice?'<span>🎙️ رسالة صوتية جاهزة للإرسال</span>':'<img src="'+esc(attachmentPreviewUrl)+'" alt="معاينة المرفق">')+'<button type="button" id="dm-remove-attachment" aria-label="إزالة المرفق">×</button>';
    $('#dm-remove-attachment').onclick=clearAttachment;
  };
  attachButton.onclick=()=>fileInput.click();
  fileInput.onchange=()=>{const file=fileInput.files?.[0];if(!file)return;if(!['image/jpeg','image/png','image/webp'].includes(file.type)||file.size>5*1024*1024){toast('اختاري صورة JPG أو PNG أو WEBP بحجم لا يتجاوز 5 ميغابايت','error');clearAttachment();return;}showAttachment(file,false);};
  const startVoiceRecording=async()=>{
    if(mediaRecorder?.state==='recording')return;
    if(!navigator.mediaDevices?.getUserMedia||!window.MediaRecorder){toast('تسجيل الرسائل الصوتية غير مدعوم في هذا المتصفح.','error');return;}
    try{
      recorderStream=await navigator.mediaDevices.getUserMedia({audio:true});
      const mimeType=MediaRecorder.isTypeSupported('audio/webm')?'audio/webm':MediaRecorder.isTypeSupported('audio/ogg')?'audio/ogg':'';
      mediaRecorder=new MediaRecorder(recorderStream,mimeType?{mimeType}:{});
      recordChunks=[];recordingStartedAt=Date.now();stopRecordingRequested=false;
      const recorder=mediaRecorder;
      recorder.ondataavailable=event=>{if(event.data?.size)recordChunks.push(event.data);};
      recorder.onstop=()=>{
        const mime=(recorder.mimeType||'audio/webm').split(';')[0],ext=mime.includes('ogg')?'ogg':'webm';
        const blob=new Blob(recordChunks,{type:mime});
        if(blob.size){selectedAttachment=new File([blob],'voice-'+Date.now()+'.'+ext,{type:mime});attachmentDurationMs=Math.max(1000,Date.now()-recordingStartedAt);showAttachment(selectedAttachment,true);}
        recorderStream?.getTracks().forEach(track=>track.stop());recorderStream=null;mediaRecorder=null;recordButton.classList.remove('recording');recordButton.innerHTML='<i data-lucide="mic"></i>';icons_();
      };
      recorder.start();recordButton.classList.add('recording');recordButton.innerHTML='<i data-lucide="square"></i>';icons_();
      if(stopRecordingRequested)recorder.stop();
    }catch(error){recorderStream?.getTracks().forEach(track=>track.stop());recorderStream=null;mediaRecorder=null;toast('تعذر تشغيل الميكروفون: '+(error.message||'تحققي من الإذن'),'error');}
  };
  const stopVoiceRecording=()=>{if(mediaRecorder?.state==='recording')mediaRecorder.stop();else stopRecordingRequested=true;};
  recordButton.onpointerdown=event=>{event.preventDefault();void startVoiceRecording();};
  recordButton.onpointerup=event=>{event.preventDefault();stopVoiceRecording();};
  recordButton.onpointercancel=stopVoiceRecording;
  recordButton.onpointerleave=()=>{if(mediaRecorder?.state==='recording')stopVoiceRecording();};

  const draw=async()=>{
    if(!root?.isConnected)return;
    if(drawing){drawQueued=true;return;}
    drawing=true;
    try{
      const {messages=[]}=await api.directMessages(conversationId);
      if(!root.isConnected)return;
      root.innerHTML=messages.map(m=>{
        const mine=m.sender_id===state.account.id,person=m.profile||(mine?state.profile:conversation?.other);
        let content=m.is_deleted?'<span class="hs-dm-deleted">تم حذف هذه الرسالة</span>':m.message_type==='image'&&m.media_url?'<img class="hs-dm-image" src="'+esc(m.media_url)+'" alt="صورة مرفقة" loading="lazy">':m.message_type==='voice'&&m.media_url?'<audio class="hs-dm-audio" src="'+esc(m.media_url)+'" controls preload="metadata"></audio>':esc(m.body);
        return '<div class="hs-dm-line '+(mine?'mine':'theirs')+'">'+avatar(person,30)+'<div class="hs-dm-bubble">'+content+'<small>'+timeAgo(new Date(m.created_at).getTime())+(mine?(m.read_at?' · تمت القراءة':' · تم الإرسال'):'')+'</small><button type="button" class="hs-dm-message-options" data-dm-options="'+esc(m.id)+'" aria-label="خيارات الرسالة">⋯</button></div></div>';
      }).join('')||'<div class="hs-dm-empty"><span>✧</span><b>أول رسالة بينكما</b><small>ابدئي الحديث، وستظهر الردود هنا مباشرة.</small></div>';
      root.querySelectorAll('[data-dm-options]').forEach(button=>button.onclick=()=>{
        const message=messages.find(x=>String(x.id)===button.dataset.dmOptions);if(!message)return;
        const mine=message.sender_id===state.account.id,canDeleteAll=mine&&!message.is_deleted&&(Date.now()-new Date(message.created_at).getTime()<=5*60*1000);
        const content='<h3 class="text-lg font-bold mb-3">خيارات الرسالة</h3><button type="button" id="dm-delete-me" class="btn-ghost w-full mb-2">حذف لدي فقط</button>'+(canDeleteAll?'<button type="button" id="dm-delete-all" class="btn-ghost w-full mb-2">حذف لدى الجميع</button>':'')+(!mine?'<form id="dm-report-form" class="space-y-2"><label class="label">سبب الإبلاغ<select class="field" name="reason"><option value="spam">رسائل مزعجة</option><option value="harassment">إساءة أو مضايقة</option><option value="inappropriate">محتوى غير مناسب</option><option value="other">سبب آخر</option></select></label><textarea class="field" name="details" rows="2" maxlength="1000" placeholder="تفاصيل إضافية"></textarea><button class="btn-gold w-full" type="submit">إبلاغ عن الرسالة</button></form>':'');
        openSheet(content,sheet=>{
          sheet.querySelector('#dm-delete-me').onclick=async()=>{try{await api.deleteDirectMessage(message.id,'me');closeSheet();await draw();}catch(e){toast(e.message,'error');}};
          const all=sheet.querySelector('#dm-delete-all');if(all)all.onclick=async()=>{if(!confirm('حذف الرسالة لدى الطرفين؟'))return;try{await api.deleteDirectMessage(message.id,'all');closeSheet();await draw();}catch(e){toast(e.message,'error');}};
          const report=sheet.querySelector('#dm-report-form');if(report)report.onsubmit=async e=>{e.preventDefault();const b=report.querySelector('button');b.disabled=true;try{await api.reportDirectMessage(message.id,message.sender_id,report.elements.reason.value,report.elements.details.value);closeSheet();toast('تم إرسال البلاغ للإدارة');}catch(err){toast(err.message,'error');b.disabled=false;}};
        });
      });
      root.scrollTop=root.scrollHeight;
    }finally{
      drawing=false;
      if(drawQueued&&root?.isConnected){drawQueued=false;void draw().catch(e=>toast(e.message,'error'));}
    }
  };
  // Listen first; the queued refresh below also coalesces bursts of realtime
  // INSERT/UPDATE events instead of silently dropping them during a fetch.
  const channel=api.subscribeDirectMessages(conversationId,()=>void draw().catch(e=>toast(e.message,'error')),status=>{if(status!=='SUBSCRIBED'&&root?.isConnected)void draw().catch(e=>console.warn('DM fallback refresh failed:',e));});
  // Keep incoming messages visible if a mobile connection drops Realtime events.
  const dmPoll=window.setInterval(()=>{if(root?.isConnected&&document.visibilityState!=='hidden')void draw().catch(e=>console.warn('DM fallback refresh failed:',e));},12000);
  window.addEventListener('hashchange',()=>{window.clearInterval(dmPoll);api.unsubscribeRoomChannel(channel);},{once:true});
  await draw();
  form.onsubmit=async e=>{
    e.preventDefault();const input=form.elements.body,button=form.querySelector('button[type=submit]');if(!input.value.trim()&&!selectedAttachment)return;button.disabled=true;
    try{
      let attachment=null;
      if(selectedAttachment){attachment=await api.uploadPrivateDMMedia(selectedAttachment,conversationId);if(attachment.type==='voice')attachment.durationMs=attachmentDurationMs;}
      await api.sendDirectMessage(conversationId,input.value,attachment);input.value='';clearAttachment();await draw();
    }catch(err){toast(err.message,'error');}
    finally{button.disabled=false;input.focus();}
  };
}

    if (route === 'notifications') await notificationsScreen();
    else if (route === 'games') await gamesScreen();
    else if (route === 'inbox') await inboxScreen();
    else if (route === 'friends') await friendsScreen();
    else if (route === 'dm' && parts[1]) await directMessageScreen(decodeURIComponent(parts[1]));
    else if (route === 'rooms') await homeScreen(params);
    else if (route === 'recent-rooms') await recentRoomsScreen(params);
    else if (route === 'gifts') await giftsScreen();
    else if (route === 'shop') await shopScreen();
    else if (route === 'wallet') await walletScreen();
    else if (route === 'me') meScreen();
    else if (route === 'cp') await cpHouseScreen();
    else if (route === 'honor') honorScreen();
    else if (route === 'levels') levelsScreen();
    else if (route === 'family') familyScreen();
    else if (route === 'tasks') tasksScreen();
    else if (route === 'host-data') await hostDataScreen();
    else if (route === 'settings') settingsScreen();
    else if (route === 'feedback') feedbackScreen();
    else if (route === 'inventory') inventoryScreen();
    else if (route === 'invite') await inviteScreen();
    else if (route === 'moments') await momentsFeedScreen();
    else if (route === 'bookmarks') await bookmarksScreen();
    else if (route === 'hashtag' && parts[1]) await hashtagScreen(decodeURIComponent(parts[1]));
    else if (route === 'activities') await activitiesScreen();
    else if (route === 'charisma') await charismaRankingScreen();
    else if (route === 'agency') await agencyScreen();
    else if (route === 'aristocracy') comingSoonScreen(route);
    else if (route === 'u' && parts[1]) await userScreen(decodeURIComponent(parts[1]));
    else await homeScreen();
  } catch (e) {
    screen.innerHTML = `<div class="p-5">${emptyBox('triangle-alert', 'حدث خطأ', e.message)}</div>`;
    icons_();
  }
}


async function activitiesScreen() {
  screen.innerHTML = header('الأنشطة', '<a href="#/recent-rooms" class="text-xs text-gold-300">غرفي الأخيرة</a>') + `
    <section class="hs-activities-page">
      <div class="hs-activities-hero"><small>H A M S A T · DISCOVER</small><h2>عالم همسات مليء بالحياة</h2><p>اكتشفي الفعاليات والغرف والأصدقاء الجدد</p></div>
      <div class="hs-activity-banners">
        <a href="#/games" class="hs-activity-banner hs-activity-games"><span><small>PLAY & WIN</small><b>تحديات وألعاب</b><em>ادخلي أجواء المنافسة</em></span><i data-lucide="gamepad-2"></i></a>
        <a href="#/moments" class="hs-activity-banner hs-activity-moments"><span><small>SHARE YOUR MOMENT</small><b>لحظات الأصدقاء</b><em>شاهدي وشاركي أجمل اللحظات</em></span><i data-lucide="images"></i></a>
        <a href="#/wallet" class="hs-activity-banner hs-activity-rewards"><span><small>DAILY REWARDS</small><b>مكافآت همسات</b><em>تابعي رصيدك ومكافآتك</em></span><i data-lucide="gift"></i></a>
      </div>
      <div class="hs-activities-section-head"><div><small>LIVE NOW</small><h3>أحدث الغرف</h3></div><button id="activities-refresh" type="button" aria-label="تحديث الغرف"><i data-lucide="refresh-cw"></i></button></div>
      <div id="activities-latest-rooms" class="hs-home-room-list space-y-3"><div class="skeleton h-36"></div></div>
    </section>`;
  icons_();
  const root = $('#activities-latest-rooms');
  const load = async () => {
    root.innerHTML = loading();
    try {
      const { rooms = [] } = await api.rooms();
      const latest = rooms.slice(0, 8);
      root.innerHTML = latest.length ? latest.map(roomCard).join('') : emptyBox('audio-lines', 'لا توجد غرف مباشرة الآن', 'يمكنك إنشاء غرفة والبدء باستقبال الأصدقاء.');
      bindRoomCards(root, latest);
      icons_();
    } catch (error) {
      root.innerHTML = emptyBox('wifi-off', 'تعذّر تحميل الغرف', error.message || 'حاولي مرة أخرى');
      icons_();
    }
  };
  $('#activities-refresh').onclick = load;
  await load();
}

async function momentsFeedScreen() {
  const categories=[['all','الكل'],['entertainment','الترفيه'],['daily','الحياة اليومية'],['travel','السفر'],['music','الموسيقى'],['love','الحب'],['humor','الفكاهة'],['gaming','الألعاب'],['other','أخرى']];
  const tabs=[['trending','رائج'],['latest','الأحدث'],['following','متابعة']];
  screen.innerHTML=header('اللحظات','<a href="#/notifications" class="text-xs text-gold-300">الإشعارات</a>')+`
    <section class="hs-moments-feed-page">
      <nav class="hs-moments-tabs" aria-label="ترتيب اللحظات">${tabs.map(([id,label])=>'<button type="button" data-moment-tab="'+id+'" class="'+(id==='trending'?'active':'')+'">'+label+'</button>').join('')}</nav>
      <div class="hs-moments-categories" aria-label="تصنيفات اللحظات">${categories.map(([id,label])=>'<button type="button" data-moment-category="'+id+'" class="'+(id==='all'?'active':'')+'">'+label+'</button>').join('')}</div><div class="hs-moment-autoplay-row"><span>تشغيل الفيديو تلقائياً</span><button type="button" id="hs-moment-autoplay-settings">إعدادات التشغيل</button></div>
      <section id="hs-moment-create-panel" class="hs-moment-create-panel hidden">
        <form id="hs-moment-create-form">
          <label class="hs-moment-upload" for="hs-moment-media"><i data-lucide="image-plus"></i><span>أضيفي صورة أو فيديو</span><input id="hs-moment-media" name="media" type="file" accept="image/jpeg,image/png,image/webp,video/mp4,video/webm,video/quicktime" hidden></label>
          <div id="hs-moment-media-preview" class="hs-moment-image-preview hidden"></div>
          <textarea name="body" maxlength="500" placeholder="اكتبي ما تريدين مشاركته... أضيفي #هاشتاغ" rows="4"></textarea>
          <label class="hs-moment-location"><i data-lucide="map-pin"></i><input name="location" maxlength="120" placeholder="أضيفي المكان (اختياري)"></label>
          <div class="hs-moment-form-options">
            <label>من يستطيع المشاهدة<select name="visibility"><option value="public">الجميع</option><option value="followers">المتابعون</option><option value="friends">الأصدقاء</option><option value="private">أنا فقط</option></select></label>
            <label>من يستطيع التعليق<select name="commentPolicy"><option value="everyone">الجميع</option><option value="followers">المتابعون</option><option value="friends">الأصدقاء</option><option value="disabled">إيقاف التعليقات</option></select></label>
            <label>التصنيف<select name="category">${categories.map(([id,label])=>'<option value="'+id+'">'+label+'</option>').join('')}</select></label>
          </div>
          <button type="submit" class="btn-gold w-full"><i data-lucide="send"></i> نشر اللحظة</button>
        </form>
      </section>
      <button type="button" id="hs-moment-open-create" class="hs-moment-fab" aria-label="نشر لحظة"><i data-lucide="plus"></i></button>
      <div class="hs-moments-feed-list" id="hs-moments-feed-list"><div class="hs-moment-empty">جارٍ تحميل اللحظات…</div></div>
      <div id="hs-moments-sentinel" class="hs-moments-sentinel" aria-hidden="true"></div>
    </section>`;
  icons_();
  const host=$('#hs-moments-feed-list'),createPanel=$('#hs-moment-create-panel'),createForm=$('#hs-moment-create-form');
  const mediaInput=createForm.elements.media,preview=$('#hs-moment-media-preview');
  let currentTab='trending',currentCategory='all',feedItems=[],cursor=null,loadingFeed=false,hasMore=true,selectedMedia=null,previewUrl=null;
  let viewObserver=null,feedObserver=null;const countedViews=new Set();
  const closePreview=()=>{if(previewUrl)URL.revokeObjectURL(previewUrl);previewUrl=null;selectedMedia=null;preview.classList.add('hidden');preview.innerHTML='';mediaInput.value='';};
  const showCreate=show=>{createPanel.classList.toggle('hidden',!show);$('#hs-moment-open-create').classList.toggle('hidden',show);if(show)createForm.elements.body.focus();};
  $('#hs-moment-open-create').onclick=()=>showCreate(true);
  const autoplayMode=()=>localStorage.getItem('hamsat:moments-autoplay')||'wifi';
  const canAutoplay=()=>{const mode=autoplayMode();if(mode==='always')return true;if(mode==='off')return false;return navigator.connection?.type==='wifi';};
  $('#hs-moment-autoplay-settings').onclick=()=>openSheet('<h3 class="font-bold mb-3">تشغيل الفيديو تلقائياً</h3><div class="space-y-2"><button type="button" class="btn-ghost w-full" data-autoplay="always">دائماً</button><button type="button" class="btn-ghost w-full" data-autoplay="wifi">عبر Wi-Fi فقط</button><button type="button" class="btn-ghost w-full" data-autoplay="off">إيقاف التشغيل التلقائي</button></div>',sheet=>sheet.querySelectorAll('[data-autoplay]').forEach(button=>button.onclick=()=>{localStorage.setItem('hamsat:moments-autoplay',button.dataset.autoplay);closeSheet();toast('تم حفظ إعداد تشغيل الفيديو');observeCards();}));

  mediaInput.onchange=()=>{
    const file=mediaInput.files?.[0];if(!file)return;
    const isVideo=file.type.startsWith('video/');
    const allowed=isVideo?['video/mp4','video/webm','video/quicktime']:['image/jpeg','image/png','image/webp'];
    if(!allowed.includes(file.type)){toast('صيغة الملف غير مدعومة','error');closePreview();return;}
    const max=isVideo?50*1024*1024:5*1024*1024;
    if(file.size>max){toast(isVideo?'حجم الفيديو يجب ألا يتجاوز 50 ميغابايت':'حجم الصورة يجب ألا يتجاوز 5 ميغابايت','error');closePreview();return;}
    selectedMedia=file;if(previewUrl)URL.revokeObjectURL(previewUrl);previewUrl=URL.createObjectURL(file);preview.classList.remove('hidden');
    preview.innerHTML=(isVideo?'<video src="'+esc(previewUrl)+'" controls muted playsinline></video>':'<img src="'+esc(previewUrl)+'" alt="معاينة الصورة">')+'<button type="button" id="hs-moment-remove-media" aria-label="إزالة الملف">×</button>';
    $('#hs-moment-remove-media').onclick=closePreview;
  };
  createForm.onsubmit=async event=>{
    event.preventDefault();const button=createForm.querySelector('[type=submit]'),body=createForm.elements.body.value.trim(),locationText=createForm.elements.location.value.trim();
    if(!body&&!selectedMedia){toast('أضيفي نصاً أو صورة أو فيديو قبل النشر','error');return;}
    button.disabled=true;button.textContent='جارٍ رفع ونشر اللحظة...';
    try{
      let imageUrl=null,videoUrl=null;
      if(selectedMedia){const uploaded=await api.uploadMedia(selectedMedia,'moments');if(uploaded.type==='video')videoUrl=uploaded.url;else imageUrl=uploaded.url;}
      await api.createMoment(body,imageUrl,locationText,{videoUrl,visibility:createForm.elements.visibility.value,commentPolicy:createForm.elements.commentPolicy.value,category:createForm.elements.category.value});
      createForm.reset();closePreview();showCreate(false);toast('تم نشر اللحظة');await refresh(true);
    }catch(error){toast(error.message||'تعذر نشر اللحظة','error');}
    finally{button.disabled=false;button.innerHTML='<i data-lucide="send"></i> نشر اللحظة';icons_();}
  };
  const renderText=text=>esc(text||'').replace(/#([\w\u0600-\u06FF]+)/g,(match,tag)=>'<a class="hs-moment-hashtag" href="#/hashtag/'+encodeURIComponent(tag)+'">#'+tag+'</a>');
  const openMomentOptions=moment=>{
    const own=moment.user_id===state.account?.id;
    const content=own?`<h3 class="text-lg font-bold mb-3">إدارة اللحظة</h3><form id="hs-moment-edit-form" class="space-y-3"><label class="label">النص<textarea class="field" name="body" rows="3" maxlength="500">${esc(moment.body||'')}</textarea></label><label class="label">الخصوصية<select class="field" name="visibility"><option value="public">الجميع</option><option value="followers">المتابعون</option><option value="friends">الأصدقاء</option><option value="private">أنا فقط</option></select></label><label class="label">التعليقات<select class="field" name="commentPolicy"><option value="everyone">الجميع</option><option value="followers">المتابعون</option><option value="friends">الأصدقاء</option><option value="disabled">إيقاف</option></select></label><button class="btn-gold w-full" type="submit">حفظ التعديلات</button></form><button type="button" id="hs-moment-delete" class="btn-ghost w-full mt-2">حذف اللحظة</button>`:`<h3 class="text-lg font-bold mb-3">خيارات المنشور</h3><button type="button" id="hs-moment-mute" class="btn-ghost w-full mb-2">إخفاء منشورات هذا العضو</button><form id="hs-moment-report-form" class="space-y-2"><label class="label">الإبلاغ عن المنشور<select class="field" name="reason"><option value="spam">محتوى مزعج أو احتيالي</option><option value="harassment">إساءة أو مضايقة</option><option value="inappropriate">محتوى غير مناسب</option><option value="other">سبب آخر</option></select></label><textarea class="field" name="details" rows="2" maxlength="1000" placeholder="تفاصيل إضافية (اختياري)"></textarea><button class="btn-gold w-full" type="submit">إرسال البلاغ</button></form>`;
    openSheet(content,sheet=>{
      if(own){
        const form=sheet.querySelector('#hs-moment-edit-form');form.elements.visibility.value=moment.visibility||'public';form.elements.commentPolicy.value=moment.comment_policy||'everyone';
        form.onsubmit=async e=>{e.preventDefault();const b=form.querySelector('button');b.disabled=true;try{await api.updateMoment(moment.id,{body:form.elements.body.value,visibility:form.elements.visibility.value,comment_policy:form.elements.commentPolicy.value});closeSheet();toast('تم تعديل اللحظة');await refresh(true);}catch(err){toast(err.message,'error');b.disabled=false;}};
        sheet.querySelector('#hs-moment-delete').onclick=async()=>{if(!confirm('هل تريدين حذف هذه اللحظة نهائياً؟'))return;try{await api.deleteMoment(moment.id);closeSheet();toast('تم حذف اللحظة');await refresh(true);}catch(err){toast(err.message,'error');}};
      }else{
        sheet.querySelector('#hs-moment-mute').onclick=async()=>{try{await api.muteMomentAuthor(moment.user_id);closeSheet();toast('تم إخفاء منشورات هذا العضو');await refresh(true);}catch(err){toast(err.message,'error');}};
        sheet.querySelector('#hs-moment-report-form').onsubmit=async e=>{e.preventDefault();const form=e.currentTarget,b=form.querySelector('button');b.disabled=true;try{await api.reportMoment(moment.id,moment.user_id,form.elements.reason.value,form.elements.details.value);closeSheet();toast('تم إرسال البلاغ للإدارة');}catch(err){toast(err.message,'error');b.disabled=false;}};
      }
    });
  };
  const draw=()=>{
    if(!host)return;
    host.innerHTML=feedItems.length?feedItems.map(m=>{
      const p=m.profile||{},own=m.user_id===state.account?.id;
      const visibilityLabels={public:'عام',followers:'المتابعون',friends:'الأصدقاء',private:'خاص'};
      const video=m.video_url?'<div class="hs-moment-video-wrap"><video src="'+esc(m.video_url)+'" controls playsinline muted preload="metadata" data-moment-video="'+esc(m.id)+'"></video><button type="button" class="hs-moment-mute" data-video-mute="'+esc(m.id)+'">تشغيل الصوت</button></div>':'';
      return '<article class="hs-moment-card hs-moment-feed-card" data-moment-card="'+esc(m.id)+'">'+
        '<div class="hs-moment-feed-author">'+avatar(p,42)+'<div class="hs-moment-author-meta"><b>'+esc(p.displayName||'عضو')+'</b><small>@'+esc(p.handle||'')+' · '+dateAr(new Date(m.created_at).getTime())+(m.is_edited?' · معدّل':'')+'</small></div><button type="button" class="hs-moment-options" data-moment-options="'+esc(m.id)+'" aria-label="خيارات"><i data-lucide="more-horizontal"></i></button></div>'+
        (m.body?'<p class="hs-moment-body">'+renderText(m.body)+'</p>':'')+
        (m.image_url?'<img class="hs-moment-media" src="'+esc(m.image_url)+'" alt="صورة لحظة" loading="lazy">':'')+video+
        (m.location?'<div class="hs-moment-location-label"><i data-lucide="map-pin"></i>'+esc(m.location)+'</div>':'')+
        '<div class="hs-moment-meta-row"><span>'+esc(visibilityLabels[m.visibility||'public'])+'</span><span><i data-lucide="eye"></i> '+num(m.view_count||0)+'</span></div>'+
        '<div class="hs-moment-social"><button type="button" data-moment-like="'+esc(m.id)+'" data-liked="'+(m.likedByMe?'true':'false')+'">'+(m.likedByMe?'♥':'♡')+' '+num(m.likesCount)+'</button><span>التعليقات · '+num(m.comments.length)+'</span><button type="button" data-moment-bookmark="'+esc(m.id)+'" data-bookmarked="'+(m.bookmarkedByMe?'true':'false')+'">'+(m.bookmarkedByMe?'★ محفوظ':'☆ حفظ')+'</button></div>'+
        '<div class="hs-moment-comments">'+m.comments.slice(-3).map(c=>'<p class="hs-moment-comment-person">'+avatar(c.profile,24)+'<span><b>'+esc(c.profile?.displayName||'عضو')+'</b> '+renderText(c.body)+'</span>'+(c.user_id!==state.account?.id?'<button type="button" data-comment-report="'+esc(c.id)+'" data-comment-owner="'+esc(c.user_id)+'" aria-label="الإبلاغ عن التعليق">⋯</button>':'')+'</p>').join('')+'</div>'+
        ((m.comment_policy||'everyone')==='disabled'?'<p class="hs-moment-comment-locked">أوقف صاحب المنشور التعليقات.</p>':m.canComment===false?'<p class="hs-moment-comment-locked">التعليق متاح '+((m.comment_policy||'everyone')==='friends'?'للأصدقاء فقط':'للمتابعين فقط')+'.</p>':'<form data-moment-comment="'+esc(m.id)+'" class="hs-moment-comment-form"><input name="body" maxlength="500" placeholder="اكتبي تعليقاً…" required><button type="submit">إرسال</button></form>')+
      '</article>';
    }).join(''):'<div class="hs-moment-empty">لا توجد لحظات في هذا القسم بعد.</div>';
    host.querySelectorAll('[data-moment-like]').forEach(b=>b.onclick=async()=>{b.disabled=true;try{await api.toggleMomentLike(b.dataset.momentLike,b.dataset.liked==='true');await refresh(true);}catch(e){toast(e.message,'error');b.disabled=false;}});
    host.querySelectorAll('[data-moment-bookmark]').forEach(b=>b.onclick=async()=>{b.disabled=true;try{if(b.dataset.bookmarked==='true')await api.unbookmarkMoment(b.dataset.momentBookmark);else await api.bookmarkMoment(b.dataset.momentBookmark);await refresh(true);}catch(e){toast(e.message,'error');b.disabled=false;}});
    host.querySelectorAll('[data-moment-comment]').forEach(form=>form.onsubmit=async e=>{e.preventDefault();const b=form.querySelector('button');b.disabled=true;try{await api.addMomentComment(form.dataset.momentComment,form.elements.body.value);await refresh(true);}catch(err){toast(err.message,'error');b.disabled=false;}});
    host.querySelectorAll('[data-moment-options]').forEach(b=>b.onclick=()=>{const moment=feedItems.find(x=>String(x.id)===b.dataset.momentOptions);if(moment)openMomentOptions(moment);});
    host.querySelectorAll('[data-comment-report]').forEach(b=>b.onclick=()=>openSheet('<h3 class="font-bold mb-3">الإبلاغ عن التعليق</h3><form id="hs-comment-report-form" class="space-y-2"><label class="label">السبب<select class="field" name="reason"><option value="spam">محتوى مزعج</option><option value="harassment">إساءة أو مضايقة</option><option value="inappropriate">محتوى غير مناسب</option><option value="other">سبب آخر</option></select></label><textarea class="field" name="details" rows="2" maxlength="1000" placeholder="تفاصيل إضافية"></textarea><button class="btn-gold w-full" type="submit">إرسال البلاغ</button></form>',sheet=>{const form=sheet.querySelector('#hs-comment-report-form');form.onsubmit=async e=>{e.preventDefault();const button=form.querySelector('button');button.disabled=true;try{await api.reportMomentComment(b.dataset.commentReport,b.dataset.commentOwner,form.elements.reason.value,form.elements.details.value);closeSheet();toast('تم إرسال بلاغ التعليق للإدارة');}catch(error){toast(error.message,'error');button.disabled=false;}};}));
    host.querySelectorAll('[data-video-mute]').forEach(b=>b.onclick=()=>{const video=host.querySelector('[data-moment-video="'+b.dataset.videoMute+'"]');if(!video)return;video.muted=!video.muted;b.textContent=video.muted?'تشغيل الصوت':'كتم الصوت';});
    icons_();observeCards();
  };
  const observeCards=()=>{
    if(viewObserver)viewObserver.disconnect();
    if(!('IntersectionObserver' in window))return;
    viewObserver=new IntersectionObserver(entries=>entries.forEach(entry=>{
      const id=entry.target.dataset.momentCard,video=entry.target.querySelector('video[data-moment-video]');
      if(entry.intersectionRatio>=0.5&&!countedViews.has(id)){
        const timer=window.setTimeout(()=>{if(entry.target.isConnected&&!countedViews.has(id)){countedViews.add(id);void api.recordMomentViews([id]).catch(err=>console.warn('Moment view tracking failed',err));}},2000);
        entry.target.dataset.viewTimer=String(timer);
      }else if(entry.target.dataset.viewTimer){clearTimeout(Number(entry.target.dataset.viewTimer));delete entry.target.dataset.viewTimer;}
      if(video){if(entry.intersectionRatio>=0.7&&canAutoplay()){video.muted=true;video.play().catch(()=>{});}else if(entry.intersectionRatio<0.7||autoplayMode()==='off'){video.pause();}}
    }),{threshold:[0,0.5,0.7,1]});
    host.querySelectorAll('[data-moment-card]').forEach(card=>viewObserver.observe(card));
  };
  const loadMore=async()=>{
    if(loadingFeed||!hasMore)return;loadingFeed=true;
    try{const result=await api.momentsFeed({tab:currentTab,category:currentCategory,cursor,limit:15});const incoming=result.moments||[];const seen=new Set(feedItems.map(x=>String(x.id)));feedItems=feedItems.concat(incoming.filter(x=>!seen.has(String(x.id))));cursor=result.nextCursor||null;hasMore=incoming.length>=15;draw();}
    catch(error){toast('تعذر تحميل المزيد: '+error.message,'error');}
    finally{loadingFeed=false;}
  };
  const refresh=async(reset=false)=>{
    if(reset){feedItems=[];cursor=null;hasMore=true;countedViews.clear();}
    if(loadingFeed)return;loadingFeed=true;host.innerHTML='<div class="hs-moment-empty">جارٍ تحميل اللحظات…</div>';
    try{const result=await api.momentsFeed({tab:currentTab,category:currentCategory,cursor:null,limit:15});feedItems=result.moments||[];cursor=result.nextCursor||null;hasMore=feedItems.length>=15;draw();}
    catch(error){host.innerHTML='<div class="hs-moment-empty">تعذر تحميل اللحظات: '+esc(error.message)+'</div><button type="button" id="hs-moments-retry" class="btn-ghost">إعادة المحاولة</button>';$('#hs-moments-retry').onclick=()=>refresh(true);}
    finally{loadingFeed=false;}
  };
  screen.querySelectorAll('[data-moment-tab]').forEach(b=>b.onclick=()=>{currentTab=b.dataset.momentTab;screen.querySelectorAll('[data-moment-tab]').forEach(x=>x.classList.toggle('active',x===b));void refresh(true);});
  screen.querySelectorAll('[data-moment-category]').forEach(b=>b.onclick=()=>{currentCategory=b.dataset.momentCategory;screen.querySelectorAll('[data-moment-category]').forEach(x=>x.classList.toggle('active',x===b));void refresh(true);});
  const sentinel=$('#hs-moments-sentinel');
  if('IntersectionObserver' in window&&sentinel){feedObserver=new IntersectionObserver(entries=>{if(entries.some(x=>x.isIntersecting))void loadMore();},{rootMargin:'500px'});feedObserver.observe(sentinel);}
  window.addEventListener('hashchange',()=>{if(viewObserver)viewObserver.disconnect();if(feedObserver)feedObserver.disconnect();if(previewUrl)URL.revokeObjectURL(previewUrl);},{once:true});
  await refresh(true);
}

async function bookmarksScreen(){
  screen.innerHTML=header('اللحظات المحفوظة','<a href="#/me" class="text-xs text-gold-300">ملفي</a>')+'<section class="hs-moments-feed-page"><div id="hs-bookmarks-list" class="hs-moments-feed-list">'+loading()+'</div></section>';
  icons_();const root=$('#hs-bookmarks-list');
  try{
    const {moments=[]}=await api.bookmarkedMoments();
    root.innerHTML=moments.length?moments.map(m=>'<article class="hs-moment-card"><div class="hs-moment-feed-author">'+avatar(m.profile,38)+'<div class="hs-moment-author-meta"><b>'+esc(m.profile?.displayName||'عضو')+'</b><small>'+dateAr(new Date(m.created_at).getTime())+'</small></div></div>'+(m.body?'<p class="hs-moment-body">'+esc(m.body)+'</p>':'')+(m.image_url?'<img class="hs-moment-media" src="'+esc(m.image_url)+'" alt="لحظة محفوظة">':'')+(m.video_url?'<video class="hs-moment-media" src="'+esc(m.video_url)+'" controls playsinline muted></video>':'')+'<button type="button" class="btn-ghost w-full mt-2" data-unbookmark="'+esc(m.id)+'">إزالة من المحفوظات</button></article>').join(''):'<div class="hs-moment-empty">لا توجد لحظات محفوظة بعد.</div>';
    root.querySelectorAll('[data-unbookmark]').forEach(b=>b.onclick=async()=>{b.disabled=true;try{await api.unbookmarkMoment(b.dataset.unbookmark);b.closest('article').remove();if(!root.querySelector('article'))root.innerHTML='<div class="hs-moment-empty">لا توجد لحظات محفوظة بعد.</div>';}catch(e){toast(e.message,'error');b.disabled=false;}});
  }catch(e){root.innerHTML='<div class="hs-moment-empty">تعذر تحميل المحفوظات: '+esc(e.message)+'</div>';}
}
async function hashtagScreen(tag){
  screen.innerHTML=header('#'+tag,'<a href="#/moments" class="text-xs text-gold-300">اللحظات</a>')+'<section class="hs-moments-feed-page"><div id="hs-hashtag-list" class="hs-moments-feed-list">'+loading()+'</div></section>';
  icons_();const root=$('#hs-hashtag-list');
  const renderTagText=text=>esc(text||'').replace(/#([\w\u0600-\u06FF]+)/g,(match,value)=>'<a class="hs-moment-hashtag" href="#/hashtag/'+encodeURIComponent(value)+'">#'+value+'</a>');
  try{
    const {moments=[]}=await api.hashtagMoments(tag);
    root.innerHTML=moments.length?moments.map(m=>'<article class="hs-moment-card"><div class="hs-moment-feed-author">'+avatar(m.profile,38)+'<div class="hs-moment-author-meta"><b>'+esc(m.profile?.displayName||'عضو')+'</b><small>'+dateAr(new Date(m.created_at).getTime())+'</small></div></div>'+(m.body?'<p class="hs-moment-body">'+renderTagText(m.body)+'</p>':'')+(m.image_url?'<img class="hs-moment-media" src="'+esc(m.image_url)+'" alt="لحظة">':'')+(m.video_url?'<video class="hs-moment-media" src="'+esc(m.video_url)+'" controls playsinline muted></video>':'')+'</article>').join(''):'<div class="hs-moment-empty">لا توجد منشورات بهذا الهاشتاغ.</div>';
  }catch(e){root.innerHTML='<div class="hs-moment-empty">تعذر تحميل الهاشتاغ: '+esc(e.message)+'</div>';}
}
function dismissHamsatSplash() {
  const splash = document.getElementById('hamsat-splash');
  if (!splash || splash.dataset.dismissed) return;
  splash.dataset.dismissed = '1';
  splash.classList.add('splash-hide');
  window.setTimeout(() => splash.remove(), 750);
}

async function boot() {
  icons_();
  window.HAMSAT_SPLASH_CONTROLLED = true;
  const splashStartedAt = Number(window.HAMSAT_SPLASH_STARTED_AT || Date.now());
  window.setTimeout(dismissHamsatSplash, Math.max(0, 4000 - (Date.now() - splashStartedAt)));
  if (passwordRecoveryActive) {
    resetPasswordScreen();
    return;
  }
  screen.innerHTML = loading();
  try {
    const session = await api.getSession();
    // Supabase can complete the recovery exchange while getSession/loadMe is pending.
    // Never let the normal authenticated router replace the password form.
    if (passwordRecoveryActive) {
      resetPasswordScreen();
      return;
    }
    if (!session) {
      state.account = state.profile = state.wallet = null;
      return render();
    }
    await loadMe();
    if (passwordRecoveryActive) {
      resetPasswordScreen();
      return;
    }
    await render();
  } catch (e) {
    state.account = state.profile = state.wallet = null;
    screen.innerHTML = `<div class="flex-1 flex flex-col items-center justify-center p-8 text-center">${emptyBox('wifi-off', 'تعذّر الاتصال بخدمة همسات', e.message || 'تحققي من إعداد Supabase واتصال الإنترنت.') }<button id="retry" class="btn-gold mt-4">إعادة المحاولة</button></div>`;
    icons_(); $('#retry').onclick = boot;
  }
}

window.addEventListener('hashchange', () => { if (!passwordRecoveryActive && state.account) render(); });
// Supabase may finish the email recovery callback after the initial page boot.
api.onAuthStateChange((event, session) => {
  if (event === 'PASSWORD_RECOVERY' && session) {
    passwordRecoveryActive = true;
    resetPasswordScreen();
  }
});
boot();
