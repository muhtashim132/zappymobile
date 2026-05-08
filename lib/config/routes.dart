import 'package:flutter/material.dart';
import '../pages/splash_page.dart';
import '../pages/auth/login_page.dart';
import '../pages/auth/signup_page.dart';
import '../pages/customer/home_page.dart';
import '../pages/customer/food_home_page.dart';
import '../pages/customer/restaurant_page.dart';
import '../pages/customer/product_details_page.dart';
import '../pages/customer/cart_page.dart';
import '../pages/customer/checkout_page.dart';
import '../pages/customer/track_order_page.dart';
import '../pages/customer/order_history_page.dart';
import '../pages/seller/dashboard_page.dart';
import '../pages/seller/add_product_page.dart';
import '../pages/seller/manage_products_page.dart';
import '../pages/seller/seller_orders_page.dart';
import '../pages/seller/analytics_page.dart';
import '../pages/delivery/dashboard_page.dart';
import '../pages/delivery/earnings_page.dart';

class AppRoutes {
  static const String splash = '/';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String customerHome = '/customer/home';
  static const String foodHome = '/customer/food';
  static const String restaurant = '/customer/restaurant';
  static const String productDetails = '/customer/product';
  static const String cart = '/customer/cart';
  static const String checkout = '/customer/checkout';
  static const String trackOrder = '/customer/track';
  static const String orderHistory = '/customer/orders';
  static const String sellerDashboard = '/seller/dashboard';
  static const String addProduct = '/seller/add-product';
  static const String manageProducts = '/seller/products';
  static const String sellerOrders = '/seller/orders';
  static const String analytics = '/seller/analytics';
  static const String deliveryDashboard = '/delivery/dashboard';
  static const String earnings = '/delivery/earnings';

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case splash:
        return _build(const SplashPage(), settings);
      case login:
        return _build(const LoginPage(), settings);
      case signup:
        return _build(const SignupPage(), settings);
      case customerHome:
        return _build(const CustomerHomePage(), settings);
      case foodHome:
        return _build(const FoodHomePage(), settings);
      case restaurant:
        final args = settings.arguments as Map<String, dynamic>?;
        return _build(RestaurantPage(shopId: args?['shopId'] ?? ''), settings);
      case productDetails:
        final args = settings.arguments as Map<String, dynamic>?;
        return _build(
            ProductDetailsPage(productId: args?['productId'] ?? ''), settings);
      case cart:
        return _build(const CartPage(), settings);
      case checkout:
        return _build(const CheckoutPage(), settings);
      case trackOrder:
        final args = settings.arguments as Map<String, dynamic>?;
        return _build(
            TrackOrderPage(orderId: args?['orderId'] ?? ''), settings);
      case orderHistory:
        return _build(const OrderHistoryPage(), settings);
      case sellerDashboard:
        return _build(const SellerDashboardPage(), settings);
      case addProduct:
        return _build(const AddProductPage(), settings);
      case manageProducts:
        return _build(const ManageProductsPage(), settings);
      case sellerOrders:
        return _build(const SellerOrdersPage(), settings);
      case analytics:
        return _build(const AnalyticsPage(), settings);
      case deliveryDashboard:
        return _build(const DeliveryDashboardPage(), settings);
      case earnings:
        return _build(const EarningsPage(), settings);
      default:
        return _build(const SplashPage(), settings);
    }
  }

  static PageRouteBuilder _build(Widget page, RouteSettings settings) {
    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeInOut),
          child: child,
        );
      },
      transitionDuration: const Duration(milliseconds: 300),
    );
  }
}
