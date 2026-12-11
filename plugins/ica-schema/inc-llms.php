<?php
if (!defined('ABSPATH')) {
    exit;
}

/* llms.txt: a plain-text summary of the site for AI assistants. */
add_action('wp_loaded', function () {
    $path = isset($_SERVER['REQUEST_URI']) ? (string) wp_parse_url(wp_unslash($_SERVER['REQUEST_URI']), PHP_URL_PATH) : '';
    if (rtrim($path, '/') !== '/llms.txt') {
        return;
    }
    $h = home_url('/');
    $lines = array();
    $lines[] = '# Innsbruck City Apartments';
    $lines[] = '';
    $lines[] = '> Fully furnished apartments for LONG-TERM LEASE in one historic building at Heiliggeiststrasse 2, 6020 Innsbruck, Austria, rented directly by the owner (no agent commission). Premium two-bedroom apartments EUR 1,900 per month plus utilities (approx. EUR 300 per month); luxury suites from EUR 2,500 per month, utilities included. The apartments are NOT for sale and this is NOT a holiday or short-stay rental. No lift, no pets.';
    $lines[] = '';
    $lines[] = 'Location: a few minutes on foot from Innsbruck Hauptbahnhof (main station), about 10-15 minutes on foot from Maria-Theresien-Strasse and the old town.';
    $lines[] = 'Typical tenants: professionals, researchers, doctors and academics relocating to Innsbruck, remote workers, families, and employers housing staff.';
    $lines[] = 'Enquiries: ' . $h . 'contact-us/';
    $lines[] = '';
    $lines[] = '## Apartments';
    foreach (ica_schema_units() as $u) {
        $d = get_post_meta($u->ID, '_yoast_wpseo_metadesc', true);
        $lines[] = '- [' . html_entity_decode(get_the_title($u), ENT_QUOTES, 'UTF-8') . '](' . get_permalink($u) . ')' . ($d ? ': ' . $d : '');
    }
    $lines[] = '- [All apartments](' . $h . 'apartments/)';
    $lines[] = '';
    $lines[] = '## Guides for people moving to Innsbruck';
    $guides = array(
        'renting-apartment-innsbruck-long-term', 'find-apartment-innsbruck', 'furnished-apartment-innsbruck',
        'rental-scams-innsbruck', 'cost-of-living-innsbruck', 'is-innsbruck-a-good-place-to-live',
        'moving-to-innsbruck-checklist', 'meldezettel-innsbruck', 'registration-certificate-innsbruck',
        'where-to-stay-in-innsbruck', 'living-near-innsbruck-main-station', 'corporate-housing-innsbruck-guide-employers',
    );
    foreach ($guides as $slug) {
        $p = get_page_by_path($slug, OBJECT, 'post');
        if ($p && $p->post_status === 'publish') {
            $lines[] = '- [' . html_entity_decode(get_the_title($p), ENT_QUOTES, 'UTF-8') . '](' . get_permalink($p) . ')';
        }
    }
    $lines[] = '';
    $lines[] = '## Optional';
    $lines[] = '- [Blog: life in Innsbruck, day trips, events and practical guides](' . $h . 'blog/)';
    $lines[] = '- [Impressum](' . $h . 'impressum/)';
    status_header(200);
    header('Content-Type: text/plain; charset=utf-8');
    header('X-Robots-Tag: noindex');
    echo implode("\n", $lines) . "\n";
    exit;
}, 1);
