// Live checklist on Change password. The checks mirror ASP.NET Core Identity's PasswordValidator, which counts
// only ASCII letters and digits: "Đ" is not an upper-case letter there, it is a special character.
(function () {
    'use strict';
    const checks = {
        length: (password, rule) => password.length >= Number(rule.dataset.min),
        upper: password => /[A-Z]/.test(password),
        lower: password => /[a-z]/.test(password),
        digit: password => /[0-9]/.test(password),
        symbol: password => /[^A-Za-z0-9]/.test(password),
        differs: (password, rule, current) => password.length > 0 && password !== current
    };
    if (typeof module !== 'undefined' && module.exports) { module.exports = checks; return; }

    const list = document.querySelector('[data-password-rules]');
    if (!list) return;
    const current = document.getElementById('current');
    const next = document.getElementById('new');
    const confirm = document.getElementById('confirm');
    const mismatch = document.querySelector('[data-confirm-mismatch]');
    const rules = [...list.querySelectorAll('[data-rule]')].map(rule => {
        const state = document.createElement('span'); // read before the rule text by screen readers
        state.className = 'visually-hidden';
        rule.prepend(state);
        return { rule, state };
    });
    const update = () => {
        rules.forEach(({ rule, state }) => {
            const met = checks[rule.dataset.rule](next.value, rule, current.value);
            rule.classList.toggle('is-met', met);
            state.textContent = met ? 'Đạt: ' : 'Chưa đạt: ';
        });
        mismatch.hidden = confirm.value === '' || confirm.value === next.value;
    };
    [current, next, confirm].forEach(input => input.addEventListener('input', update));
    update();
})();
