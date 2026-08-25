import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/customer.dart';
import '../../domain/repositories/customer_repository.dart';
import '../../data/repositories_impl/customer_repository_impl.dart';
import 'cart_provider.dart';

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  return CustomerRepositoryImpl();
});

class CustomerNotifier extends StateNotifier<AsyncValue<List<Customer>>> {
  final CustomerRepository _repository;
  final Ref _ref;

  CustomerNotifier(this._repository, this._ref) : super(const AsyncValue.loading()) {
    loadCustomers();
  }

  Future<void> loadCustomers() async {
    state = const AsyncValue.loading();
    try {
      final list = await _repository.getAllCustomers();
      state = AsyncValue.data(list);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<Customer?> searchAndAttachCustomer(String query) async {
    final customer = await _repository.findByPhoneOrQr(query);
    if (customer != null) {
      _ref.read(cartProvider.notifier).attachCustomer(customer);
    }
    return customer;
  }

  Future<void> recordLoyaltyTransaction(Customer customer, double bonusDeduction, double finalAmount) async {
    final earnedCashback = finalAmount * 0.05; // 5% cashback
    final netBonusDelta = earnedCashback - bonusDeduction;
    await _repository.adjustBonusBalance(customer.id, netBonusDelta, finalAmount);
    await loadCustomers();
  }
}

final customerProvider = StateNotifierProvider<CustomerNotifier, AsyncValue<List<Customer>>>((ref) {
  final repository = ref.watch(customerRepositoryProvider);
  return CustomerNotifier(repository, ref);
});
