// resources/js/app.js
import './bootstrap';
import '../css/app.css';
import '../css/light-theme.css';
import '../css/dark-theme.css';
import '../css/modals.css';

import { createApp, h } from 'vue';
import { createInertiaApp, router } from '@inertiajs/vue3';
import { resolvePageComponent } from 'laravel-vite-plugin/inertia-helpers';
import { ZiggyVue } from '../../vendor/tightenco/ziggy';
import { formatDate, formatDateTime, formatTime, getPanelTimezone, setPanelTimezone } from './utils/date';
import ExpandableSearch from './Components/ExpandableSearch.vue';

// Close the topmost visible modal cleanly via its Vue/Bootstrap close control
function closeTopVisibleModal(targetModal = null) {
    const visibleModals = Array.from(document.querySelectorAll('.modal')).filter((el) => {
        if (el.classList.contains('show') || el.classList.contains('d-block')) return true;
        const style = window.getComputedStyle(el);
        return style.display !== 'none' && style.visibility !== 'hidden';
    });

    const modal = targetModal || visibleModals[visibleModals.length - 1];
    if (!modal) return false;

    // 1. Standard Bootstrap / Vue close buttons in modal header
    const headerClose =
        modal.querySelector('.modal-header .btn-close') ||
        modal.querySelector('.modal-header [data-bs-dismiss="modal"]') ||
        modal.querySelector('.modal-header button[aria-label="Close"]') ||
        modal.querySelector('.modal-header button[title*="Close" i]');
    if (headerClose && !headerClose.disabled) {
        headerClose.click();
        return true;
    }

    // 2. Icon-only close button inside modal header (e.g. Material icon "close")
    const headerButtons = Array.from(modal.querySelectorAll('.modal-header button'));
    const iconCloseBtn = headerButtons.find((btn) => {
        const text = (btn.textContent || '').trim().toLowerCase();
        return text === 'close' || text === '×' || text === 'x';
    });
    if (iconCloseBtn && !iconCloseBtn.disabled) {
        iconCloseBtn.click();
        return true;
    }

    // 3. Cancel / Close button in modal footer or body
    const footerButtons = Array.from(modal.querySelectorAll('.modal-footer button, [data-bs-dismiss="modal"]'));
    const cancelBtn = footerButtons.find((btn) => {
        const text = (btn.textContent || '').trim().toLowerCase();
        return text === 'cancel' || text === 'close' || text === 'dismiss' || btn.hasAttribute('data-bs-dismiss');
    });
    if (cancelBtn && !cancelBtn.disabled) {
        cancelBtn.click();
        return true;
    }

    // 4. Fallback: Bootstrap Modal JS instance or clickable backdrop
    if (window.bootstrap?.Modal) {
        const bsInstance = window.bootstrap.Modal.getInstance(modal);
        if (bsInstance) {
            bsInstance.hide();
            return true;
        }
    }

    const backdrops = document.querySelectorAll('.modal-backdrop');
    if (backdrops.length > 0) {
        backdrops[backdrops.length - 1].click();
        return true;
    }

    return false;
}

// Global Escape key handler to close any open modal across all pages
document.addEventListener('keydown', (e) => {
    if (e.key !== 'Escape') return;
    if (closeTopVisibleModal()) {
        e.preventDefault();
    }
});

// Global click-outside handler when clicking directly on the .modal flex overlay
document.addEventListener('click', (e) => {
    const target = e.target;
    if (target instanceof HTMLElement && target.classList.contains('modal')) {
        closeTopVisibleModal(target);
    }
});

// Clean up body scroll lock on Inertia navigation without deleting Vue <Teleport> modals
router.on('navigate', () => {
    document.body.classList.remove('modal-open');
    document.body.style.overflow = '';
    document.body.style.paddingRight = '';
});

const appName = import.meta.env.VITE_APP_NAME || 'Nimbus';

createInertiaApp({
    title: (title) => `${title} - ${appName}`,
    resolve: (name) => resolvePageComponent(`./Pages/${name}.vue`, import.meta.glob('./Pages/**/*.vue')),
    setup({ el, App, props, plugin }) {
        if (props.initialPage?.props?.timezone) {
            setPanelTimezone(props.initialPage.props.timezone);
        }

        const vueApp = createApp({ render: () => h(App, props) });
        vueApp.component('ExpandableSearch', ExpandableSearch);
        vueApp.config.globalProperties.$formatDate = formatDate;
        vueApp.config.globalProperties.$formatDateTime = formatDateTime;
        vueApp.config.globalProperties.$formatTime = formatTime;
        vueApp.config.globalProperties.$panelTimezone = getPanelTimezone;

        return vueApp
            .use(plugin)
            .use(ZiggyVue)
            .mount(el);
    },
    progress: {
        color: '#4B5563',
    },
});