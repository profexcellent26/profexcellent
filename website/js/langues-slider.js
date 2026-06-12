(function initLanguesSlider() {
  const slider = document.getElementById("languageSlider");
  if (!slider) return;

  const track = slider.querySelector(".language-slider-track");
  if (!track) return;

  const baseCards = Array.from(track.children);
  if (baseCards.length < 2) return;

  let visibleCount = 3;
  let index = 0;
  let timerId = null;
  let isResetting = false;

  function getGap() {
    const style = window.getComputedStyle(track);
    const gapValue = style.columnGap || style.gap || "0";
    const gap = Number.parseFloat(gapValue);
    return Number.isNaN(gap) ? 0 : gap;
  }

  function updateVisibleCount() {
    if (window.innerWidth <= 768) {
      visibleCount = 1;
    } else if (window.innerWidth <= 1024) {
      visibleCount = 2;
    } else {
      visibleCount = 3;
    }
  }

  function resetClones() {
    Array.from(track.querySelectorAll("[data-clone='true']")).forEach((node) => node.remove());
    const clones = baseCards.slice(0, visibleCount).map((card) => {
      const clone = card.cloneNode(true);
      clone.setAttribute("data-clone", "true");
      return clone;
    });
    clones.forEach((clone) => track.appendChild(clone));
  }

  function translate() {
    const firstCard = track.querySelector(".language-card");
    if (!firstCard) return;
    const step = firstCard.getBoundingClientRect().width + getGap();
    track.style.transform = `translateX(${-index * step}px)`;
  }

  function goNext() {
    if (isResetting) return;
    index += 1;
    translate();

    if (index >= baseCards.length) {
      isResetting = true;
      window.setTimeout(() => {
        track.style.transition = "none";
        index = 0;
        translate();
        track.getBoundingClientRect();
        track.style.transition = "transform 0.55s ease";
        isResetting = false;
      }, 600);
    }
  }

  function startAuto() {
    if (timerId) window.clearInterval(timerId);
    timerId = window.setInterval(goNext, 2400);
  }

  function stopAuto() {
    if (!timerId) return;
    window.clearInterval(timerId);
    timerId = null;
  }

  function rebuild() {
    updateVisibleCount();
    resetClones();
    track.style.transition = "none";
    index = 0;
    translate();
    track.getBoundingClientRect();
    track.style.transition = "transform 0.55s ease";
    startAuto();
  }

  slider.addEventListener("mouseenter", stopAuto);
  slider.addEventListener("mouseleave", startAuto);
  window.addEventListener("resize", rebuild);

  rebuild();
})();
