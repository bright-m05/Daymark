/* Run in the original Daymark web app's browser console. Nothing is uploaded. */
(() => {
  const raw = localStorage.getItem('daymark-prototype-v1');
  if (!raw) throw new Error('此浏览器没有 Daymark 数据');
  const source = JSON.parse(raw);
  if (!Array.isArray(source.events)) throw new Error('Daymark 数据格式错误');
  // Explicit allowlist: exclude all cloud credentials/session data.
  const data = {events: source.events, lang: source.lang, account: source.account,
    profileNames: source.profileNames, profilePhotos: source.profilePhotos};
  const url = URL.createObjectURL(new Blob([JSON.stringify({format:'daymark-web', version:1, data})], {type:'application/json'}));
  const anchor = document.createElement('a'); anchor.href=url; anchor.download='Daymark-full-backup.json'; anchor.click();
  setTimeout(() => URL.revokeObjectURL(url), 30000);
})();
