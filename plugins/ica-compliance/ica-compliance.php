<?php
/**
 * Plugin Name: ICA Compliance and Forms
 * Description: Enquiry-form wording, privacy notice, honeypot anti-spam and legal-page helpers for Innsbruck City Apartments.
 * Version: 1.1.2
 * Author: Innsbruck City Apartments
 */

if (!defined('ABSPATH')) {
    exit;
}

/**
 * URL of a published page by slug, or '' when it does not exist or is not public.
 */
function ica_public_page_url($slug) {
    $page = get_page_by_path($slug);
    if ($page && $page->post_status === 'publish') {
        return get_permalink($page);
    }
    return '';
}

// Enquiry form: wording, privacy notice and honeypot (CF7 stores these in protected meta, so they are filtered here).
add_filter('wpcf7_contact_form_properties', function ($properties) {
    if (is_admin()) {
        return $properties;
    }
    if (!empty($properties['form'])) {
        $form = $properties['form'];
        $form = str_replace(
            ['"Send Inquiry"', 'Number of Guests', 'Preferred Check-in', 'Tell us about your stay requirements...', 'Tell us whether you want to buy or lease, and your timeline...'],
            ['"Enquire now"', 'Number of Occupants', 'Preferred Move-in or Viewing Date', 'Tell us your preferred move-in date and how long you plan to stay...', 'Tell us your preferred move-in date and how long you plan to stay...'],
            $form
        );
        $form = str_replace('Preferred Start or Viewing Date', 'Preferred Move-in or Viewing Date', $form);
        if (strpos($form, 'ica-extras') === false && strpos($form, '[submit') !== false) {
            $privacy = ica_public_page_url('privacy-policy');
            $notice  = $privacy
                ? '<p class="mt-4 text-sm text-gray-600">We use your details only to reply to your enquiry. See our <a href="' . esc_url($privacy) . '">privacy policy</a>.</p>'
                : '';
            $extras = '<div class="ica-extras">'
                . '<div class="ica-hp" style="display:none" hidden aria-hidden="true"><label>Leave this field empty <input type="text" name="ica_website" value="" tabindex="-1" autocomplete="off" aria-hidden="true"></label></div>'
                . $notice . '</div>';
            // Without this tag CF7 puts the Cloudflare Turnstile box at the top of the form.
            // The form card is always light, so the box must not follow the visitor's dark mode.
            if (strpos($form, '[turnstile') === false) {
                $extras .= '<div class="mt-4">[turnstile theme:light]</div>';
            }
            $form = preg_replace('/(<div class="mt-6">\s*\[submit)/', $extras . '$1', $form, 1);
        }
        $properties['form'] = $form;
    }
    if (!empty($properties['mail']['body'])) {
        $properties['mail']['body'] = str_replace(
            ['New Booking Inquiry', '>Guests<', '>Check-in<'],
            ['New Enquiry', '>Occupants<', '>Preferred move-in or viewing date<'],
            $properties['mail']['body']
        );
    }
    if (!empty($properties['mail']['subject']) && strpos($properties['mail']['subject'], 'Form Submission') !== false) {
        $properties['mail']['subject'] = '[_site_title] "Website enquiry"';
    }
    return $properties;
});

// Honeypot: silently treat submissions that fill the hidden field as spam.
add_filter('wpcf7_spam', function ($spam) {
    if (!empty($_POST['ica_website'])) {
        return true;
    }
    return $spam;
});
