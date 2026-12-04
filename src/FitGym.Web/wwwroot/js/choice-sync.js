// Package cards and payment pills drive a hidden <select>, which stays the posted value and the
// input that registration-wizard.js and renewal.js read. Load this after those scripts.
(function () {
    const changed = select => select.dispatchEvent(new Event('change'));
    document.querySelectorAll('[data-sync]').forEach(group => {
        const select = document.querySelector(group.dataset.sync);
        const radios = group.querySelectorAll('input[type=radio]');
        radios.forEach(radio => {
            radio.checked = radio.value === select.value;
            radio.addEventListener('change', () => { select.value = radio.value; changed(select); });
        });
    });

    // Registration: "Khách mới" sets the member select to the new-customer value (-1), which shows the
    // new-customer fields; "Hội viên cũ" shows the member select instead.
    const mode = document.querySelector('[data-member-mode]');
    if (!mode) return;
    const member = document.querySelector('#MaHoiVien');
    const existing = document.querySelector('[data-existing-member]');
    const show = isNew => { existing.hidden = isNew; mode.querySelector(`[value=${isNew ? 'new' : 'old'}]`).checked = true; };
    mode.querySelectorAll('input').forEach(radio => radio.addEventListener('change', () => {
        const isNew = radio.value === 'new';
        show(isNew);
        member.value = isNew ? '-1' : '';
        changed(member);
    }));
    const startNew = member.value === '' || member.value === '-1';
    show(startNew);
    if (startNew && member.value !== '-1') { member.value = '-1'; changed(member); }
})();
