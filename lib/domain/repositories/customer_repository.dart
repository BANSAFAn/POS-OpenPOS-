import '../entities/customer.dart';

abstract class CustomerRepository {
  Future<Customer?> findByPhoneOrQr(String query);
  Future<List<Customer>> getAllCustomers();
  Future<void> saveCustomer(Customer customer);
  Future<void> adjustBonusBalance(String customerId, double bonusDelta, double saleAmount);
}
