<?php
/**
 * Plugin Name: ICA Schema and llms.txt
 * Description: Structured data (Apartment, lease Offer, ApartmentComplex) built from the apartment fields, plus /llms.txt for AI assistants. Long-term lease only.
 * Version: 1.0.0
 * Author: Innsbruck City Apartments
 */

if (!defined('ABSPATH')) {
    exit;
}

require_once __DIR__ . '/inc-schema.php';
require_once __DIR__ . '/inc-llms.php';
