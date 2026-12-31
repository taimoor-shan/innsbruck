<?php
/**
 * One-time set-up of the German version, as WordPress abilities so that it can
 * be run without wp-admin. Administrators only. Running it again is safe.
 *
 *   ica/setup-german   languages, settings, language of the existing content
 *                      and the menu on German pages
 *   ica/term-seo       search title and description of an apartment type
 */

if (!defined('ABSPATH')) {
    exit;
}

add_action('wp_abilities_api_categories_init', function () {
    wp_register_ability_category('ica', [
        'label'       => 'Innsbruck City Apartments',
        'description' => 'Set-up of the German version of the site.',
    ]);
});

add_action('wp_abilities_api_init', function () {
    $admin = function () {
        return current_user_can('manage_options');
    };
    wp_register_ability('ica/setup-german', [
        'label'               => 'Set up the German version',
        'description'         => 'Adds English (default, no prefix) and German (/de/) to Polylang, marks content without a language as English, and uses the primary menu for both. Changes no text. Safe to run again.',
        'category'            => 'ica',
        'input_schema'        => ['type' => 'object', 'properties' => [], 'default' => []],
        'output_schema'       => ['type' => 'object'],
        'permission_callback' => $admin,
        'execute_callback'    => 'ica_setup_german',
        'meta'                => ['show_in_rest' => true, 'annotations' => ['readonly' => false, 'destructive' => false, 'idempotent' => true]],
    ]);
    wp_register_ability('ica/term-seo', [
        'label'               => 'Set the search title and description of an apartment type',
        'description'         => 'Saves the Yoast title and meta description of a property_type term.',
        'category'            => 'ica',
        'input_schema'        => [
            'type'       => 'object',
            'properties' => [
                'term_id'     => ['type' => 'integer'],
                'title'       => ['type' => 'string'],
                'description' => ['type' => 'string'],
            ],
            'required'   => ['term_id', 'title', 'description'],
        ],
        'output_schema'       => ['type' => 'object'],
        'permission_callback' => $admin,
        'execute_callback'    => 'ica_set_term_seo',
        'meta'                => ['show_in_rest' => true, 'annotations' => ['readonly' => false, 'destructive' => false, 'idempotent' => true]],
    ]);
});

function ica_setup_german() {
    if (!function_exists('PLL') || !PLL()) {
        return new WP_Error('ica_no_polylang', 'Polylang is not active.');
    }
    $model  = PLL()->model;
    $report = ['added' => [], 'marked_english' => []];

    foreach ([
        ['name' => 'English', 'slug' => 'en', 'locale' => 'en_US', 'flag' => 'gb', 'term_group' => 0],
        ['name' => 'Deutsch', 'slug' => 'de', 'locale' => 'de_AT', 'flag' => 'at', 'term_group' => 1],
    ] as $language) {
        if ($model->languages->get($language['slug'])) {
            continue;
        }
        $added = $model->languages->add($language);
        if (is_wp_error($added)) {
            return $added;
        }
        $report['added'][] = $language['slug'];
    }

    // /de/ for German, nothing for English, German home at /de/, and no
    // redirect by browser language.
    foreach ([
        'default_lang'  => 'en',
        'force_lang'    => 1,
        'rewrite'       => true,
        'hide_default'  => true,
        'redirect_lang' => true,
        'browser'       => false,
        'media_support' => false,
        'sync'          => [],
    ] as $key => $value) {
        $error = PLL()->options->set($key, $value);
        if (is_wp_error($error) && $error->has_errors()) {
            return $error;
        }
    }

    // Everything that exists is English until it is given another language.
    $english = $model->languages->get('en');
    foreach (['post' => $model->post, 'term' => $model->term] as $kind => $objects) {
        $types = $kind === 'post' ? $model->get_translated_post_types() : $model->get_translated_taxonomies();
        $ids   = $objects->get_objects_with_no_lang(-1, array_values($types));
        if ($ids) {
            $objects->set_language_in_mass($ids, $english);
        }
        $report['marked_english'][$kind] = count($ids);
    }

    // Both languages use the menu that is in the primary place now.
    $menus = PLL()->options->get('nav_menus');
    $theme = get_option('stylesheet');
    $menu  = (int) (get_option('theme_mods_' . $theme)['nav_menu_locations']['primary'] ?? 0);
    if ($menu && empty($menus[$theme]['primary']['de'])) {
        $menus[$theme]['primary'] = ['en' => $menu, 'de' => $menu];
        PLL()->options->set('nav_menus', $menus);
    }
    $report['menu'] = $menu;

    PLL()->options->save();
    $model->clean_languages_cache();
    delete_option('rewrite_rules'); // rebuilt on the next request
    return $report;
}

function ica_set_term_seo($input) {
    $term = get_term((int) $input['term_id'], 'property_type');
    if (!$term || is_wp_error($term) || !class_exists('WPSEO_Taxonomy_Meta')) {
        return new WP_Error('ica_term_seo', 'No such apartment type, or Yoast SEO is not active.');
    }
    WPSEO_Taxonomy_Meta::set_values($term->term_id, 'property_type', [
        'wpseo_title' => sanitize_text_field($input['title']),
        'wpseo_desc'  => sanitize_text_field($input['description']),
    ]);
    do_action('edited_term', $term->term_id, $term->term_taxonomy_id, 'property_type');
    return ['term_id' => $term->term_id];
}
