import 'package:flutter/foundation.dart';

import '../customers/data/customer_repository.dart';
import '../customers/domain/customer.dart';
import '../auth/domain/auth_models.dart';
import '../inventory/data/inventory_repository.dart';
import '../inventory/domain/inventory_models.dart';
import '../orders/data/order_repository.dart';
import '../orders/domain/order_models.dart';
import '../payments/data/payment_repository.dart';
import '../payments/domain/payment.dart';
import '../products/data/product_repository.dart';
import '../products/domain/product_models.dart';
import '../settings/data/settings_repository.dart';

class AppState extends ChangeNotifier {
  final ProductRepository productsRepo;
  final CustomerRepository customersRepo;
  final OrderRepository ordersRepo;
  final PaymentRepository paymentsRepo;
  final InventoryRepository inventoryRepo;
  final SettingsRepository settingsRepo;

  AppState({
    ProductRepository? productsRepo,
    CustomerRepository? customersRepo,
    OrderRepository? ordersRepo,
    PaymentRepository? paymentsRepo,
    InventoryRepository? inventoryRepo,
    SettingsRepository? settingsRepo,
  }) : productsRepo = productsRepo ?? ProductRepository(),
       customersRepo = customersRepo ?? CustomerRepository(),
       ordersRepo = ordersRepo ?? OrderRepository(),
       paymentsRepo = paymentsRepo ?? PaymentRepository(),
       inventoryRepo = inventoryRepo ?? InventoryRepository(),
       settingsRepo = settingsRepo ?? SettingsRepository();

  bool loading = true;
  String? error;

  AppSettings settings = AppSettings.defaults();
  List<ProductCategory> categories = [];
  List<Product> catalog = [];
  List<Customer> customers = [];
  List<Order> orders = [];
  List<Ingredient> ingredients = [];
  List<StockMovement> movements = [];
  DashboardStats? dashboard;

  // Panier POS
  final List<CartLine> cart = [];
  Customer? selectedCustomer;
  String consumptionMode = 'sur_place';
  int discount = 0;
  String orderNotes = '';

  Future<void> bootstrap() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await refreshAll();
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> refreshAll() async {
    settings = await settingsRepo.load();
    categories = await productsRepo.getCategories();
    catalog = await productsRepo.getProducts();
    customers = await customersRepo.getCustomers();
    orders = await ordersRepo.getOrders();
    ingredients = await inventoryRepo.getIngredients();
    movements = await inventoryRepo.getMovements();
    dashboard = await ordersRepo.getDashboardStats();
    notifyListeners();
  }

  Future<void> refreshDashboard() async {
    dashboard = await ordersRepo.getDashboardStats();
    orders = await ordersRepo.getOrders();
    notifyListeners();
  }

  Future<void> refreshProducts({String? query, int? categoryId}) async {
    catalog = await productsRepo.getProducts(
      query: query,
      categoryId: categoryId,
    );
    categories = await productsRepo.getCategories();
    notifyListeners();
  }

  Future<void> refreshCustomers({String? query}) async {
    customers = await customersRepo.getCustomers(query: query);
    notifyListeners();
  }

  Future<void> refreshOrders({String? status, String? query}) async {
    orders = await ordersRepo.getOrders(status: status, query: query);
    notifyListeners();
  }

  Future<void> refreshInventory() async {
    ingredients = await inventoryRepo.getIngredients();
    movements = await inventoryRepo.getMovements();
    notifyListeners();
  }

  // --- Panier ---
  void addToCart(CartLine line) {
    final index = cart.indexWhere(
      (c) =>
          c.productId == line.productId &&
          c.size == line.size &&
          c.extras == line.extras &&
          c.extraPrice == line.extraPrice,
    );
    if (index >= 0) {
      final existing = cart[index];
      cart[index] = existing.copyWith(
        quantity: existing.quantity + line.quantity,
      );
    } else {
      cart.add(line);
    }
    notifyListeners();
  }

  void updateCartQty(int index, int qty) {
    if (index < 0 || index >= cart.length) return;
    if (qty <= 0) {
      cart.removeAt(index);
    } else {
      cart[index] = cart[index].copyWith(quantity: qty);
    }
    notifyListeners();
  }

  void removeFromCart(int index) {
    if (index < 0 || index >= cart.length) return;
    cart.removeAt(index);
    notifyListeners();
  }

  void clearCart() {
    cart.clear();
    selectedCustomer = null;
    discount = 0;
    orderNotes = '';
    consumptionMode = 'sur_place';
    notifyListeners();
  }

  void setConsumptionMode(String mode) {
    consumptionMode = mode;
    notifyListeners();
  }

  void setDiscount(int value) {
    discount = value;
    notifyListeners();
  }

  void setSelectedCustomer(Customer? customer) {
    selectedCustomer = customer;
    notifyListeners();
  }

  int get cartSubtotal => cart.fold(0, (s, l) => s + l.lineTotal);

  int get cartDeliveryFee =>
      consumptionMode == 'livraison' ? settings.deliveryFee : 0;

  int get cartTotal =>
      (cartSubtotal - discount + cartDeliveryFee).clamp(0, 1 << 31);

  Future<Order> submitOrder({int? restaurantId}) async {
    final order = await ordersRepo.createOrder(
      restaurantId: restaurantId ?? TenantContext.requireRestaurantId(),
      lines: List.from(cart),
      customerId: selectedCustomer?.id,
      customerName: selectedCustomer?.name,
      customerPhone: selectedCustomer?.phone,
      consumptionMode: consumptionMode,
      discount: discount,
      deliveryFee: cartDeliveryFee,
      notes: orderNotes.isEmpty ? null : orderNotes,
    );
    clearCart();
    await refreshAll();
    return order;
  }

  Future<void> changeOrderStatus(int orderId, String status) async {
    await ordersRepo.updateStatus(orderId, status);
    await refreshOrders();
    await refreshDashboard();
  }

  Future<void> addPayment({
    required int orderId,
    required int amount,
    required String method,
    String? notes,
  }) async {
    await paymentsRepo.addPayment(
      orderId: orderId,
      amount: amount,
      method: method,
      notes: notes,
    );
    await refreshAll();
  }

  Future<List<Payment>> paymentsFor(int orderId) =>
      paymentsRepo.getByOrder(orderId);

  Future<void> saveSettings(AppSettings value) async {
    await settingsRepo.save(value);
    settings = value;
    notifyListeners();
  }
}
