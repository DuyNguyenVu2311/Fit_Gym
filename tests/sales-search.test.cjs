const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');

// Minimal DOM: the sale form with three goods tiles, the name search and its "no match" line.
function element(extra = {}) {
    return { value: '', hidden: false, disabled: false, textContent: '', dataset: {}, listeners: {},
        addEventListener(name, fn) { this.listeners[name] = fn; }, replaceChildren() {}, classList: { toggle() {} }, ...extra };
}
const tiles = ['Nước suối Lavie', 'Đường glucose', 'Khăn tập'].map((name, i) => element({ dataset: { goods: String(i + 1), name, price: '10000', stock: '5', unit: 'cái' } }));
const nodes = { '[data-cart-lines]': element(), '[data-goods-search]': element(), '[data-goods-none]': element({ hidden: true }) };
const form = element({ dataset: { cart: 'sale' }, querySelector: s => nodes[s] ?? null, querySelectorAll: s => (s === '[data-goods]' ? tiles : []) });
vm.runInNewContext(fs.readFileSync('src/FitGym.Web/wwwroot/js/sales.js', 'utf8'), { document: { querySelectorAll: () => [form] } });

const search = nodes['[data-goods-search]'];
const visible = () => tiles.filter(t => !t.hidden).map(t => t.dataset.name);
const type = text => { search.value = text; search.listeners.input(); };

type('nuoc'); assert.deepEqual(visible(), ['Nước suối Lavie'], 'search ignores Vietnamese accents');
type('DUONG'); assert.deepEqual(visible(), ['Đường glucose'], 'search ignores case and matches đ as d');
type('xyz'); assert.deepEqual(visible(), []); assert.equal(nodes['[data-goods-none]'].hidden, false, 'no match shows the hint');
type('  '); assert.equal(visible().length, 3, 'clearing the search shows every tile'); assert.equal(nodes['[data-goods-none]'].hidden, true);
let prevented = false; search.listeners.keydown({ key: 'Enter', preventDefault() { prevented = true; } });
assert.ok(prevented, 'Enter in the search box must not submit the sale');
console.log('sales search: PASS');
