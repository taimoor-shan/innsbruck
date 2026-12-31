<?php
/**
 * German section (/de/): wording of the menu, buttons, footer and enquiry form.
 *
 * Templates call ica_t('English text'). On English pages, or for a text that
 * has no translation here, the English text is returned unchanged.
 */

if (!defined('ABSPATH')) {
    exit;
}

/**
 * Text in the language of the current page.
 */
function ica_t($text) {
    if (!ica_seo_is_german()) {
        return $text;
    }
    $de = [
        // Menu, buttons, footer.
        'Home'               => 'Startseite',
        'Luxury Apartments'  => 'Luxuswohnungen',
        'Premium Apartments' => 'Premium-Wohnungen',
        'Enquire now'        => 'Jetzt anfragen',
        'Toggle menu'        => 'Menü öffnen oder schließen',
        'Quick Links'        => 'Schnellzugriff',
        'Contact Info'       => 'Kontakt',
        'WhatsApp Preferred' => 'WhatsApp bevorzugt',
        'Privacy Policy'     => 'Datenschutz',
        'Cookie Policy'      => 'Cookie-Richtlinie',
        'Terms of Use'       => 'Nutzungsbedingungen',
        'Cookie settings'    => 'Cookie-Einstellungen',
        'All rights reserved.' => 'Alle Rechte vorbehalten.',
        'Furnished apartments for long-term lease in Innsbruck, direct from the owner'
            => 'Möblierte Wohnungen zur Langzeitmiete in Innsbruck, direkt vom Eigentümer',
        'Heiliggeiststrasse 2/2a/2b, 6020 Innsbruck, Austria'
            => 'Heiliggeiststraße 2/2a/2b, 6020 Innsbruck, Österreich',
        "Heiliggeiststrasse 2/2a/2b\n6020 Innsbruck, Austria"
            => "Heiliggeiststraße 2/2a/2b\n6020 Innsbruck, Österreich",

        // Home page.
        'City centre location' => 'Zentrale Lage',
        "Heiliggeiststrasse 2 — a few minutes walk from Innsbruck's old town, the Nordkette cable car, and the main train station."
            => 'Heiliggeiststraße 2, wenige Gehminuten vom Hauptbahnhof und etwa 10 bis 15 Minuten zu Fuß von Altstadt und Maria-Theresien-Straße.',
        'Fully equipped interiors' => 'Komplett ausgestattet',
        'Quality furnishings, full kitchen, and thoughtful details — comfortable from your first month to your third year.'
            => 'Hochwertige Möbel, voll ausgestattete Küche und schnelles WLAN. Sie ziehen ein und fühlen sich vom ersten Tag an zu Hause.',
        'Long-term lease' => 'Langfristig mieten',
        'Rent long term, privately or for your company. Premium apartments from €1,900 per month plus utilities (approx. €300), fully furnished.'
            => 'Mieten Sie langfristig, privat oder für Ihr Unternehmen. Premium-Wohnungen ab € 1.900 pro Monat zzgl. Nebenkosten (ca. € 300), voll möbliert.',
        'Direct, personal service' => 'Direkt vom Eigentümer',
        'You deal with the owner directly — not a platform, not a call centre.'
            => 'Sie sprechen direkt mit dem Eigentümer, ohne Makler und ohne Provision.',
        'View All'       => 'Alle ansehen',

        // Apartment cards and pages.
        'From'           => 'ab',
        'month'          => 'Monat',
        'per month'      => 'pro Monat',
        'Size:'          => 'Größe:',
        'Bedrooms:'      => 'Schlafzimmer:',
        'Bathrooms:'     => 'Badezimmer:',
        'Balcony:'       => 'Balkon:',
        'Jacuzzi:'       => 'Jacuzzi:',
        'Bedrooms'       => 'Schlafzimmer',
        'Bathrooms'      => 'Badezimmer',
        'Heating demand (HWB):'     => 'Heizwärmebedarf (HWB):',
        'Energy efficiency (fGEE):' => 'Gesamtenergieeffizienz (fGEE):',
        'Energy certificate:'       => 'Energieausweis:',
        'class'                     => 'Klasse',
        'View Apartment' => 'Zur Wohnung',
        'For Rent'       => 'Zu vermieten',
        'No longer available' => 'Nicht mehr verfügbar',
        'Utilities included, fully furnished' => 'Nebenkosten inklusive, voll möbliert',
        'photo'          => 'Foto',
        'Previous image' => 'Vorheriges Bild',
        'Next image'     => 'Nächstes Bild',
        'More'           => 'Mehr',
        'Layout'         => 'Grundriss',
        'Layout Plan'    => 'Grundriss',
        'Layout Plan for %s' => 'Grundriss: %s',
        'Floor Plan for %s'  => 'Grundriss: %s',
        'Close layout modal for %s' => 'Grundriss schließen: %s',
        'Points of Interest' => 'In der Umgebung',
        'Loading map'    => 'Karte wird geladen',
        'Your location'  => 'Ihre Wohnung',
        'Open in Google Maps' => 'In Google Maps öffnen',
        'Interested in this property?' => 'Interesse an dieser Wohnung?',
        "Fill out the form and we'll get back to you shortly."
            => 'Füllen Sie das Formular aus. Wir melden uns in Kürze bei Ihnen.',
        'Property Document' => 'Unterlagen',
        'Download the detailed property brochure or floor plan.'
            => 'Exposé oder Grundriss der Wohnung herunterladen.',
        'Brochure'       => 'Exposé',
        'All Types'      => 'Alle Wohnungen',
        '&laquo; Previous' => '&laquo; Zurück',
        'Next &raquo;'   => 'Weiter &raquo;',
        'No properties found matching your criteria.' => 'Zu Ihrer Auswahl wurde keine Wohnung gefunden.',

        // Contact page.
        'Request Information' => 'Anfrage senden',
        'Contact Information' => 'Kontaktdaten',
        'Address'        => 'Adresse',
        'Phone'          => 'Telefon',
        'Email'          => 'E-Mail',

        // Structured data (ica-schema).
        'Fully furnished' => 'Voll möbliert',
        'Private balcony' => 'Privater Balkon',
        'Jacuzzi on private balcony' => 'Jacuzzi auf dem privaten Balkon',
        'Lift'           => 'Lift',
        'Monthly rent for a long-term lease.' => 'Monatsmiete bei Langzeitmiete.',
        'Historic building in central Innsbruck with fully furnished apartments for long-term lease, directly from the owner. Not for sale and not a holiday rental. No lift, no pets.'
            => 'Historisches Haus im Zentrum von Innsbruck mit voll möblierten Wohnungen zur Langzeitmiete, direkt vom Eigentümer. Kein Verkauf, keine Ferienvermietung. Kein Lift, keine Haustiere.',
    ];
    // Customizer texts can have Windows line breaks.
    return $de[str_replace("\r\n", "\n", $text)] ?? $text;
}

/**
 * Enquiry page in the language of the current page.
 */
function ica_enquiry_url() {
    if (ica_polylang_ready()) {
        return ica_url('/contact-us/');
    }
    if (ica_seo_is_german()) {
        $page = get_page_by_path('de/kontakt');
        if ($page && $page->post_status === 'publish') {
            return get_permalink($page);
        }
    }
    return home_url('/contact-us/');
}

/**
 * URL in the language of the current page for the path of an English page or
 * apartment type. Without a published translation it is the English URL.
 */
function ica_url($path) {
    if (ica_polylang_ready() && ica_seo_is_german()) {
        $german = ica_translated_url($path, 'de');
        if ($german) {
            return $german;
        }
    }
    return home_url($path);
}

// Primary menu. German pages show the same menu with German labels and links,
// and the DE item becomes a link back to the English version of the page.
add_filter('wp_nav_menu_objects', function ($items) {
    $german = ica_seo_is_german();
    foreach ($items as $item) {
        $title = trim($item->title);
        if ($title === 'DE') {
            $other = ica_other_language_url();
            if ($german) {
                $item->title      = 'EN';
                $item->attr_title = 'English';
            }
            if ($other) {
                $item->url = $other;
            }
            // The link to the other language is never the current page.
            if ($german || $other) {
                $item->classes = array_diff((array) $item->classes, ['current-menu-item', 'current-menu-ancestor', 'current-menu-parent']);
                $item->current = false;
            }
        } elseif ($german) {
            $item->title = ica_t($title);
            $url = $title === 'Home' ? home_url('/de/') : ica_menu_item_url($item);
            if ($url !== $item->url) {
                $item->url = $url;
                if (untrailingslashit($url) === untrailingslashit(ica_current_url())) {
                    $item->classes[] = 'current-menu-item';
                    $item->current   = true;
                }
            }
        }
    }
    return $items;
}, 20); // after Polylang

/**
 * Address of this page in the other language, '' when it has none. On a German
 * page the answer is never empty: the English home page is the last resort.
 */
function ica_other_language_url() {
    $german = ica_seo_is_german();
    if (ica_polylang_ready() && method_exists(PLL()->links, 'get_translation_url')) {
        $other = PLL()->links->get_translation_url(PLL()->model->get_language($german ? 'en' : 'de'));
        return $other ? $other : ($german ? trailingslashit(get_option('home')) : '');
    }
    if (!$german) {
        return '';
    }
    $english = get_post_meta(get_queried_object_id(), 'ica_alt_en', true);
    return $english ? $english : home_url('/');
}

function ica_menu_item_url($item) {
    if (!ica_polylang_ready()) {
        return $item->url;
    }
    // Not home_url('/'): Polylang makes that the German home page inside a menu.
    if (strpos($item->url, trailingslashit(get_option('home'))) !== 0) {
        return $item->url;
    }
    $german = ica_translated_url((string) wp_parse_url($item->url, PHP_URL_PATH), 'de');
    return $german ? $german : $item->url;
}

function ica_current_url() {
    $path = isset($_SERVER['REQUEST_URI']) ? (string) wp_parse_url(wp_unslash($_SERVER['REQUEST_URI']), PHP_URL_PATH) : '/';
    return home_url($path);
}

/**
 * True when the enquiry form is shown on, or was sent from, a German page.
 * CF7 validates over the REST API, where there is no current page. The page the
 * form was on is read from the submission, or from the referer when the browser
 * fetches the validation messages.
 */
function ica_form_is_german() {
    if (ica_seo_is_german()) {
        return true;
    }
    $id  = isset($_POST['_wpcf7_container_post']) ? (int) $_POST['_wpcf7_container_post'] : 0;
    if ($id && ica_polylang_ready()) {
        return pll_get_post_language($id) === 'de';
    }
    $uri = $id ? (string) get_page_uri($id) : '';
    if (!$id && defined('REST_REQUEST') && REST_REQUEST) {
        $uri = ltrim((string) wp_parse_url((string) wp_get_raw_referer(), PHP_URL_PATH), '/');
    }
    return $uri === 'de' || strpos($uri, 'de/') === 0;
}

// Apartment types: only the visible text is German. The submitted value stays
// English, so it passes CF7's validation and the enquiry email is unchanged.
add_filter('wpcf7_form_elements', function ($html) {
    if (!ica_form_is_german()) {
        return $html;
    }
    return strtr($html, [
        '>Select Type</option>'        => '>Bitte wählen</option>',
        '>Luxury Units</option>'       => '>Luxuswohnungen</option>',
        '>Premium Apartments</option>' => '>Premium-Wohnungen</option>',
    ]);
});

// Runs after ica-compliance (priority 10), so it sees the final English form.
add_filter('wpcf7_contact_form_properties', function ($properties) {
    if (is_admin() || !ica_form_is_german()) {
        return $properties;
    }
    if (!empty($properties['form'])) {
        $properties['form'] = strtr($properties['form'], [
            'Full Name'                         => 'Vor- und Nachname',
            'John Doe'                          => 'Maria Muster',
            'Email Address'                     => 'E-Mail-Adresse',
            'your@email.com'                    => 'name@beispiel.at',
            'john@example.com'                  => 'name@beispiel.at',
            'Phone Number'                      => 'Telefon',
            '(include country code)'            => '(mit Vorwahl)',
            'Apartment Type'                    => 'Art der Wohnung',
            'Number of Occupants'               => 'Anzahl der Personen',
            'Maximum 4'                         => 'Maximal 4',
            'Preferred Move-in or Viewing Date' => 'Gewünschter Einzugs- oder Besichtigungstermin',
            'Additional Details'                => 'Ihre Nachricht',
            // Form on the apartment pages.
            'Preferred Visit Date'              => 'Besichtigungstermin',
            'Message'                           => 'Ihre Nachricht',
            "Tell us what you're looking for..." => 'Wann möchten Sie einziehen und wie lange möchten Sie bleiben?',
            'Tell us your preferred move-in date and how long you plan to stay...'
                => 'Wann möchten Sie einziehen und wie lange möchten Sie bleiben?',
            '"Enquire now"'                     => '"Jetzt anfragen"',
            'Leave this field empty'            => 'Dieses Feld leer lassen',
            'We use your details only to reply to your enquiry. See our '
                => 'Wir verwenden Ihre Angaben nur, um Ihre Anfrage zu beantworten. Mehr dazu in unserer ',
            '>privacy policy</a>'               => '>Datenschutzerklärung</a>',
        ]);
    }
    if (!empty($properties['messages'])) {
        $properties['messages'] = array_merge($properties['messages'], [
            'mail_sent_ok'     => 'Vielen Dank für Ihre Nachricht. Sie wurde gesendet.',
            'mail_sent_ng'     => 'Ihre Nachricht konnte nicht gesendet werden. Bitte versuchen Sie es später noch einmal.',
            'spam'             => 'Ihre Nachricht konnte nicht gesendet werden. Bitte versuchen Sie es später noch einmal.',
            'validation_error' => 'Bitte prüfen Sie Ihre Angaben und versuchen Sie es noch einmal.',
            'invalid_required' => 'Bitte füllen Sie dieses Feld aus.',
            'invalid_date'     => 'Bitte geben Sie ein gültiges Datum ein.',
            'invalid_number'   => 'Bitte geben Sie eine Zahl ein.',
            'number_too_small' => 'Die Zahl ist zu klein.',
            'number_too_large' => 'Die Zahl ist zu groß.',
            'invalid_email'    => 'Bitte geben Sie eine gültige E-Mail-Adresse ein.',
            'invalid_tel'      => 'Bitte geben Sie eine gültige Telefonnummer ein.',
        ]);
    }
    return $properties;
}, 20);
