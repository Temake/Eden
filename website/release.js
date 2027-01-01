function revealPrivacy() {
  if (location.hash === '#privacy') document.getElementById('privacy').open = true;
}
window.addEventListener('hashchange', revealPrivacy);
revealPrivacy();
