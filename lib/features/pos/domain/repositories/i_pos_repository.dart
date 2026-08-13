import '../entities/product.dart';
import '../entities/invoice.dart';

abstract class IPOSRepository {
  Future<List<Product>> getProducts();
  Future<Product?> getProductByBarcode(String barcode);
  Future<void> saveProduct(Product product);
  Future<void> saveInvoice(Invoice invoice);
}