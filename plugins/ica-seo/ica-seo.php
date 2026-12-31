<?php
/**
 * Plugin Name: ICA SEO Redirects
 * Description: Redirects for retired or changed URLs, 410 for removed pages, and language tags and wording for the German section (/de/).
 * Version: 1.5.0
 * Author: Innsbruck City Apartments
 */

if (!defined('ABSPATH')) {
    exit;
}

/**
 * Map of old paths (no leading or trailing slash) to new paths.
 */
function ica_seo_redirect_map() {
    return [
        'contact'                     => '/contact-us/',
        'contact-us/contact'          => '/contact-us/',
        'accommodation/luxury-unit-1' => '/accommodation/luxury-apartment-innsbruck-jacuzzi/',
        'accommodation/luxury-unit-3' => '/accommodation/luxury-apartment-innsbruck-balcony/',
        'sample-page'                 => '/',
        'home'                        => '/',
        // Sales-oriented posts retired when the site became lease-only.
        'property-purchase-costs-austria'                => '/renting-apartment-innsbruck-long-term/',
        'renting-vs-buying-innsbruck'                    => '/renting-apartment-innsbruck-long-term/',
    ];
}

/**
 * Retired paths that answer 410 Gone, so search engines drop them instead of
 * sending buy/invest searchers to a rental page.
 */
function ica_seo_gone_paths() {
    return [
        'can-foreigners-buy-property-in-innsbruck-tyrol',
        'innsbruck-property-investment-2026',
    ];
}

// Runs before WordPress's own old-slug and canonical guessing (priority 10).
add_action('template_redirect', function () {
    if (!is_404()) {
        return;
    }
    $uri  = isset($_SERVER['REQUEST_URI']) ? wp_unslash($_SERVER['REQUEST_URI']) : '';
    $path = trim((string) wp_parse_url($uri, PHP_URL_PATH), '/');
    if ($path !== '' && in_array($path, ica_seo_gone_paths(), true)) {
        status_header(410);
        nocache_headers();
        header('X-Robots-Tag: noindex', true);
        $template = get_404_template();
        if ($template) {
            include $template;
        }
        exit;
    }
    $map  = ica_seo_redirect_map();
    if ($path !== '' && isset($map[$path])) {
        wp_safe_redirect(home_url($map[$path]), 301);
        exit;
    }
}, 1);

require_once __DIR__ . '/includes/polylang.php';
require_once __DIR__ . '/includes/i18n.php';
require_once __DIR__ . '/includes/i18n-ui.php';
require_once __DIR__ . '/includes/i18n-setup.php';
