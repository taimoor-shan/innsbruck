<?php
/**
 * German landing page: hero, text, the featured apartments and the enquiry call.
 *
 * @package TailPress
 */

the_post();

$image = get_the_post_thumbnail_url(get_the_ID(), 'full')
    ?: get_the_post_thumbnail_url((int) get_option('page_on_front'), 'full');

ob_start();
get_template_part('template-parts/components/button', null, [
    'href' => tailpress_enquiry_url(),
    'text' => tailpress_t('Enquire now'),
    'style' => 'primary',
]);
get_template_part('template-parts/components/button', null, [
    'href' => tailpress_url('/apartments/'),
    'text' => 'Alle Wohnungen',
    'style' => 'white-solid',
]);
$buttons = ob_get_clean();

get_template_part('template-parts/components/hero', null, [
    'image' => $image,
    'height' => 'min-h-[500px] py-12',
    'text' => 'start',
    'content' => '<h1>' . esc_html(get_the_title()) . '</h1>',
    'buttons' => $buttons,
]);
?>

<section class="bg-white py-12 lg:py-20">
    <div class="container mx-auto px-4">
        <article id="post-<?php the_ID(); ?>" <?php post_class('mx-auto max-w-3xl'); ?>>
            <div class="entry-content ica-landing">
                <?php the_content(); ?>
            </div>
        </article>
    </div>
</section>

<section class="py-12 lg:py-20 bg-accent">
    <div class="container mx-auto px-4">
        <div class="flex flex-wrap justify-between items-end gap-6 mb-10">
            <h2 class="mb-0 text-3xl md:text-[36px] leading-[40px]">Unsere Wohnungen</h2>
            <?php get_template_part('template-parts/components/button', null, [
                'href' => tailpress_url('/apartments/'),
                'text' => tailpress_t('View All'),
                'style' => 'outline',
            ]); ?>
        </div>
        <?php get_template_part('template-parts/components/properties-loop', null, [
            'featured' => true,
            'posts_per_page' => 3,
            'columns' => 3,
            'class' => 'grid gap-8 grid-cols-1 md:grid-cols-2 lg:grid-cols-3',
        ]); ?>
    </div>
</section>
