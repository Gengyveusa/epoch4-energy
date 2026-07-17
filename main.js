(() => {
  const lines = document.querySelectorAll(".manifesto-lines p");
  if (lines.length && "IntersectionObserver" in window) {
    const io = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add("in");
            io.unobserve(entry.target);
          }
        });
      },
      { threshold: 0.35, rootMargin: "0px 0px -8% 0px" }
    );

    lines.forEach((line, i) => {
      line.style.transitionDelay = `${i * 90}ms`;
      io.observe(line);
    });
  } else {
    lines.forEach((line) => line.classList.add("in"));
  }

  const form = document.getElementById("access-form");
  const note = document.getElementById("form-note");
  if (form && note) {
    form.addEventListener("submit", (event) => {
      event.preventDefault();
      const email = new FormData(form).get("email");
      if (!email) return;
      form.hidden = true;
      note.hidden = false;
    });
  }
})();
