(function languageController() {
  const STORAGE_KEY = "pe_lang";
  const defaultLang = "fr";
  const supported = ["fr", "en", "ar"];
  const langCodeEl = document.getElementById("langCode");
  const footerLangSelect = document.getElementById("footerLangSelect");

  async function loadLanguage(lang) {
    const safeLang = supported.includes(lang) ? lang : defaultLang;
    const response = await fetch(`lang/${safeLang}.json`);
    const dictionary = await response.json();

    document.querySelectorAll("[data-i18n]").forEach((node) => {
      const key = node.getAttribute("data-i18n");
      if (dictionary[key]) {
        node.textContent = dictionary[key];
      }
    });

    document.querySelectorAll("[data-i18n-placeholder]").forEach((node) => {
      const key = node.getAttribute("data-i18n-placeholder");
      if (dictionary[key]) {
        node.setAttribute("placeholder", dictionary[key]);
      }
    });

    document.querySelectorAll("[data-i18n-aria-label]").forEach((node) => {
      const key = node.getAttribute("data-i18n-aria-label");
      if (dictionary[key]) {
        node.setAttribute("aria-label", dictionary[key]);
      }
    });

    document.querySelectorAll(".lang-option").forEach((option) => {
      option.classList.toggle("is-active", option.dataset.lang === safeLang);
    });

    localStorage.setItem(STORAGE_KEY, safeLang);
    document.documentElement.lang = safeLang;

    const isRtl = safeLang === "ar";
    document.documentElement.dir = isRtl ? "rtl" : "ltr";
    document.body.classList.toggle("rtl", isRtl);

    if (langCodeEl) langCodeEl.textContent = safeLang.toUpperCase();
    if (footerLangSelect) footerLangSelect.value = safeLang;
  }

  const initialLang = localStorage.getItem(STORAGE_KEY) || defaultLang;
  loadLanguage(initialLang);

  document.querySelectorAll(".lang-option").forEach((option) => {
    option.addEventListener("click", () => {
      loadLanguage(option.dataset.lang);
      const langMenu = option.closest(".language-selector");
      if (langMenu) {
        langMenu.classList.remove("open");
      }
    });
  });

  if (footerLangSelect) {
    footerLangSelect.addEventListener("change", () => {
      loadLanguage(footerLangSelect.value);
    });
  }
})();
