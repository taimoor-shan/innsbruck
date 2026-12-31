<?php
/**
 * Default template for standard pages (Impressum, Privacy Policy, Terms and similar).
 *
 * The site header is position: fixed, so this template adds top padding
 * to keep the page title clear of the navigation.
 *
 * @package TailPress
 */

get_header();

// German landing pages get the look of the main pages instead of the plain text page.
if (tailpress_is_landing_page()) {
    get_template_part('template-parts/content', 'landing');
    get_footer();
    return;
}
?>
<!-- template: page.php -->
<section class="ica-legal-page bg-white pt-32 pb-16 md:pt-40 md:pb-24" style="padding-top:9rem">
    <div class="container mx-auto px-4">
        <?php while (have_posts()): the_post(); ?>
            <article id="post-<?php the_ID(); ?>" <?php post_class('mx-auto max-w-3xl'); ?>>
                <header class="mb-10">
                    <h1 class="text-3xl md:text-5xl font-semibold tracking-tight text-zinc-950"><?php the_title(); ?></h1>
                </header>
                <div class="entry-content">
                    <?php the_content(); ?>
                </div>
            </article>
        <?php endwhile; ?>
    </div>
</section>

<?php
get_footer();
