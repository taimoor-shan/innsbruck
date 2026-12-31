<?php
/**
 * German section (/de/): page language and hreflang links.
 *
 * With Polylang set up (see polylang.php) the language comes from Polylang,
 * which also prints the hreflang links. The rest of this file is what the
 * site uses without Polylang.
 *
 * German content lives in pages under the /de/ parent page. A page pair is
 * linked with post meta on each side:
 *   ica_alt_en  (on the German page)  full URL of the English equivalent
 *   ica_alt_de  (on the English page) full URL of the German equivalent
 * Pages without a pair get only their own language attribute.
 */

if (!defined('ABSPATH')) {
    exit;
}

/**
 * True when the current page is German.
 */
function ica_seo_is_german() {
    if (ica_polylang_ready()) {
        $lang = pll_current_language();
        if ($lang) {
            return $lang === 'de';
        }
    }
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
    if (ica_polylang_ready() || !is_singular()) {
        return;
    }
    $id   = get_queried_object_id();
    $self = get_permalink($id);
    $german = ica_seo_is_german();
    $other  = get_post_meta($id, $german ? 'ica_alt_en' : 'ica_alt_de', true);
    if (!$self || !$other) {
        return;
    }
    // Only print the tags for a confirmed pair: the other page must be
    // published and must point back here, or Google ignores the tags anyway.
    $other_id = url_to_postid($other);
    if (!$other_id || get_post_status($other_id) !== 'publish') {
        return;
    }
    $back = get_post_meta($other_id, $german ? 'ica_alt_de' : 'ica_alt_en', true);
    if (untrailingslashit((string) $back) !== untrailingslashit($self)) {
        return;
    }
    $en = $german ? $other : $self;
    $de = $german ? $self : $other;
    printf("<link rel=\"alternate\" hreflang=\"en\" href=\"%s\" />\n", esc_url($en));
    printf("<link rel=\"alternate\" hreflang=\"de\" href=\"%s\" />\n", esc_url($de));
    printf("<link rel=\"alternate\" hreflang=\"x-default\" href=\"%s\" />\n", esc_url($en));
}, 5);
