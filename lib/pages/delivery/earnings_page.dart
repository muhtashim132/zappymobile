import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_colors.dart';

class EarningsPage extends StatefulWidget {
  const EarningsPage({super.key});

  @override
  State<EarningsPage> createState() => _EarningsPageState();
}

class _EarningsPageState extends State<EarningsPage>
    with SingleTickerProviderStateMixin {
  final _supabase = Supabase.instance.client;
  bool _isLoading = true;
  double _todayEarnings = 0;
  double _weekEarnings = 0;
  double _totalEarnings = 0;
  int _totalDeliveries = 0;
  late TabController _tabController;
  List<Map<String, dynamic>> _recentDeliveries = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadEarnings();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadEarnings() async {
    final auth = context.read<AuthProvider>();
    try {
      final now = DateTime.now();
      final todayStart =
          DateTime(now.year, now.month, now.day).toIso8601String();
      final weekStart = DateTime(now.year, now.month, now.day - 7)
          .toIso8601String();

      final allDeliveries = await _supabase
          .from('orders')
          .select()
          .eq('delivery_partner_id', auth.currentUserId ?? '')
          .eq('status', 'delivered')
          .order('created_at', ascending: false);

      final deliveries = allDeliveries as List;
      double today = 0, week = 0, total = 0;

      for (final d in deliveries) {
        final charge = (d['delivery_charges'] ?? 0.0).toDouble();
        final createdAt =
            DateTime.tryParse(d['created_at'] ?? '') ?? DateTime(2000);
        total += charge;
        if (createdAt.isAfter(DateTime.parse(weekStart))) week += charge;
        if (createdAt.isAfter(DateTime.parse(todayStart))) today += charge;
      }

      setState(() {
        _todayEarnings = today;
        _weekEarnings = week;
        _totalEarnings = total;
        _totalDeliveries = deliveries.length;
        _recentDeliveries = deliveries.take(20).map((d) {
          return {
            'id': d['id'],
            'amount': (d['delivery_charges'] ?? 0.0).toDouble(),
            'date': d['created_at'],
          };
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('My Earnings')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  // Hero earnings card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: const BoxDecoration(
                      gradient: AppColors.deliveryGradient,
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Total Earnings',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '₹${_totalEarnings.toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 44,
                            fontWeight: FontWeight.w900,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$_totalDeliveries deliveries completed',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 13,
                            fontFamily: 'Poppins',
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Period Stats
                        Row(
                          children: [
                            Expanded(
                              child: _earningsCard(
                                'Today',
                                '₹${_todayEarnings.toStringAsFixed(0)}',
                                Icons.today_outlined,
                                AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _earningsCard(
                                'This Week',
                                '₹${_weekEarnings.toStringAsFixed(0)}',
                                Icons.date_range_outlined,
                                AppColors.success,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'Recent Deliveries',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'Poppins',
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_recentDeliveries.isEmpty)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(32),
                              child: Column(
                                children: [
                                  const Text('🚴',
                                      style: TextStyle(fontSize: 48)),
                                  const SizedBox(height: 12),
                                  const Text('No deliveries yet',
                                      style: TextStyle(
                                          color: AppColors.textSecondary,
                                          fontFamily: 'Poppins')),
                                ],
                              ),
                            ),
                          )
                        else
                          ..._recentDeliveries.map((d) {
                            final date = DateTime.tryParse(d['date'] ?? '');
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: AppColors.success
                                          .withOpacity(0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.check_circle_outline,
                                      color: AppColors.success,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Order #${(d['id'] as String).substring(0, 8).toUpperCase()}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 13,
                                            fontFamily: 'Poppins',
                                          ),
                                        ),
                                        if (date != null)
                                          Text(
                                            DateFormat('dd MMM, hh:mm a')
                                                .format(date),
                                            style: const TextStyle(
                                              color: AppColors.textSecondary,
                                              fontSize: 11,
                                              fontFamily: 'Poppins',
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '+₹${(d['amount'] as double).toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      color: AppColors.success,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                      fontFamily: 'Poppins',
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _earningsCard(
      String title, String amount, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(amount,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: color,
                fontFamily: 'Poppins',
              )),
          Text(title,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontFamily: 'Poppins',
              )),
        ],
      ),
    );
  }
}
