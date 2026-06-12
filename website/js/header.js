(function headerInteractions() {
  const body = document.body;
  const html = document.documentElement;
  const pageOverlay = document.getElementById("pageOverlay");
  const header = document.getElementById("siteHeader");
  const searchBtn = document.getElementById("searchBtn");
  const searchPanel = document.getElementById("searchPanel");
  const searchCloseBtn = document.getElementById("searchCloseBtn");
  const searchInput = document.getElementById("searchInput");
  const mobileMenuBtn = document.getElementById("mobileMenuBtn");
  const mobileDrawer = document.getElementById("mobileDrawer");
  const drawerCloseBtn = document.getElementById("drawerCloseBtn");
  const helpBtn = document.getElementById("helpBtn");
  const mobileHelpBtn = document.getElementById("mobileHelpBtn");
  const helpPanel = document.getElementById("helpPanel");
  const helpCloseBtn = document.getElementById("helpCloseBtn");
  const userBtn = document.getElementById("userBtn");
  const mobileUserBtn = document.getElementById("mobileUserBtn");
  const userDropdown = document.getElementById("userDropdown");
  const langBtn = document.getElementById("langBtn");
  const langDropdown = document.getElementById("langDropdown");
  const navItems = Array.from(document.querySelectorAll(".has-dropdown"));
  const drawerToggles = Array.from(document.querySelectorAll(".drawer-toggle"));
  const userMenu = userBtn ? userBtn.closest(".user-menu") : null;
  const langMenu = langBtn ? langBtn.closest(".language-selector") : null;

  function setOverlay(active) {
    pageOverlay.classList.toggle("active", active);
  }

  function closeMegaDropdowns() {
    navItems.forEach((item) => item.classList.remove("open"));
  }

  function closeMenus() {
    if (userMenu) userMenu.classList.remove("open");
    if (langMenu) langMenu.classList.remove("open");
  }

  function closeSearch() {
    searchPanel.classList.remove("open");
  }

  function closeHelpPanel() {
    helpPanel.classList.remove("open");
    helpPanel.setAttribute("aria-hidden", "true");
    setOverlay(false);
  }

  function closeMobileDrawer() {
    mobileDrawer.classList.remove("open");
    mobileDrawer.setAttribute("aria-hidden", "true");
    setOverlay(false);
  }

  function openHelpPanel() {
    helpPanel.classList.add("open");
    helpPanel.setAttribute("aria-hidden", "false");
    closeMegaDropdowns();
    closeMenus();
    setOverlay(true);
  }

  navItems.forEach((item) => {
    const trigger = item.querySelector(".nav-btn");

    item.addEventListener("mouseenter", () => {
      if (window.innerWidth <= 768) return;
      closeMegaDropdowns();
      item.classList.add("open");
      setOverlay(true);
    });

    item.addEventListener("mouseleave", () => {
      if (window.innerWidth <= 768) return;
      item.classList.remove("open");
      setOverlay(false);
    });

    trigger.addEventListener("click", () => {
      if (window.innerWidth > 768) return;
      const isOpen = item.classList.contains("open");
      closeMegaDropdowns();
      item.classList.toggle("open", !isOpen);
      setOverlay(!isOpen);
    });
  });

  if (searchBtn) {
    searchBtn.addEventListener("click", () => {
      const open = !searchPanel.classList.contains("open");
      searchPanel.classList.toggle("open", open);
      if (open) {
        searchInput.focus();
      }
      closeMegaDropdowns();
    });
  }

  if (searchCloseBtn) {
    searchCloseBtn.addEventListener("click", closeSearch);
  }

  if (mobileMenuBtn) {
    mobileMenuBtn.addEventListener("click", () => {
      mobileDrawer.classList.add("open");
      mobileDrawer.setAttribute("aria-hidden", "false");
      setOverlay(true);
    });
  }

  if (drawerCloseBtn) {
    drawerCloseBtn.addEventListener("click", closeMobileDrawer);
  }

  drawerToggles.forEach((toggle) => {
    toggle.addEventListener("click", () => {
      const id = toggle.dataset.drawer;
      const panel = document.getElementById(`drawer-${id}`);
      const willOpen = !panel.classList.contains("open");
      document.querySelectorAll(".drawer-panel").forEach((el) => el.classList.remove("open"));
      panel.classList.toggle("open", willOpen);
    });
  });

  [helpBtn, mobileHelpBtn].forEach((btn) => {
    if (btn) btn.addEventListener("click", openHelpPanel);
  });

  if (helpCloseBtn) {
    helpCloseBtn.addEventListener("click", closeHelpPanel);
  }

  if (userBtn && userMenu) {
    userBtn.addEventListener("click", () => {
      const open = !userMenu.classList.contains("open");
      closeMenus();
      userMenu.classList.toggle("open", open);
    });
  }

  if (mobileUserBtn && userDropdown) {
    mobileUserBtn.addEventListener("click", () => {
      userDropdown.classList.toggle("mobile-open");
      userDropdown.style.position = "absolute";
      userDropdown.style.top = "56px";
      userDropdown.style.right = "12px";
      userDropdown.style.opacity = userDropdown.classList.contains("mobile-open") ? "1" : "0";
      userDropdown.style.pointerEvents = userDropdown.classList.contains("mobile-open") ? "all" : "none";
      userDropdown.style.transform = "translateY(0)";
    });
  }

  if (langBtn && langMenu) {
    langBtn.addEventListener("click", () => {
      const open = !langMenu.classList.contains("open");
      closeMenus();
      langMenu.classList.toggle("open", open);
    });
  }

  function closeEverything() {
    closeMegaDropdowns();
    closeMenus();
    closeSearch();
    closeHelpPanel();
    closeMobileDrawer();
  }

  pageOverlay.addEventListener("click", closeEverything);

  document.addEventListener("keydown", (event) => {
    if (event.key !== "Escape") return;
    closeEverything();
  });

  document.addEventListener("click", (event) => {
    const target = event.target;
    if (
      userMenu &&
      !userMenu.contains(target) &&
      !target.closest("#mobileUserBtn")
    ) {
      userMenu.classList.remove("open");
    }
    if (langMenu && !langMenu.contains(target)) {
      langMenu.classList.remove("open");
    }
  });

  window.addEventListener("scroll", () => {
    header.classList.toggle("scrolled", window.scrollY > 0);
  });

  window.addEventListener("resize", () => {
    if (window.innerWidth > 768) {
      closeMobileDrawer();
      userDropdown.classList.remove("mobile-open");
      userDropdown.style.opacity = "";
      userDropdown.style.pointerEvents = "";
    }
  });
})();
