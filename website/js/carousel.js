class Carousel {
  constructor(selector) {
    this.container = document.querySelector(selector);
    this.track = this.container ? this.container.querySelector(".carousel-track") : null;
    this.prevBtn = this.container ? this.container.querySelector(".carousel-prev") : null;
    this.nextBtn = this.container ? this.container.querySelector(".carousel-next") : null;
    this.dotsContainer = this.container ? this.container.querySelector(".carousel-dots") : null;
    this.slides = [];
    this.current = 0;
    this.autoPlayInterval = null;
    this.speed = 4000;
  }

  init() {
    if (!this.container || !this.track || !this.prevBtn || !this.nextBtn || !this.dotsContainer) {
      return;
    }

    this.slides = [
      {
        initials: "AH",
        name: "Ahmed H.",
        subject: "Mathématiques",
        school: "CPGE — Maroc",
        desc: "Spécialisé lycée et classes préparatoires."
      },
      {
        initials: "SB",
        name: "Sara B.",
        subject: "Physique-Chimie",
        school: "Faculté des Sciences",
        desc: "Méthode progressive adaptée à chaque niveau."
      },
      {
        initials: "KM",
        name: "Karim M.",
        subject: "Français & Anglais",
        school: "Grande École",
        desc: "Expertise en grammaire, littérature et préparation aux examens."
      },
      {
        initials: "NF",
        name: "Nadia F.",
        subject: "SVT & Biologie",
        school: "Université Med V",
        desc: "Enseignante passionnée, suivi personnalisé garanti."
      }
    ];

    this.renderSlides();
    this.renderDots();
    this.bindEvents();
    this.goTo(0);
    this.startAutoPlay();
    this.pauseOnHover();
  }

  renderSlides() {
    this.track.innerHTML = this.slides
      .map((teacher) => `
        <article class="teacher-slide">
          <div class="teacher-card">
            <div class="teacher-avatar">${teacher.initials}</div>
            <h3 class="teacher-name">${teacher.name}</h3>
            <span class="teacher-subject">${teacher.subject}</span>
            <span class="teacher-school">${teacher.school}</span>
            <div class="teacher-stars" aria-label="5 étoiles">
              <svg viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" d="m12 2.5 2.95 5.97 6.59.96-4.77 4.65 1.13 6.57L12 17.53 6.1 20.65l1.13-6.57L2.46 9.43l6.59-.96z"/></svg>
              <svg viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" d="m12 2.5 2.95 5.97 6.59.96-4.77 4.65 1.13 6.57L12 17.53 6.1 20.65l1.13-6.57L2.46 9.43l6.59-.96z"/></svg>
              <svg viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" d="m12 2.5 2.95 5.97 6.59.96-4.77 4.65 1.13 6.57L12 17.53 6.1 20.65l1.13-6.57L2.46 9.43l6.59-.96z"/></svg>
              <svg viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" d="m12 2.5 2.95 5.97 6.59.96-4.77 4.65 1.13 6.57L12 17.53 6.1 20.65l1.13-6.57L2.46 9.43l6.59-.96z"/></svg>
              <svg viewBox="0 0 24 24" aria-hidden="true"><path fill="currentColor" d="m12 2.5 2.95 5.97 6.59.96-4.77 4.65 1.13 6.57L12 17.53 6.1 20.65l1.13-6.57L2.46 9.43l6.59-.96z"/></svg>
            </div>
            <p class="teacher-reviews">48 avis</p>
            <p class="teacher-desc">${teacher.desc}</p>
          </div>
        </article>
      `)
      .join("");
  }

  renderDots() {
    this.dotsContainer.innerHTML = this.slides
      .map((_, index) => `<button type="button" class="carousel-dot${index === 0 ? " is-active" : ""}" data-dot="${index}" aria-label="Aller au professeur ${index + 1}"></button>`)
      .join("");
  }

  bindEvents() {
    this.prevBtn.addEventListener("click", () => {
      this.prev();
      this.restartAutoPlay();
    });

    this.nextBtn.addEventListener("click", () => {
      this.next();
      this.restartAutoPlay();
    });

    this.dotsContainer.addEventListener("click", (event) => {
      const button = event.target.closest("[data-dot]");
      if (!button) return;
      this.goTo(Number(button.dataset.dot));
      this.restartAutoPlay();
    });
  }

  goTo(index) {
    const last = this.slides.length - 1;
    if (index > last) {
      this.current = 0;
    } else if (index < 0) {
      this.current = last;
    } else {
      this.current = index;
    }

    this.updateTrack();
    this.updateDots();
  }

  updateTrack() {
    const visible = window.innerWidth <= 768 ? 1 : window.innerWidth <= 1024 ? 2 : 3;
    const maxIndex = Math.max(0, this.slides.length - visible);
    const clampedIndex = Math.min(this.current, maxIndex);
    this.track.style.transition = "transform 500ms ease";
    this.track.style.transform = `translateX(-${(100 / visible) * clampedIndex}%)`;
  }

  updateDots() {
    const dots = this.dotsContainer.querySelectorAll(".carousel-dot");
    dots.forEach((dot, index) => {
      dot.classList.toggle("is-active", index === this.current);
    });
  }

  next() {
    this.goTo(this.current + 1);
  }

  prev() {
    this.goTo(this.current - 1);
  }

  startAutoPlay() {
    this.clearAutoPlay();
    this.autoPlayInterval = window.setInterval(() => this.next(), this.speed);
  }

  clearAutoPlay() {
    if (!this.autoPlayInterval) return;
    window.clearInterval(this.autoPlayInterval);
    this.autoPlayInterval = null;
  }

  restartAutoPlay() {
    this.startAutoPlay();
  }

  pauseOnHover() {
    this.container.addEventListener("mouseenter", () => this.clearAutoPlay());
    this.container.addEventListener("mouseleave", () => this.startAutoPlay());
  }
}

window.addEventListener("DOMContentLoaded", () => {
  const carousel = new Carousel("#teachersCarousel");
  carousel.init();
  window.addEventListener("resize", () => carousel.goTo(carousel.current));
});
