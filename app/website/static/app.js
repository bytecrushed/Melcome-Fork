/* ==========================================================================
   MELCOMBE SECURITY — MOBILE-FIRST PARALLAX & MOTION ENGINE
   (Zero cursor glow — hardware-accelerated scroll depth & clean interactions)
   ========================================================================== */

(() => {
  const docEl = document.documentElement;
  const prefersReducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
  const desktopFinePointer = window.matchMedia("(min-width: 960px) and (pointer: fine)");

  /* 1. Initial Hero Reveal */
  requestAnimationFrame(() => {
    requestAnimationFrame(() => {
      docEl.classList.add("is-ready");
    });
  });

  /* 2. Smooth Page Transitions */
  const curtain = document.querySelector(".page-curtain");
  document.querySelectorAll("[data-nav-link]").forEach((link) => {
    link.addEventListener("click", (e) => {
      if (prefersReducedMotion || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return;
      const href = link.getAttribute("href");
      if (!href || href.startsWith("#") || href === window.location.pathname) return;

      e.preventDefault();
      if (curtain) {
        curtain.classList.add("is-leaving");
        setTimeout(() => {
          window.location.href = href;
        }, 300);
      } else {
        window.location.href = href;
      }
    });
  });

  window.addEventListener("pageshow", (e) => {
    if (e.persisted && curtain) {
      curtain.classList.remove("is-leaving");
    }
  });

  /* 3. Mobile-Tuned Scroll Parallax, Window-Parallax & Scroll-Scale */
  const header = document.getElementById("site-header");
  const progressBar = document.getElementById("scroll-progress");
  const navLinks = Array.from(document.querySelectorAll(".primary-nav .nav-link"));
  const sections = navLinks
    .map((l) => {
      const hash = l.getAttribute("href")?.split("#")[1];
      return hash ? document.getElementById(hash) : null;
    })
    .filter(Boolean);

  const speedLayers = prefersReducedMotion
    ? []
    : Array.from(document.querySelectorAll("[data-parallax-speed]"));

  const windowPhotos = prefersReducedMotion
    ? []
    : Array.from(document.querySelectorAll("[data-window-parallax]"));

  const scaleStages = prefersReducedMotion
    ? []
    : Array.from(document.querySelectorAll("[data-scroll-scale]"));

  let ticking = false;
  const onScrollFrame = () => {
    const scrollY = window.scrollY;
    const vh = window.innerHeight;
    const vw = window.innerWidth;
    const isDesktop = vw >= 860;
    const maxScroll = Math.max(1, docEl.scrollHeight - vh);

    if (progressBar) {
      progressBar.style.transform = `scaleX(${(scrollY / maxScroll).toFixed(4)})`;
    }

    if (header) {
      header.classList.toggle("is-scrolled", scrollY > 20);
    }

    if (isDesktop && sections.length) {
      let activeId = "";
      for (const sec of sections) {
        if (sec.getBoundingClientRect().top <= vh * 0.42) {
          activeId = sec.id;
        }
      }
      navLinks.forEach((link) => {
        const hash = link.getAttribute("href")?.split("#")[1];
        link.classList.toggle("is-active", Boolean(activeId && hash === activeId));
      });
    }

    /* Plane Parallax (attenuated on mobile so nothing shifts out of frame) */
    const mobileFactor = isDesktop ? 1 : 0.42;
    for (const layer of speedLayers) {
      const speed = parseFloat(layer.dataset.parallaxSpeed || "0.14") * mobileFactor;
      const parent = layer.closest("section") || layer;
      const rect = parent.getBoundingClientRect();
      if (rect.bottom > -160 && rect.top < vh + 160) {
        const centerOffset = rect.top - vh * 0.5 + rect.height * 0.5;
        const y = -centerOffset * speed;
        layer.style.transform = `translate3d(0, ${y.toFixed(1)}px, 0)`;
      }
    }

    /* Internal Photo Window Parallax */
    const photoRange = isDesktop ? 42 : 22;
    for (const img of windowPhotos) {
      const frame = img.parentElement;
      if (!frame) continue;
      const rect = frame.getBoundingClientRect();
      if (rect.bottom > -80 && rect.top < vh + 80) {
        const ratio = (vh - rect.top) / (vh + rect.height);
        const clamped = Math.min(1, Math.max(0, ratio));
        const shift = (clamped - 0.5) * photoRange;
        img.style.transform = `translate3d(0, ${shift.toFixed(1)}px, 0)`;
      }
    }

    /* Apple-Style Cinema Frame Scroll-Scale (subtle on mobile to preserve full edge width) */
    for (const stage of scaleStages) {
      const rect = stage.getBoundingClientRect();
      const raw = (vh - rect.top) / (vh * 0.82);
      const progress = Math.min(1, Math.max(0, raw));
      const minScale = isDesktop ? 0.92 : 0.965;
      const scale = minScale + (1 - minScale) * progress;
      stage.style.transform = `scale(${scale.toFixed(4)})`;
    }

    ticking = false;
  };

  window.addEventListener(
    "scroll",
    () => {
      if (!ticking) {
        requestAnimationFrame(onScrollFrame);
        ticking = true;
      }
    },
    { passive: true }
  );
  window.addEventListener("resize", onScrollFrame, { passive: true });
  onScrollFrame();

  /* 4. Subtle 3D Card Tilt & Hero Wolf Depth (Desktop Fine Pointer Only — No Cursor Glow) */
  if (desktopFinePointer.matches && !prefersReducedMotion) {
    document.querySelectorAll("[data-tilt]").forEach((card) => {
      card.addEventListener("pointermove", (e) => {
        if (!desktopFinePointer.matches) return;
        const rect = card.getBoundingClientRect();
        const nx = (e.clientX - rect.left) / rect.width - 0.5;
        const ny = (e.clientY - rect.top) / rect.height - 0.5;
        const rotY = (nx * 4).toFixed(2);
        const rotX = (-ny * 4).toFixed(2);
        card.style.transform = `perspective(1100px) rotateX(${rotX}deg) rotateY(${rotY}deg) translateY(-2px)`;
      });

      card.addEventListener("pointerleave", () => {
        card.style.transform = "";
      });
    });

    const heroSection = document.getElementById("top");
    const heroWolf = document.getElementById("hero-wolf");
    if (heroSection && heroWolf) {
      heroSection.addEventListener("pointermove", (e) => {
        if (!desktopFinePointer.matches) return;
        const nx = e.clientX / window.innerWidth - 0.5;
        const ny = e.clientY / window.innerHeight - 0.5;
        heroWolf.style.transform = `translate3d(${(nx * -22).toFixed(1)}px, ${(ny * -16).toFixed(1)}px, 0)`;
      });
    }
  }

  /* 5. IntersectionObserver Reveals */
  const revealItems = document.querySelectorAll("[data-reveal]");
  if ("IntersectionObserver" in window && !prefersReducedMotion) {
    const io = new IntersectionObserver(
      (entries, obs) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add("is-inview");
            obs.unobserve(entry.target);
          }
        });
      },
      { threshold: 0.1, rootMargin: "0px 0px -24px 0px" }
    );
    revealItems.forEach((el) => io.observe(el));
  } else {
    revealItems.forEach((el) => el.classList.add("is-inview"));
  }

  /* 6. Mobile Frosted Glass Drawer */
  const menuToggle = document.getElementById("menu-toggle");
  const mobileDrawer = document.getElementById("mobile-drawer");

  const closeMenu = () => {
    document.body.classList.remove("menu-open");
    menuToggle?.setAttribute("aria-expanded", "false");
    mobileDrawer?.setAttribute("aria-hidden", "true");
  };

  if (menuToggle && mobileDrawer) {
    menuToggle.addEventListener("click", () => {
      const open = document.body.classList.toggle("menu-open");
      menuToggle.setAttribute("aria-expanded", String(open));
      mobileDrawer.setAttribute("aria-hidden", String(!open));
    });

    mobileDrawer.querySelectorAll("a").forEach((a) => a.addEventListener("click", closeMenu));
    document.addEventListener("keydown", (e) => {
      if (e.key === "Escape" && document.body.classList.contains("menu-open")) {
        closeMenu();
      }
    });
  }

  /* 7. Pre-fill Contact Reason from Service Cards */
  const reasonInput = document.getElementById("reason");
  const reasonRow = document.getElementById("reason-row");
  document.querySelectorAll("[data-enquire-service]").forEach((link) => {
    link.addEventListener("click", () => {
      const title = link.getAttribute("data-enquire-service");
      if (reasonInput && title) {
        reasonInput.value = title;
        if (reasonRow) {
          reasonRow.classList.add("is-highlighted");
          setTimeout(() => reasonRow.classList.remove("is-highlighted"), 1800);
        }
        if (desktopFinePointer.matches) {
          setTimeout(() => {
            document.getElementById("name")?.focus({ preventScroll: true });
          }, 600);
        }
      }
    });
  });

  /* 8. Async Contact Form Submission */
  const form = document.getElementById("contact-form");
  const statusEl = document.getElementById("form-status");
  const submitBtn = document.getElementById("submit-btn");
  const submitLabel = document.getElementById("submit-label");

  if (form && statusEl && submitBtn && submitLabel) {
    form.addEventListener("submit", async (e) => {
      e.preventDefault();
      submitBtn.disabled = true;
      submitLabel.textContent = "Submitting...";
      statusEl.className = "form-feedback";
      statusEl.textContent = "";

      try {
        const res = await fetch("/contact", {
          method: "POST",
          headers: { Accept: "application/json" },
          body: new FormData(form),
        });
        const data = await res.json();

        if (res.ok && data.ok) {
          statusEl.className = "form-feedback is-visible is-confirmed";
          statusEl.textContent = data.message || "Thanks for submitting!";
          form.reset();
        } else {
          statusEl.className = "form-feedback is-visible is-alert";
          statusEl.textContent = data.error || "Please enter your name and email.";
        }
      } catch {
        statusEl.className = "form-feedback is-visible is-alert";
        statusEl.textContent = "Could not send message. Please call 07392883493.";
      } finally {
        submitBtn.disabled = false;
        submitLabel.textContent = "Submit";
      }
    });
  }
})();
