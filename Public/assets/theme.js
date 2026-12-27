try {
  if (localStorage.getItem("em.blog.theme") === "dark") {
    document.documentElement.dataset.theme = "dark";
  }
} catch { /* Local storage may be unavailable in a private window. */ }
