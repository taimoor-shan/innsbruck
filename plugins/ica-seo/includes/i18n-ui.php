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
    ];
    return $de[$text] ?? $text;
}

/**
 * Enquiry page in the language of the current page.
 */
function ica_enquiry_url() {
    if (ica_seo_is_german()) {
        $page = get_page_by_path('de/kontakt');
        if ($page && $page->post_status === 'publish') {
            return get_permalink($page);
        }
    }
    return home_url('/contact-us/');
}

// Primary menu on German pages: German labels, "Startseite" stays in the
// German section, and the DE item becomes a link back to the English page.
add_filter('wp_nav_menu_objects', function ($items) {
    if (!ica_seo_is_german()) {
        return $items;
    }
    foreach ($items as $item) {
        if (trim($item->title) === 'DE') {
            $english = get_post_meta(get_queried_object_id(), 'ica_alt_en', true);
            $item->title      = 'EN';
            $item->attr_title = 'English';
            $item->url        = $english ? $english : home_url('/');
            $item->classes    = array_diff((array) $item->classes, ['current-menu-item', 'current-menu-ancestor', 'current-menu-parent']);
            $item->current    = false; // no aria-current on the link to the English page
        } elseif (trim($item->title) === 'Home') {
            $item->title = ica_t('Home');
            $item->url   = home_url('/de/');
        } else {
            $item->title = ica_t(trim($item->title));
        }
    }
    return $items;
});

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
            'Phone Number'                      => 'Telefonnummer',
            '(include country code)'            => '(mit Ländervorwahl)',
            'Apartment Type'                    => 'Art der Wohnung',
            'Number of Occupants'               => 'Anzahl der Personen',
            'Maximum 4'                         => 'Maximal 4',
            'Preferred Move-in or Viewing Date' => 'Gewünschter Einzugs- oder Besichtigungstermin',
            'Additional Details'                => 'Ihre Nachricht',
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
