// Keep the temporary ticket entirely in this document. On refresh the
// browser discards it even when a final logout request can't be delivered.
(() => {
  let end;
  window.watchGuest = (token, device) => {
    if (end) window.removeEventListener('pagehide', end);
    end = undefined;
    if (!token) return;
    end = () => {
      fetch('/api/logout', {
        method: 'POST', keepalive: true, credentials: 'omit',
        headers: {Authorization: token, 'X-Device': device, 'X-Preview-Role': 'student'},
      }).catch(() => {});
    };
    window.addEventListener('pagehide', end, {once: true});
  };
  window.addEventListener('pageshow', event => {
    if (event.persisted && end) location.reload();
  });
})();
