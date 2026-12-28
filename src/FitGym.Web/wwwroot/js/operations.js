document.querySelectorAll('[data-sidebar-toggle]').forEach(button => {
    button.addEventListener('click', () => {
        const open = document.body.classList.toggle('sidebar-open');
        document.querySelectorAll('[data-sidebar-toggle]').forEach(control => control.setAttribute('aria-expanded', String(open)));
    });
});
// Desk forms record an entry per submit: a double click or a scanner's double Enter must not record twice.
document.addEventListener('submit', event => {
    const form = event.target;
    // defaultPrevented: client validation stopped this submit, so nothing was sent yet.
    if (!form.matches('[data-submit-once]') || event.defaultPrevented) return;
    if (form.dataset.submitting) { event.preventDefault(); return; }
    form.dataset.submitting = '1';
    // Disable on the next tick: a button disabled now is dropped from the form data, losing its name/value
    // (e.g. the day pass "Thu tiền mặt" button carries PhuongThuc). The flag above already blocks a second submit.
    setTimeout(() => form.querySelectorAll('button:not([type=button])').forEach(button => { button.disabled = true; }), 0);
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
// Dashboard entries/revenue switch. The choice lives on the host, which survives the minute-by-minute snapshot refresh.
const syncRange = host => host.querySelectorAll('[data-trend-metric]').forEach(b => b.setAttribute('aria-pressed', String(b.getAttribute('data-trend-metric') === host.getAttribute('data-metric'))));
document.addEventListener('click', event => {
    const button = event.target.closest && event.target.closest('[data-trend-metric]');
    const host = button && button.closest('[data-dashboard-host]');
    if (!host) return;
    host.setAttribute('data-metric', button.getAttribute('data-trend-metric'));
    syncRange(host);
});
// The minute refresh renders the buttons with the default state; re-apply the chosen metric after each swap.
document.querySelectorAll('[data-dashboard-host]').forEach(host => new MutationObserver(() => syncRange(host)).observe(host, { childList: true }));
// Back/forward cache restores a page whose desk form was already submitted; re-arm it so Enter and scans work again.
window.addEventListener('pageshow', event => {
    if (!event.persisted) return;
    document.querySelectorAll('form[data-submit-once]').forEach(form => {
        delete form.dataset.submitting;
        form.querySelectorAll('button:not([type=button])').forEach(button => { button.disabled = false; });
    });
});
