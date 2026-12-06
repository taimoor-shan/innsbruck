import Alpine from 'alpinejs'
import collapse from '@alpinejs/collapse'
import Swiper from 'swiper';
import { Navigation } from 'swiper/modules';

// Configure Swiper to use Navigation
Swiper.use([Navigation]);

// CF7 validation
document.addEventListener('DOMContentLoaded', function () {
    const checkin = document.querySelector('.js-checkin-date');

    if (!checkin) return;

    // Format: YYYY-MM-DD
    const today = new Date().toISOString().split('T')[0];

    checkin.setAttribute('min', today);
});

window.Alpine = Alpine
window.Swiper = Swiper;

Alpine.plugin(collapse)
Alpine.start()



