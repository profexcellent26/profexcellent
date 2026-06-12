(function initSectionHeadReveal() {
  const prefersReduced =
    typeof window.matchMedia === "function" && window.matchMedia("(prefers-reduced-motion: reduce)").matches;

  function revealSectionHead(head) {
    head.classList.add("is-visible");
  }

  document.querySelectorAll(".section-head").forEach((head) => {
    if (prefersReduced) {
      revealSectionHead(head);
      return;
    }

    const io = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            revealSectionHead(entry.target);
            io.disconnect();
          }
        });
      },
      { root: null, rootMargin: "0px 0px -5% 0px", threshold: 0.08 }
    );
    io.observe(head);

    requestAnimationFrame(() => {
      const r = head.getBoundingClientRect();
      if (r.top < window.innerHeight * 0.92 && r.bottom > 40) {
        revealSectionHead(head);
        io.disconnect();
      }
    });
  });
})();
