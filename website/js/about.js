(function aboutSlider() {
  const sliderRoot = document.getElementById("aboutSlider");
  if (!sliderRoot) return;

  const slidesData = [
    { src: "assets/grand_ecole/ecole-1.jpg", label: "Réseau Grandes Écoles - Excellence académique" },
    { src: "assets/grand_ecole/ecole-2.jpg", label: "Encadrement d'experts pédagogiques certifiés" },
    { src: "assets/grand_ecole/ecole-3.jpg", label: "Mentorat structuré pour chaque apprenant" },
    { src: "assets/grand_ecole/ecole-4.jpg", label: "Approche internationale : BIOF, mission française, mission américaine" },
    { src: "assets/grand_ecole/ecole-5.jpg", label: "Culture du résultat et progression continue" }
  ];

  const track = sliderRoot.querySelector(".about-slider-track");
  const dotsWrap = sliderRoot.querySelector(".about-slider-dots");
  const prevBtn = sliderRoot.querySelector(".about-slider-nav--prev");
  const nextBtn = sliderRoot.querySelector(".about-slider-nav--next");

  let activeIndex = 0;
  let autoTimer = null;

  function buildSlides() {
    track.innerHTML = slidesData
      .map((item) => `
        <article class="about-slide">
          <img src="${item.src}" alt="${item.label}" loading="lazy">
          <div class="about-slide-fallback" hidden>Image Grande École</div>
          <p class="about-slide-caption">${item.label}</p>
        </article>
      `)
      .join("");

    track.querySelectorAll("img").forEach((img) => {
      img.addEventListener("error", () => {
        img.style.display = "none";
        const fallback = img.parentElement.querySelector(".about-slide-fallback");
        fallback.hidden = false;
      });
    });

    dotsWrap.innerHTML = slidesData
      .map((_, idx) => `<button type="button" class="about-slider-dot ${idx === 0 ? "is-active" : ""}" aria-label="Aller au slide ${idx + 1}"></button>`)
      .join("");

    dotsWrap.querySelectorAll(".about-slider-dot").forEach((dot, idx) => {
      dot.addEventListener("click", () => {
        goTo(idx);
        restartAuto();
      });
    });
  }

  function render() {
    track.style.transform = `translateX(-${activeIndex * 100}%)`;
    dotsWrap.querySelectorAll(".about-slider-dot").forEach((dot, idx) => {
      dot.classList.toggle("is-active", idx === activeIndex);
    });
  }

  function goTo(index) {
    activeIndex = (index + slidesData.length) % slidesData.length;
    render();
  }

  function next() {
    goTo(activeIndex + 1);
  }

  function prev() {
    goTo(activeIndex - 1);
  }

  function startAuto() {
    autoTimer = setInterval(next, 4500);
  }

  function stopAuto() {
    clearInterval(autoTimer);
  }

  function restartAuto() {
    stopAuto();
    startAuto();
  }

  prevBtn.addEventListener("click", () => {
    prev();
    restartAuto();
  });

  nextBtn.addEventListener("click", () => {
    next();
    restartAuto();
  });

  sliderRoot.addEventListener("mouseenter", stopAuto);
  sliderRoot.addEventListener("mouseleave", startAuto);

  buildSlides();
  render();
  startAuto();
})();
