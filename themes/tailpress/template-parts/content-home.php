<?php
/**
 * Template part for displaying home page content.
 *
 * @package TailPress
 */

// Hero Section Fields
$content = get_the_content();
$hero_video = get_field('hero_background_video') ?: '';
$featured_image = get_the_post_thumbnail_url(get_the_ID(), 'full') ?: 'https://storage.googleapis.com/download/storage/v1/b/prd-shared-services.firebasestorage.app/o/h2m-assets%2Fb4cef5120d7ca8c5d3e060b4da4044d5a07da822.jpg?generation=1770502588636374&alt=media';
?>

<?php
// Capture buttons for Hero component
ob_start();
?>
<?php get_template_part('template-parts/components/button', null, [
    'href' => tailpress_url('/property_type/luxury/'),
    'text' => tailpress_t('Luxury Apartments'),
    'style' => 'primary'
]); ?>
<?php get_template_part('template-parts/components/button', null, [
    'href' => tailpress_url('/property_type/premium/'),
    'text' => tailpress_t('Premium Apartments'),
    'style' => 'white-solid',
    'class' => '' // Extra styling to match previous look
]); ?>
<?php
$hero_buttons = ob_get_clean();

// Render Hero Component
get_template_part('template-parts/components/hero', null, [
    'image' => $featured_image,
    'video' => $hero_video,
    'height' => 'h-[calc(100vh-80px)]',
    'text' => 'start',
    'content' => $content,
    'buttons' => $hero_buttons,
    'position' => 'bg-[position:50%]',
]);
?>

<section class="bg-white py-20 flex-row">
    <div class="ml-auto mr-auto w-full pt-0 pr-4 pb-0 pl-4 container">
        <div class="text-center mb-[64px]">
            <h2 class="text-start text-3xl mb-[16px] md:text-[36px] leading-[40px]">
                <?php echo get_field('projects_trust_title') ?: 'Crafted for Everyday Living'; ?>
            </h2>
            <p class="text-start text-gray text-[18px] leading-[28px] max-w-2xl">

            <?php echo get_field('projects_trust_subtitle') ?: "Whether you're relocating for work, study, or a fresh start — our apartments set the standard for long-term living in Innsbruck."; ?>
          
        </p>
        </div>

        <div class="grid gap-4 md:gap-8 grid-cols-1 md:grid-cols-2 lg:grid-cols-4">
            <?php
            if (have_rows('benefits_list')):
                while (have_rows('benefits_list')):
                    the_row();
                    $args = array(
                        'icon' => get_sub_field('icon'),
                        'title' => get_sub_field('title'),
                        'description' => get_sub_field('description'),
                    );
                    get_template_part('template-parts/components/card-benefit', null, $args);
                endwhile;
            else:
                // Fallback for Demo if no rows exist yet
                $demo_benefits = [
                    ['title' => 'City centre location', "desc" => "Heiliggeiststrasse 2 — a few minutes walk from Innsbruck's old town, the Nordkette cable car, and the main train station.", 'icon' => ' <svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5"><path d="m8 3 4 8 5-5 5 15H2L8 3z"></path></svg>'],
                    ['title' => 'Fully equipped interiors', 'desc' => 'Quality furnishings, full kitchen, and thoughtful details — comfortable from your first month to your third year.', 'icon' => '<svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5"><path d="M15 21v-8a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v8"></path><path d="M3 10a2 2 0 0 1 .709-1.528l7-5.999a2 2 0 0 1 2.582 0l7 5.999A2 2 0 0 1 21 10v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"></path></svg>'],
                    ['title' => 'Long-term lease', 'desc' => 'Rent long term, privately or for your company. Premium apartments from €1,900 per month plus utilities (approx. €300), fully furnished.', 'icon' => '<svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5"><rect x="2" y="3" width="20" height="14" rx="2"></rect><path d="M8 21h8M12 17v4"></path></svg>'],
                    ['title' => 'Direct, personal service', 'desc' => 'You deal with the owner directly — not a platform, not a call centre.', 'icon' => '<svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5"><path d="M12 22s8-4 8-10V5l-8-3-8 3v7c0 6 8 10 8 10z"></path></svg>'],
                ];
                foreach ($demo_benefits as $benefit) {
                    get_template_part('template-parts/components/card-benefit', null, array(
                        'icon' => $benefit['icon'],
                        'title' => tailpress_t($benefit['title']),
                        'description' => tailpress_t($benefit['desc'])
                    ));
                }
            endif;
            ?>
        </div>
    </div>
</section>
<!-- Property Types Section -->
<?php if(false):?>

<section class="bg-white pt-10 pr-0 pb-20 pl-0">
    <div class="ml-auto mr-auto w-full pt-0 pr-4 pb-0 pl-4 container">
        <div class="text-center mb-[64px] secTitle">
            <h2 class="text-center mb-[16px] text-[36px] leading-[40px]">
                <?php echo get_field('property_types_title') ?: 'Our Property Types'; ?>
            </h2>
            <p class="ml-auto mr-auto text-center text-gray text-[18px] leading-[28px] max-w-2xl">
                <?php echo get_field('property_types_subtitle') ?: 'Choose from our selection of luxury and premium accommodations'; ?>
            </p>
        </div>

        <div class="grid gap-4 md:gap-8 grid-cols-1 md:grid-cols-2">
            <?php
            $property_types = get_terms(['taxonomy' => 'property_type', 'hide_empty' => false]);
            if (!empty($property_types) && !is_wp_error($property_types)):
                foreach ($property_types as $term):
                    get_template_part('template-parts/components/card-property-type', null, ['term' => $term]);
                endforeach;
            endif;
            ?>
        </div>
    </div>
</section>
<?php endif;?>


<!-- Featured Properties -->
<section class="py-12 lg:py-20 pr-0 pl-0 bg-accent">
    <div class="ml-auto mr-auto w-full pt-0 pr-4 pb-0 pl-4 container">
        <div class="flex flex-wrap justify-between items-end  gap-6 mb-10">
            <div class="left">
                <h2 class=" mb-0 text-3xl md:text-[36px] leading-[40px] max-w-sm">
                    <?php echo str_replace('Accomodations', 'Accommodations', get_field('accommodations_title') ?: 'Featured Apartments'); ?>
                </h2>
            </div>
            <div class="hidden lg:block">
                <?php get_template_part('template-parts/components/button', null, [
                    'href' => tailpress_url('/apartments/'),
                    'text' => tailpress_t('View All'),
                    'style' => 'outline',
                ]); ?>
            </div>
        </div>
        <?php
        get_template_part('template-parts/components/properties-loop', null, array(
            'featured' => true,
            'posts_per_page' => 3, // Show top 3 featured
            'columns' => 3,
            'class' => 'grid gap-8 grid-cols-1 md:grid-cols-2 lg:grid-cols-3'
        ));
        ?>
 <div class="lg:hidden mt-12 mx-auto flex justify-center">
                <?php get_template_part('template-parts/components/button', null, [
                    'href' => tailpress_url('/apartments/'),
                    'text' => tailpress_t('View All'),
                    'style' => 'outline',
                ]); ?>
            </div>

    </div>
</section>

<!-- Guides: internal links to the most important articles -->
<?php
$home_guides = [
    ['url' => '/where-to-stay-in-innsbruck/', 'title' => 'Where to stay or live in Innsbruck', 'desc' => 'The old town, the centre, the station district, Wilten, Saggen and Pradl compared.'],
    ['url' => '/renting-apartment-innsbruck-long-term/', 'title' => 'Renting in Innsbruck long term', 'desc' => 'Rents, deposits, lease terms and the 2026 rules explained.'],
    ['url' => '/cost-of-living-innsbruck/', 'title' => 'Cost of living in Innsbruck', 'desc' => 'A realistic monthly budget for living in Innsbruck in 2026.'],
    ['url' => '/moving-to-innsbruck-checklist/', 'title' => 'Moving to Innsbruck: first-month checklist', 'desc' => 'Address registration, residence paperwork, transport and more.'],
    ['url' => '/living-near-innsbruck-main-station/', 'title' => 'Living near Innsbruck main station', 'desc' => 'Connections, walking times and everyday life around Heiliggeiststrasse.'],
    ['url' => '/day-trips-from-innsbruck/', 'title' => 'Day trips from Innsbruck', 'desc' => 'Lakes, glaciers, old towns and Italy, all within easy reach.'],
];
$home_guides_title = 'Guides to living in Innsbruck';
if (tailpress_is_german()) {
    // The guides are in English only, so the German home page links to the German pages instead.
    $home_guides_title = 'Die passende Wohnung in Innsbruck';
    $home_guides = [
        ['url' => '/de/moeblierte-wohnung-innsbruck/', 'title' => 'Möblierte Wohnung', 'desc' => 'Einziehen ohne Möbelkauf: Was in unseren Wohnungen bereitsteht und was sie kosten.'],
        ['url' => '/de/studentenwohnung-innsbruck/', 'title' => 'Studentenwohnung', 'desc' => 'Zu zweit in einer möblierten Wohnung statt im WG-Zimmer.'],
        ['url' => '/de/firmenwohnung-innsbruck/', 'title' => 'Firmenwohnung', 'desc' => 'Für Unternehmen, die neue Mitarbeitende in Innsbruck unterbringen.'],
    ];
}
?>
<section class="bg-white py-12 lg:py-20">
    <div class="ml-auto mr-auto w-full pt-0 pr-4 pb-0 pl-4 container">
        <div class="flex flex-wrap justify-between items-end gap-6 mb-10">
            <h2 class="mb-0 text-3xl md:text-[36px] leading-[40px] max-w-xl"><?php echo esc_html($home_guides_title); ?></h2>
            <?php if (!tailpress_is_german()) get_template_part('template-parts/components/button', null, [
                'href' => home_url('/blog/'),
                'text' => 'All guides',
                'style' => 'outline',
            ]); ?>
        </div>
        <ul class="grid gap-6 grid-cols-1 md:grid-cols-2 lg:grid-cols-3 list-none p-0 m-0">
            <?php foreach ($home_guides as $guide): ?>
                <li class="rounded-lg border p-6 h-full">
                    <h3 class="text-lg md:text-xl font-bold mb-2">
                        <a href="<?php echo esc_url(home_url($guide['url'])); ?>" class="no-underline hover:text-primary"><?php echo esc_html($guide['title']); ?></a>
                    </h3>
                    <p class="text-gray mb-0"><?php echo esc_html($guide['desc']); ?></p>
                </li>
            <?php endforeach; ?>
        </ul>
    </div>
</section>

<section class="overflow-hidden relative text-dark pt-20 pr-0 pb-20 pl-0 border-b">
    <div class="ml-auto mr-auto relative text-center w-full pt-0 pr-4 pb-0 pl-4 z-[10] max-w-3xl">
        <h2 class=" text-center pt-0 pr-2 pb-0 pl-2">
            <?php echo get_field('cta_title') ?: 'Request your luxury or premium apartment in the center of Innsbruck'; ?>
        </h2>
        <p class="ml-auto mr-auto text-center mb-[32px] text-gray text-lg max-w-2xl">
            <?php echo get_field('cta_subtitle') ?: 'Contact us today to request information about availability'; ?>
        </p>
        <div class="text-center">
            <?php get_template_part('template-parts/components/button', null, [
                'href' => tailpress_enquiry_url(),
                'text' => tailpress_t('Enquire now'),
                'class' => 'px-12 py-2 text-[18px]',
                'style' => 'dark-solid'
            ]); ?>
        </div>
    </div>
</section>
