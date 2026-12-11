/* ============================================================
   animations.js  –  JS-driven animations
   ============================================================ */

/* ── Button ripple effect ─────────────────────────────────────── */
export function addRippleEffect() {
  document.querySelectorAll('.btn').forEach(btn => {
    if (btn.dataset.rippleReady) return;
    btn.dataset.rippleReady = '1';
    btn.addEventListener('click', function (e) {
      const rect   = btn.getBoundingClientRect();
      const x      = e.clientX - rect.left;
      const y      = e.clientY - rect.top;
      const ripple = document.createElement('span');
      ripple.className = 'btn-ripple';
      ripple.style.cssText = `left:${x - 3}px;top:${y - 3}px`;
      btn.appendChild(ripple);
      ripple.addEventListener('animationend', () => ripple.remove());
    });
  });
}

/* ── Staggered card entrance ──────────────────────────────────── */
export function animateEntrance() {
  /* Cards */
  document.querySelectorAll('.card').forEach((el, i) => {
    el.style.setProperty('--i', i);
    el.classList.add('anim-card');
    el.addEventListener('animationend', () => el.classList.remove('anim-card'), { once: true });
  });

  /* Stat cards */
  document.querySelectorAll('.stat-card').forEach((el, i) => {
    el.style.setProperty('--i', i);
    el.classList.add('anim-card');
    el.addEventListener('animationend', () => el.classList.remove('anim-card'), { once: true });
  });

  /* Staff cards */
  document.querySelectorAll('.staff-card').forEach((el, i) => {
    el.style.setProperty('--i', i);
    el.classList.add('anim-card');
    el.addEventListener('animationend', () => el.classList.remove('anim-card'), { once: true });
  });

  /* Table rows */
  document.querySelectorAll('tbody tr').forEach((el, i) => {
    el.style.setProperty('--i', i);
    el.classList.add('anim-row');
    el.addEventListener('animationend', () => el.classList.remove('anim-row'), { once: true });
  });

  /* Notification items */
  document.querySelectorAll('.notif-item').forEach((el, i) => {
    el.style.setProperty('--i', i);
    el.classList.add('anim-fade');
    el.addEventListener('animationend', () => el.classList.remove('anim-fade'), { once: true });
  });

  /* Location cards */
  document.querySelectorAll('.loc-card').forEach((el, i) => {
    el.style.setProperty('--i', i);
    el.classList.add('anim-card');
    el.addEventListener('animationend', () => el.classList.remove('anim-card'), { once: true });
  });

  /* Wire ripple on newly injected buttons */
  addRippleEffect();
}

/* ── Stat counter ─────────────────────────────────────────────── */
export function animateCounters() {
  document.querySelectorAll('.stat-value').forEach(el => {
    const raw    = el.textContent.trim();
    const target = parseInt(raw, 10);
    if (isNaN(target) || target === 0) return;

    const duration  = 700;
    const startTime = performance.now();
    el.textContent  = '0';

    function tick(now) {
      const elapsed  = now - startTime;
      const progress = Math.min(elapsed / duration, 1);
      /* ease-out cubic */
      const eased    = 1 - Math.pow(1 - progress, 3);
      el.textContent = Math.round(eased * target);
      if (progress < 1) requestAnimationFrame(tick);
    }

    requestAnimationFrame(tick);
  });
}

/* ── Lazy-load images with IntersectionObserver ───────────────── */
export function lazyLoadImages() {
  const images = document.querySelectorAll('img[src]');

  if (!('IntersectionObserver' in window)) {
    /* Fallback: load all immediately */
    return;
  }

  const observer = new IntersectionObserver((entries, obs) => {
    entries.forEach(entry => {
      if (!entry.isIntersecting) return;
      const img = entry.target;
      img.style.transition = 'opacity .3s ease';
      img.style.opacity = '0';

      const temp = new Image();
      temp.onload = () => {
        img.style.opacity = '1';
      };
      temp.src = img.src;

      obs.unobserve(img);
    });
  }, { rootMargin: '80px' });

  images.forEach(img => {
    img.style.opacity = '0';
    observer.observe(img);
    /* Trigger immediately if already in view */
    img.onload = () => { img.style.opacity = '1'; };
    if (img.complete) img.style.opacity = '1';
  });
}

/* ── Page content transition ──────────────────────────────────── */
export function triggerPageTransition(contentEl) {
  contentEl.classList.remove('content-enter');
  /* Force reflow so animation restarts */
  void contentEl.offsetWidth;
  contentEl.classList.add('content-enter');
}
