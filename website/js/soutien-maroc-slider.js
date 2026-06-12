(function initSoutienMarocSlider() {
  const root = document.getElementById("soutienMarocSlider");
  if (!root) return;

  const track = root.querySelector(".soutien-slider-track");
  const viewport = root.querySelector(".soutien-slider-viewport");
  const prevBtn = root.querySelector(".soutien-slider-prev");
  const nextBtn = root.querySelector(".soutien-slider-next");
  const dotsContainer = root.querySelector(".soutien-slider-dots");
  const slides = Array.from(root.querySelectorAll(".soutien-slide"));

  if (!track || !viewport || !slides.length) return;

  const prefersReduced =
    typeof window.matchMedia === "function" && window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  let current = 0;
  let autoplayId = null;

  function slideWidth() {
    return viewport.clientWidth;
  }

  function goTo(index) {
    current = (index + slides.length) % slides.length;
    const w = slideWidth();
    track.style.transform = `translate3d(-${current * w}px, 0, 0)`;
    dotsContainer.querySelectorAll(".soutien-slider-dot").forEach((dot, i) => {
      dot.classList.toggle("is-active", i === current);
    });
  }

  function buildDots() {
    dotsContainer.innerHTML = "";
    slides.forEach((_, i) => {
      const dot = document.createElement("button");
      dot.type = "button";
      dot.className = "soutien-slider-dot" + (i === 0 ? " is-active" : "");
      dot.setAttribute("aria-label", `Afficher l'image ${i + 1} sur ${slides.length}`);
      dot.addEventListener("click", () => goTo(i));
      dotsContainer.appendChild(dot);
    });
  }

  function layout() {
    const w = slideWidth();
    slides.forEach((slide) => {
      slide.style.flex = `0 0 ${w}px`;
      slide.style.width = `${w}px`;
    });
    track.style.width = `${w * slides.length}px`;
    goTo(current);
  }

  function startAutoplay() {
    if (prefersReduced || slides.length < 2) return;
    stopAutoplay();
    autoplayId = window.setInterval(() => goTo(current + 1), 6000);
  }

  function stopAutoplay() {
    if (autoplayId !== null) {
      window.clearInterval(autoplayId);
      autoplayId = null;
    }
  }

  track.style.display = "flex";
  track.style.willChange = prefersReduced ? "auto" : "transform";
  if (!prefersReduced) {
    track.style.transition = "transform 0.45s ease";
  }

  buildDots();
  layout();

  if (prevBtn) prevBtn.addEventListener("click", () => goTo(current - 1));
  if (nextBtn) nextBtn.addEventListener("click", () => goTo(current + 1));

  root.addEventListener("mouseenter", stopAutoplay);
  root.addEventListener("mouseleave", startAutoplay);
  root.addEventListener("focusin", stopAutoplay);
  root.addEventListener("focusout", startAutoplay);

  let resizeTimer = null;
  window.addEventListener("resize", () => {
    window.clearTimeout(resizeTimer);
    resizeTimer = window.setTimeout(layout, 120);
  });

  startAutoplay();
})();
