import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/auth_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/cart_provider.dart';
import '../../theme/app_colors.dart';
import '../../config/routes.dart';
import '../../models/product_model.dart';
import '../../models/shop_model.dart';
import '../../widgets/product_card.dart';
import '../../widgets/shop_card.dart';

class CustomerHomePage extends StatefulWidget {
  const CustomerHomePage({super.key});

  @override
  State<CustomerHomePage> createState() => _CustomerHomePageState();
}

class _CustomerHomePageState extends State<CustomerHomePage>
    with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  late TabController _tabController;
  int _selectedTabIndex = 0;
  int _navIndex = 0;
  bool _isLoading = true;
  List<ShopModel> _shops = [];
  List<ProductModel> _products = [];
  String _searchQuery = '';
  final _searchController = TextEditingController();

  final List<Map<String, dynamic>> _categories = [
    {'name': 'Food', 'emoji': '🍔', 'type': 'restaurant'},
    {'name': 'Grocery', 'emoji': '🛒', 'type': 'grocery'},
    {'name': 'Pharmacy', 'emoji': '💊', 'type': 'pharmacy'},
    {'name': 'Clothing', 'emoji': '👕', 'type': 'clothing'},
    {'name': 'Electronics', 'emoji': '📱', 'type': 'electronics'},
    {'name': 'More', 'emoji': '🛍️', 'type': 'other'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController =
        TabController(length: _categories.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() => _selectedTabIndex = _tabController.index);
        if (_tabController.index == 0) {
          Navigator.pushNamed(context, AppRoutes.foodHome);
          _tabController.index = 0;
        } else {
          _loadData(_categories[_tabController.index]['name']!);
        }
      }
    });
    _checkLocationAndLoad();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _checkLocationAndLoad() async {
    final locationProvider = context.read<LocationProvider>();
    if (!locationProvider.hasLocation) {
      await locationProvider.requestLocation();
    }
    _loadData(_categories[_selectedTabIndex]['name']!);
  }

  Future<void> _loadData(String category) async {
    setState(() => _isLoading = true);
    try {
      final shopsResponse = await _supabase
          .from('shops')
          .select()
          .eq('is_active', true)
          .contains('categories', [category]);

      final productsResponse = await _supabase
          .from('products')
          .select()
          .eq('is_available', true)
          .eq('category', category)
          .limit(20);

      setState(() {
        _shops =
            (shopsResponse as List).map((s) => ShopModel.fromMap(s)).toList();
        _products =
            (productsResponse as List).map((p) => ProductModel.fromMap(p)).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locationProvider = context.watch<LocationProvider>();
    final cartProvider = context.watch<CartProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverAppBar(
              floating: true,
              snap: true,
              elevation: 0,
              pinned: false,
              backgroundColor: Colors.white,
              title: GestureDetector(
                onTap: () => _showLocationSheet(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'ZAPPY ⚡',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                        fontFamily: 'Poppins',
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.location_on,
                            size: 13, color: AppColors.danger),
                        const SizedBox(width: 2),
                        Expanded(
                          child: Text(
                            locationProvider.hasLocation
                                ? locationProvider.currentAddress.isNotEmpty
                                    ? locationProvider.currentAddress
                                    : 'Current Location'
                                : 'Tap to set location',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              fontFamily: 'Poppins',
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down,
                            size: 14, color: AppColors.textSecondary),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                // Cart Badge
                Stack(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.shopping_cart_outlined,
                          color: AppColors.textPrimary),
                      onPressed: () =>
                          Navigator.pushNamed(context, AppRoutes.cart),
                    ),
                    if (cartProvider.totalItemCount > 0)
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: const BoxDecoration(
                            color: AppColors.danger,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${cartProvider.totalItemCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.person_outline,
                      color: AppColors.textPrimary),
                  onPressed: () => _showProfileSheet(),
                ),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(110),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (v) =>
                            setState(() => _searchQuery = v),
                        decoration: InputDecoration(
                          hintText:
                              'Search products, food, shops...',
                          prefixIcon:
                              const Icon(Icons.search, size: 20),
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear,
                                      size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                )
                              : null,
                        ),
                      ),
                    ),
                    TabBar(
                      controller: _tabController,
                      isScrollable: true,
                      indicatorColor: AppColors.primary,
                      indicatorWeight: 3,
                      labelColor: AppColors.primary,
                      unselectedLabelColor: AppColors.textSecondary,
                      labelStyle: const TextStyle(
                          fontFamily: 'Poppins',
                          fontWeight: FontWeight.w600,
                          fontSize: 13),
                      unselectedLabelStyle: const TextStyle(
                          fontFamily: 'Poppins', fontSize: 13),
                      tabAlignment: TabAlignment.start,
                      tabs: _categories
                          .map((c) => Tab(
                              text:
                                  '${c['emoji']} ${c['name']}'))
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
          body: !locationProvider.hasLocation
              ? _buildLocationRequired()
              : _buildContent(),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildLocationRequired() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📍', style: TextStyle(fontSize: 72)),
            const SizedBox(height: 20),
            const Text(
              'Location Required',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                fontFamily: 'Poppins',
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'We need your location to show nearby shops and ensure delivery is available.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontFamily: 'Poppins',
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            ElevatedButton.icon(
              onPressed: () =>
                  context.read<LocationProvider>().requestLocation(),
              icon: const Icon(Icons.my_location),
              label: const Text('Enable Location'),
              style: ElevatedButton.styleFrom(
                  minimumSize: const Size(200, 52)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    return RefreshIndicator(
      onRefresh: () =>
          _loadData(_categories[_selectedTabIndex]['name']!),
      color: AppColors.primary,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Zero Commission Banner
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.accent.withOpacity(0.9),
                    AppColors.primary.withOpacity(0.8)
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Row(
                children: [
                  Text('🎉',
                      style: TextStyle(fontSize: 22)),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'ZERO Commission • Support Local Sellers!',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontFamily: 'Poppins',
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (_isLoading)
              _buildShimmer()
            else ...[
              if (_shops.isNotEmpty) ...[
                _buildSectionHeader('Nearby Shops', Icons.store_outlined),
                const SizedBox(height: 12),
                ..._shops
                    .where((s) =>
                        _searchQuery.isEmpty ||
                        s.name
                            .toLowerCase()
                            .contains(_searchQuery.toLowerCase()))
                    .map((shop) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: ShopCard(
                            shop: shop,
                            onTap: () => Navigator.pushNamed(
                              context,
                              AppRoutes.restaurant,
                              arguments: {'shopId': shop.id},
                            ),
                          ),
                        )),
              ],
              if (_products.isNotEmpty) ...[
                const SizedBox(height: 8),
                _buildSectionHeader(
                    'Products', Icons.shopping_bag_outlined),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.72,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                  ),
                  itemCount: _products
                      .where((p) =>
                          _searchQuery.isEmpty ||
                          p.name
                              .toLowerCase()
                              .contains(_searchQuery.toLowerCase()))
                      .length,
                  itemBuilder: (context, index) {
                    final filtered = _products
                        .where((p) =>
                            _searchQuery.isEmpty ||
                            p.name
                                .toLowerCase()
                                .contains(
                                    _searchQuery.toLowerCase()))
                        .toList();
                    return ProductCard(product: filtered[index]);
                  },
                ),
              ],
              if (_shops.isEmpty && _products.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.all(40),
                    child: Column(
                      children: [
                        const Text('🔍',
                            style: TextStyle(fontSize: 56)),
                        const SizedBox(height: 16),
                        const Text(
                          'No shops found in your area',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Try a different category or check back later',
                          style: TextStyle(
                            color: Colors.grey[500],
                            fontFamily: 'Poppins',
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 22, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            fontFamily: 'Poppins',
          ),
        ),
      ],
    );
  }

  Widget _buildShimmer() {
    return Shimmer.fromColors(
      baseColor: AppColors.shimmerBase,
      highlightColor: AppColors.shimmerHighlight,
      child: Column(
        children: List.generate(
          3,
          (_) => Container(
            margin: const EdgeInsets.only(bottom: 12),
            height: 90,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: _navIndex,
      onTap: (idx) {
        setState(() => _navIndex = idx);
        if (idx == 1) Navigator.pushNamed(context, AppRoutes.cart);
        if (idx == 2) Navigator.pushNamed(context, AppRoutes.orderHistory);
      },
      items: const [
        BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home'),
        BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart_outlined),
            activeIcon: Icon(Icons.shopping_cart),
            label: 'Cart'),
        BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long),
            label: 'Orders'),
      ],
    );
  }

  void _showLocationSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            const Text(
              'Delivery Location',
              style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Poppins'),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                context.read<LocationProvider>().requestLocation();
                Navigator.pop(ctx);
              },
              icon: const Icon(Icons.my_location),
              label: const Text('Use Current Location'),
              style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50)),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showProfileSheet() {
    final auth = context.read<AuthProvider>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            CircleAvatar(
              radius: 36,
              backgroundColor: AppColors.primary.withOpacity(0.12),
              child: Text(
                auth.user?.initials ?? 'U',
                style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 12),
            Text(auth.user?.fullName ?? 'User',
                style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'Poppins')),
            Text(auth.user?.email ?? '',
                style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontFamily: 'Poppins',
                    fontSize: 13)),
            const SizedBox(height: 20),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('My Orders'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(context, AppRoutes.orderHistory);
              },
            ),
            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.danger),
              title: const Text('Logout',
                  style: TextStyle(color: AppColors.danger)),
              onTap: () async {
                await auth.signOut();
                if (mounted) {
                  Navigator.pushReplacementNamed(
                      context, AppRoutes.login);
                }
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
