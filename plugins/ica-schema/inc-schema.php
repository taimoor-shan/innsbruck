<?php
if (!defined('ABSPATH')) {
    exit;
}

function ica_schema_address() {
    return array(
        '@type'           => 'PostalAddress',
        'streetAddress'   => 'Heiliggeiststrasse 2',
        'postalCode'      => '6020',
        'addressLocality' => 'Innsbruck',
        'addressRegion'   => 'Tirol',
        'addressCountry'  => 'AT',
    );
}

/** Text in the language of the current page (German wording: ica-seo). */
function ica_schema_t($text) {
    return function_exists('ica_t') ? ica_t($text) : $text;
}

/** Units in the language of the current page; English for llms.txt. */
function ica_schema_units() {
    $german = function_exists('ica_seo_is_german') && did_action('wp') && ica_seo_is_german();
    $posts = get_posts(array(
        'lang'           => $german ? 'de' : 'en', // read by Polylang, ignored without it
        'post_type'      => 'accommodation',
        'post_status'    => 'publish',
        'posts_per_page' => 50,
        'orderby'        => 'date',
        'order'          => 'ASC',
    ));
    $out = array();
    foreach ($posts as $p) {
        if (get_post_meta($p->ID, '_yoast_wpseo_meta-robots-noindex', true) !== '1') {
            $out[] = $p;
        }
    }
    return $out;
}

function ica_schema_geo($post_id) {
    $lat = get_post_meta($post_id, 'property_latitude', true);
    $lng = get_post_meta($post_id, 'property_longitude', true);
    if (!is_numeric($lat) || !is_numeric($lng)) {
        return null;
    }
    return array('@type' => 'GeoCoordinates', 'latitude' => round((float) $lat, 6), 'longitude' => round((float) $lng, 6));
}

function ica_schema_unit_nodes($post) {
    $id   = $post->ID;
    $url  = get_permalink($post);
    $desc = get_post_meta($id, '_yoast_wpseo_metadesc', true);
    if ($desc === '') {
        $desc = wp_trim_words(wp_strip_all_tags($post->post_content), 40);
    }
    $apt = array(
        '@type'            => 'Apartment',
        '@id'              => $url . '#apartment',
        'name'             => html_entity_decode(get_the_title($post), ENT_QUOTES, 'UTF-8') . ' - Innsbruck City Apartments',
        'url'              => $url,
        'description'      => $desc,
        'address'          => ica_schema_address(),
        'petsAllowed'      => false,
        'containedInPlace' => array('@id' => home_url('/#building')),
    );
    $img = get_the_post_thumbnail_url($post, 'full');
    if ($img) {
        $apt['image'] = $img;
    }
    $size = get_post_meta($id, 'size', true);
    if (is_numeric($size)) {
        $apt['floorSize'] = array('@type' => 'QuantitativeValue', 'value' => (float) $size, 'unitCode' => 'MTK');
    }
    $beds = get_post_meta($id, 'bedrooms', true);
    if (is_numeric($beds)) {
        $apt['numberOfBedrooms'] = (int) $beds;
    }
    $baths = (string) get_post_meta($id, 'bathrooms', true);
    if (preg_match('/^\s*(\d+)/', $baths, $m)) {
        $apt['numberOfBathroomsTotal'] = (int) $m[1];
        if (stripos($baths, 'toilet') !== false || stripos($baths, 'wc') !== false) {
            $apt['numberOfPartialBathrooms'] = 1;
        }
    }
    $geo = ica_schema_geo($id);
    if ($geo) {
        $apt['geo'] = $geo;
    }
    $features = array(array('@type' => 'LocationFeatureSpecification', 'name' => ica_schema_t('Fully furnished'), 'value' => true));
    if (get_post_meta($id, 'balcony', true) === '1') {
        $features[] = array('@type' => 'LocationFeatureSpecification', 'name' => ica_schema_t('Private balcony'), 'value' => true);
    }
    if (get_post_meta($id, 'jacuzzi', true) === '1') {
        $features[] = array('@type' => 'LocationFeatureSpecification', 'name' => ica_schema_t('Jacuzzi on private balcony'), 'value' => true);
    }
    $features[] = array('@type' => 'LocationFeatureSpecification', 'name' => ica_schema_t('Lift'), 'value' => false);
    $apt['amenityFeature'] = $features;

    $nodes = array($apt);
    $price = get_post_meta($id, 'property_price', true);
    if (is_numeric($price) && (float) $price > 0) {
        $nodes[] = array(
            '@type'              => 'Offer',
            '@id'                => $url . '#lease-offer',
            'url'                => $url,
            'businessFunction'   => 'http://purl.org/goodrelations/v1#LeaseOut',
            'itemOffered'        => array('@id' => $url . '#apartment'),
            'priceCurrency'      => 'EUR',
            'priceSpecification' => array(
                '@type'         => 'UnitPriceSpecification',
                'minPrice'      => (float) $price,
                'priceCurrency' => 'EUR',
                'unitCode'      => 'MON',
                'description'   => ica_schema_price_description($id),
            ),
            'offeredBy'          => array('@id' => home_url('/#organization')),
        );
    }
    return $nodes;
}

/**
 * Price description for a unit's lease offer. Uses the unit's price_note
 * (e.g. "Plus utilities (approx. €300/month), fully furnished") when set.
 */
function ica_schema_price_description($id) {
    $note = trim((string) get_post_meta($id, 'price_note', true));
    if ($note === '') {
        $note = ica_schema_t('Utilities included, fully furnished');
    }
    return ica_schema_t('Monthly rent for a long-term lease.') . ' ' . rtrim($note, '.') . '.';
}

function ica_schema_building_node($units) {
    $node = array(
        '@type'       => 'ApartmentComplex',
        '@id'         => home_url('/#building'),
        'name'        => 'Innsbruck City Apartments, Heiliggeiststrasse 2',
        'url'         => home_url('/'),
        'description' => ica_schema_t('Historic building in central Innsbruck with fully furnished apartments for long-term lease, directly from the owner. Not for sale and not a holiday rental. No lift, no pets.'),
        'address'     => ica_schema_address(),
        'petsAllowed' => false,
        'numberOfAccommodationUnits' => count($units),
    );
    if (!empty($units)) {
        $geo = ica_schema_geo($units[0]->ID);
        if ($geo) {
            $node['geo'] = $geo;
        }
        $node['containsPlace'] = array();
        foreach ($units as $u) {
            $node['containsPlace'][] = array('@id' => get_permalink($u) . '#apartment');
        }
    }
    return $node;
}

add_action('wp_head', function () {
    if (is_admin()) {
        return;
    }
    $graph = array();
    if (is_singular('accommodation')) {
        $post = get_queried_object();
        if (!$post || get_post_meta($post->ID, '_yoast_wpseo_meta-robots-noindex', true) === '1') {
            return;
        }
        $graph = ica_schema_unit_nodes($post);
        $graph[] = ica_schema_building_node(ica_schema_units());
    } elseif (is_front_page() || is_page_template('page-templates/all-properties.php')) {
        $units = ica_schema_units();
        $graph[] = ica_schema_building_node($units);
        foreach ($units as $u) {
            foreach (ica_schema_unit_nodes($u) as $n) {
                $graph[] = $n;
            }
        }
    } else {
        return;
    }
    $data = array('@context' => 'https://schema.org', '@graph' => $graph);
    echo "\n<script type=\"application/ld+json\" class=\"ica-schema\">" . wp_json_encode($data, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE) . "</script>\n";
}, 30);
