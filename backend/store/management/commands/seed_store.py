from decimal import Decimal

from django.contrib.auth import get_user_model
from django.core.management.base import BaseCommand
from django.utils.text import slugify

from store.models import Category, DeliveryZone, Product

User = get_user_model()

ZONES = [
    {
        'code': 'CM',
        'name': 'Central Metro',
        'cities_covered': 'Capital City, Midtown, Northgate, Southpark',
        'delivery_fee': Decimal('3.50'),
        'estimated_days': 'Same day – 1 day',
    },
    {
        'code': 'CH',
        'name': 'Coastal Hub',
        'cities_covered': 'Harbor City, Bayview, Portside, Eastshore',
        'delivery_fee': Decimal('5.00'),
        'estimated_days': '1 – 2 business days',
    },
    {
        'code': 'WR',
        'name': 'Western Region',
        'cities_covered': 'Lakeview, Greenfield, Riverbend, Westford',
        'delivery_fee': Decimal('6.00'),
        'estimated_days': '2 – 3 business days',
    },
    {
        'code': 'RH',
        'name': 'Rift & Highlands',
        'cities_covered': 'Ridgeway, Highpoint, Valley Town, Summit',
        'delivery_fee': Decimal('6.50'),
        'estimated_days': '2 – 3 business days',
    },
    {
        'code': 'EH',
        'name': 'Eastern Hub',
        'cities_covered': 'Sunrise City, Crossroads, Plainview',
        'delivery_fee': Decimal('7.50'),
        'estimated_days': '2 – 4 business days',
    },
    {
        'code': 'NC',
        'name': 'Northern Corridor',
        'cities_covered': 'Northstar, Timberline, Frontier Hub',
        'delivery_fee': Decimal('9.00'),
        'estimated_days': '3 – 5 business days',
    },
]

CATEGORIES = [
    {
        'name': 'Streetwear',
        'slug': 'streetwear',
        'icon_name': 'checkroom',
        'description': 'Heavyweight hoodies, tees, jackets, and everyday essentials.',
    },
    {
        'name': 'Footwear',
        'slug': 'footwear',
        'icon_name': 'directions_run',
        'description': 'Sneakers, boots, runners, and daily comfort footwear.',
    },
    {
        'name': 'Electronics',
        'slug': 'electronics',
        'icon_name': 'headphones',
        'description': 'Audio gear, power banks, keyboards, and smart gadgets.',
    },
    {
        'name': 'Accessories',
        'slug': 'accessories',
        'icon_name': 'watch',
        'description': 'Watches, crossbody bags, sunglasses, and everyday carry.',
    },
    {
        'name': 'Home & Tech',
        'slug': 'home-tech',
        'icon_name': 'home',
        'description': 'Desk lamps, smart speakers, organizers, and workspace gear.',
    },
]

PRODUCTS = [
    {
        'title': 'Heavyweight Zip Hoodie',
        'category': 'streetwear',
        'zone': 'CM',
        'price': Decimal('54.00'),
        'original_price': Decimal('68.00'),
        'stock': 22,
        'accent_hex': '#F5A623',
        'is_featured': True,
        'rating': Decimal('4.90'),
        'description': (
            '450gsm brushed cotton fleece hoodie with matte double-zip hardware, '
            'relaxed drop shoulders, and reinforced ribbed cuffs built for everyday wear.'
        ),
    },
    {
        'title': 'Apex Urban Runner Sneakers',
        'category': 'footwear',
        'zone': 'CH',
        'price': Decimal('89.00'),
        'original_price': Decimal('115.00'),
        'stock': 16,
        'accent_hex': '#22C55E',
        'is_featured': True,
        'rating': Decimal('4.85'),
        'description': (
            'Breathable engineered mesh upper paired with responsive dual-density '
            'cushioning and high-grip outsole ready for city commutes.'
        ),
    },
    {
        'title': 'Studio ANC Wireless Headphones',
        'category': 'electronics',
        'zone': 'CM',
        'price': Decimal('119.00'),
        'original_price': Decimal('149.00'),
        'stock': 14,
        'accent_hex': '#38BDF8',
        'is_featured': True,
        'rating': Decimal('4.88'),
        'description': (
            'Active noise cancellation, 45-hour battery life, multipoint Bluetooth 5.4, '
            'and plush memory-foam earcups with USB-C fast charging.'
        ),
    },
    {
        'title': 'Minimalist Chronograph Watch',
        'category': 'accessories',
        'zone': 'WR',
        'price': Decimal('74.00'),
        'original_price': None,
        'stock': 12,
        'accent_hex': '#EAB308',
        'is_featured': True,
        'rating': Decimal('4.78'),
        'description': (
            'Brushed stainless steel 40mm case with sapphire-coated mineral glass, '
            '5 ATM water resistance, and interchangeable matte leather strap.'
        ),
    },
    {
        'title': 'Oversized Utility Cargo Pants',
        'category': 'streetwear',
        'zone': 'CM',
        'price': Decimal('46.00'),
        'original_price': Decimal('58.00'),
        'stock': 28,
        'accent_hex': '#A78BFA',
        'is_featured': False,
        'rating': Decimal('4.66'),
        'description': (
            'Durable cotton ripstop cargos featuring articulated knees, gusseted pockets, '
            'and adjustable ankle drawcords.'
        ),
    },
    {
        'title': 'All-Weather Chelsea Boots',
        'category': 'footwear',
        'zone': 'RH',
        'price': Decimal('96.00'),
        'original_price': None,
        'stock': 9,
        'accent_hex': '#FB923C',
        'is_featured': False,
        'rating': Decimal('4.72'),
        'description': (
            'Water-resistant full-grain leather upper with cushioned insole and lugged '
            'traction sole suitable for wet or dry regions.'
        ),
    },
    {
        'title': '65W GaN Fast Power Bank (20000mAh)',
        'category': 'electronics',
        'zone': 'CH',
        'price': Decimal('49.00'),
        'original_price': Decimal('64.00'),
        'stock': 30,
        'accent_hex': '#06B6D4',
        'is_featured': False,
        'rating': Decimal('4.82'),
        'description': (
            'High-capacity airline-safe portable charger capable of powering laptops, '
            'tablets, and phones simultaneously via dual USB-C ports.'
        ),
    },
    {
        'title': 'Mechanical Compact Keyboard 75%',
        'category': 'electronics',
        'zone': 'CM',
        'price': Decimal('79.00'),
        'original_price': Decimal('95.00'),
        'stock': 18,
        'accent_hex': '#F472B6',
        'is_featured': False,
        'rating': Decimal('4.91'),
        'description': (
            'Hot-swappable tactile switches, PBT keycaps, wireless/wired tri-mode '
            'connectivity, and CNC aluminum knob.'
        ),
    },
    {
        'title': 'Waterproof Crossbody Sling Bag',
        'category': 'accessories',
        'zone': 'EH',
        'price': Decimal('34.00'),
        'original_price': Decimal('42.00'),
        'stock': 25,
        'accent_hex': '#10B981',
        'is_featured': False,
        'rating': Decimal('4.64'),
        'description': (
            'Weather-sealed recycled nylon sling with quick-release magnetic buckle, '
            'hidden rear passport pocket, and organized interior sleeves.'
        ),
    },
    {
        'title': 'Polarized Square Sunglasses',
        'category': 'accessories',
        'zone': 'CH',
        'price': Decimal('29.00'),
        'original_price': None,
        'stock': 35,
        'accent_hex': '#FBBF24',
        'is_featured': False,
        'rating': Decimal('4.58'),
        'description': (
            'UV400 polarized lenses housed in lightweight acetate frames with stainless '
            'hinges and hard travel case.'
        ),
    },
    {
        'title': 'Smart Ambient LED Desk Lamp',
        'category': 'home-tech',
        'zone': 'WR',
        'price': Decimal('38.00'),
        'original_price': Decimal('48.00'),
        'stock': 20,
        'accent_hex': '#60A5FA',
        'is_featured': False,
        'rating': Decimal('4.74'),
        'description': (
            'Dimmable warm-to-daylight architect lamp with built-in Qi wireless phone '
            'charging pad and memory brightness control.'
        ),
    },
    {
        'title': 'Matte Ceramic Coffee Warmer Set',
        'category': 'home-tech',
        'zone': 'RH',
        'price': Decimal('32.00'),
        'original_price': None,
        'stock': 19,
        'accent_hex': '#F97316',
        'is_featured': False,
        'rating': Decimal('4.69'),
        'description': (
            'Insulated 350ml matte stoneware mug paired with a low-profile auto-shutoff '
            'desk coaster that keeps drinks at 55°C.'
        ),
    },
    {
        'title': 'Relaxed Vintage Graphic Tee',
        'category': 'streetwear',
        'zone': 'NC',
        'price': Decimal('24.00'),
        'original_price': Decimal('30.00'),
        'stock': 40,
        'accent_hex': '#C084FC',
        'is_featured': False,
        'rating': Decimal('4.60'),
        'description': (
            'Garment-dyed 240gsm organic cotton tee with boxy silhouette and soft '
            'pre-shrunk finish.'
        ),
    },
    {
        'title': 'Acoustic Desk Monitor Stand',
        'category': 'home-tech',
        'zone': 'EH',
        'price': Decimal('44.00'),
        'original_price': Decimal('56.00'),
        'stock': 15,
        'accent_hex': '#14B8A6',
        'is_featured': False,
        'rating': Decimal('4.76'),
        'description': (
            'Walnut-veneer riser shelf with hidden cable channel and under-desk tray '
            'for clean home office setups.'
        ),
    },
]


class Command(BaseCommand):
    help = 'Seed nationwide delivery zones, categories, users, and sample products.'

    def handle(self, *args, **options):
        admin_user, created_admin = User.objects.get_or_create(
            username='admin',
            defaults={
                'email': 'admin@blackmarket.local',
                'is_staff': True,
                'is_superuser': True,
                'first_name': 'Store',
                'last_name': 'Admin',
            },
        )
        if created_admin:
            admin_user.set_password('admin123')
            admin_user.save()

        demo_user, created_demo = User.objects.get_or_create(
            username='demo',
            defaults={
                'email': 'demo@blackmarket.local',
                'first_name': 'Demo',
                'last_name': 'Shopper',
            },
        )
        if created_demo:
            demo_user.set_password('demo1234')
            demo_user.save()

        zones = {}
        for z in ZONES:
            obj, _ = DeliveryZone.objects.update_or_create(
                code=z['code'],
                defaults={
                    'name': z['name'],
                    'cities_covered': z['cities_covered'],
                    'delivery_fee': z['delivery_fee'],
                    'estimated_days': z['estimated_days'],
                    'is_active': True,
                },
            )
            zones[z['code']] = obj

        categories = {}
        for c in CATEGORIES:
            obj, _ = Category.objects.update_or_create(
                slug=c['slug'],
                defaults={
                    'name': c['name'],
                    'icon_name': c['icon_name'],
                    'description': c['description'],
                },
            )
            categories[c['slug']] = obj

        seeded_count = 0
        for p in PRODUCTS:
            slug = slugify(p['title'])
            _, created = Product.objects.update_or_create(
                slug=slug,
                defaults={
                    'seller': demo_user if seeded_count % 2 == 0 else admin_user,
                    'category': categories[p['category']],
                    'origin_zone': zones[p['zone']],
                    'title': p['title'],
                    'description': p['description'],
                    'price': p['price'],
                    'original_price': p['original_price'],
                    'stock': p['stock'],
                    'accent_hex': p['accent_hex'],
                    'ships_nationwide': True,
                    'is_featured': p['is_featured'],
                    'is_active': True,
                    'rating': p['rating'],
                },
            )
            if created:
                seeded_count += 1

        self.stdout.write(
            self.style.SUCCESS(
                f'Seed complete: {len(zones)} zones, {len(categories)} categories, '
                f'{len(PRODUCTS)} catalog items ({seeded_count} newly created).'
            )
        )
