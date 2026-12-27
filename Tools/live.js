(() => {
  const revision = document.documentElement.dataset.base + "/revision.txt";
  let last;
  async function check() {
    try {
      const response = await fetch(revision, {cache:"no-store"});
      if (response.status === 404) return;
      if (response.ok) {
        const version = await response.text();
        if (last && version !== last) return location.reload();
        last = version;
      }
    } catch {}
    setTimeout(check, document.hidden ? 5000 : 1200);
  }
  check();
})();
