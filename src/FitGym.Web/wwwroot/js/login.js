(function () {
    'use strict';

    var ROLE_STORAGE_KEY = 'fitgym.login.role';
    var card = document.querySelector('[data-login-card]');
    var form = document.getElementById('login-form');
    var pinHidden = document.getElementById('Pin');
    var pinGroup = document.querySelector('[data-pin-group]');
    var pinInput = document.querySelector('[data-pin-input]');
    var slots = Array.prototype.slice.call(document.querySelectorAll('[data-pin-slot]'));
    var roleRadios = Array.prototype.slice.call(document.querySelectorAll('input[name="Role"]'));
    var roleCards = Array.prototype.slice.call(document.querySelectorAll('[data-role-card]'));
    var submitBtn = document.querySelector('[data-login-submit]');
    var lockBanner = document.querySelector('[data-lock-banner]');
    var lockText = document.querySelector('[data-lock-text]');
    var clockWrap = document.querySelector('[data-server-utc]');
    var clockEl = document.querySelector('[data-vn-clock]');
    var shiftEl = document.querySelector('[data-vn-shift]');

    if (!form || !pinHidden || !pinInput || slots.length !== 6) {
        return;
    }

    var submitting = false;
    var serverUtcRaw = clockWrap ? clockWrap.getAttribute('data-server-utc') : '';
    var parsedServerUtc = serverUtcRaw ? Date.parse(serverUtcRaw) : NaN;
    var clockOffsetMs = Number.isFinite(parsedServerUtc) ? parsedServerUtc - Date.now() : 0;

    var lockedRole = form.getAttribute('data-locked-role') || '';
    var lockedUntilRaw = lockBanner ? (lockBanner.getAttribute('data-locked-until') || '') : '';
    if (lockedUntilRaw && !/[zZ]|[+-]\d{2}:?\d{2}$/.test(lockedUntilRaw)) {
        lockedUntilRaw += 'Z';
    }
    var lockedUntilMs = lockedUntilRaw ? Date.parse(lockedUntilRaw) : NaN;
    var lockTimer = null;

    function serverNowMs() {
        return Date.now() + clockOffsetMs;
    }

    function getVietnamParts(utcMs) {
        try {
            var fmt = new Intl.DateTimeFormat('en-GB', {
                timeZone: 'Asia/Ho_Chi_Minh',
                hour12: false,
                hour: '2-digit',
                minute: '2-digit',
                second: '2-digit'
            });
            var parts = fmt.formatToParts(new Date(utcMs));
            var map = {};
            parts.forEach(function (p) { map[p.type] = p.value; });
            var hour = parseInt(map.hour, 10);
            if (hour === 24) { hour = 0; }
            return {
                hour: hour,
                text: String(hour).padStart(2, '0') + ':' + map.minute + ':' + map.second
            };
        } catch (e) {
            var vn = new Date(utcMs + 7 * 3600 * 1000);
            var h = vn.getUTCHours();
            var m = String(vn.getUTCMinutes()).padStart(2, '0');
            var s = String(vn.getUTCSeconds()).padStart(2, '0');
            return {
                hour: h,
                text: String(h).padStart(2, '0') + ':' + m + ':' + s
            };
        }
    }

    function updateClock() {
        if (!clockEl || !shiftEl) {
            return;
        }
        var vn = getVietnamParts(serverNowMs());
        clockEl.textContent = vn.text;
        if (vn.hour >= 6 && vn.hour < 14) {
            shiftEl.textContent = 'Ca sáng · 06:00–14:00';
        } else if (vn.hour >= 14 && vn.hour < 22) {
            shiftEl.textContent = 'Ca chiều · 14:00–22:00';
        } else {
            shiftEl.textContent = 'Ngoài giờ ca';
        }
    }

    function selectedRole() {
        var checked = roleRadios.find(function (r) { return r.checked; });
        return checked ? checked.value : 'NhanVien';
    }

    function isCurrentRoleLocked() {
        return Boolean(lockedRole) && selectedRole() === lockedRole && Number.isFinite(lockedUntilMs) && lockedUntilMs > serverNowMs();
    }

    function setInputsDisabled(disabled) {
        pinInput.disabled = disabled;
        if (submitBtn) {
            submitBtn.disabled = disabled;
        }
    }

    function formatCountdown(seconds) {
        var mins = Math.floor(seconds / 60);
        var secs = seconds % 60;
        return mins + ':' + String(secs).padStart(2, '0');
    }

    function renderSlots(pin) {
        var focused = document.activeElement === pinInput && !isCurrentRoleLocked();
        var activeIdx = Math.min(pin.length, slots.length - 1);
        slots.forEach(function (slot, idx) {
            slot.classList.toggle('is-filled', idx < pin.length);
            slot.classList.toggle('is-active', focused && idx === activeIdx);
        });
    }

    function syncPinValue() {
        var clean = (pinInput.value || '').replace(/\D/g, '').slice(0, 6);
        if (pinInput.value !== clean) {
            pinInput.value = clean;
        }
        pinHidden.value = clean;
        renderSlots(clean);
        return clean;
    }

    function clearPin(focusInput) {
        pinInput.value = '';
        pinHidden.value = '';
        renderSlots('');
        if (focusInput && !isCurrentRoleLocked()) {
            pinInput.focus();
            renderSlots('');
        }
    }

    function submitIfComplete() {
        if (submitting || isCurrentRoleLocked()) {
            return;
        }
        var pin = syncPinValue();
        if (/^[0-9]{6}$/.test(pin)) {
            submitting = true;
            if (typeof form.requestSubmit === 'function') {
                form.requestSubmit();
            } else {
                form.submit();
            }
        }
    }

    function syncLockUi() {
        var activeLock = isCurrentRoleLocked();
        if (card) {
            card.classList.toggle('is-locked', activeLock);
        }
        setInputsDisabled(activeLock);
        renderSlots(pinHidden.value);
        if (!lockBanner || !lockText) {
            return;
        }
        if (!activeLock) {
            var justExpired = lockTimer && lockedUntilMs <= serverNowMs();
            if (justExpired) {
                clearInterval(lockTimer);
                lockTimer = null;
            }
            lockBanner.hidden = !(justExpired && selectedRole() === lockedRole);
            if (!lockBanner.hidden) {
                lockText.textContent = 'Đã hết thời gian khóa. Bạn có thể nhập lại mã.';
                pinInput.focus();
                renderSlots(pinHidden.value);
            }
            return;
        }
        var remainSec = Math.ceil((lockedUntilMs - serverNowMs()) / 1000);
        lockBanner.hidden = false;
        var countdownEl = lockText.querySelector('[data-lock-countdown]');
        if (countdownEl) {
            countdownEl.textContent = formatCountdown(remainSec);
        } else {
            lockText.innerHTML = 'Tạm khóa. Đăng nhập lại sau <strong data-lock-countdown>' + formatCountdown(remainSec) + '</strong>';
        }
    }

    function applyRole(roleValue, options) {
        var opts = options || {};
        var matched = roleRadios.find(function (r) { return r.value === roleValue; });
        if (!matched) {
            return;
        }
        roleRadios.forEach(function (r) {
            r.checked = r.value === roleValue;
        });
        roleCards.forEach(function (label) {
            label.classList.toggle('is-selected', label.getAttribute('data-role-card') === roleValue);
        });
        if (opts.persist !== false) {
            try {
                localStorage.setItem(ROLE_STORAGE_KEY, roleValue);
            } catch (e) { }
        }
        if (opts.clear !== false) {
            clearPin(false);
        }
        syncLockUi();
        if (opts.focusPin && !isCurrentRoleLocked()) {
            pinInput.focus();
            renderSlots(pinHidden.value);
        }
    }

    // Restore last selected role only on clean GET without ?role=...
    var hasPostState = form.getAttribute('data-has-post-state') === 'true';
    var hasRoleQuery = form.getAttribute('data-has-role-query') === 'true';
    if (!hasPostState && !hasRoleQuery) {
        try {
            var savedRole = localStorage.getItem(ROLE_STORAGE_KEY);
            if (savedRole === 'NhanVien' || savedRole === 'QuanLy') {
                applyRole(savedRole, { persist: false, clear: false, focusPin: false });
            }
        } catch (e) { }
    }

    roleRadios.forEach(function (radio) {
        radio.addEventListener('change', function () {
            if (radio.checked) {
                applyRole(radio.value, { persist: true, clear: true, focusPin: true });
            }
        });
    });

    pinInput.addEventListener('focus', function () {
        if (pinGroup) {
            pinGroup.classList.remove('has-error', 'is-shake');
        }
        renderSlots(pinHidden.value);
    });

    pinInput.addEventListener('blur', function () {
        renderSlots(pinHidden.value);
    });

    pinInput.addEventListener('input', function () {
        if (isCurrentRoleLocked()) {
            clearPin(false);
            return;
        }
        syncPinValue();
        submitIfComplete();
    });

    pinInput.addEventListener('keydown', function (e) {
        if (e.repeat) {
            e.preventDefault();
            return;
        }
        if (e.ctrlKey || e.metaKey || e.altKey) {
            return;
        }
        if (e.key.length === 1 && !/^[0-9]$/.test(e.key)) {
            e.preventDefault();
        }
    });

    document.addEventListener('keydown', function (e) {
        if (e.ctrlKey || e.metaKey) {
            return;
        }
        if (e.key === 'Escape') {
            e.preventDefault();
            if (syncPinValue().length > 0) {
                clearPin(true);
            } else {
                var activeRadio = roleRadios.find(function (r) { return r.checked; });
                if (activeRadio) {
                    activeRadio.focus();
                }
            }
            return;
        }
        if (e.altKey && (e.key === '1' || e.key === '2')) {
            e.preventDefault();
            applyRole(e.key === '1' ? 'NhanVien' : 'QuanLy', { persist: true, clear: true, focusPin: true });
        }
    });

    form.addEventListener('submit', function (e) {
        if (isCurrentRoleLocked()) {
            e.preventDefault();
            return;
        }
        var pin = syncPinValue();
        if (!/^[0-9]{6}$/.test(pin)) {
            e.preventDefault();
            submitting = false;
            pinInput.focus();
        }
    });

    updateClock();
    setInterval(updateClock, 1000);
    syncLockUi();
    if (Number.isFinite(lockedUntilMs) && lockedUntilMs > serverNowMs()) {
        lockTimer = setInterval(syncLockUi, 250);
    }

    if (!isCurrentRoleLocked()) {
        pinInput.focus();
        renderSlots('');
    }
})();
