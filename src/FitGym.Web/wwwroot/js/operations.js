document.querySelectorAll('[data-sidebar-toggle]').forEach(button => {
    button.addEventListener('click', () => {
        const open = document.body.classList.toggle('sidebar-open');
        document.querySelectorAll('[data-sidebar-toggle]').forEach(control => control.setAttribute('aria-expanded', String(open)));
    });
});
// Desk forms record an entry per submit: a double click or a scanner's double Enter must not record twice.
document.addEventListener('submit', event => {
    const form = event.target;
    if (!form.matches('[data-submit-once]')) return;
    if (form.dataset.submitting) { event.preventDefault(); return; }
    form.dataset.submitting = '1';
    // Disable on the next tick: a button disabled now is dropped from the form data, losing its name/value
    // (e.g. the day pass "Thu tiền mặt" button carries PhuongThuc). The flag above already blocks a second submit.
    setTimeout(() => form.querySelectorAll('button[type=submit]').forEach(button => { button.disabled = true; }), 0);
});
document.addEventListener('keydown', event => {
    if (event.key === 'Escape') {
        document.body.classList.remove('sidebar-open');
        document.querySelectorAll('[data-sidebar-toggle]').forEach(control => control.setAttribute('aria-expanded', 'false'));
    }
    // "/" focuses member search unless the user is already typing somewhere.
    const typing = event.target.closest && event.target.closest('input, textarea, select, [contenteditable="true"]');
    if (event.key === '/' && !typing && !event.ctrlKey && !event.metaKey && !event.altKey) {
        const search = document.querySelector('[data-global-search]');
        if (search && search.offsetParent !== null) {
            event.preventDefault();
            search.focus();
        }
    }
});
// Light/dark toggle in the topbar; _ThemeBoot already applied the saved or OS theme before paint.
document.querySelectorAll('[data-theme-toggle]').forEach(button => {
    const sync = () => {
        const dark = document.documentElement.getAttribute('data-theme') === 'dark';
        button.setAttribute('aria-pressed', String(dark)); // the label stays "Chế độ tối"; pressed = dark is on
    };
    sync();
    button.addEventListener('click', () => {
        const next = document.documentElement.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
        document.documentElement.setAttribute('data-theme', next);
        try { localStorage.setItem('fitgym-theme', next); } catch (e) { /* private mode: theme lasts this page only */ }
        sync();
    });
});
// Dashboard 7/30-day switch. The range lives on the host, which survives the minute-by-minute snapshot refresh.
const syncRange = host => host.querySelectorAll('[data-trend-range]').forEach(b => b.setAttribute('aria-pressed', String(b.getAttribute('data-trend-range') === host.getAttribute('data-range'))));
document.addEventListener('click', event => {
    const button = event.target.closest && event.target.closest('[data-trend-range]');
    const host = button && button.closest('[data-dashboard-host]');
    if (!host) return;
    host.setAttribute('data-range', button.getAttribute('data-trend-range'));
    syncRange(host);
});
// The minute refresh renders the buttons with the default state; re-apply the chosen range after each swap.
document.querySelectorAll('[data-dashboard-host]').forEach(host => new MutationObserver(() => syncRange(host)).observe(host, { childList: true }));
// Back/forward cache restores a page whose desk form was already submitted; re-arm it so Enter and scans work again.
window.addEventListener('pageshow', event => {
    if (!event.persisted) return;
    document.querySelectorAll('form[data-submit-once]').forEach(form => {
        delete form.dataset.submitting;
        form.querySelectorAll('button[type=submit]').forEach(button => { button.disabled = false; });
    });
});
