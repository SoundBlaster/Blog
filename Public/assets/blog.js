const root = document.documentElement;
const toggle = document.querySelector("[data-theme-switch]");
function syncTheme() {
  const label = root.dataset.theme === "dark" ? "Светлая тема" : "Тёмная тема";
  toggle.setAttribute("aria-label", label);
  toggle.title = label;
}
syncTheme();
toggle.hidden = false;
toggle.onclick = () => {
  root.dataset.theme = root.dataset.theme === "dark" ? "light" : "dark";
  syncTheme();
  try { localStorage.setItem("em.blog.theme", root.dataset.theme); } catch {}
};

const launch = document.querySelector("[data-search]");
const modal = document.querySelector("#search");
const field = modal.querySelector("input");
const results = modal.querySelector(".results");
let index;
function normalize(text) {
  return text.toLowerCase().replaceAll("ё","е").trim();
}
function render() {
  if (!index) return;
  const query = normalize(field.value);
  const items = index.filter(item => {
    const text = normalize([item.title, item.hint, item.summary].join(" "));
    return query.split(/\s+/).every(word => text.includes(word));
  });
  results.replaceChildren();
  if (!items.length) {
    const p = document.createElement("p");
    p.textContent = "Ничего не найдено. Попробуйте другое слово.";
    results.append(p);
  }
  for (const item of items) {
    const a = document.createElement("a");
    a.href = item.href;
    a.textContent = item.title;
    const info = document.createElement("small");
    info.textContent = item.hint;
    a.append(info);
    results.append(a);
  }
  results.scrollTop = 0;
}
async function search() {
  if (modal.open) return;
  modal.showModal();
  field.value = "";
  field.focus();
  if (!index) {
    try {
      const response = await fetch(root.dataset.base + "/search.json");
      if (!response.ok) throw new Error();
      index = await response.json();
    } catch {
      results.textContent = "Не удалось загрузить список статей. Попробуйте открыть архив.";
      return;
    }
  }
  render();
}
launch.hidden = false;
launch.onclick = search;
field.oninput = render;
field.onkeydown = event => {
  const first = results.querySelector("a");
  if (event.key === "Enter" || event.key === "ArrowDown") {
    event.preventDefault();
    if (event.key === "Enter") first?.click();
    else first?.focus();
  }
};
results.onkeydown = event => {
  if (event.key === "ArrowDown" || event.key === "ArrowUp") {
    event.preventDefault();
    if (event.key === "ArrowDown") event.target.nextElementSibling?.focus();
    else (event.target.previousElementSibling || field).focus();
  }
};
modal.onclick = event => {
  if (event.target === modal) modal.close();
};
document.addEventListener("keydown", event => {
  if ((event.metaKey || event.ctrlKey) && event.code === "KeyK") {
    event.preventDefault();
    if (modal.open) modal.close(); else search();
  }
});
