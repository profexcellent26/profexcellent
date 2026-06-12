(function mainInteractions() {
  const PRELOADER_ID = "sitePreloader";

  function mountPreloader() {
    if (document.getElementById(PRELOADER_ID)) return;

    const preloader = document.createElement("div");
    preloader.id = PRELOADER_ID;
    preloader.className = "site-preloader is-visible";
    preloader.setAttribute("aria-hidden", "true");
    preloader.innerHTML = `
      <div class="preloader-card">
        <img class="preloader-logo" src="logo/logo_mode_desktop.png" alt="ProfExcellent">
        <span class="preloader-spinner"></span>
        <p class="preloader-text">Chargement en cours...</p>
      </div>
    `;
    document.body.appendChild(preloader);
  }

  function hidePreloader() {
    const preloader = document.getElementById(PRELOADER_ID);
    if (!preloader) return;
    preloader.classList.remove("is-visible");
    preloader.classList.add("is-hidden");
    window.setTimeout(() => {
      preloader.remove();
    }, 360);
  }

  mountPreloader();

  if (document.readyState === "complete") {
    hidePreloader();
  } else {
    window.addEventListener("load", hidePreloader, { once: true });
    window.setTimeout(hidePreloader, 3200);
  }

  const accordionButtons = Array.from(document.querySelectorAll("[data-accordion]"));

  accordionButtons.forEach((button) => {
    button.addEventListener("click", () => {
      const answer = button.nextElementSibling;
      const isOpen = answer.classList.contains("open");

      document.querySelectorAll(".faq-answer").forEach((item) => item.classList.remove("open"));
      document.querySelectorAll(".faq-item").forEach((item) => item.classList.remove("is-open"));
      if (!isOpen) {
        answer.classList.add("open");
        button.classList.add("is-open");
      }
    });
  });

  document.querySelectorAll('a[href^="#"]').forEach((anchor) => {
    anchor.addEventListener("click", (event) => {
      const href = anchor.getAttribute("href");
      if (href === "#") return;
      const target = document.querySelector(href);
      if (!target) return;
      event.preventDefault();
      target.scrollIntoView({ behavior: "smooth", block: "start" });
    });
  });

  const prefersReduced =
    typeof window.matchMedia === "function" && window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  const videoOffersSection = document.querySelector(".video-offers");
  if (videoOffersSection) {
    const slider = document.getElementById("videoOffersSlider");
    if (slider) {
      const track = slider.querySelector(".video-slider-track");
      const slides = Array.from(slider.querySelectorAll(".video-offer-row"));
      const prevBtn = slider.querySelector(".video-slider-prev");
      const nextBtn = slider.querySelector(".video-slider-next");
      const dots = Array.from(slider.querySelectorAll(".video-slider-dot"));
      let currentSlide = 0;

      function goToSlide(index) {
        if (!slides.length) return;
        currentSlide = (index + slides.length) % slides.length;
        track.style.transform = `translateX(-${currentSlide * 100}%)`;
        dots.forEach((dot, i) => dot.classList.toggle("is-active", i === currentSlide));
      }

      if (prevBtn) prevBtn.addEventListener("click", () => goToSlide(currentSlide - 1));
      if (nextBtn) nextBtn.addEventListener("click", () => goToSlide(currentSlide + 1));
      dots.forEach((dot, i) => dot.addEventListener("click", () => goToSlide(i)));
      goToSlide(0);
    }

    let videosStarted = false;

    function startVideos() {
      if (videosStarted) return;
      videosStarted = true;
      videoOffersSection.querySelectorAll("video.video-offer-player").forEach((video) => {
        video.play().catch(() => {});
      });
    }

    if (prefersReduced) {
      startVideos();
    } else {
      const vio = new IntersectionObserver(
        (entries) => {
          entries.forEach((entry) => {
            if (entry.isIntersecting) {
              startVideos();
              vio.disconnect();
            }
          });
        },
        { root: null, rootMargin: "0px 0px -5% 0px", threshold: 0.08 }
      );
      vio.observe(videoOffersSection);

      requestAnimationFrame(() => {
        const r = videoOffersSection.getBoundingClientRect();
        if (r.top < window.innerHeight * 0.92 && r.bottom > 40) {
          startVideos();
          vio.disconnect();
        }
      });
    }
  }
})();
