<?php

/**
 * Single post template — luxury hospitality layout.
 * Structured data (Article, BreadcrumbList) is output by Yoast SEO as JSON-LD.
 *
 * @package TailPress
 */

get_header();

$posts_page_id = get_option('page_for_posts');
$cta_data = tailpress_blog_cta_data();
?>

<div class="mt-20">
    <?php if (have_posts()): ?>
        <?php while (have_posts()): the_post(); ?>
            <?php
            $reading_time = tailpress_estimated_reading_time();
            $categories = get_the_category();
            $primary_category = !empty($categories) ? $categories[0] : null;
            ?>
            <!-- Post Hero with Featured Image -->
			<div class="relative h-[30vh] sm:h-[50vh] min-h-[300px] max-h-[600px] overflow-hidden mt-4">
				<?php if (has_post_thumbnail()): ?>
				<?php the_post_thumbnail('full', [
			'class' => 'absolute inset-0 w-full h-full object-cover',
			'fetchpriority' => 'high',
		]); ?>
				<?php else: ?>
				<div class="absolute inset-0 bg-dark"></div>
				<?php endif; ?>
			</div>
            <div class="container max-w-4xl">
                <nav class="breadcrumb-nav mt-8 mb-4 text-sm !text-primary" aria-label="<?php _e('Breadcrumb', 'tailpress'); ?>">
                    <a href="<?php echo esc_url(home_url('/')); ?>"><?php _e('Home', 'tailpress'); ?></a>
                    <span class="mx-2">/</span>
                    <?php if ($posts_page_id): ?>
                        <a href="<?php echo esc_url(get_permalink($posts_page_id)); ?>"><?php _e('Blog', 'tailpress'); ?></a>
                        <span class="mx-2">/</span>
                    <?php endif; ?>
                    <?php if ($primary_category): ?>
                        <a href="<?php echo esc_url(get_category_link($primary_category)); ?>"><?php echo esc_html($primary_category->name); ?></a>
                    <?php endif; ?>
                </nav>
                <h1 class="text-2xl sm:text-3xl md:text-4xl lg:text-5xl font-bold  mt-3 leading-tight">
                    <?php the_title(); ?>
                </h1>
                <div class="flex flex-wrap items-center gap-2 sm:gap-3 mt-4 text-sm text-dark/88">
                    <time datetime="<?php echo esc_attr(get_the_date('c')); ?>">
                        <?php echo esc_html(get_the_date()); ?>
                    </time>
                    <span class="meta-dot bg-white/40"></span>
                    <span class="flex items-center gap-1.5">
                        <svg class="w-3.5 h-3.5" xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24"
                            fill="none" stroke="currentColor" stroke-width="2"
                            stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">
                            <circle cx="12" cy="12" r="10"></circle>
                            <polyline points="12 6 12 12 16 14"></polyline>
                        </svg>
                        <?php echo esc_html($reading_time); ?> <?php _e('min read', 'tailpress'); ?>
                    </span>
                    <span class="meta-dot bg-white/40"></span>
                    <span>
                        <?php printf(__('by %s', 'tailpress'), esc_html(get_the_author())); ?>
                    </span>
                </div>
                <!-- Post Content -->
                <?php get_template_part('template-parts/content-single-luxury'); ?>
            </div>
        <?php endwhile; ?>
    <?php endif; ?>
</div>


    <!-- related Posts -->
    <?php
    $related = tailpress_get_related_posts(null, 3);
    if ($related->have_posts()):
    ?>
        <section class="py-12 md:py-20 mt-12">
            <div class="container mx-auto px-4">
                <h2 class="text-2xl md:text-3xl font-bold text-dark mb-8 text-center">
                    <?php _e('Related Articles', 'tailpress'); ?>
                </h2>
                <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-6 lg:gap-8">
                    <?php while ($related->have_posts()): $related->the_post(); ?>
                        <?php get_template_part('template-parts/components/card-blog'); ?>
                    <?php endwhile; ?>
                    <?php wp_reset_postdata(); ?>
                </div>
            </div>
        </section>
    <?php endif; ?>

<!-- Rental enquiry CTA -->
<div class="px-4">

    <div class="container max-w-4xl mx-auto px-4 text-center bg-primary/20  rounded-xl py-12 mb-12 border border-primary">
        <h2 class="text-2xl md:text-3xl lg:text-4xl font-bold mb-4">
            <?php _e('Find Your New Home in Innsbruck', 'tailpress'); ?>
        </h2>
        <p class="text-dark/70 max-w-xl mx-auto mb-8 text-base sm:text-lg font-medium">
            <?php _e('Enquire about long-term availability at Innsbruck City Apartments and make one of them your home.', 'tailpress'); ?>
        </p>
        <div class="flex flex-wrap justify-center gap-4">
            <?php
            get_template_part('template-parts/components/button', null, [
                'href' => esc_url($cta_data['button1_url']),
                'text' => $cta_data['button1_text'],
                'style' => 'primary',
                'class' => '',
            ]);
            get_template_part('template-parts/components/button', null, [
                'href' => esc_url($cta_data['button2_url']),
                'text' => $cta_data['button2_text'],
                'style' => 'dark-solid',
                'class' => '',
            ]);
            ?>
        </div>
    </div>
</div>

<?php
get_footer();
