(() => {
  const clips = new Map();
  let current;
  window.schoolPlay = (id, volume) => {
    if (document.hidden || !volume) return;
    if (!clips.has(id)) clips.set(id, new Audio('assets/assets/' + id + '.wav'));
    current?.pause();
    current = clips.get(id);
    current.volume = volume;
    current.currentTime = 0;
    current.play().catch(() => {});
  };
})();
