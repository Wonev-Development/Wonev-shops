const marketUi = document.querySelector('.market-ui');
const checkoutUi = document.querySelector('.checkout-ui');
const products = document.querySelector('.products');
const itemCount = document.querySelector('.item-count');
const closeButton = document.querySelector('.close-button');
const checkoutCloseButton = document.querySelector('.checkout-close-button');
const receiptItems = document.querySelector('.receipt-items');
const receiptCount = document.querySelector('.receipt-count');
const checkoutTotal = document.querySelector('.checkout-total');
const checkoutMessage = document.querySelector('.checkout-message');
const checkoutConfirm = document.querySelector('.checkout-confirm');
const bankBalance = document.querySelector('.bank-balance');
const cashBalance = document.querySelector('.cash-balance');
const paymentOptions = document.querySelector('.payment-options');
const worldPrompt = document.querySelector('#world-prompt');
const worldPromptLabel = worldPrompt.querySelector('.world-prompt-label');
const worldPromptSecondary = worldPrompt.querySelector('.world-prompt-secondary');
const notification = document.querySelector('.wonev-notify');
const notificationIcon = notification.querySelector('.notify-icon');
const notificationHeading = notification.querySelector('.notify-heading');
const notificationMessage = notification.querySelector('.notify-message');
let notificationTimer = null;
let notificationHideTimer = null;
let worldPromptVisible = false;
let currentLocale = 'tr';
let translations = {};

function t(key, ...args) {
    const value = translations[key] ?? key;
    let index = 0;
    return String(value).replace(/%[sd]/g, () => String(args[index++] ?? ''));
}

function applyLocale(data) {
    if (!data || !data.translations || typeof data.translations !== 'object') return;
    currentLocale = data.locale === 'en' ? 'en' : 'tr';
    translations = data.translations;
    document.documentElement.lang = currentLocale;
    document.querySelectorAll('[data-i18n]').forEach(element => {
        element.textContent = t(element.dataset.i18n);
    });
    document.querySelectorAll('[data-i18n-aria-label]').forEach(element => {
        element.setAttribute('aria-label', t(element.dataset.i18nAriaLabel));
    });
    itemCount.textContent = t('item_count', products.querySelectorAll('.product-card').length);
    products.querySelectorAll('.product-card').forEach(card => {
        const name = translations[`product_${card.dataset.id}`];
        if (!name) return;
        const heading = card.querySelector('.product-details h2');
        if (heading) heading.textContent = name;
        const product = productCatalog.get(card.dataset.id);
        if (product) product.name = name;
    });
    syncProductButtons();
    if (activeScreen === 'checkout') {
        renderPaymentSelection();
        renderLocalReceipt();
    }
    if (worldPromptVisible) {
        worldPromptLabel.textContent = t(worldPrompt.dataset.kind === 'checkout' ? 'prompt_checkout' : 'prompt_products');
    }
}


function refreshUiVisibility() {
    document.body.style.display = activeScreen || worldPromptVisible || !notification.hidden ? 'flex' : 'none';
}

function showNotification(data) {
    const type = ['success', 'error', 'warning', 'info'].includes(data.type) ? data.type : 'info';
    const titles = {
        success: t('notify_success'),
        error: t('notify_error'),
        warning: t('notify_warning'),
        info: t('notify_info')
    };
    const symbols = { success: '✓', error: '×', warning: '!', info: 'i' };
    const duration = Math.min(6500, Math.max(1500, Number(data.duration) || 3700));

    clearTimeout(notificationTimer);
    clearTimeout(notificationHideTimer);

    notification.hidden = false;
    notification.className = `wonev-notify ${type} visible`;
    notificationIcon.textContent = symbols[type];
    notificationHeading.textContent = data.title ? String(data.title) : titles[type];
    notificationMessage.textContent = String(data.message || '').slice(0, 320);
    notification.style.setProperty('--notify-duration', `${duration}ms`);
    const progress = notification.querySelector('.notify-progress');
    progress.style.animation = 'none';
    void progress.offsetWidth;
    progress.style.animation = '';
    refreshUiVisibility();

    notificationTimer = setTimeout(() => {
        notification.classList.remove('visible');
        notificationHideTimer = setTimeout(() => {
            notification.hidden = true;
            refreshUiVisibility();
        }, 220);
    }, duration);
}

function hideWorldPrompt() {
    if (!worldPromptVisible) return;
    worldPromptVisible = false;
    worldPrompt.classList.remove('visible');
    refreshUiVisibility();
}

function showWorldPrompt(data) {
    if (activeScreen) return;
    const x = Number(data.x);
    const y = Number(data.y);
    if (!Number.isFinite(x) || !Number.isFinite(y)) return;

    worldPrompt.style.left = `${x * 100}%`;
    worldPrompt.style.top = `${y * 100}%`;
    worldPrompt.dataset.kind = data.kind;
    worldPromptLabel.textContent = t(data.kind === 'checkout' ? 'prompt_checkout' : 'prompt_products');
    worldPromptSecondary.hidden = data.kind !== 'checkout' || data.secondaryKind !== 'products';
    if (!worldPromptVisible) {
        worldPromptVisible = true;
        worldPrompt.classList.add('visible');
        refreshUiVisibility();
    }
}


const basketItem = [];
const productCatalog = new Map();
const verifiedCatalog = new Map();
const MAX_ITEM_QUANTITY = 20;
const MAX_CART_QUANTITY = 60;
let activeScreen = null;
let selectedPayment = 'bank';
let checkoutBusy = false;
let checkoutPreview = null;
let checkoutRequestId = 0;

function escapeHtml(value) {
    return String(value).replace(/[&<>"']/g, character => ({
        '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;'
    }[character]));
}

function money(value) {
    const amount = Number(value);
    return `$${Number.isFinite(amount) ? amount.toLocaleString(currentLocale === 'en' ? 'en-US' : 'tr-TR') : 0}`;
}

function nuiPost(callbackName, data = {}) {
    return fetch(`https://${GetParentResourceName()}/${callbackName}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(data)
    }).then(response => {
        if (!response.ok) throw new Error(t('nui_request_error', response.status));
        return response.json();
    });
}

products.addEventListener('click', event => {
    const button = event.target.closest('.add-button');
    if (!button || !products.contains(button)) return;

    const card = button.closest('.product-card');
    if (!card) return;

    const added = toggleCartItem(card.dataset.id);
    updateButton(button, added);
    notifyBasketStatus();
});

function cartQuantity() {
    return basketItem.reduce((sum, item) => sum + item.quantity, 0);
}

function cartPayload() {
    return basketItem.map(item => ({ id: item.id, quantity: item.quantity }));
}

function notifyBasketStatus() {
    nuiPost('wonev:basketStatus', { count: cartQuantity() }).catch(error => {
        console.error('[wonev-shops]', t('console_basket'), error);
    });
}

function toggleCartItem(itemId) {
    const index = basketItem.findIndex(item => item.id === itemId);
    if (index !== -1) {
        basketItem.splice(index, 1);
        return false;
    }
    if (cartQuantity() >= MAX_CART_QUANTITY) return false;
    basketItem.push({ id: itemId, quantity: 1 });
    return true;
}

function updateButton(button, added) {
    button.classList.toggle('added', added);
    button.setAttribute('aria-pressed', String(added));
    button.querySelector('span').textContent = added
        ? t('in_cart')
        : t('add_to_cart');
}

function syncProductButtons() {
    const selectedIds = new Set(basketItem.map(item => item.id));
    products.querySelectorAll('.product-card').forEach(card => {
        const button = card.querySelector('.add-button');
        if (button) updateButton(button, selectedIds.has(card.dataset.id));
    });
}

function clearBasket(notifyClient = true) {
    basketItem.length = 0;
    productCatalog.clear();
    verifiedCatalog.clear();
    checkoutPreview = null;
    selectedPayment = 'bank';
    ++checkoutRequestId;
    syncProductButtons();
    renderLocalReceipt();
    if (notifyClient) notifyBasketStatus();
}

function showMarketItems(items) {
    const selectedIds = new Set(basketItem.map(item => item.id));
    const validItems = items.filter(item =>
        item && typeof item.item_name === 'string' && /^[a-z0-9_-]+$/i.test(item.item_name)
    );

    for (const item of validItems) {
        productCatalog.set(item.item_name, {
            name: String(translations[`product_${item.item_name}`] || item.name || t('product_fallback')),
            price: Number(item.price) || 0
        });
    }

    products.innerHTML = validItems.map(item => {
        const id = item.item_name;
        const name = escapeHtml(translations[`product_${id}`] || item.name || t('product_fallback'));
        const price = escapeHtml(item.price ?? 0);
        const added = selectedIds.has(id);
        return `
            <article class="product-card" data-id="${id}">
                <div class="product-image">
                    <img src="assets/${id}.webp" alt="${name}"
                         onerror="this.onerror=null;this.src='assets/no-image.webp';" />
                </div>
                <div class="product-details">
                    <h2>${name}</h2>
                    <span class="price">$${price}</span>
                    <button type="button" class="add-button ${added ? 'added' : ''}"
                            aria-pressed="${added}">
                        <span>${added ? t('in_cart') : t('add_to_cart')}</span>
                    </button>
                </div>
            </article>`;
    }).join('');
    itemCount.textContent = t('item_count', validItems.length);
}

function setScreen(screen) {
    activeScreen = screen;
    if (screen) hideWorldPrompt();
    marketUi.style.display = screen === 'market' ? 'flex' : 'none';
    checkoutUi.style.display = screen === 'checkout' ? 'flex' : 'none';
    refreshUiVisibility();
}

function showCheckoutMessage(message, isError = false) {
    checkoutMessage.textContent = message;
    checkoutMessage.classList.toggle('error', isError);
}

function renderPaymentSelection() {
    paymentOptions.querySelectorAll('.payment-option').forEach(button => {
        const selected = button.dataset.payment === selectedPayment;
        button.classList.toggle('selected', selected);
        button.setAttribute('aria-pressed', String(selected));
    });
}

function renderCheckoutItems(lines) {
    const quantity = lines.reduce((sum, item) => sum + Number(item.quantity || 0), 0);
    receiptCount.textContent = t('receipt_count', lines.length, quantity);
    if (!lines.length) {
        receiptItems.innerHTML = `<div class="checkout-empty">${escapeHtml(t('checkout_empty_ui'))}</div>`;
        checkoutTotal.textContent = '$0';
        checkoutConfirm.disabled = true;
        return;
    }

    receiptItems.innerHTML = lines.map(item => {
        const id = escapeHtml(item.id);
        const unitPrice = Number(item.price || 0);
        const itemQuantity = Number(item.quantity || 1);
        return `
            <article class="receipt-item" data-id="${id}">
                <div class="receipt-image">
                    <img src="assets/${id}.webp" alt="" onerror="this.onerror=null;this.src='assets/no-image.webp';" />
                </div>
                <div class="receipt-detail">
                    <strong>${escapeHtml(item.name)}</strong>
                    <span>${money(unitPrice)} ${escapeHtml(t('per_unit'))}</span>
                    <div class="quantity-controls" role="group" aria-label="${escapeHtml(t('quantity_group', item.name))}">
                        <button type="button" class="quantity-button" data-change="-1" aria-label="${escapeHtml(t('quantity_decrease'))}">−</button>
                        <span class="quantity-value">${itemQuantity}</span>
                        <button type="button" class="quantity-button" data-change="1" aria-label="${escapeHtml(t('quantity_increase'))}" ${itemQuantity >= MAX_ITEM_QUANTITY ? 'disabled' : ''}>+</button>
                    </div>
                </div>
                <strong class="receipt-price">${money(unitPrice * itemQuantity)}</strong>
            </article>`;
    }).join('');
    checkoutTotal.textContent = money(lines.reduce((sum, item) =>
        sum + Number(item.price || 0) * Number(item.quantity || 1), 0));
}

function renderLocalReceipt() {
    const lines = basketItem.map(item => {
        const verified = verifiedCatalog.get(item.id);
        const local = productCatalog.get(item.id);
        return {
            id: item.id,
            name: verified?.name || local?.name || item.id,
            price: verified?.price ?? local?.price ?? 0,
            quantity: item.quantity
        };
    });
    renderCheckoutItems(lines);
}

async function refreshCheckoutPreview(keepMessage = false) {
    const requestId = ++checkoutRequestId;
    checkoutPreview = null;
    checkoutConfirm.disabled = true;

    if (!basketItem.length) {
        bankBalance.textContent = '—';
        cashBalance.textContent = '—';
        showCheckoutMessage(t('checkout_empty_ui'));
        return;
    }
    if (!keepMessage) showCheckoutMessage(t('checkout_checking'));

    try {
        const result = await nuiPost('wonev:checkoutPreview', { items: cartPayload() });
        if (activeScreen !== 'checkout' || requestId !== checkoutRequestId) return;

        if (result.balances) {
            bankBalance.textContent = money(result.balances.bank);
            cashBalance.textContent = money(result.balances.cash);
        }
        if (!result.success) {
            showCheckoutMessage(result.message || t('checkout_verification_failed'), true);
            return;
        }

        checkoutPreview = result;
        verifiedCatalog.clear();
        for (const item of result.items) {
            verifiedCatalog.set(item.id, { name: item.name, price: Number(item.price) });
        }
        renderCheckoutItems(result.items);
        checkoutTotal.textContent = money(result.total);
        if (!keepMessage) showCheckoutMessage(t('checkout_select_payment'));
        checkoutConfirm.disabled = checkoutBusy || !basketItem.length;
    } catch (error) {
        if (activeScreen !== 'checkout' || requestId !== checkoutRequestId) return;
        showCheckoutMessage(t('checkout_connection_error'), true);
        console.error('[wonev-shops]', t('console_checkout_preview'), error);
    }
}

function openCheckout() {
    verifiedCatalog.clear();
    checkoutBusy = false;
    selectedPayment = 'bank';
    renderPaymentSelection();
    bankBalance.textContent = t('loading');
    cashBalance.textContent = t('loading');
    renderLocalReceipt();
    setScreen('checkout');
    refreshCheckoutPreview();
}

receiptItems.addEventListener('click', event => {
    const button = event.target.closest('.quantity-button');
    if (!button || !receiptItems.contains(button) || checkoutBusy) return;
    const card = button.closest('.receipt-item');
    if (!card) return;
    const item = basketItem.find(entry => entry.id === card.dataset.id);
    if (!item) return;

    const change = Number(button.dataset.change);
    const next = item.quantity + change;
    if (next > MAX_ITEM_QUANTITY || (change > 0 && cartQuantity() >= MAX_CART_QUANTITY)) {
        showCheckoutMessage(t('quantity_limit'), true);
        return;
    }

    if (next <= 0) {
        basketItem.splice(basketItem.indexOf(item), 1);
    } else {
        item.quantity = next;
    }

    syncProductButtons();
    notifyBasketStatus();
    renderLocalReceipt();
    refreshCheckoutPreview();
});

paymentOptions.addEventListener('click', event => {
    const button = event.target.closest('.payment-option');
    if (!button || checkoutBusy || !paymentOptions.contains(button)) return;
    selectedPayment = button.dataset.payment;
    renderPaymentSelection();
});

checkoutConfirm.addEventListener('click', async () => {
    if (checkoutBusy || !checkoutPreview || !basketItem.length) return;

    checkoutBusy = true;
    checkoutConfirm.disabled = true;
    checkoutConfirm.textContent = t('checkout_processing');
    showCheckoutMessage(t('checkout_verifying'));

    try {
        const result = await nuiPost('wonev:checkout', {
            items: cartPayload(),
            paymentMethod: selectedPayment
        });
        if (!result.success) {
            showCheckoutMessage(result.message || t('checkout_transaction_failed'), true);
            await refreshCheckoutAfterError();
            return;
        }

        clearBasket();
        receiptItems.innerHTML = '';
        checkoutTotal.textContent = '$0';
        bankBalance.textContent = '—';
        cashBalance.textContent = '—';
        showCheckoutMessage(t('checkout_success_ui'));
        closeMenu(true);
    } catch (error) {
        console.error('[wonev-shops]', t('console_checkout_error'), error);
        showCheckoutMessage(t('checkout_ambiguous'), true);
        checkoutPreview = null;
    } finally {
        checkoutBusy = false;
        checkoutConfirm.textContent = t('confirm_checkout');
        checkoutConfirm.disabled = !checkoutPreview || !basketItem.length;
    }
});

async function refreshCheckoutAfterError() {
    await refreshCheckoutPreview(true);
}

window.addEventListener('message', event => {
    const data = event.data || {};
    if (data.action === 'setLocale') {
        applyLocale(data);
    } else if (data.action === 'showNotification') {
        showNotification(data);
    } else if (data.action === 'showWorldPrompt') {
        showWorldPrompt(data);
    } else if (data.action === 'hideWorldPrompt') {
        hideWorldPrompt();
    } else if (data.action === 'openItemsMenu') {
        const items = Array.isArray(data.items) ? data.items : [];
        showMarketItems(items);
        setScreen('market');
    } else if (data.action === 'openCheckoutMenu') {
        openCheckout();
    } else if (data.action === 'resetBasket') {
        clearBasket(false);
        setScreen(null);
    }
});

function closeMenu(force = false) {
    if (!activeScreen || (checkoutBusy && !force)) return;
    ++checkoutRequestId;
    checkoutPreview = null;
    setScreen(null);
    nuiPost('wonev:uiClosed').catch(error => {
        console.error('[wonev-shops]', t('console_close_error'), error);
    });
}

closeButton.addEventListener('click', () => closeMenu());
checkoutCloseButton.addEventListener('click', () => closeMenu());

document.addEventListener('keydown', event => {
    if (event.key === 'Escape' && activeScreen) closeMenu();
});

async function loadLocale() {
    try {
        const data = await nuiPost('wonev:getLocale');
        applyLocale(data);
    } catch (error) {
        console.error('[wonev-shops] Locale load failed:', error);
    }
}

loadLocale();
