<?php
/**
 * German section (/de/): page language and hreflang links.
 *
 * German content lives in pages under the /de/ parent page. A page pair is
 * linked with post meta on each side:
 *   _ica_alt_en  (on the German page)  full URL of the English equivalent
 *   _ica_alt_de  (on the English page) full URL of the German equivalent
 * Pages without a pair get only their own language attribute.
 */

if (!defined('ABSPATH')) {
    exit;
}

/**
 * True on the /de/ hub page and any page below it.
 */
function ica_seo_is_german() {
    if (!is_page()) {
        return false;
    }
    $uri = get_page_uri(get_queried_object_id());
    return $uri === 'de' || strpos((string) $uri, 'de/') === 0;
}

add_filter('language_attributes', function ($output) {
    if (!ica_seo_is_german()) {
        return $output;
    }
    $replaced = preg_replace('/lang="[^"]*"/', 'lang="de-AT"', $output, 1, $count);
    return $count ? $replaced : $output . ' lang="de-AT"';
});

add_filter('wpseo_locale', function ($locale) {
    return ica_seo_is_german() ? 'de_AT' : $locale;
});

add_action('wp_head', function () {
    if (!is_singular()) {
        return;
    }
    $id   = get_queried_object_id();
    $self = get_permalink($id);
    if (ica_seo_is_german()) {
        $de = $self;
        $en = get_post_meta($id, '_ica_alt_en', true);
    } else {
        $en = $self;
        $de = get_post_meta($id, '_ica_alt_de', true);
    }
    if (!$en || !$de) {
        return;
    }
    printf("<link rel=\"alternate\" hreflang=\"en\" href=\"%s\" />\n", esc_url($en));
    printf("<link rel=\"alternate\" hreflang=\"de\" href=\"%s\" />\n", esc_url($de));
    printf("<link rel=\"alternate\" hreflang=\"x-default\" href=\"%s\" />\n", esc_url($en));
}, 5);
