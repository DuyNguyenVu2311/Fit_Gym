(function () {
    'use strict';
    const form = document.querySelector('[data-registration-wizard]');
    if (!form) return;
    // One-page desk registration: every field is visible; the summary column shows the server quote.
    // Rules (registration-flow.js) decide whether the form may be submitted.
    const rules = window.FitGymRegistrationRules;
    const member = form.querySelector('#MaHoiVien');
    const packageInput = form.querySelector('#MaGoiTap');
    const dateInput = form.querySelector('#NgayBatDau');
    const consent = form.querySelector('#DongYSinhTracHoc');
    const method = form.querySelector('#PhuongThucThanhToan');
    const cash = form.querySelector('#CashReceived');
    const quoteToken = form.querySelector('#QuoteToken');
    const quoteState = form.querySelector('[data-quote-state]');
    const submit = form.querySelector('[data-wizard-submit]');
    const newCustomer = form.querySelector('[data-new-customer]');
    const newName = form.querySelector('#HoTenMoi');
    const newPhone = form.querySelector('#SoDienThoaiMoi');
    const error = form.querySelector('[data-wizard-error]');
    let quote = null;
    let quoteSequence = 0;
    let loading = false;
    let submitting = false;
    const money = { format: amount => `${new Intl.NumberFormat('vi-VN', { maximumFractionDigits: 2 }).format(amount)} VND` };
    const formatDate = value => value.split('-').reverse().join('/');
    const write = (selector, value) => { form.querySelector(selector).textContent = value; };
    const isNew = () => member.value === '-1';
    const state = () => ({ memberId: member.value, newName: newName?.value, newPhone: newPhone?.value, packageId: packageInput.value, startDate: dateInput.value, quote, consent: consent.checked, method: method.value, cashReceived: cash.checked });
    function showError(message) { error.textContent = message; error.hidden = false; }
    function hideError() { error.hidden = true; error.textContent = ''; }
    function render() {
        form.querySelector('[data-cash-confirmation]').hidden = method.value !== 'TienMat';
        form.querySelector('[data-qr-information]').hidden = method.value !== 'QR';
        submit.textContent = method.value === 'QR' ? 'Tạo yêu cầu QR' : 'Xác nhận đã thu tiền';
        submit.disabled = loading || submitting;
        if (newCustomer) newCustomer.hidden = !isNew();
        write('[data-review-member]', isNew() ? (newName.value.trim() ? `${newName.value.trim()} · khách mới` : 'Khách mới') : member.value ? (member.selectedOptions[0]?.textContent || '—') : '—');
        write('[data-review-package]', quote?.packageName || '—');
        write('[data-review-dates]', quote ? `${formatDate(quote.startDate)} → ${formatDate(quote.endDate)}` : '—');
        write('[data-review-total]', quote ? money.format(quote.total) : '—');
    }
    async function loadQuote() {
        const sequence = ++quoteSequence;
        quote = null;
        quoteToken.value = '';
        cash.checked = false;
        hideError();
        write('[data-quote-name]', 'Chưa xác nhận'); write('[data-quote-end]', '—'); write('[data-quote-total]', '—');
        showPromo(null);
        if (!member.value || !packageInput.value || !dateInput.value) { loading = false; quoteState.hidden = true; render(); return; }
        loading = true; render();
        quoteState.hidden = false;
        write('[data-quote-state]', 'Đang tính thời hạn và số tiền…');
        try {
            const url = new URL(form.dataset.quoteUrl, window.location.origin);
            url.searchParams.set('memberId', member.value); url.searchParams.set('packageId', packageInput.value); url.searchParams.set('startDate', dateInput.value);
            const response = await fetch(url, { headers: { Accept: 'application/json' }, cache: 'no-store' });
            if (sequence !== quoteSequence) return;
            if (response.redirected || response.status === 401) throw new Error('Phiên đăng nhập đã hết hạn. Vui lòng tải lại trang.');
            const data = await response.json();
            if (sequence !== quoteSequence) return;
            if (!response.ok) throw new Error(data.message || 'Không thể tính gói tập. Vui lòng chọn lại.');
            quote = data;
            quoteToken.value = data.quoteToken;
            if (!rules.canProceed(2, state())) { quote = null; throw new Error('Thông tin gói đã thay đổi. Vui lòng chọn lại.'); }
            write('[data-quote-name]', data.packageName); write('[data-quote-end]', formatDate(data.endDate)); write('[data-quote-total]', money.format(data.total));
            showPromo(data);
            quoteState.hidden = true; hideError();
        } catch (exception) {
            if (sequence === quoteSequence) { quote = null; quoteToken.value = ''; quoteState.hidden = true; showError(exception.message || 'Không thể kết nối. Vui lòng thử lại.'); }
        } finally { if (sequence === quoteSequence) { loading = false; render(); } }
    }
    // Promotion line: name, percent and the catalog price it came from (only when the server applied one).
    function showPromo(data) {
        const row = form.querySelector('[data-quote-promo]');
        if (!row || !row.querySelector) return;
        row.hidden = !data || !data.promotionName;
        if (!row.hidden) row.querySelector('dd').textContent = `${data.promotionName} · −${data.promotionPercent}% (giá gốc ${money.format(data.originalTotal)})`;
    }
    // The first unmet requirement, in page order, so staff fix the top-most gap first.
    function missing() {
        const current = state();
        if (!rules.canProceed(1, current)) return isNew() ? [newName.value.trim() ? newPhone : newName, 'Vui lòng nhập họ tên và số điện thoại khách mới.'] : [member, 'Vui lòng chọn hội viên.'];
        if (!rules.canProceed(2, current)) return [packageInput, 'Cần chọn gói và ngày bắt đầu để có số tiền hợp lệ.'];
        if (!rules.canProceed(3, current)) return [consent, 'Cần ghi nhận sự đồng ý của hội viên.'];
        if (!rules.canProceed(4, current)) return [cash, 'Vui lòng xác nhận đã nhận đủ tiền mặt.'];
        return null;
    }
    member.addEventListener('change', () => { cash.checked = false; consent.checked = false; hideError(); loadQuote(); });
    packageInput.addEventListener('change', loadQuote); dateInput.addEventListener('change', loadQuote);
    if (newName) newName.addEventListener('input', render);
    if (newPhone) newPhone.addEventListener('input', render);
    method.addEventListener('change', () => { cash.checked = false; hideError(); render(); });
    form.addEventListener('submit', event => {
        if (submitting) { event.preventDefault(); return; }
        hideError();
        const gap = loading ? [submit, 'Đang tính số tiền, vui lòng chờ.'] : missing();
        if (gap) {
            event.preventDefault();
            showError(gap[1]);
            if (gap[0].focus) gap[0].focus();
            return;
        }
        submitting = true; submit.disabled = true; submit.textContent = 'Đang ghi nhận…';
    });
    render();
    if (member.value && packageInput.value && dateInput.value) loadQuote();
})();
