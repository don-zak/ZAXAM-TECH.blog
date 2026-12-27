document.addEventListener("DOMContentLoaded", () => {
  const tabs = document.querySelectorAll(".layer-tab");
  const panels = document.querySelectorAll(".inspector-panel");

  tabs.forEach((tab) => {
    tab.addEventListener("click", () => {
      tabs.forEach((t) => t.classList.remove("active"));
      tab.classList.add("active");
      const targetId = tab.getAttribute("data-panel");
      panels.forEach((p) => {
        p.style.display = (p.id === targetId) ? "block" : "none";
      });
    });
  });
});
