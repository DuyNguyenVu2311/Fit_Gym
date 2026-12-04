// Cart for the counter sale screen and the stock receipt/issue form.
// Tiles carry id, name, price and stock; the form posts only Lines[i].MaHangHoa / SoLuong — the server re-reads prices and stock.
(function () {
    'use strict';
    const money = value => value.toLocaleString('vi-VN') + ' VND';

    document.querySelectorAll('form[data-cart]').forEach(form => {
        const lines = new Map();
        const list = form.querySelector('[data-cart-lines]');
        const empty = form.querySelector('[data-cart-empty]');
        const total = form.querySelector('[data-cart-total]');
        const count = form.querySelector('[data-cart-count]');
        const type = form.querySelector('[data-cart-type]');
        // Sales and issues cannot take more than is on the shelf; receipts can.
        const limited = () => form.dataset.cart === 'sale' || (type && type.value === 'Xuat');

        function add(tile, step) {
            const id = tile.dataset.goods;
            const line = lines.get(id) || { name: tile.dataset.name, unit: tile.dataset.unit, price: Number(tile.dataset.price), stock: Number(tile.dataset.stock), qty: 0 };
            line.qty = Math.max(0, Math.min(line.qty + step, limited() ? line.stock : 999));
            if (line.qty === 0) lines.delete(id); else lines.set(id, line);
            render();
        }

        function render() {
            list.replaceChildren();
            let sum = 0, items = 0, index = 0;
            for (const [id, line] of lines) {
                sum += line.qty * line.price;
                items += line.qty;
                const li = document.createElement('li');
                li.className = 'cart-line';
                li.innerHTML = '<div class="cart-name"><strong></strong><span></span></div>' +
                    '<div class="cart-qty"><button type="button" class="icon-button" data-step="-1" aria-label="Bớt một">−</button><output></output><button type="button" class="icon-button" data-step="1" aria-label="Thêm một">+</button></div>' +
                    '<span class="cart-sum num"></span>' +
                    `<input type="hidden" name="Lines[${index}].MaHangHoa"><input type="hidden" name="Lines[${index}].SoLuong">`;
                li.querySelector('strong').textContent = line.name;
                li.querySelector('.cart-name span').textContent = money(line.price) + ' / ' + line.unit;
                li.querySelector('output').textContent = line.qty;
                li.querySelector('.cart-sum').textContent = money(line.qty * line.price);
                const [goodsInput, qtyInput] = li.querySelectorAll('input');
                goodsInput.value = id; qtyInput.value = line.qty;
                li.querySelectorAll('[data-step]').forEach(b => b.addEventListener('click', () => add(form.querySelector(`[data-goods="${id}"]`), Number(b.dataset.step))));
                li.querySelector('[data-step="1"]').disabled = limited() && line.qty >= line.stock;
                list.appendChild(li);
                index++;
            }
            if (empty) empty.hidden = lines.size > 0;
            if (total) total.textContent = money(sum);
            if (count) count.textContent = items + ' món';
            form.querySelectorAll('[data-cart-submit]').forEach(b => { b.disabled = lines.size === 0; });
            form.querySelectorAll('[data-goods]').forEach(tile => {
                const line = lines.get(tile.dataset.goods);
                tile.disabled = limited() && Number(tile.dataset.stock) <= (line ? line.qty : 0);
                tile.classList.toggle('in-cart', !!line);
            });
        }

        form.querySelectorAll('[data-goods]').forEach(tile => tile.addEventListener('click', () => add(tile, 1)));
        // Name search on the sale screen: hides tiles only, the cart keeps what was already picked.
        const search = form.querySelector('[data-goods-search]');
        const noMatch = form.querySelector('[data-goods-none]');
        const fold = text => text.normalize('NFD').replace(/\p{M}/gu, '').replace(/đ/gi, 'd').toLowerCase();
        if (search) {
            search.addEventListener('input', () => {
                const query = fold(search.value.trim());
                let shown = 0;
                form.querySelectorAll('[data-goods]').forEach(tile => { tile.hidden = !fold(tile.dataset.name).includes(query); if (!tile.hidden) shown++; });
                if (noMatch) noMatch.hidden = shown > 0;
            });
            search.addEventListener('keydown', e => { if (e.key === 'Enter') e.preventDefault(); }); // Enter must not post the sale
        }
        if (type) type.addEventListener('change', () => {
            // Switching a receipt to an issue trims quantities to what is on the shelf.
            for (const [id, line] of lines) { if (limited() && line.qty > line.stock) { line.qty = line.stock; if (line.qty === 0) lines.delete(id); } }
            render();
        });
        render();
    });
})();
