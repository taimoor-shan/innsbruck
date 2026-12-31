<?php
/**
 * Polylang: what this site needs on top of the plugin.
 *
 * English is the default language without a prefix, German lives under /de/.
 * Everything here does nothing until Polylang is active and has both languages
 * (see i18n-setup.php).
 */

if (!defined('ABSPATH')) {
    exit;
}

// No language cookie: the language is in the address, and the cookie policy
// does not list one. Polylang loads after this plugin and keeps this value.
if (!defined('PLL_COOKIE')) {
    define('PLL_COOKIE', false);
}

/**
 * True once Polylang is active and has the German language.
 */
function ica_polylang_ready() {
    return function_exists('pll_current_language')
        && function_exists('pll_languages_list')
        && in_array('de', (array) pll_languages_list(), true);
}

// Apartments and their type have a German version. The status (for rent) is
// one shared term; its label is translated in the theme.
add_filter('pll_get_post_types', function ($types) {
    $types['accommodation'] = 'accommodation';
    return $types;
});
add_filter('pll_get_taxonomies', function ($taxonomies) {
    $taxonomies['property_type'] = 'property_type';
    return $taxonomies;
});

// ACF keeps the field key in a hidden twin of each field (size and _size).
// A new translation needs both, or image fields come back as a bare ID.
add_filter('pll_copy_post_metas', function ($keys, $sync = false, $from = 0) {
    if ($sync || !$from) {
        return $keys;
    }
    foreach (array_keys((array) get_post_meta($from)) as $key) {
        if ($key[0] !== '_' && metadata_exists('post', $from, '_' . $key)
            && strpos((string) get_post_meta($from, '_' . $key, true), 'field_') === 0) {
            $keys[] = '_' . $key;
        }
    }
    // Belongs to the hand-made page pairs from before Polylang.
    return array_diff(array_unique($keys), ['ica_alt_de', 'ica_alt_en']);
}, 10, 3);

// Visitors in any other language get the English page.
add_filter('pll_rel_hreflang_attributes', function ($hreflangs) {
    if (count($hreflangs) > 1 && isset($hreflangs['en'])) {
        $hreflangs['x-default'] = $hreflangs['en'];
    }
    return $hreflangs;
});

/**
 * URL of the translation of an English page, apartment or apartment type,
 * '' when there is none that visitors can see.
 */
function ica_translated_url($path, $lang) {
    static $cache = [];
    $path = trim((string) $path, '/');
    if (isset($cache[$lang][$path])) {
        return $cache[$lang][$path];
    }
    $url = '';
    if ($path === '') {
        $url = pll_home_url($lang);
    } elseif (preg_match('~^property_type/([^/]+)$~', $path, $m)) {
        $terms = get_terms(['taxonomy' => 'property_type', 'slug' => $m[1], 'hide_empty' => false, 'lang' => '']);
        $id    = $terms && !is_wp_error($terms) ? pll_get_term($terms[0]->term_id, $lang) : 0;
        $link  = $id ? get_term_link((int) $id, 'property_type') : '';
        $url   = is_string($link) ? $link : '';
    } else {
        $unit = preg_match('~^accommodation/([^/]+)$~', $path, $m);
        $post = $unit ? get_page_by_path($m[1], OBJECT, 'accommodation') : get_page_by_path($path);
        $id   = $post ? pll_get_post($post->ID, $lang) : 0;
        if ($id && get_post_status($id) === 'publish') {
            $url = (string) get_permalink($id);
        }
    }
    return $cache[$lang][$path] = $url;
}

/**
 * Slug of the English version of an apartment type, so that code can compare
 * it ("luxury") whatever the language of the page.
 */
function ica_property_type_key($term) {
    if (ica_polylang_ready()) {
        $id      = pll_get_term($term->term_id, 'en');
        $english = $id ? get_term($id, 'property_type') : null;
        if ($english && !is_wp_error($english)) {
            return $english->slug;
        }
    }
    return $term->slug;
}
