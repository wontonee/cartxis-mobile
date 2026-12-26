import 'package:flutter/material.dart';
import 'package:cartxis_app/core/constants/app_colors.dart';
import 'package:cartxis_app/data/services/product_service.dart';
import 'package:cartxis_app/data/services/category_service.dart';
import 'package:cartxis_app/data/services/cart_service.dart';
import 'package:cartxis_app/data/services/wishlist_service.dart';
import 'package:cartxis_app/data/services/banner_service.dart';
import 'package:cartxis_app/data/models/product_model.dart';
import 'package:cartxis_app/data/models/category_model.dart';
import 'package:cartxis_app/data/models/banner_model.dart';
import 'package:cartxis_app/presentation/utils/cart_feedback.dart';
import 'package:cartxis_app/presentation/screens/products/product_detail_screen.dart';
import '../../widgets/price_text.dart';
import '../../widgets/skeleton_loader.dart';
import '../../widgets/stable_async_body.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback? onCartChanged;

  const HomeScreen({super.key, this.onCartChanged});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _productService = ProductService();
  final _categoryService = CategoryService();
  final _cartService = CartService();
  final _wishlistService = WishlistService();
  final _bannerService = BannerService();

  List<ProductModel> _featuredProducts = [];
  List<ProductModel> _newArrivals = [];
  List<ProductModel> _saleProducts = [];
  List<CategoryModel> _categories = [];
  List<BannerModel> _homeBanners = [];

  bool _isLoadingFeatured = true;
  bool _isLoadingNewArrivals = true;
  bool _isLoadingSale = true;
  bool _isLoadingCategories = true;
  bool _isLoadingBanners = true;
  int? _addingToCartProductId; // Only the tapped product's + button spins

  int? _selectedCategoryId; // null means 'All'

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _loadCategories();
    _loadBanners();
  }

  Future<void> _loadBanners() async {
    try {
      setState(() {
        _isLoadingBanners = true;
      });

      final banners = await _bannerService.getHomeHeroBanners(limit: 2);

      if (!mounted) return;
      setState(() {
        // Keep only banners with images; fallback UI will be used if empty.
        _homeBanners =
            banners.where((b) => b.imageUrl.trim().isNotEmpty).toList();
        _isLoadingBanners = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _homeBanners = [];
        _isLoadingBanners = false;
      });
    }
  }

  Future<void> _refreshHome() async {
    await Future.wait([
      _loadBanners(),
      _loadCategories(),
      _loadProducts(),
    ]);
  }

  Future<void> _loadProducts() async {
    await Future.wait([
      _loadFeaturedProducts(),
      _loadNewArrivals(),
      _loadSaleProducts(),
    ]);
  }

  Future<void> _loadCategories() async {
    try {
      setState(() {
        _isLoadingCategories = true;
      });

      final categories = await _categoryService.getParentCategories();

      if (mounted) {
        setState(() {
          _categories = categories;
          _isLoadingCategories = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingCategories = false;
        });
      }
    }
  }

  Future<void> _loadFeaturedProducts() async {
    try {
      setState(() {
        _isLoadingFeatured = true;
      });

      final products = await _productService.getFeaturedProducts(
        limit: 10,
        categoryId: _selectedCategoryId,
      );

      if (mounted) {
        setState(() {
          _featuredProducts = products;
          _isLoadingFeatured = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingFeatured = false;
        });
      }
    }
  }

  Future<void> _loadNewArrivals() async {
    try {
      setState(() {
        _isLoadingNewArrivals = true;
      });

      final products = await _productService.getNewArrivals(
        limit: 10,
        categoryId: _selectedCategoryId,
      );

      if (mounted) {
        setState(() {
          _newArrivals = products;
          _isLoadingNewArrivals = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingNewArrivals = false;
        });
      }
    }
  }

  Future<void> _loadSaleProducts() async {
    try {
      setState(() {
        _isLoadingSale = true;
      });

      final products = await _productService.getOnSaleProducts(
        limit: 10,
        categoryId: _selectedCategoryId,
      );

      if (mounted) {
        setState(() {
          _saleProducts = products;
          _isLoadingSale = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingSale = false;
        });
      }
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _openProductDetail(ProductModel product) {
    // Use MaterialPageRoute — nested home Navigator only knows
    // /featured-products, /flash-sales, /new-arrivals (not /product-detail).
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(product: product.toJson()),
      ),
    );
  }

  Future<void> _addToCart(ProductModel product) async {
    if (_addingToCartProductId != null) {
      return;
    }

    if (!await CartFeedback.ensureLoggedIn(context)) {
      return;
    }

    setState(() {
      _addingToCartProductId = product.id;
    });

    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ),
              SizedBox(width: 12),
              Text('Adding to cart...'),
            ],
          ),
          duration: Duration(seconds: 1),
        ),
      );

      await _cartService.addToCart(
        productId: product.id,
        quantity: 1,
      );

      widget.onCartChanged?.call();

      if (mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 20),
                const SizedBox(width: 12),
                Expanded(
                  child: Text('${product.name} added to cart'),
                ),
              ],
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        CartFeedback.showAddError(context, e);
      }
    } finally {
      if (mounted) {
        setState(() {
          _addingToCartProductId = null;
        });
      }
    }
  }

  Future<void> _toggleWishlist(ProductModel product) async {
    try {
      await _wishlistService.addToWishlist(product.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${product.name} added to wishlist'),
            backgroundColor: AppColors.primary,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        String errorMessage;
        final errorString = e.toString().toLowerCase();

        if (errorString.contains('already') &&
            errorString.contains('wishlist')) {
          errorMessage = '${product.name} is already in your wishlist';
        } else if (errorString.contains('network') ||
            errorString.contains('connection')) {
          errorMessage = 'Network error. Please check your connection';
        } else if (errorString.contains('unauthorized') ||
            errorString.contains('401')) {
          errorMessage = 'Please login to add items to wishlist';
        } else {
          errorMessage = 'Unable to add to wishlist. Please try again';
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.orange.shade700,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      body: Column(
        children: [
          // Header with Search and Notification
          SafeArea(
            bottom: false,
            child: _buildHeader(isDark),
          ),

          // Main Content
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshHome,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),

                    // Banner Slider
                    _buildBannerSlider(),

                    const SizedBox(height: 8),

                    // Category Chips
                    _buildCategoryChips(isDark),

                    const SizedBox(height: 8),

                    // Featured Products
                    _buildFeaturedProducts(isDark),

                    // Flash Sale
                    _buildFlashSale(isDark),

                    // New Arrivals
                    _buildNewArrivals(isDark),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? AppColors.backgroundDark.withOpacity(0.95)
            : AppColors.backgroundLight.withOpacity(0.95),
      ),
      child: Row(
        children: [
          // Search Bar
          Expanded(
            child: GestureDetector(
              onTap: () {
                Navigator.of(context, rootNavigator: true).pushNamed('/search');
              },
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1A2633) : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? Colors.grey.shade700 : Colors.grey.shade200,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Icon(
                        Icons.search,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    Text(
                      'Search products...',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Refresh Icon
          GestureDetector(
            onTap: _refreshHome,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1A2633) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? Colors.grey.shade700 : Colors.grey.shade200,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: Center(
                child: Icon(
                  Icons.refresh,
                  color: isDark ? Colors.grey.shade300 : Colors.grey.shade600,
                  size: 22,
                ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Notification Icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A2633) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? Colors.grey.shade700 : Colors.grey.shade200,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Stack(
              children: [
                Center(
                  child: Icon(
                    Icons.notifications_outlined,
                    color: isDark ? Colors.grey.shade300 : Colors.grey.shade600,
                    size: 24,
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: Colors.red.shade500,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark ? const Color(0xFF1A2633) : Colors.white,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBannerSlider() {
    final fallbackBanners = <BannerModel>[
      const BannerModel(
        identifier: 'mobile-home-hero-summer-sale',
        imageUrl:
            'https://lh3.googleusercontent.com/aida-public/AB6AXuDZOJapra7fy6BAM2iHLk9hSxtELNcnNARwEiqlK9sD3o8I0_A38Nqual6NZ4N8pmVIQBJJkPLpu0pHB_8eLIzvEqMzvXxOTDxx0uLfV2sF1P-T1TMv_Py-B1ZP-hM8hLRF2BbBiKCmmxC3weWN0rTgwAoP8UJPklNM_GKD_cD2O8qWl_GGRfF5eMytCo8ZbG39l_a-OdMb7C-HdSyU7CCzshPBlzcXJtEGjw9nIhbW5Qwwny5mSKL1h5fiDv-ofgkeG95o4Y-J9hWm',
        badge: 'PROMO',
        title: 'Summer Sale',
        subtitle: 'Up to 50% Off Electronics',
        placement: 'home-hero',
      ),
      const BannerModel(
        identifier: 'mobile-home-hero-fashion-week',
        imageUrl:
            'https://lh3.googleusercontent.com/aida-public/AB6AXuCy0yJAkZq9Kf7iSGQAHsL1hW-VddU370wK0zu9ElzV0TGfbGcKLLu9mXoHSNxRBSmsXw-QsQ1UeC0MKs6N0r0Roa4WiGiAsmwsuF8Cou15aV0s8HS-dmH80W0RuHAGRj84j9R0jvSNjxII0zTuNUQGrTuXlGtUsEY8iiMMQUBoPYQxPylkdJuSRG85fUtX9jf-9YoFPbaFOTIXydlPjjcY6h9dKmziCjJOBlOGuaaftHPrNW6jkX1tR5d2xBvvYdEBmSFfRBHZRbK_',
        badge: 'NEW',
        title: 'Fashion Week',
        subtitle: 'Trending Styles 2023',
        placement: 'home-hero',
      ),
    ];

    return SizedBox(
      height: 160,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: _buildBannerSliderChildren(
          // Don’t leave the hero area looking “empty” while banners load.
          // API banners replace fallback as soon as they arrive.
          _homeBanners.isNotEmpty ? _homeBanners : fallbackBanners,
        ),
      ),
    );
  }

  List<Widget> _buildBannerSliderChildren(List<BannerModel> banners) {
    final widgets = <Widget>[];
    for (var i = 0; i < banners.length; i++) {
      final b = banners[i];
      final overlayColor = (b.badge.toUpperCase() == 'PROMO')
          ? Colors.black.withOpacity(0.6)
          : const Color(0xFF581C87).withOpacity(0.6);

      widgets.add(
        _buildBannerCard(
          b.imageUrl,
          b.badge.isEmpty ? ' ' : b.badge,
          b.title.isEmpty ? ' ' : b.title,
          b.subtitle.isEmpty ? ' ' : b.subtitle,
          overlayColor,
        ),
      );

      if (i != banners.length - 1) {
        widgets.add(const SizedBox(width: 16));
      }
    }
    return widgets;
  }

  Widget _buildBannerSkeletonCard() {
    return Container(
      width: MediaQuery.of(context).size.width * 0.85,
      decoration: BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }

  Widget _buildBannerCard(
    String imageUrl,
    String badge,
    String title,
    String subtitle,
    Color overlayColor,
  ) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.85,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: Colors.grey.shade300,
                  child: const Icon(Icons.image, size: 50),
                );
              },
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomLeft,
                  end: Alignment.topRight,
                  colors: [
                    overlayColor,
                    Colors.transparent,
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            badge == 'PROMO' ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        badge,
                        style: TextStyle(
                          color: badge == 'PROMO'
                              ? Colors.white
                              : const Color(0xFF581C87),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper method to map category slugs to Material icons
  IconData _getCategoryIcon(String slug) {
    switch (slug.toLowerCase()) {
      case 'electronics':
        return Icons.devices;
      case 'clothing':
        return Icons.checkroom;
      case 'home-garden':
      case 'home & garden':
        return Icons.home;
      case 'sports-outdoors':
      case 'sports & outdoors':
        return Icons.sports_soccer;
      case 'books':
        return Icons.menu_book;
      case 'accessories':
        return Icons.watch;
      case 'yoga-mat':
      case 'yoga mat':
        return Icons.sports_gymnastics;
      case 'yoga-wheel':
      case 'yoga wheel':
        return Icons.album;
      default:
        return Icons.category;
    }
  }

  Widget _buildCategoryChips(bool isDark) {
    // Add "All" category at the beginning
    final allCategories = [
      {'id': 0, 'name': 'All', 'slug': 'all', 'icon': Icons.grid_view},
      ..._categories.map((cat) => {
            'id': cat.id,
            'name': cat.name,
            'slug': cat.slug,
            'icon': _getCategoryIcon(cat.slug),
          }),
    ];

    return SizedBox(
      height: _isLoadingCategories ? 70 : 36,
      child: StableIndexedBody(
        index: _isLoadingCategories ? 0 : 1,
        sizing: StackFit.expand,
        children: [
          ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: 5,
            itemBuilder: (context, index) => const CategoryCardSkeleton(),
          ),
          ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: allCategories.length > 6 ? 6 : allCategories.length,
            itemBuilder: (context, index) {
              final category = allCategories[index];
              final categoryId = category['id'] as int;
              final isSelected =
                  _selectedCategoryId == null && categoryId == 0 ||
                      _selectedCategoryId == categoryId;

              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilterChip(
                  selected: isSelected,
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        category['icon'] as IconData,
                        size: 18,
                        color: isSelected
                            ? Colors.white
                            : (isDark
                                ? Colors.grey.shade500
                                : Colors.grey.shade700),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        category['name'] as String,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: isSelected
                              ? Colors.white
                              : (isDark
                                  ? Colors.grey.shade300
                                  : Colors.grey.shade700),
                        ),
                      ),
                    ],
                  ),
                  onSelected: (bool value) {
                    setState(() {
                      _selectedCategoryId = categoryId == 0 ? null : categoryId;
                    });
                    _loadProducts();
                  },
                  backgroundColor:
                      isDark ? const Color(0xFF1A2633) : Colors.white,
                  selectedColor: AppColors.primary,
                  side: BorderSide(
                    color: isSelected
                        ? AppColors.primary
                        : (isDark
                            ? Colors.grey.shade700
                            : Colors.grey.shade200),
                  ),
                  shadowColor:
                      isSelected ? AppColors.primary.withOpacity(0.3) : null,
                  elevation: isSelected ? 2 : 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  showCheckmark: false,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturedProducts(bool isDark) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Featured Products',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.grey.shade900,
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/featured-products');
                },
                child: const Text(
                  'See All',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 290,
          child: StableIndexedBody(
            index: _isLoadingFeatured ? 0 : (_featuredProducts.isEmpty ? 1 : 2),
            sizing: StackFit.expand,
            children: [
              ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: 3,
                separatorBuilder: (context, index) => const SizedBox(width: 16),
                itemBuilder: (context, index) => const ProductCardSkeleton(),
              ),
              Center(
                child: Text(
                  'No featured products available',
                  style: TextStyle(
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                  ),
                ),
              ),
              ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _featuredProducts.length,
                separatorBuilder: (context, index) => const SizedBox(width: 16),
                itemBuilder: (context, index) {
                  final product = _featuredProducts[index];

                  // Generate a placeholder image URL if images are empty
                  String imageUrl = '';
                  if (product.images.isNotEmpty) {
                    final firstImage = product.images[0];
                    if (firstImage is String) {
                      imageUrl = firstImage;
                    } else if (firstImage is Map<String, dynamic>) {
                      imageUrl = firstImage['url']?.toString() ??
                          firstImage['path']?.toString() ??
                          firstImage['image']?.toString() ??
                          '';
                    }
                  }

                  // Use a colorful placeholder if no image
                  final displayImageUrl = imageUrl.isEmpty
                      ? 'https://via.placeholder.com/300x300/4A90E2/FFFFFF?text=${Uri.encodeComponent(product.name.length > 20 ? product.name.substring(0, 20) : product.name)}'
                      : imageUrl;

                  return _buildProductCard(
                    displayImageUrl,
                    product.name,
                    product.finalPrice,
                    product.reviewsSummary.averageRating,
                    product.reviewsSummary.totalReviews,
                    isDark,
                    discount: product.discountPercentage > 0
                        ? '${product.discountPercentage.toInt()}% OFF'
                        : null,
                    originalPrice: product.specialPrice != null &&
                            product.specialPrice != product.price
                        ? product.price
                        : null,
                    product: product,
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFlashSale(bool isDark) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'Flash Sale ',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.grey.shade900,
                    ),
                  ),
                  const Text(
                    '⚡️',
                    style: TextStyle(fontSize: 18),
                  ),
                ],
              ),
              TextButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/flash-sales');
                },
                child: const Text(
                  'See All',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 280,
          child: StableIndexedBody(
            index: _isLoadingSale ? 0 : (_saleProducts.isEmpty ? 1 : 2),
            sizing: StackFit.expand,
            children: [
              ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: 3,
                separatorBuilder: (context, index) => const SizedBox(width: 16),
                itemBuilder: (context, index) => const ProductCardSkeleton(),
              ),
              Center(
                child: Text(
                  'No sale products available',
                  style: TextStyle(
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                  ),
                ),
              ),
              ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _saleProducts.length,
                separatorBuilder: (context, index) => const SizedBox(width: 16),
                itemBuilder: (context, index) {
                  final product = _saleProducts[index];
                  String imageUrl = '';
                  if (product.images.isNotEmpty) {
                    final firstImage = product.images[0];
                    if (firstImage is String) {
                      imageUrl = firstImage;
                    } else if (firstImage is Map<String, dynamic>) {
                      imageUrl = firstImage['url']?.toString() ??
                          firstImage['path']?.toString() ??
                          firstImage['image']?.toString() ??
                          '';
                    }
                  }
                  final displayImageUrl = imageUrl.isEmpty
                      ? 'https://via.placeholder.com/300x300/4A90E2/FFFFFF?text=${Uri.encodeComponent(product.name)}'
                      : imageUrl;

                  final discountText = product.discountPercentage > 0
                      ? '-${product.discountPercentage.toStringAsFixed(0)}%'
                      : '';

                  return _buildSaleCard(
                    displayImageUrl,
                    product.name,
                    product.finalPrice,
                    product.price,
                    discountText,
                    isDark,
                    product,
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNewArrivals(bool isDark) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'New Arrivals',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.grey.shade900,
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pushNamed(context, '/new-arrivals');
                },
                child: const Text(
                  'See All',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 270,
          child: StableIndexedBody(
            index: _isLoadingNewArrivals ? 0 : (_newArrivals.isEmpty ? 1 : 2),
            sizing: StackFit.expand,
            children: [
              ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: 3,
                separatorBuilder: (context, index) => const SizedBox(width: 16),
                itemBuilder: (context, index) => const ProductCardSkeleton(),
              ),
              Center(
                child: Text(
                  'No new arrivals available',
                  style: TextStyle(
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                  ),
                ),
              ),
              ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _newArrivals.length,
                separatorBuilder: (context, index) => const SizedBox(width: 16),
                itemBuilder: (context, index) {
                  final product = _newArrivals[index];
                  String imageUrl = '';
                  if (product.images.isNotEmpty) {
                    final firstImage = product.images[0];
                    if (firstImage is String) {
                      imageUrl = firstImage;
                    } else if (firstImage is Map<String, dynamic>) {
                      imageUrl = firstImage['url']?.toString() ??
                          firstImage['path']?.toString() ??
                          firstImage['image']?.toString() ??
                          '';
                    }
                  }
                  final displayImageUrl = imageUrl.isEmpty
                      ? 'https://via.placeholder.com/300x300/4A90E2/FFFFFF?text=${Uri.encodeComponent(product.name)}'
                      : imageUrl;
                  return _buildNewArrivalCard(
                    displayImageUrl,
                    product.name,
                    product.finalPrice,
                    isDark,
                    product,
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductCard(
    String imageUrl,
    String name,
    double price,
    double rating,
    int reviews,
    bool isDark, {
    String? discount,
    double? originalPrice,
    ProductModel? product,
  }) {
    final isAdding = product != null && _addingToCartProductId == product.id;
    return GestureDetector(
      onTap: product == null ? null : () => _openProductDetail(product),
      child: Container(
        width: 160,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A2633) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(12)),
                  child: Container(
                    height: 110,
                    width: double.infinity,
                    color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(Icons.image, size: 50);
                      },
                    ),
                  ),
                ),
                if (discount != null)
                  Positioned(
                    top: 8,
                    left: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        discount,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap:
                        product == null ? null : () => _toggleWishlist(product),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.8),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.favorite_border,
                        size: 18,
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Product Details
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white : Colors.grey.shade900,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.star,
                        size: 13,
                        color: Colors.amber,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$rating ($reviews)',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark
                              ? Colors.grey.shade400
                              : Colors.grey.shade500,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (originalPrice != null)
                            StyledPriceText(
                              amount: originalPrice,
                              fontSize: 11,
                              color: Colors.grey.shade500,
                              decoration: TextDecoration.lineThrough,
                            ),
                          StyledPriceText(
                            amount: price,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ],
                      ),
                      InkWell(
                        onTap: isAdding ||
                                _addingToCartProductId != null ||
                                product == null
                            ? null
                            : () => _addToCart(product),
                        borderRadius: BorderRadius.circular(13),
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: isAdding
                                ? AppColors.primary.withOpacity(0.5)
                                : AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: isAdding
                              ? const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.add,
                                  size: 16,
                                  color: Colors.white,
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSaleCard(
    String imageUrl,
    String name,
    double salePrice,
    double originalPrice,
    String discount,
    bool isDark,
    ProductModel? product,
  ) {
    final isAdding = product != null && _addingToCartProductId == product.id;
    return GestureDetector(
      onTap: product == null ? null : () => _openProductDetail(product),
      child: Container(
        width: 160,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A2633) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(12)),
                  child: Container(
                    height: 110,
                    width: double.infinity,
                    color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(Icons.image, size: 50);
                      },
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.red.shade500,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      discount,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: GestureDetector(
                    onTap:
                        product == null ? null : () => _toggleWishlist(product),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.8),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.favorite_border,
                        size: 18,
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.white : Colors.grey.shade900,
                          height: 1.2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              StyledPriceText(
                                amount: salePrice,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: Colors.red,
                              ),
                              StyledPriceText(
                                amount: originalPrice,
                                fontSize: 11,
                                color: Colors.grey.shade400,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: isAdding ||
                                  _addingToCartProductId != null ||
                                  product == null
                              ? null
                              : () => _addToCart(product),
                          borderRadius: BorderRadius.circular(13),
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: isAdding
                                  ? AppColors.primary.withOpacity(0.5)
                                  : AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                            child: isAdding
                                ? const SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.add,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNewArrivalCard(
    String imageUrl,
    String name,
    double price,
    bool isDark,
    ProductModel? product,
  ) {
    final isAdding = product != null && _addingToCartProductId == product.id;
    return GestureDetector(
      onTap: product == null ? null : () => _openProductDetail(product),
      child: Container(
        width: 160,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A2633) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(12)),
                  child: Container(
                    height: 110,
                    width: double.infinity,
                    color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const Icon(Icons.image, size: 50);
                      },
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade500,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'NEW',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isDark ? Colors.white : Colors.grey.shade900,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      StyledPriceText(
                        amount: price,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                      InkWell(
                        onTap: isAdding ||
                                _addingToCartProductId != null ||
                                product == null
                            ? null
                            : () => _addToCart(product),
                        borderRadius: BorderRadius.circular(13),
                        child: Container(
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color: isAdding
                                ? AppColors.primary.withOpacity(0.5)
                                : AppColors.primary,
                            shape: BoxShape.circle,
                          ),
                          child: isAdding
                              ? const SizedBox(
                                  width: 12,
                                  height: 12,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  Icons.add,
                                  size: 16,
                                  color: Colors.white,
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
