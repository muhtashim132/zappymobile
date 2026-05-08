import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../config/routes.dart';

class SellerDashboardPage extends StatefulWidget {
  const SellerDashboardPage({super.key});

  @override
  State<SellerDashboardPage> createState() => _SellerDashboardPageState();
}

class _SellerDashboardPageState extends State<SellerDashboardPage> {
  final _supabase = Supabase.instance.client;
  Map<String, dynamic> _stats = {
    'total_orders': 0,
    'pending_orders': 0,
    'revenue': 0.0,
    'products': 0,
  };
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final auth = context.read<AuthProvider>();
    try {
      final shopsResp = await _supabase
          .from('shops')
          .select('id')
          .eq('seller_id', auth.currentUserId ?? '');

      if ((shopsResp as List).isEmpty) {
        setState(() => _isLoading = false);
        return;
      }

      final shopId = shopsResp.first['id'];

      final ordersResp = await _supabase
          .from('orders')
          .select()
          .not('status', 'in', '("cancelled","seller_rejected")');

      final productsResp = await _supabase
          .from('products')
          .select('id')
          .eq('shop_id', shopId);

      final pending = (ordersResp as List)
          .where((o) => o['status'] == 'pending')
          .length;

      final revenue = (ordersResp)
          .fold<double>(0, (sum, o) => sum + (o['total_amount'] ?? 0.0));

      setState(() {
        _stats = {
          'total_orders': ordersResp.length,
          'pending_orders': pending,
          'revenue': revenue,
          'products': (productsResp as List).length,
        };
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 180,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                    gradient: AppColors.sellerGradient),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundColor:
                                  Colors.white.withOpacity(0.2),
                              child: Text(
                                auth.user?.initials ?? 'S',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Hi, ${auth.user?.fullName.split(' ').first ?? 'Seller'}! 👋',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                  Text(
                                    'Seller Dashboard',
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.8),
                                      fontSize: 13,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.logout,
                                  color: Colors.white),
                              onPressed: () async {
                                await auth.signOut();
                                if (mounted) {
                                  Navigator.pushReplacementNamed(
                                      context, AppRoutes.login);
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            actions: const [],
            leading: const SizedBox.shrink(),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Stats Grid
                  if (_isLoading)
                    const Center(
                        child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ))
                  else
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.4,
                      children: [
                        _statCard('Total Orders',
                            '${_stats['total_orders']}',
                            Icons.receipt_long, AppColors.primary),
                        _statCard('Pending',
                            '${_stats['pending_orders']}',
                            Icons.pending_actions, AppColors.warning),
                        _statCard('Revenue',
                            '₹${(_stats['revenue'] as double).toStringAsFixed(0)}',
                            Icons.currency_rupee, AppColors.success),
                        _statCard('Products',
                            '${_stats['products']}',
                            Icons.inventory_2_outlined,
                            AppColors.info),
                      ],
                    ),
                  const SizedBox(height: 24),
                  const Text(
                    'Quick Actions',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      fontFamily: 'Poppins',
                    ),
                  ),
                  const SizedBox(height: 12),
                  _actionTile(
                    icon: Icons.add_box_outlined,
                    iconBg: AppColors.primary,
                    title: 'Add New Product',
                    subtitle: 'Add items to your store',
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.addProduct),
                  ),
                  _actionTile(
                    icon: Icons.inventory_2_outlined,
                    iconBg: const Color(0xFF6A1B9A),
                    title: 'Manage Products',
                    subtitle: 'Edit or remove existing items',
                    onTap: () => Navigator.pushNamed(
                        context, AppRoutes.manageProducts),
                  ),
                  _actionTile(
                    icon: Icons.receipt_long_outlined,
                    iconBg: AppColors.warning,
                    title: 'View Orders',
                    subtitle: 'Accept or reject incoming orders',
                    onTap: () => Navigator.pushNamed(
                        context, AppRoutes.sellerOrders),
                  ),
                  _actionTile(
                    icon: Icons.bar_chart_outlined,
                    iconBg: AppColors.success,
                    title: 'Analytics',
                    subtitle: 'View sales and trends',
                    onTap: () =>
                        Navigator.pushNamed(context, AppRoutes.analytics),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: color,
                  fontFamily: 'Poppins',
                ),
              ),
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  fontFamily: 'Poppins',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required Color iconBg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: iconBg.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: iconBg, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        fontFamily: 'Poppins',
                      )),
                  Text(subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        fontFamily: 'Poppins',
                      )),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios,
                size: 14, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}
